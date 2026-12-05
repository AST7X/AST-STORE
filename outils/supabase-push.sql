-- AST Store : notifications sur le téléphone des clients (Web Push). Lancé le 05/12/2026.
-- Clés dans le Vault (jamais dans le dépôt) : vapid_public, vapid_private, push_secret.
-- Envoi par la fonction Edge « push » (supabase/functions/push/index.ts), appelée par la base via pg_net.

create table if not exists public.push_subs (
  endpoint text primary key,
  p256dh text not null,
  auth text not null,
  user_id uuid,
  refs text[] not null default '{}',
  created_at timestamptz not null default now(),
  seen_at timestamptz not null default now()
);
alter table public.push_subs enable row level security;   -- aucune règle : lecture seulement par les fonctions

-- Le site enregistre l'abonnement du téléphone (et le numéro de commande à suivre)
create or replace function public.push_save(sub jsonb, oref text default null) returns text
language plpgsql security definer set search_path = public as $$
declare ep text := sub->>'endpoint'; k1 text := sub#>>'{keys,p256dh}'; k2 text := sub#>>'{keys,auth}';
begin
  if ep is null or ep !~ '^https://' or length(ep) > 600 or coalesce(k1, '') = '' or coalesce(k2, '') = '' then return 'bad'; end if;
  if oref is not null and oref !~ '^MG-[A-Z0-9]{4,12}$' then oref := null; end if;
  insert into public.push_subs(endpoint, p256dh, auth, user_id, refs)
    values (ep, k1, k2, auth.uid(), case when oref is null then '{}' else array[oref] end)
  on conflict (endpoint) do update set p256dh = excluded.p256dh, auth = excluded.auth,
    user_id = coalesce(auth.uid(), push_subs.user_id), seen_at = now(),
    refs = (select coalesce(array_agg(r), '{}') from (select distinct r from unnest(push_subs.refs || excluded.refs) r order by r desc limit 30) z);
  return 'ok';
end $$;
grant execute on function public.push_save(jsonb, text) to anon, authenticated;

create or replace function public.push_off(ep text) returns void
language sql security definer set search_path = public as $$ delete from public.push_subs where endpoint = ep $$;
grant execute on function public.push_off(text) to anon, authenticated;

-- Lu par la fonction Edge (clé service_role seulement)
create or replace function public.push_cfg() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'pub', (select decrypted_secret from vault.decrypted_secrets where name = 'vapid_public'),
    'priv', (select decrypted_secret from vault.decrypted_secrets where name = 'vapid_private'),
    'secret', (select decrypted_secret from vault.decrypted_secrets where name = 'push_secret'))
$$;
revoke all on function public.push_cfg() from public, anon, authenticated;
grant execute on function public.push_cfg() to service_role;

-- Envoi : à un compte (uid), à une commande (oref) ou à tout le monde (tous)
create or replace function public.push_send(titre text, msg text, lien text default 'https://ast-store.com/', uid uuid default null, oref text default null, tous boolean default false) returns void
language plpgsql security definer set search_path = public as $$
declare s text;
begin
  select decrypted_secret into s from vault.decrypted_secrets where name = 'push_secret';
  if coalesce(s, '') = '' then return; end if;
  perform net.http_post(
    url := 'https://ntoiuwezrjwvoqpiqtay.supabase.co/functions/v1/push',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-key', s),
    body := jsonb_build_object('title', titre, 'body', msg, 'url', lien, 'uid', uid, 'ref', oref, 'all', tous),
    timeout_milliseconds := 20000);
exception when others then null;
end $$;
revoke all on function public.push_send(text, text, text, uuid, text, boolean) from public, anon, authenticated;

-- Notification à chaque étape de la commande (comptes et invités qui ont activé les notifications)
create or replace function public.order_status_push() returns trigger
language plpgsql security definer set search_path = public as $$
declare st text := coalesce(new.status, ''); ref text := coalesce(new.ref, ''); t text; m text;
begin
  if st is not distinct from coalesce(old.status, '') then return new; end if;
  if st ~* '^paiement confirm' then t := 'Paiement reçu ✅'; m := 'Ta commande ' || ref || ' est confirmée. On la lance tout de suite.';
  elsif st ~* 'command[ée]e chez le fournisseur' then t := 'Commande lancée 🛍️'; m := 'Ta commande ' || ref || ' est passée chez notre fournisseur.';
  elsif st ~* 'en route' then t := 'En route vers le Mali ✈️'; m := 'Ta commande ' || ref || ' est en route vers le Mali.';
  elsif st ~* 'arriv' then t := 'Arrivée à Bamako 📍'; m := 'Ta commande ' || ref || ' est arrivée. On te contacte pour la livraison.';
  elsif st ~* '^livr' then t := 'Commande livrée 🎉'; m := 'Bon jeu ! Donne ton avis sur ta commande ' || ref || '.';
  elsif st ~* 'annul' then t := 'Commande annulée'; m := 'Ta commande ' || ref || ' est annulée. Écris-nous sur WhatsApp si besoin.';
  else return new; end if;
  perform public.push_send(t, m, 'https://ast-store.com/#suivi=' || ref, new.user_id, nullif(ref, ''), false);
  return new;
exception when others then return new;
end $$;
drop trigger if exists orders_status_push on public.orders;
create trigger orders_status_push after update of status on public.orders
  for each row execute function public.order_status_push();

-- admin.html : nombre d'abonnés et envoi à tous
create or replace function public.push_admin_info() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return jsonb_build_object('total', (select count(*) from public.push_subs),
    'comptes', (select count(*) from public.push_subs where user_id is not null));
end $$;
revoke all on function public.push_admin_info() from public, anon;
grant execute on function public.push_admin_info() to authenticated;

create or replace function public.push_admin_send(titre text, msg text, lien text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  if coalesce(trim(titre), '') = '' or coalesce(trim(msg), '') = '' then raise exception 'titre et message obligatoires'; end if;
  if lien is null or lien !~ '^https://ast-store\.com/' then lien := 'https://ast-store.com/'; end if;
  perform public.push_send(left(titre, 60), left(msg, 180), lien, null, null, true);
  return jsonb_build_object('total', (select count(*) from public.push_subs));
end $$;
revoke all on function public.push_admin_send(text, text, text) from public, anon;
grant execute on function public.push_admin_send(text, text, text) to authenticated;
