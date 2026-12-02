-- AST Store : statistiques de l'espace gérant (vues des produits + visites du site)
-- À coller en une fois dans Supabase > SQL Editor > New query, puis Run. Peut être relancé sans risque.
-- Une ligne par jour et par produit (product_id 0 = visite du site) : la table reste toute petite.

create table if not exists public.product_views (
  day date not null default current_date,
  product_id int not null,
  name text,
  views int not null default 0,
  primary key (day, product_id)
);
alter table public.product_views enable row level security;
-- aucune règle de lecture : seuls les fonctions ci-dessous y touchent

-- Le site compte une vue (appelé sans compte, une fois par produit et par visite)
create or replace function public.pv_add(pid int, pname text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if pid is null or pid < 0 or pid > 100000 then return; end if;
  insert into product_views(day, product_id, name, views)
  values (current_date, pid, left(coalesce(pname, ''), 80), 1)
  on conflict (day, product_id) do update
    set views = product_views.views + 1, name = excluded.name;
end $$;
revoke all on function public.pv_add(int, text) from public;
grant execute on function public.pv_add(int, text) to anon, authenticated;

-- L'espace gérant lit les vues sur une période (réservé au compte gérant, voir is_admin)
create or replace function public.pv_stats(d1 date, d2 date)
returns table(product_id int, name text, views bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return query
    select v.product_id, max(v.name), sum(v.views)::bigint
    from product_views v where v.day between d1 and d2
    group by v.product_id order by 3 desc;
end $$;
revoke all on function public.pv_stats(date, date) from public;
grant execute on function public.pv_stats(date, date) to authenticated;

-- Visites par jour (courbe de l'espace gérant)
create or replace function public.pv_days(d1 date, d2 date)
returns table(day date, visits int, views bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return query
    select v.day, coalesce(max(v.views) filter (where v.product_id = 0), 0)::int,
           coalesce(sum(v.views) filter (where v.product_id > 0), 0)::bigint
    from product_views v where v.day between d1 and d2
    group by v.day order by v.day;
end $$;
revoke all on function public.pv_days(date, date) from public;
grant execute on function public.pv_days(date, date) to authenticated;
