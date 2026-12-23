-- AST Store : appli gérant (admin.html installée sur le téléphone) + notification à chaque nouvelle commande.
-- Lancé le 06/12/2026. Utilise push_subs / push_send / fonction Edge « push » (outils/supabase-push.sql).

alter table public.push_subs add column if not exists adm boolean not null default false;

-- admin.html : abonner ce téléphone aux alertes du gérant
create or replace function public.push_admin_on(sub jsonb) returns text
language plpgsql security definer set search_path = public as $$
declare ep text := sub->>'endpoint'; k1 text := sub#>>'{keys,p256dh}'; k2 text := sub#>>'{keys,auth}';
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  if ep is null or ep !~ '^https://' or length(ep) > 600 or coalesce(k1, '') = '' or coalesce(k2, '') = '' then return 'bad'; end if;
  insert into public.push_subs(endpoint, p256dh, auth, user_id, adm) values (ep, k1, k2, auth.uid(), true)
  on conflict (endpoint) do update set p256dh = excluded.p256dh, auth = excluded.auth, user_id = auth.uid(), adm = true, seen_at = now();
  return 'ok';
end $$;
revoke all on function public.push_admin_on(jsonb) from public, anon;
grant execute on function public.push_admin_on(jsonb) to authenticated;

create or replace function public.push_admin_stop(ep text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  update public.push_subs set adm = false where endpoint = ep;
end $$;
revoke all on function public.push_admin_stop(text) from public, anon;
grant execute on function public.push_admin_stop(text) to authenticated;

-- Envoi aux téléphones du gérant (corps « adm »: true lu par la fonction Edge)
create or replace function public.push_send_adm(titre text, msg text, lien text default 'https://ast-store.com/admin.html') returns void
language plpgsql security definer set search_path = public as $$
declare s text;
begin
  select decrypted_secret into s from vault.decrypted_secrets where name = 'push_secret';
  if coalesce(s, '') = '' or not exists (select 1 from public.push_subs where adm) then return; end if;
  perform net.http_post(
    url := 'https://ntoiuwezrjwvoqpiqtay.supabase.co/functions/v1/push',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-key', s),
    body := jsonb_build_object('title', titre, 'body', msg, 'url', lien, 'adm', true),
    timeout_milliseconds := 20000);
exception when others then null;
end $$;
revoke all on function public.push_send_adm(text, text, text) from public, anon, authenticated;

-- Bouton « M'envoyer une notification test »
create or replace function public.push_admin_test() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  perform public.push_send_adm('Test AST Gérant 🔔', 'Les nouvelles commandes arriveront comme ça sur ce téléphone.', 'https://ast-store.com/admin.html');
  return jsonb_build_object('adm', (select count(*) from public.push_subs where adm));
end $$;
revoke all on function public.push_admin_test() from public, anon;
grant execute on function public.push_admin_test() to authenticated;

-- Nouvelle commande → notification au gérant (ni téléphone ni adresse du client)
create or replace function public.orders_admin_push() returns trigger
language plpgsql security definer set search_path = public as $$
declare prods text := '';
begin
  -- articles achetés, sans leur prix : « 1 x Carte PlayStation – 10 € » (23/12/2026)
  begin
    select coalesce(string_agg(regexp_replace(x, '\s*=[^=]*$', ''), E'\n'), '') into prods
      from (select jsonb_array_elements_text(case when jsonb_typeof(new.items) = 'array' then new.items else '[]'::jsonb end) x limit 6) t;
  exception when others then prods := ''; end;
  perform public.push_send_adm('🛒 Nouvelle commande ' || coalesce(new.ref, ''),
    coalesce(nullif(split_part(trim(coalesce(new.name, '')), ' ', 1), ''), 'Client') || ' · ' || replace(to_char(coalesce(new.total, 0), 'FM999,999,999'), ',', ' ') || ' FCFA'
      || case when prods = '' then '' else E'\n' || left(prods, 300) end,
    'https://ast-store.com/admin.html#v=odc');
  return new;
exception when others then return new;
end $$;
drop trigger if exists orders_admin_push on public.orders;
create trigger orders_admin_push after insert on public.orders for each row execute function public.orders_admin_push();

-- Nombre de téléphones gérant dans push_admin_info
create or replace function public.push_admin_info() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return jsonb_build_object('total', (select count(*) from public.push_subs where not adm),
    'comptes', (select count(*) from public.push_subs where user_id is not null and not adm),
    'adm', (select count(*) from public.push_subs where adm));
end $$;
