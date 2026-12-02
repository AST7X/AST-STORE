-- AST Store : un seul compte gérant (à coller dans SQL Editor, puis Run).
-- Remplace EMAIL_GERANT par l'e-mail du compte gérant. Tout le reste (commandes, avis, statistiques,
-- inscrits newsletter) passe par is_admin() : seul ce compte peut entrer dans admin.html.
create or replace function public.is_admin() returns boolean
language sql stable as $$ select lower(coalesce(auth.jwt()->>'email','')) = lower('EMAIL_GERANT') $$;
grant execute on function public.is_admin() to anon, authenticated;
drop policy if exists "admin lit" on public.orders;
drop policy if exists "admin modifie" on public.orders;
create policy "admin lit" on public.orders for select using (public.is_admin());
create policy "admin modifie" on public.orders for update using (public.is_admin());
