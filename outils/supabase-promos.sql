-- AST Store : codes promo créés par le gérant dans admin.html (lancé le 04/12/2026)
-- Un code = un pourcentage, sur toute la boutique (pid null) ou sur un seul produit (pid = id du produit dans P).
-- Options : 1re commande seulement, date de fin, nombre d'utilisations max. Les cartes cadeaux ne sont jamais réduites.
-- Le site ne voit jamais la liste des codes : il demande un code précis avec promo_get().

create table if not exists public.promo_codes (
  code text primary key check (code ~ '^[A-Z0-9_-]{3,30}$'),
  pct int not null check (pct between 1 and 90),
  pid int,
  first boolean not null default false,
  fin timestamptz,
  max_uses int check (max_uses is null or max_uses > 0),
  active boolean not null default true,
  note text,
  created_at timestamptz not null default now()
);
alter table public.promo_codes enable row level security;
drop policy if exists "promo gerant" on public.promo_codes;
create policy "promo gerant" on public.promo_codes for all using (public.is_admin()) with check (public.is_admin());
-- Droits sur la table (sans eux : « permission denied », ajouté le 05/12/2026) ; la règle ci-dessus limite au gérant.
grant select, insert, update, delete on public.promo_codes to authenticated;

-- Utilisations = commandes non annulées dont le champ promo commence par le code
create or replace function public.promo_uses(c text) returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from public.orders o
  where position(upper(c) || ' (' in upper(coalesce(o.promo, ''))) > 0 and coalesce(o.status, '') !~* 'annul|rembours' $$;
revoke all on function public.promo_uses(text) from public, anon, authenticated;

create or replace function public.promo_get(c text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare r public.promo_codes;
begin
  select * into r from public.promo_codes where code = upper(trim(c)) and active;
  if not found then return null; end if;
  if r.fin is not null and now() > r.fin then return jsonb_build_object('err', 'fin'); end if;
  if r.max_uses is not null and public.promo_uses(r.code) >= r.max_uses then return jsonb_build_object('err', 'max'); end if;
  return jsonb_build_object('pct', r.pct, 'pid', r.pid, 'first', r.first, 'fin', r.fin);
end $$;
revoke all on function public.promo_get(text) from public;
grant execute on function public.promo_get(text) to anon, authenticated;

create or replace function public.promo_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return coalesce((select jsonb_agg(to_jsonb(p) || jsonb_build_object('uses', public.promo_uses(p.code)) order by p.created_at desc)
                   from public.promo_codes p), '[]'::jsonb);
end $$;
revoke all on function public.promo_list() from public, anon;
grant execute on function public.promo_list() to authenticated;
