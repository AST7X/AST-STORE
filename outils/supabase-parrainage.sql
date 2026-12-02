-- AST Store : parrainage « Invite un ami : 2 000 FCFA pour toi et pour lui »
-- À coller en une fois dans Supabase > SQL Editor > New query, puis Run. Peut être relancé sans risque.
--
-- Règles :
-- * chaque compte a un code (ex. A3F9C2) et un lien https://aststore.pages.dev/#ref=A3F9C2
-- * l'ami crée son compte avec ce lien (ou tape le code dans Mon compte) AVANT sa première commande
-- * pas de parrainage de soi-même, ni à deux sens, ni pour un compte qui a déjà commandé
-- * l'ami a 2 000 FCFA sur sa commande (une seule fois : « Parrainage bienvenue » dans le champ promo)
-- * le parrain gagne 2 000 FCFA quand une commande de l'ami est payée (statut après « Envoyée sur WhatsApp »,
--   hors annulée / remboursée) ; il les utilise dans son panier (« Crédit parrainage : −N FCFA »)
-- * le site n'applique la réduction que si le client paie encore au moins 2 000 FCFA de produits

create table if not exists public.ref_codes (
  user_id uuid primary key references auth.users(id) on delete cascade,
  code text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.referrals (
  referee_id uuid primary key references auth.users(id) on delete cascade,   -- l'ami invité (un seul parrain)
  referrer_id uuid not null references auth.users(id) on delete cascade,     -- le parrain
  created_at timestamptz not null default now(),
  check (referee_id <> referrer_id)
);
create index if not exists referrals_referrer on public.referrals(referrer_id);
alter table public.ref_codes enable row level security;
alter table public.referrals enable row level security;
-- aucune règle : seules les fonctions ci-dessous y touchent

-- Commande payée = statut après « Envoyée sur WhatsApp », sauf annulée / remboursement
create or replace function public.ref_paid(st text) returns boolean
language sql immutable as $$
  select st is not null and st <> 'Envoyée sur WhatsApp' and st !~* '(annul|rembours)'
$$;

-- Montant « Crédit parrainage » utilisé dans une commande (0 si annulée / remboursée)
create or replace function public.ref_used_amt(pr text, st text) returns int
language sql immutable as $$
  select case when coalesce(st, '') ~* '(annul|rembours)' then 0
    else coalesce(nullif(regexp_replace(substring(coalesce(pr, '') from 'Crédit parrainage : −([0-9  ]+) FCFA'), '\D', '', 'g'), '')::int, 0) end
$$;

-- Le code du compte (créé au premier appel)
create or replace function public.ref_code_of(u uuid) returns text
language plpgsql security definer set search_path = public as $$
declare c text;
begin
  select code into c from ref_codes where user_id = u;
  if c is not null then return c; end if;
  loop
    c := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));
    begin
      insert into ref_codes(user_id, code) values (u, c);
      return c;
    exception when unique_violation then
      select code into c from ref_codes where user_id = u;
      if c is not null then return c; end if;
    end;
  end loop;
end $$;
revoke all on function public.ref_code_of(uuid) from public, anon, authenticated;

-- Tout ce que le site affiche dans « Mon compte » et le panier
create or replace function public.ref_my()
returns json language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); r json; ok int; usd int; by_name text; by_id uuid; welcome boolean; can_claim boolean;
begin
  if me is null then return null; end if;
  select referrer_id into by_id from referrals where referee_id = me;
  if by_id is not null then
    select split_part(coalesce(nullif(u.raw_user_meta_data->>'name', ''), 'un ami'), ' ', 1) into by_name from auth.users u where u.id = by_id;
    welcome := not exists (select 1 from orders o where o.user_id = me and o.promo ilike '%Parrainage bienvenue%' and coalesce(o.status, '') !~* '(annul|rembours)');
  else welcome := false; end if;
  can_claim := by_id is null and not exists (select 1 from orders o where o.user_id = me);
  select count(*) into ok from referrals f where f.referrer_id = me
    and exists (select 1 from orders o where o.user_id = f.referee_id and ref_paid(o.status));
  select coalesce(sum(ref_used_amt(o.promo, o.status)), 0) into usd from orders o where o.user_id = me;
  select json_build_object(
    'code', ref_code_of(me),
    'by', by_name, 'welcome', welcome, 'claim', can_claim,
    'earned', ok * 2000, 'used', usd, 'avail', greatest(0, ok * 2000 - usd),
    'friends', coalesce((select json_agg(json_build_object(
        'n', split_part(coalesce(nullif(u.raw_user_meta_data->>'name', ''), 'Ami'), ' ', 1),
        'at', f.created_at,
        'ok', exists (select 1 from orders o where o.user_id = f.referee_id and ref_paid(o.status)),
        'cmd', exists (select 1 from orders o where o.user_id = f.referee_id and coalesce(o.status, '') !~* '(annul|rembours)'))
      order by f.created_at desc)
      from referrals f join auth.users u on u.id = f.referee_id where f.referrer_id = me), '[]'::json)
  ) into r;
  return r;
end $$;
revoke all on function public.ref_my() from public, anon;
grant execute on function public.ref_my() to authenticated;

-- L'ami rattache son compte au code de son parrain
-- Réponses : ok, inconnu, soi, deja, client
create or replace function public.ref_claim(c text)
returns text language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); p uuid;
begin
  if me is null then return 'inconnu'; end if;
  select user_id into p from ref_codes where code = upper(trim(coalesce(c, '')));
  if p is null then return 'inconnu'; end if;
  if p = me then return 'soi'; end if;
  if exists (select 1 from referrals where referee_id = me) then return 'deja'; end if;
  if exists (select 1 from referrals where referee_id = p and referrer_id = me) then return 'soi'; end if;
  if exists (select 1 from orders where user_id = me) then return 'client'; end if;
  if (select count(*) from referrals where referrer_id = p and created_at > now() - interval '1 day') >= 10 then return 'inconnu'; end if;
  insert into referrals(referee_id, referrer_id) values (me, p) on conflict do nothing;
  return 'ok';
end $$;
revoke all on function public.ref_claim(text) from public, anon;
grant execute on function public.ref_claim(text) to authenticated;

-- Espace gérant : tous les parrainages (réservé au gérant, voir is_admin)
create or replace function public.ref_list()
returns table(created_at timestamptz, parrain text, parrain_email text, filleul text, filleul_email text,
              filleul_paye boolean, bienvenue text, gagne int, utilise int)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return query
    select f.created_at,
      coalesce(pu.raw_user_meta_data->>'name', '')::text, pu.email::text,
      coalesce(fu.raw_user_meta_data->>'name', '')::text, fu.email::text,
      exists (select 1 from orders o where o.user_id = f.referee_id and ref_paid(o.status)),
      (select o.ref from orders o where o.user_id = f.referee_id and o.promo ilike '%Parrainage bienvenue%'
         and coalesce(o.status, '') !~* '(annul|rembours)' order by o.created_at limit 1)::text,
      ((select count(*) from referrals g where g.referrer_id = f.referrer_id
         and exists (select 1 from orders o where o.user_id = g.referee_id and ref_paid(o.status))) * 2000)::int,
      (select coalesce(sum(ref_used_amt(o.promo, o.status)), 0) from orders o where o.user_id = f.referrer_id)::int
    from referrals f
    join auth.users pu on pu.id = f.referrer_id
    join auth.users fu on fu.id = f.referee_id
    order by f.created_at desc limit 500;
end $$;
revoke all on function public.ref_list() from public, anon;
grant execute on function public.ref_list() to authenticated;
