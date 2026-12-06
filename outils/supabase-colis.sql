-- AST Store : groupes de colis fournisseur (admin.html « 🚚 Colis fournisseur »). Lancé le 06/12/2026.
-- Un colis regroupe plusieurs commandes : quand il avance, chaque commande passe à la même étape
-- (les triggers existants envoient e-mail et notification à chaque client).
create table if not exists public.parcels (
  id bigint generated always as identity primary key,
  name text not null,
  tracking text,
  status text,
  note text,
  closed boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.parcels enable row level security;
drop policy if exists "colis gérant" on public.parcels;
create policy "colis gérant" on public.parcels for all using (public.is_admin()) with check (public.is_admin());
grant select, insert, update, delete on public.parcels to authenticated;

alter table public.orders add column if not exists parcel_id bigint references public.parcels(id) on delete set null;
create index if not exists orders_parcel_idx on public.orders(parcel_id);
