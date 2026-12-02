-- AST Store : droits d'accès aux tables (à coller dans SQL Editor, puis Run). Peut être relancé sans risque.
-- Sans ces lignes, Supabase refuse tout (« permission denied for table orders ») : les commandes
-- ne sont pas enregistrées et n'apparaissent pas dans admin.html. Les règles RLS limitent ensuite
-- qui voit quoi (le client ses commandes, le gérant toutes).
grant insert on public.orders to anon;
grant select, insert, update on public.orders to authenticated;
grant select, insert, update, delete on public.user_data to authenticated;
grant usage on all sequences in schema public to anon, authenticated;
