-- AST Store : bienvenue à la création de compte + emails envoyés depuis admin.html (lancé le 04/12/2026)
-- Utilise mail_send() de supabase-email.sql et is_admin().

-- 1) Compteur d'emails du jour (Resend gratuit : 100 par jour). Pas d'adresse stockée.
create table if not exists public.mail_log (id bigint generated always as identity primary key, at timestamptz not null default now(), tag text);
alter table public.mail_log enable row level security;
create index if not exists mail_log_at on public.mail_log(at);
create or replace function public.mail_left() returns int language sql stable security definer set search_path = public as $$
  select greatest(0, 95 - (select count(*) from public.mail_log where at >= date_trunc('day', now())))::int $$;
revoke all on function public.mail_left() from public, anon, authenticated;

create or replace function public.mail_send(dest text, sujet text, html text, tag text default 'site', unsub text default null)
returns void language plpgsql security definer set search_path = public as $$
declare rk text; bk text; s text; h jsonb;
begin
  select decrypted_secret into rk from vault.decrypted_secrets where name = 'resend_api_key';
  select decrypted_secret into bk from vault.decrypted_secrets where name = 'brevo_api_key';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  h := case when unsub is null then '{}'::jsonb else jsonb_build_object('List-Unsubscribe', '<' || unsub || '>') end;
  if coalesce(rk, '') <> '' then
    perform net.http_post(
      url := 'https://api.resend.com/emails',
      headers := jsonb_build_object('Authorization', 'Bearer ' || rk, 'Content-Type', 'application/json'),
      body := jsonb_build_object(
        'from', 'AST Store <' || coalesce(nullif(s, ''), 'onboarding@resend.dev') || '>',
        'to', jsonb_build_array(dest), 'subject', sujet, 'html', html, 'headers', h,
        'tags', jsonb_build_array(jsonb_build_object('name', 'type', 'value', tag))));
  elsif coalesce(bk, '') <> '' and coalesce(s, '') <> '' then
    perform net.http_post(
      url := 'https://api.brevo.com/v3/smtp/email',
      headers := jsonb_build_object('api-key', bk, 'Content-Type', 'application/json', 'Accept', 'application/json'),
      body := jsonb_build_object(
        'sender', jsonb_build_object('name', 'AST Store', 'email', s),
        'to', jsonb_build_array(jsonb_build_object('email', dest)),
        'subject', sujet, 'htmlContent', html, 'tags', jsonb_build_array(tag), 'headers', h));
  else
    return;
  end if;
  insert into public.mail_log(tag) values (tag);
end $$;
revoke all on function public.mail_send(text, text, text, text, text) from public, anon, authenticated;

-- Relance de la semaine : s'arrête quand le quota du jour est atteint (garde 15 emails pour les alertes / bienvenues)
create or replace function public.nl_weekly()
returns int language plpgsql security definer set search_path = public as $$
declare r public.newsletter; n int := 0; th int; sj text; tt text; tx text; im text; bt text;
begin
  if not public.mail_ready() then return 0; end if;
  for r in select * from public.newsletter
           where active and (last_sent is null or last_sent < now() - interval '6 days 20 hours')
           order by last_sent nulls first limit 80
  loop
    exit when public.mail_left() <= 15;
    th := r.sent_count % 4;
    if th = 0 then
      sj := 'La souris la plus légère de la boutique'; tt := 'Attack Shark X3, 49 g.'; im := 'x3'; bt := 'Découvrir la X3';
      tx := 'Capteur PAW3395, sans fil, 49 grammes seulement. La souris préférée de nos clients, en 7 coloris : noir, blanc, violet, orange et modèles à motifs.';
    elsif th = 1 then
      sj := 'Cartes cadeaux PlayStation, V-Bucks, Apple…'; tt := 'Tes cartes cadeaux, en quelques minutes.'; im := 'cartes'; bt := 'Voir les cartes cadeaux';
      tx := 'PlayStation, V-Bucks Fortnite, Apple et Google Play : commande sur WhatsApp, paie par Orange Money, reçois ton code rapidement. Idéal pour offrir.';
    elsif th = 2 then
      sj := 'Le clavier des joueurs pros'; tt := 'AULA HERO 68HE.'; im := 'hero'; bt := 'Voir le clavier';
      tx := 'Touches magnétiques Rapid Trigger, pour des réactions ultra rapides. Envie d’un setup complet ? Regarde aussi nos packs.';
    else
      sj := 'Une souris pro, sans fil'; tt := 'VXE Dragonfly R1.'; im := 'r1'; bt := 'Découvrir la R1';
      tx := 'Capteur PAW3395, sans fil 2.4G et Bluetooth, très légère. En noir (SE Plus) ou en blanc (Pro MAX).';
    end if;
    perform public.nl_send(r.email, sj, public.nl_html(tt, tx, im, bt, 'https://ast-store.com/', r.token), r.token);
    update public.newsletter set sent_count = sent_count + 1, last_sent = now() where id = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function public.nl_weekly() from public, anon, authenticated;

