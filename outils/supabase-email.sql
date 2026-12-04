-- AST Store : envoi des emails par Resend (ou Brevo), lancé le 04/12/2026.
-- Remplace l'envoi de supabase-relances.sql et de supabase-alerte.sql par une seule fonction mail_send().
-- Réglages dans le Vault (jamais dans le dépôt), à coller une fois dans SQL Editor :
--   select vault.create_secret('re_xxx', 'resend_api_key');          -- clé https://resend.com/api-keys
--   select vault.create_secret('contact@ast-store.com', 'nl_sender'); -- une fois le domaine validé dans Resend
--   select vault.create_secret('TON_EMAIL', 'alerte_email');          -- où recevoir les alertes de commande
-- Sans nl_sender (domaine pas encore validé), Resend envoie depuis onboarding@resend.dev,
-- et seulement vers l'email du compte Resend : les alertes marchent, pas encore les relances.
-- Resend gratuit : 100 emails par jour, 3 000 par mois → nl_weekly limitée à 80 par jour.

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
  end if;
end $$;
revoke all on function public.mail_send(text, text, text, text, text) from public, anon, authenticated;

-- Relances : même signature qu'avant, passe par mail_send
create or replace function public.nl_send(dest text, sujet text, html text, tok uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public.mail_send(dest, sujet, html, 'relance', 'https://ast-store.com/#stop=' || tok);
end $$;
revoke all on function public.nl_send(text, text, text, uuid) from public, anon, authenticated;

-- Une relance n'est comptée que si un service d'envoi est réglé (sinon personne ne « saute » un thème)
create or replace function public.mail_ready() returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from vault.decrypted_secrets where name = 'resend_api_key' and coalesce(decrypted_secret, '') <> '')
      or (exists(select 1 from vault.decrypted_secrets where name = 'brevo_api_key' and coalesce(decrypted_secret, '') <> '')
          and exists(select 1 from vault.decrypted_secrets where name = 'nl_sender' and coalesce(decrypted_secret, '') <> ''))
$$;
revoke all on function public.mail_ready() from public, anon, authenticated;

-- Relance de la semaine : sans prix dans les textes (les prix changent dans admin.html)
create or replace function public.nl_weekly()
returns int language plpgsql security definer set search_path = public as $$
declare r public.newsletter; n int := 0; th int; sj text; tt text; tx text; im text; bt text;
begin
  if not public.mail_ready() then return 0; end if;
  for r in select * from public.newsletter
           where active and (last_sent is null or last_sent < now() - interval '6 days 20 hours')
           order by last_sent nulls first limit 80   -- Resend gratuit : 100 emails par jour en tout
  loop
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

-- Alerte nouvelle commande : ntfy (téléphone) + email par mail_send
create or replace function public.order_alert() returns trigger
language plpgsql security definer set search_path = public as $$
declare tp text; s text; dest text; prods text; titre text; corps text; tot text;
begin
  begin
    select coalesce(string_agg(x, ' · '), '') into prods
      from (select jsonb_array_elements_text(case when jsonb_typeof(new.items) = 'array' then new.items else '[]'::jsonb end) x limit 6) t;
  exception when others then prods := ''; end;
  tot := replace(to_char(coalesce(new.total, 0), 'FM999,999,999'), ',', ' ') || ' FCFA';
  titre := 'Nouvelle commande ' || coalesce(new.ref, '#' || new.id);
  corps := coalesce(split_part(trim(coalesce(new.name, '')), ' ', 1), '') ||
           case when coalesce(new.name, '') = '' then '' else ' · ' end || tot ||
           case when new.user_id is null then ' · sans compte' else '' end ||
           case when prods = '' then '' else E'\n' || left(prods, 400) end;

  select decrypted_secret into tp from vault.decrypted_secrets where name = 'ntfy_topic';
  if coalesce(tp, '') <> '' then
    perform net.http_post(
      url := 'https://ntfy.sh/',
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object('topic', tp, 'title', titre, 'message', corps, 'priority', 4,
        'tags', jsonb_build_array('shopping_cart'), 'click', 'https://ast-store.com/admin.html'));
  end if;

  select decrypted_secret into dest from vault.decrypted_secrets where name = 'alerte_email';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  dest := coalesce(nullif(dest, ''), nullif(s, ''));
  if dest is not null then
    perform public.mail_send(dest, titre || ' · ' || tot,
      '<p style="font:15px system-ui,sans-serif">' || replace(replace(replace(corps, '&', '&amp;'), '<', '&lt;'), E'\n', '<br>') ||
      '</p><p><a href="https://ast-store.com/admin.html">Ouvrir l’espace gérant</a></p>', 'alerte');
  end if;
  return new;
exception when others then
  return new; -- une alerte ratée ne doit jamais bloquer une commande
end $$;
revoke all on function public.order_alert() from public, anon, authenticated;
