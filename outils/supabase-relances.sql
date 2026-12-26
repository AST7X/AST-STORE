-- AST Store : relances email chaque semaine (à coller en une fois dans Supabase > SQL Editor, puis Run)
-- Le visiteur laisse son email sur le site (sans compte) → email de bienvenue → puis 1 email par semaine.
-- Envoi par Brevo (gratuit, 300 emails/jour). Désinscription : https://ast-store.com/#stop=JETON
--
-- AVANT de lancer, une seule fois (dans un autre onglet SQL, ne pas mettre dans le dépôt) :
--   select vault.create_secret('LA_CLE_API_BREVO', 'brevo_api_key');
--   select vault.create_secret('EMAIL_EXPEDITEUR_VALIDE_DANS_BREVO', 'nl_sender');
-- Pour changer plus tard (ex. contact@aststore.com) :
--   select vault.update_secret((select id from vault.secrets where name='nl_sender'), 'contact@aststore.com');

create extension if not exists pg_net;
create extension if not exists pg_cron;

-- 1) Liste des inscrits (personne ne la lit depuis le site, sauf le gérant)
create table if not exists public.newsletter (
  id bigint generated always as identity primary key,
  email text not null unique,
  created_at timestamptz not null default now(),
  token uuid not null default gen_random_uuid() unique,
  active boolean not null default true,
  source text,
  sent_count int not null default 0,
  last_sent timestamptz,
  unsub_at timestamptz
);
alter table public.newsletter enable row level security;
drop policy if exists "admin lit inscrits" on public.newsletter;
create policy "admin lit inscrits" on public.newsletter for select using (public.is_admin());

-- 2) Mise en page des emails (sobre, noir et blanc)
create or replace function public.nl_html(titre text, texte text, img text, bouton text, lien text, tok uuid)
returns text language sql stable as $$
select '<!doctype html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"></head>'
||'<body style="margin:0;background:#f5f5f7;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#111">'
||'<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f5f5f7"><tr><td align="center" style="padding:24px 12px">'
||'<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;background:#fff;border-radius:22px;overflow:hidden">'
||'<tr><td style="padding:22px 28px 0;font-size:17px;font-weight:700;letter-spacing:-.3px">ast.store</td></tr>'
||'<tr><td style="padding:22px 28px 4px"><h1 style="margin:0;font-size:27px;line-height:1.15;letter-spacing:-.6px">'||titre||'</h1></td></tr>'
||'<tr><td style="padding:10px 28px 0;font-size:15px;line-height:1.55;color:#424245">'||texte||'</td></tr>'
||case when img is null then '' else '<tr><td align="center" style="padding:20px 28px 0"><a href="'||lien||'"><img src="https://ast-store.com/img/mail/'||img||'.jpg" width="440" alt="" style="width:100%;max-width:440px;height:auto;border:0;border-radius:14px;display:block"></a></td></tr>' end
||'<tr><td align="center" style="padding:24px 28px 6px"><a href="'||lien||'" style="display:inline-block;background:#111;color:#fff;text-decoration:none;font-weight:600;font-size:15px;padding:13px 26px;border-radius:999px">'||bouton||'</a></td></tr>'
||case when now() < '2027-01-01' then '<tr><td align="center" style="padding:14px 28px 0;font-size:13px;color:#6e6e73">Code <b style="color:#111">AST7X</b> : −5 % sur ta commande jusqu’au 31 décembre.</td></tr>' else '' end
||'<tr><td style="padding:26px 28px 24px;font-size:12px;line-height:1.5;color:#86868b;border-top:1px solid #eee">Commande sur WhatsApp +223 79 30 38 41 · Paiement Orange Money · Livraison à Bamako.<br>'
||'Tu reçois cet email car tu t’es inscrit sur ast-store.com. <a href="https://ast-store.com/#stop='||tok||'" style="color:#86868b">Se désinscrire</a></td></tr>'
||'</table></td></tr></table></body></html>'
$$;

-- 3) Envoi d'un email par Brevo
create or replace function public.nl_send(dest text, sujet text, html text, tok uuid)
returns void language plpgsql security definer set search_path = public as $$
declare k text; s text;
begin
  select decrypted_secret into k from vault.decrypted_secrets where name = 'brevo_api_key';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  if k is null or s is null then return; end if;
  perform net.http_post(
    url := 'https://api.brevo.com/v3/smtp/email',
    headers := jsonb_build_object('api-key', k, 'Content-Type', 'application/json', 'Accept', 'application/json'),
    body := jsonb_build_object(
      'sender', jsonb_build_object('name', 'AST Store', 'email', s),
      'to', jsonb_build_array(jsonb_build_object('email', dest)),
      'subject', sujet, 'htmlContent', html, 'tags', jsonb_build_array('relance'),
      'headers', jsonb_build_object('List-Unsubscribe', '<https://ast-store.com/#stop='||tok||'>')
    ));
end $$;
revoke all on function public.nl_send(text, text, text, uuid) from public, anon, authenticated;