-- 2) Bienvenue quand un compte est créé (une seule fois, quand l'email est confirmé ou tout de suite si pas de confirmation)
create table if not exists public.welcome_sent (user_id uuid primary key, at timestamptz not null default now());
alter table public.welcome_sent enable row level security;

create or replace function public.acct_welcome() returns trigger
language plpgsql security definer set search_path = public as $$
declare html text; nm text;
begin
  if new.email is null or new.email_confirmed_at is null then return new; end if;
  if tg_op = 'UPDATE' and old.email_confirmed_at is not null then return new; end if;
  insert into public.welcome_sent(user_id) values (new.id) on conflict do nothing;
  if not found then return new; end if;
  nm := nullif(split_part(trim(coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'nom', '')), ' ', 1), '');
  html := public.nl_html(
    'Bienvenue' || coalesce(' ' || replace(replace(nm, '<', ''), '&', ''), '') || ' !',
    'Ton compte AST Store est prêt. Tu peux maintenant suivre tes commandes, garder tes adresses de livraison, '
    || 'gagner des points fidélité (1 point par tranche de 1 000 FCFA) et inviter tes amis : 1 000 FCFA pour toi et pour eux.',
    'x3', 'Voir la boutique', 'https://ast-store.com/', '00000000-0000-0000-0000-000000000000');
  html := regexp_replace(html, 'Tu reçois cet email car tu t’es inscrit sur ast-store.com\. <a [^>]*>Se désinscrire</a>',
    'Tu reçois cet email car tu as créé ton compte sur ast-store.com.');
  perform public.mail_send(new.email, 'Bienvenue chez AST Store', html, 'bienvenue-compte');
  return new;
exception when others then
  return new; -- un email raté ne doit jamais bloquer la création du compte
end $$;
revoke all on function public.acct_welcome() from public, anon, authenticated;

-- Les comptes déjà existants ne reçoivent rien
insert into public.welcome_sent(user_id) select id from auth.users on conflict do nothing;

drop trigger if exists acct_welcome_ins on auth.users;
drop trigger if exists acct_welcome_upd on auth.users;
create trigger acct_welcome_ins after insert on auth.users for each row execute function public.acct_welcome();
create trigger acct_welcome_upd after update of email_confirmed_at on auth.users for each row execute function public.acct_welcome();

-- 3) Emails écrits dans admin.html (« 📧 Emails aux inscrits »), envoyés aux inscrits actifs de la newsletter
create table if not exists public.nl_campaigns (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  subject text not null, title text not null, body text not null,
  img text, button text, link text,
  total int not null default 0, sent int not null default 0,
  done_at timestamptz
);
alter table public.nl_campaigns enable row level security;
create table if not exists public.nl_campaign_sent (campaign_id bigint references public.nl_campaigns(id) on delete cascade, newsletter_id bigint, primary key (campaign_id, newsletter_id));
alter table public.nl_campaign_sent enable row level security;

create or replace function public.nl_camp_html(c public.nl_campaigns, tok uuid) returns text language sql stable as $$
  select public.nl_html(
    replace(replace(c.title, '&', '&amp;'), '<', '&lt;'),
    replace(replace(replace(c.body, '&', '&amp;'), '<', '&lt;'), E'\n', '<br>'),
    c.img, replace(replace(coalesce(nullif(c.button, ''), 'Voir la boutique'), '&', '&amp;'), '<', '&lt;'),
    coalesce(nullif(c.link, ''), 'https://ast-store.com/'), tok) $$;

