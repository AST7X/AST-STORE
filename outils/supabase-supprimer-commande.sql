-- AST Store : supprimer une commande depuis admin.html (bouton « 🗑️ Supprimer », 06/12/2026, déjà lancé).
-- Pour les commandes test ou en double : elle disparaît des ventes, du bénéfice, des points fidélité et du suivi.
-- Réservé au gérant (is_admin). Une vraie commande annulée se met plutôt en « Annulée » (gardée dans l'historique).
create or replace function public.order_delete(oid bigint) returns text
language plpgsql security definer set search_path = public as $$
declare r text;
begin
  if not public.is_admin() then raise exception 'interdit'; end if;
  delete from public.orders where id = oid returning ref into r;
  if r is null then return null; end if;
  update public.push_subs set refs = array_remove(refs, r) where r = any(refs);
  return r;
end $$;
revoke all on function public.order_delete(bigint) from public, anon;
grant execute on function public.order_delete(bigint) to authenticated;