-- 4) Inscription depuis le site (sans compte) + email de bienvenue
create or replace function public.nl_subscribe(e text, src text default 'site')
returns text language plpgsql security definer set search_path = public as $$
declare r public.newsletter; em text := lower(trim(e)); deja boolean;
begin
  if em !~ '^[^\s@]+@[^\s@]+\.[a-z]{2,}$' or length(em) > 200 then raise exception 'email invalide'; end if;
  select (active) into deja from public.newsletter where email = em;
  if deja then return 'deja'; end if;
  insert into public.newsletter(email, source) values (em, left(src, 40))
  on conflict (email) do update set active = true, unsub_at = null
  returning * into r;
  -- anti-abus : au plus 60 emails de bienvenue par heure
  if (select count(*) from public.newsletter where last_sent > now() - interval '1 hour' and sent_count = 0) < 60 then
    perform public.nl_send(em, 'Bienvenue chez AST Store',
      public.nl_html('Bienvenue chez ast.store',
        'Merci pour ton inscription. Chaque semaine, tu recevras nos nouveautés, nos packs et nos bons plans : souris, claviers et casques livrés à Bamako, cartes cadeaux partout au Mali.'
        || '<br><br>🎁 Ton cadeau de bienvenue : le code <b style="color:#111;font-size:17px">BIENVENUE5</b> = −5 % sur ta première commande. Tape-le dans ton panier (ou appuie sur 🏷️ en haut du site).',
        'f75', 'Voir la boutique', 'https://ast-store.com/', r.token), r.token);
    update public.newsletter set last_sent = now() where id = r.id;
  end if;
  return 'ok';
end $$;
grant execute on function public.nl_subscribe(text, text) to anon, authenticated;

-- 5) Désinscription (lien en bas de chaque email)
create or replace function public.nl_unsubscribe(t text)
returns boolean language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update public.newsletter set active = false, unsub_at = now()
  where token::text = lower(trim(t)) and active;
  get diagnostics n = row_count;
  return n > 0;
end $$;
grant execute on function public.nl_unsubscribe(text) to anon, authenticated;

-- 6) Relance de la semaine : chaque inscrit reçoit un email tous les 7 jours, thèmes à tour de rôle
create or replace function public.nl_weekly()
returns int language plpgsql security definer set search_path = public as $$
declare r public.newsletter; n int := 0; th int; sj text; tt text; tx text; im text; bt text;
begin
  for r in select * from public.newsletter
           where active and (last_sent is null or last_sent < now() - interval '6 days 20 hours')
           order by last_sent nulls first limit 280   -- limite gratuite Brevo : 300 par jour
  loop
    th := r.sent_count % 4;
    if th = 0 then
      sj := 'La souris la plus légère de la boutique'; tt := 'Attack Shark X3, 49 g.'; im := 'x3'; bt := 'Découvrir la X3';
      tx := 'Capteur PAW3395, sans fil, 49 grammes seulement. La souris préférée de nos clients, en noir, blanc, rouge ou orange, à partir de 19 500 FCFA.';
    elsif th = 1 then
      sj := 'Cartes cadeaux PlayStation, V-Bucks, Apple…'; tt := 'Tes cartes cadeaux, en quelques minutes.'; im := 'cartes'; bt := 'Voir les cartes cadeaux';
      tx := 'PlayStation, V-Bucks Fortnite, Apple et Google Play : commande sur WhatsApp, paie par Orange Money, reçois ton code rapidement. Idéal pour offrir.';
    elsif th = 2 then
      sj := 'Le clavier des joueurs pros'; tt := 'AULA HERO 68HE.'; im := 'hero'; bt := 'Voir le clavier';
      tx := 'Touches magnétiques Rapid Trigger, réglables au dixième de millimètre. Le clavier le plus rapide de la boutique, à 59 000 FCFA. Envie d’un setup complet ? Regarde aussi nos packs.';
    else
      sj := 'Une souris pro à petit prix'; tt := 'VXE Dragonfly R1.'; im := 'r1'; bt := 'Découvrir la R1';
      tx := 'Capteur PAW3395, sans fil 2.4G et Bluetooth, très légère. La version SE Plus est à 23 500 FCFA, la Pro MAX pour les plus exigeants.';
    end if;
    perform public.nl_send(r.email, sj, public.nl_html(tt, tx, im, bt, 'https://ast-store.com/', r.token), r.token);
    update public.newsletter set sent_count = sent_count + 1, last_sent = now() where id = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function public.nl_weekly() from public, anon, authenticated;

-- 7) Tous les jours à 10 h (heure du Mali) : envoie à ceux dont la dernière relance date d'une semaine
select cron.unschedule('relance-hebdo') where exists (select 1 from cron.job where jobname = 'relance-hebdo');
select cron.schedule('relance-hebdo', '0 10 * * *', 'select public.nl_weekly()');

-- 10/12/2026 : code de bienvenue des inscrits (table promo_codes, modifiable dans admin.html « 🎟️ Codes promo »)
insert into public.promo_codes(code, pct, first, note) values ('BIENVENUE5', 5, true, 'Cadeau inscription newsletter (email de bienvenue)')
on conflict (code) do nothing;
