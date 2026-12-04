-- AST Store : alerte du gérant à chaque nouvelle commande (lancé le 04/12/2026)
-- Deux canaux, chacun actif seulement si son réglage existe dans le Vault (jamais dans le dépôt) :
--  1) Notification sur le téléphone avec l'appli gratuite « ntfy » (Android / iPhone) :
--       secret 'ntfy_topic' = nom secret du canal (créé le 04/12, à retrouver dans Supabase > Vault).
--       Dans l'appli ntfy : « + » > s'abonner à ce nom (serveur ntfy.sh).
--  2) Email par Brevo (même clé que les relances, voir supabase-relances.sql) :
--       secrets 'brevo_api_key' + 'nl_sender', et en option 'alerte_email' (sinon envoyé à nl_sender).
-- Le message ne contient ni téléphone ni adresse du client : numéro, prénom, total, produits.
-- admin.html prévient aussi (son + notification) quand il est ouvert.

create extension if not exists pg_net;

create or replace function public.order_alert() returns trigger
language plpgsql security definer set search_path = public as $$
declare tp text; k text; s text; dest text; prods text; titre text; corps text;
begin
  begin
    select coalesce(string_agg(x, ' · '), '') into prods
      from (select jsonb_array_elements_text(case when jsonb_typeof(new.items) = 'array' then new.items else '[]'::jsonb end) x limit 6) t;
  exception when others then prods := ''; end;
  titre := 'Nouvelle commande ' || coalesce(new.ref, '#' || new.id);
  corps := coalesce(split_part(trim(coalesce(new.name, '')), ' ', 1), '') ||
           case when coalesce(new.name, '') = '' then '' else ' · ' end ||
           replace(to_char(coalesce(new.total, 0), 'FM999,999,999'), ',', ' ') || ' FCFA' ||
           case when coalesce(new.user_id::text, '') = '' then ' · sans compte' else '' end ||
           case when prods = '' then '' else E'\n' || left(prods, 400) end;

  select decrypted_secret into tp from vault.decrypted_secrets where name = 'ntfy_topic';
  if tp is not null and tp <> '' then
    perform net.http_post(
      url := 'https://ntfy.sh/',
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object('topic', tp, 'title', titre, 'message', corps, 'priority', 4,
        'tags', jsonb_build_array('shopping_cart'),
        'click', 'https://ast-store.com/admin.html'));
  end if;

  select decrypted_secret into k from vault.decrypted_secrets where name = 'brevo_api_key';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  select decrypted_secret into dest from vault.decrypted_secrets where name = 'alerte_email';
  dest := coalesce(nullif(dest, ''), s);
  if k is not null and s is not null and dest is not null then
    perform net.http_post(
      url := 'https://api.brevo.com/v3/smtp/email',
      headers := jsonb_build_object('api-key', k, 'Content-Type', 'application/json', 'Accept', 'application/json'),
      body := jsonb_build_object(
        'sender', jsonb_build_object('name', 'AST Store', 'email', s),
        'to', jsonb_build_array(jsonb_build_object('email', dest)),
        'subject', titre || ' · ' || replace(to_char(coalesce(new.total, 0), 'FM999,999,999'), ',', ' ') || ' FCFA',
        'htmlContent', '<p style="font:15px system-ui,sans-serif">' || replace(replace(replace(corps, '&', '&amp;'), '<', '&lt;'), E'\n', '<br>') ||
          '</p><p><a href="https://ast-store.com/admin.html">Ouvrir l’espace gérant</a></p>',
        'tags', jsonb_build_array('alerte')));
  end if;
  return new;
exception when others then
  return new; -- une alerte ratée ne doit jamais bloquer une commande
end $$;
revoke all on function public.order_alert() from public, anon, authenticated;

drop trigger if exists orders_alert on public.orders;
create trigger orders_alert after insert on public.orders for each row execute function public.order_alert();
