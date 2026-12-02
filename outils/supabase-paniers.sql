-- AST Store : paniers abandonnés (relance sur WhatsApp depuis l'espace gérant)
-- À coller en une fois dans Supabase > SQL Editor > New query, puis Run. Peut être relancé sans risque.
-- Le site enregistre un panier seulement quand il contient des produits ET un numéro de téléphone.
-- Une ligne par appareil (clé aléatoire k gardée dans le téléphone du client).

create table if not exists public.carts (
  k text primary key,
  tel text not null,
  name text,
  items jsonb not null default '[]',
  total int not null default 0,
  updated_at timestamptz not null default now(),
  ordered_ref text,          -- numéro MG-… quand le client a envoyé sa commande
  ordered_at timestamptz,
  relanced_at timestamptz    -- quand le gérant a relancé
);
alter table public.carts enable row level security;
-- aucune règle : seules les fonctions ci-dessous y touchent

-- Le site enregistre / met à jour le panier (sans compte). Panier vide = ligne supprimée.
create or replace function public.cart_save(k text, tel text, nm text, it jsonb, tot int)
returns void language plpgsql security definer set search_path = public as $$
#variable_conflict use_column
begin
  if cart_save.k is null or length(cart_save.k) < 12 or length(cart_save.k) > 64 then return; end if;
  if it is null or jsonb_typeof(it) <> 'array' or jsonb_array_length(it) = 0 then
    delete from carts c where c.k = cart_save.k and c.ordered_ref is null; return;
  end if;
  if cart_save.tel is null or length(regexp_replace(cart_save.tel, '\D', '', 'g')) < 8 then return; end if;
  if jsonb_array_length(it) > 40 or length(it::text) > 6000 then return; end if;
  insert into carts as c (k, tel, name, items, total, updated_at)
  values (cart_save.k, left(cart_save.tel, 30), left(coalesce(nm, ''), 80), it, greatest(0, least(coalesce(tot, 0), 100000000)), now())
  on conflict (k) do update
    set tel = excluded.tel, name = excluded.name, items = excluded.items, total = excluded.total,
        updated_at = now(), ordered_ref = null, ordered_at = null, relanced_at = null
    where c.items is distinct from excluded.items or c.tel is distinct from excluded.tel
       or c.name is distinct from excluded.name or c.ordered_ref is not null;
end $$;
revoke all on function public.cart_save(text, text, text, jsonb, int) from public;
grant execute on function public.cart_save(text, text, text, jsonb, int) to anon, authenticated;

-- Le site signale que la commande est partie sur WhatsApp
create or replace function public.cart_done(k text, ref text)
returns void language plpgsql security definer set search_path = public as $$
begin
  update carts c set ordered_ref = left(coalesce(ref, '?'), 20), ordered_at = now()
  where c.k = cart_done.k and c.ordered_ref is null;
end $$;
revoke all on function public.cart_done(text, text) from public;
grant execute on function public.cart_done(text, text) to anon, authenticated;

-- Espace gérant : paniers non commandés des 30 derniers jours (réservé au gérant, voir is_admin)
create or replace function public.cart_list()
returns table(k text, tel text, name text, items jsonb, total int, updated_at timestamptz, relanced_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return query
    select c.k, c.tel, c.name, c.items, c.total, c.updated_at, c.relanced_at
    from carts c
    where c.ordered_ref is null and c.updated_at > now() - interval '30 days'
    order by c.updated_at desc limit 200;
end $$;
revoke all on function public.cart_list() from public;
grant execute on function public.cart_list() to authenticated;

-- Espace gérant : noter « relancé » (ou retirer le panier de la liste avec del = true)
create or replace function public.cart_mark(k text, del boolean default false)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  if del then delete from carts c where c.k = cart_mark.k;
  else update carts c set relanced_at = now() where c.k = cart_mark.k; end if;
end $$;
revoke all on function public.cart_mark(text, boolean) from public;
grant execute on function public.cart_mark(text, boolean) to authenticated;

-- Ménage : les paniers de plus de 60 jours sont effacés à chaque nouvel enregistrement
create or replace function public.carts_cleanup() returns trigger language plpgsql security definer set search_path = public as $$
begin delete from carts where updated_at < now() - interval '60 days'; return null; end $$;
drop trigger if exists carts_cleanup on public.carts;
create trigger carts_cleanup after insert on public.carts for each statement execute function public.carts_cleanup();
