-- AST Store : bénéfice réel (admin.html « 💰 Bénéfice »). Lancé le 06/12/2026.
-- Coûts rangés à part (jamais dans orders : le client lit ses propres commandes), réservés au gérant.
alter table public.parcels add column if not exists cost_goods integer check (cost_goods >= 0);  -- achat fournisseur (FCFA)
alter table public.parcels add column if not exists cost_ship integer check (cost_ship >= 0);    -- transport jusqu'à Bamako (FCFA)

-- Coût de revient d'une commande précise (remplace sa part du colis)
create table if not exists public.order_costs (
  order_id bigint primary key references public.orders(id) on delete cascade,
  cost integer not null check (cost >= 0),
  updated_at timestamptz not null default now()
);
alter table public.order_costs enable row level security;
drop policy if exists "coûts gérant" on public.order_costs;
create policy "coûts gérant" on public.order_costs for all using (public.is_admin()) with check (public.is_admin());
grant select, insert, update, delete on public.order_costs to authenticated;

-- Autres dépenses (pub, emballage, livreur, abonnement…)
create table if not exists public.expenses (
  id bigint generated always as identity primary key,
  d date not null default current_date,
  label text not null check (length(label) between 1 and 80),
  amount integer not null check (amount >= 0),
  created_at timestamptz not null default now()
);
alter table public.expenses enable row level security;
drop policy if exists "dépenses gérant" on public.expenses;
create policy "dépenses gérant" on public.expenses for all using (public.is_admin()) with check (public.is_admin());
grant select, insert, update, delete on public.expenses to authenticated;
