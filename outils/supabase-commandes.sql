-- AST Store : commandes créées par le gérant (admin.html) et reçus de commande (recu.html). Lancé le 05/12/2026.

-- Le gérant peut enregistrer une commande reçue directement sur WhatsApp (n'importe quel statut, client avec ou sans compte)
drop policy if exists "admin ajoute" on public.orders;
create policy "admin ajoute" on public.orders for insert with check (public.is_admin());

-- Reçu d'une commande à partir de son numéro (comme track_order : sans téléphone ni adresse)
create or replace function public.order_receipt(oref text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'ref', ref, 'at', created_at, 'name', coalesce(name, ''), 'items', items, 'total', total,
    'fee', coalesce(fee, 0), 'promo', coalesce(promo, ''), 'status', coalesce(status, ''),
    'paid', public.ref_paid(status),
    'paid_at', (select min((s->>'at')::timestamptz) from jsonb_array_elements(case when jsonb_typeof(steps) = 'array' then steps else '[]'::jsonb end) s
                where public.ref_paid(s->>'s')),
    'city', nullif(trim(split_part(split_part(coalesce(address, ''), ' – ', 1), ',', 1)), ''))
  from public.orders where upper(ref) = upper(trim(oref)) limit 1
$$;
revoke all on function public.order_receipt(text) from public;
grant execute on function public.order_receipt(text) to anon, authenticated;
