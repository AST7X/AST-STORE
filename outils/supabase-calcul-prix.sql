-- AST Store : calculateur de prix (admin.html « 🏷️ Prix et stock »). Lancé le 10/12/2026.
-- Prix d'achat AliExpress, poids et marge par produit : réservés au gérant
-- (jamais dans catalog, que le site lit pour tout le monde).
-- Ligne id 0 = réglages : {tarif: FCFA par kg de transport, mg: marge % par défaut}
-- Autres lignes = id produit : {ali: prix AliExpress FCFA, kg: poids avec boîte, mg: marge % propre au produit}
create table if not exists public.prod_costs (
  id integer primary key,
  d jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.prod_costs enable row level security;
drop policy if exists "calcul gérant" on public.prod_costs;
create policy "calcul gérant" on public.prod_costs for all using ((select public.is_admin())) with check ((select public.is_admin()));
revoke all on public.prod_costs from anon;
grant select, insert, update, delete on public.prod_costs to authenticated;
insert into public.prod_costs (id, d) values (0, '{"tarif":17000,"mg":25}') on conflict (id) do nothing;