-- Envoie la suite des campagnes en cours, dans la limite du jour (lancée toutes les heures + juste après la création)
create or replace function public.nl_campaign_run() returns int
language plpgsql security definer set search_path = public as $$
declare c public.nl_campaigns; r public.newsletter; n int := 0;
begin
  if not public.mail_ready() then return 0; end if;
  for c in select * from public.nl_campaigns where done_at is null order by id loop
    for r in select * from public.newsletter nl where nl.active
             and not exists (select 1 from public.nl_campaign_sent s where s.campaign_id = c.id and s.newsletter_id = nl.id)
             order by nl.id loop
      if public.mail_left() <= 10 then return n; end if;
      perform public.nl_send(r.email, c.subject, public.nl_camp_html(c, r.token), r.token);
      insert into public.nl_campaign_sent values (c.id, r.id) on conflict do nothing;
      update public.nl_campaigns set sent = sent + 1 where id = c.id;
      n := n + 1;
    end loop;
    update public.nl_campaigns set done_at = now() where id = c.id;
  end loop;
  return n;
end $$;
revoke all on function public.nl_campaign_run() from public, anon, authenticated;

create or replace function public.nl_campaign_send(sujet text, titre text, texte text, img text default null, bouton text default null, lien text default null, test boolean default true)
returns jsonb language plpgsql security definer set search_path = public as $$
declare c public.nl_campaigns; dest text; n int;
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  if coalesce(trim(sujet), '') = '' or coalesce(trim(titre), '') = '' or coalesce(trim(texte), '') = '' then raise exception 'objet, titre et texte obligatoires'; end if;
  if img is not null and img !~ '^[a-z0-9_-]{1,40}$' then img := null; end if;
  if coalesce(lien, '') <> '' and lien !~ '^https://(www\.)?ast-store\.com/' then raise exception 'le lien doit commencer par https://ast-store.com/'; end if;
  if not public.mail_ready() then raise exception 'aucun service d''envoi réglé'; end if;
  c := row(null, now(), left(sujet, 150), left(titre, 150), left(texte, 3000), img, left(bouton, 40), lien, 0, 0, null)::public.nl_campaigns;
  if test then
    select decrypted_secret into dest from vault.decrypted_secrets where name = 'alerte_email';
    if dest is null then raise exception 'pas d''email gérant (alerte_email)'; end if;
    perform public.mail_send(dest, '[Test] ' || c.subject, public.nl_camp_html(c, '00000000-0000-0000-0000-000000000000'), 'test');
    return jsonb_build_object('test', true, 'to', dest);
  end if;
  insert into public.nl_campaigns(subject, title, body, img, button, link, total)
    values (c.subject, c.title, c.body, c.img, c.button, c.link, (select count(*) from public.newsletter where active))
    returning * into c;
  n := public.nl_campaign_run();
  return jsonb_build_object('id', c.id, 'total', c.total, 'sent_now', n);
end $$;
revoke all on function public.nl_campaign_send(text, text, text, text, text, text, boolean) from public, anon;
grant execute on function public.nl_campaign_send(text, text, text, text, text, text, boolean) to authenticated;

create or replace function public.nl_admin_info() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return jsonb_build_object(
    'actifs', (select count(*) from public.newsletter where active),
    'desinscrits', (select count(*) from public.newsletter where not active),
    'aujourdhui', (select count(*) from public.mail_log where at >= date_trunc('day', now())),
    'reste', public.mail_left(),
    'pret', public.mail_ready(),
    'campagnes', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'at', created_at, 'sujet', subject, 'total', total, 'envoyes', sent, 'fini', done_at) order by id desc)
                           from (select * from public.nl_campaigns order by id desc limit 15) x), '[]'::jsonb));
end $$;
revoke all on function public.nl_admin_info() from public, anon;
grant execute on function public.nl_admin_info() to authenticated;

select cron.unschedule('campagnes') where exists (select 1 from cron.job where jobname = 'campagnes');
select cron.schedule('campagnes', '5 * * * *', 'select public.nl_campaign_run()');
