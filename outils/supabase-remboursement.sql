-- AST Store : plus de remboursement dès que la commande est passée chez le fournisseur.
-- À coller dans SQL Editor, puis Run. Peut être relancé sans risque.
-- Le client ne peut demander un remboursement qu'aux étapes « Envoyée sur WhatsApp » ou « Paiement confirmé ».
create or replace function public.request_refund(oref text) returns void
language sql security definer set search_path = public as $$
  update public.orders set status = 'Remboursement demandé'
  where ref = oref and user_id = auth.uid()
    and status in ('Envoyée sur WhatsApp', 'Paiement confirmé');
$$;
