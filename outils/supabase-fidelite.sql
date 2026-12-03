-- AST Store : points fidélité crédités à l'étape « Commandée chez le fournisseur » (03/12/2026)
-- À coller en une fois dans SQL Editor, puis Run. Peut être relancé sans risque.
--
-- Quand le gérant passe une commande à « Commandée chez le fournisseur » (ou plus loin),
-- la base note une seule fois la date (fid_at) et le nombre de points (fid_pts) :
-- 1 point par 1 000 FCFA hors livraison. Une commande ne peut donc être créditée qu'une fois,
-- et personne d'autre que ce déclencheur ne peut écrire ces deux colonnes.

alter table public.orders add column if not exists fid_at timestamptz;
alter table public.orders add column if not exists fid_pts integer;

create or replace function public.orders_fid_credit() returns trigger
language plpgsql as $$
begin
  -- on garde toujours la valeur déjà enregistrée (impossible de la modifier depuis le site)
  if tg_op = 'INSERT' then
    new.fid_at := null; new.fid_pts := null;
  else
    new.fid_at := old.fid_at; new.fid_pts := old.fid_pts;
  end if;
  if new.fid_at is null
     and new.status ~* '(fournisseur|en route|arriv|livr)'
     and new.status !~* '(annul|rembours)' then
    new.fid_at := now();
    new.fid_pts := greatest(0, floor((coalesce(new.total, 0) - coalesce(new.fee, 0)) / 1000))::int;
  end if;
  return new;
end $$;

drop trigger if exists orders_fid_credit on public.orders;
create trigger orders_fid_credit before insert or update on public.orders
  for each row execute function public.orders_fid_credit();

-- Commandes déjà à cette étape ou plus loin : crédit rattrapé une fois
alter table public.orders disable trigger orders_fid_credit;
update public.orders
  set fid_at = now(),
      fid_pts = greatest(0, floor((coalesce(total, 0) - coalesce(fee, 0)) / 1000))::int
  where fid_at is null
    and status ~* '(fournisseur|en route|arriv|livr)'
    and status !~* '(annul|rembours)';
alter table public.orders enable trigger orders_fid_credit;
