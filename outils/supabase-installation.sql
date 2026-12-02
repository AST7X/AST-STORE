-- AST Gaming : installation de la base Supabase (à coller en une fois dans SQL Editor, puis Run)
-- Avant de lancer : remplace TON_EMAIL (ligne 6) par l'email du compte gérant.

-- 1) Qui est le gérant
create or replace function public.is_admin() returns boolean
language sql stable as $$ select coalesce(auth.jwt()->>'email','') = 'TON_EMAIL' $$;

-- 2) Commandes
create table if not exists public.orders (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  email text, name text, ref text,
  items jsonb, total numeric, promo text, address text, fee numeric,
  status text not null default 'Envoyée sur WhatsApp',
  tracking text
);
alter table public.orders add column if not exists tracking text;
create index if not exists orders_ref on public.orders(ref);
alter table public.orders enable row level security;

create policy "client lit ses commandes" on public.orders for select using (user_id = auth.uid());
create policy "client ajoute ses commandes" on public.orders for insert with check (user_id = auth.uid() and status = 'Envoyée sur WhatsApp');
create policy "admin lit" on public.orders for select using (public.is_admin());
create policy "admin modifie" on public.orders for update using (public.is_admin());

-- 3) Demande de remboursement par le client (seulement sur ses propres commandes)
create or replace function public.request_refund(oref text) returns void
language sql security definer set search_path = public as $$
  update public.orders set status = 'Remboursement demandé'
  where ref = oref and user_id = auth.uid();
$$;

-- 4) Panier, favoris et adresse du client
create table if not exists public.user_data (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  cart jsonb, idx jsonb, sel jsonb, promo text, ship jsonb, fav jsonb,
  updated_at timestamptz default now()
);
alter table public.user_data enable row level security;
create policy "client gère ses données" on public.user_data for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 5) Commandes sans compte (invités) : enregistrées aussi, et suivi par numéro
alter table public.orders alter column user_id drop not null;
create policy "invité ajoute une commande" on public.orders for insert to anon
  with check (user_id is null and status = 'Envoyée sur WhatsApp');
create or replace function public.track_order(oref text)
returns table(ref text, status text, tracking text, created_at timestamptz, total numeric, items jsonb, gift boolean)
language sql stable security definer set search_path = public as $$
  select ref, status, tracking, created_at, total, items, coalesce(address ilike 'Cartes cadeaux%', false)
  from public.orders where ref = upper(trim(oref)) order by created_at desc limit 1;
$$;
grant execute on function public.track_order(text) to anon, authenticated;

-- 6) Droits d'accès aux tables (sans eux : « permission denied », commandes non enregistrées)
grant insert on public.orders to anon;
grant select, insert, update on public.orders to authenticated;
grant select, insert, update, delete on public.user_data to authenticated;
grant usage on all sequences in schema public to anon, authenticated;
