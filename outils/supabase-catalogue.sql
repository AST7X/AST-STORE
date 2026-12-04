-- AST Store : prix et stock modifiables depuis admin.html (rubrique « 🏷️ Prix et stock »)
-- Une ligne par produit modifié. Le site lit cette table au chargement et remplace les valeurs de index.html.
-- d = {"pr":45000, "sp":[7000,13500,...], "stock":3, "out":false, "co":[2]}
--   pr    : prix du produit (null = prix écrit dans index.html)
--   sp    : prix des montants des cartes cadeaux, dans l'ordre
--   stock : quantité à Bamako (0 = sur commande)
--   out   : produit épuisé ; co : numéros des coloris épuisés (0 = premier)
-- Lancé le 04/12/2026. Utilise public.is_admin().

create table if not exists public.catalog (
  id int primary key,
  d jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.catalog enable row level security;

drop policy if exists "tout le monde lit le catalogue" on public.catalog;
drop policy if exists "gérant ajoute au catalogue" on public.catalog;
drop policy if exists "gérant modifie le catalogue" on public.catalog;
drop policy if exists "gérant retire du catalogue" on public.catalog;
create policy "tout le monde lit le catalogue" on public.catalog for select using (true);
create policy "gérant ajoute au catalogue" on public.catalog for insert with check (public.is_admin());
create policy "gérant modifie le catalogue" on public.catalog for update using (public.is_admin()) with check (public.is_admin());
create policy "gérant retire du catalogue" on public.catalog for delete using (public.is_admin());

grant select on public.catalog to anon, authenticated;
grant insert, update, delete on public.catalog to authenticated;

create or replace function public.catalog_touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists catalog_touch on public.catalog;
create trigger catalog_touch before update on public.catalog for each row execute function public.catalog_touch();
