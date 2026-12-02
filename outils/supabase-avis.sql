-- AST Store : avis clients sur les fiches produits
-- À coller en une fois dans Supabase > SQL Editor, puis Run. Peut être relancé sans risque.
-- Les avis ne sont visibles sur le site qu'après validation par le gérant (admin.html, rubrique « Avis à valider »).
-- Utilise public.is_admin() créé par supabase-installation.sql.

create table if not exists public.reviews (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  product_id int not null,
  product_name text,
  name text not null,
  rating smallint not null check (rating between 1 and 5),
  body text not null default '',
  verified boolean not null default false,
  user_id uuid references auth.users(id) on delete set null,
  status text not null default 'attente' check (status in ('attente', 'publie', 'refuse')),
  reply text
);
create index if not exists reviews_pub on public.reviews(status, product_id);
alter table public.reviews enable row level security;

-- Tout le monde lit les avis publiés (seulement les colonnes utiles, jamais user_id)
revoke all on public.reviews from anon, authenticated;
grant select (id, created_at, product_id, product_name, name, rating, body, verified, reply, status) on public.reviews to anon, authenticated;
grant update (status, reply) on public.reviews to authenticated;
grant delete on public.reviews to authenticated;
drop policy if exists "avis publiés" on public.reviews;
create policy "avis publiés" on public.reviews for select using (status = 'publie');
drop policy if exists "admin lit avis" on public.reviews;
create policy "admin lit avis" on public.reviews for select using (public.is_admin());
drop policy if exists "admin modère avis" on public.reviews;
create policy "admin modère avis" on public.reviews for update using (public.is_admin());
drop policy if exists "admin supprime avis" on public.reviews;
create policy "admin supprime avis" on public.reviews for delete using (public.is_admin());

-- Dépôt d'un avis depuis le site (avec ou sans compte). Il reste « en attente » jusqu'à validation.
-- « Achat vérifié » si le compte connecté a une commande payée contenant ce produit.
create or replace function public.review_add(pid int, pname text, nm text, rt int, tx text)
returns text language plpgsql security definer set search_path = public as $$
declare n text := left(trim(coalesce(nm, '')), 40); b text := left(trim(coalesce(tx, '')), 800); v boolean := false;
begin
  if pid is null or rt not between 1 and 5 then raise exception 'avis invalide'; end if;
  if length(n) < 2 then raise exception 'nom manquant'; end if;
  -- anti-abus : 40 avis en attente par heure pour tout le site, 1 avis par compte et par produit
  if (select count(*) from reviews where created_at > now() - interval '1 hour') >= 40 then raise exception 'trop d''avis, réessaie plus tard'; end if;
  if auth.uid() is not null then
    if exists (select 1 from reviews where user_id = auth.uid() and product_id = pid and status <> 'refuse') then return 'deja'; end if;
    select exists (
      select 1 from orders o
      where o.user_id = auth.uid() and coalesce(pname, '') <> ''
        and o.items::text ilike '%' || pname || '%'
        and o.status <> 'Envoyée sur WhatsApp' and o.status !~* 'annul|rembours'
    ) into v;
  end if;
  insert into reviews(product_id, product_name, name, rating, body, verified, user_id)
  values (pid, left(pname, 80), n, rt, b, v, auth.uid());
  return 'ok';
end $$;
revoke all on function public.review_add(int, text, text, int, text) from public;
grant execute on function public.review_add(int, text, text, int, text) to anon, authenticated;
