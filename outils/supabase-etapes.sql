-- AST Store : date de chaque étape de commande (à coller en une fois dans SQL Editor, puis Run)
-- Chaque fois que le gérant change l'étape d'une commande (admin.html), la date est notée
-- automatiquement. Le client voit ces dates dans « Suivre ma commande ».
-- Peut être relancé sans risque.

-- 1) Historique des étapes : liste de {s: étape, at: date}
alter table public.orders add column if not exists steps jsonb not null default '[]'::jsonb;

create or replace function public.orders_step_log() returns trigger
language plpgsql as $$
begin
  if tg_op = 'INSERT' then
    new.steps := jsonb_build_array(jsonb_build_object('s', new.status, 'at', coalesce(new.created_at, now())));
  elsif new.status is distinct from old.status then
    new.steps := coalesce(old.steps, '[]'::jsonb) || jsonb_build_array(jsonb_build_object('s', new.status, 'at', now()));
  end if;
  return new;
end $$;

drop trigger if exists orders_step_log on public.orders;
create trigger orders_step_log before insert or update of status on public.orders
  for each row execute function public.orders_step_log();

-- 2) Commandes déjà passées : on note au moins la date de la commande
update public.orders
  set steps = jsonb_build_array(jsonb_build_object('s', 'Envoyée sur WhatsApp', 'at', created_at))
  where steps = '[]'::jsonb;

-- 3) Suivi par numéro (avec ou sans compte) : renvoie aussi les dates des étapes
drop function if exists public.track_order(text);
create or replace function public.track_order(oref text)
returns table(ref text, status text, tracking text, created_at timestamptz, total numeric, items jsonb, gift boolean, steps jsonb)
language sql stable security definer set search_path = public as $$
  select ref, status, tracking, created_at, total, items, coalesce(address ilike 'Cartes cadeaux%', false), steps
  from public.orders where ref = upper(trim(oref)) order by created_at desc limit 1;
$$;
grant execute on function public.track_order(text) to anon, authenticated;
