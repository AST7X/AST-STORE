-- AST Store : photo dans les avis clients (06/12/2026).
-- Bucket Storage public « avis » : le client y envoie 1 photo (JPEG / WebP, 1,5 Mo max, nom = UUID), sans pouvoir
-- remplacer ni effacer celle des autres. La photo n'est visible sur le site qu'une fois l'avis publié dans admin.html.

alter table public.reviews add column if not exists photo text;
grant select (photo) on public.reviews to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avis', 'avis', true, 1572864, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 1572864, allowed_mime_types = array['image/jpeg', 'image/webp'];

drop policy if exists "avis photo envoi" on storage.objects;
drop policy if exists "avis photo gérant" on storage.objects;
create policy "avis photo envoi" on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'avis' and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|webp)$');
create policy "avis photo gérant" on storage.objects for delete to authenticated using (bucket_id = 'avis' and public.is_admin());

-- review_add avec photo (nom du fichier déjà envoyé dans le bucket « avis »)
drop function if exists public.review_add(int, text, text, int, text);
create or replace function public.review_add(pid int, pname text, nm text, rt int, tx text, ph text default null)
returns text language plpgsql security definer set search_path = public as $$
declare n text := left(trim(coalesce(nm, '')), 40); b text := left(trim(coalesce(tx, '')), 800); v boolean := false; p text := null;
begin
  if pid is null or rt not between 1 and 5 then raise exception 'avis invalide'; end if;
  if length(n) < 2 then raise exception 'nom manquant'; end if;
  if (select count(*) from reviews where created_at > now() - interval '1 hour') >= 40 then raise exception 'trop d''avis, réessaie plus tard'; end if;
  if ph ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|webp)$'
     and exists (select 1 from storage.objects where bucket_id = 'avis' and name = ph)
     and not exists (select 1 from reviews where photo = ph) then p := ph; end if;
  if auth.uid() is not null then
    if exists (select 1 from reviews where user_id = auth.uid() and product_id = pid and status <> 'refuse') then return 'deja'; end if;
    select exists (
      select 1 from orders o
      where o.user_id = auth.uid() and coalesce(pname, '') <> ''
        and o.items::text ilike '%' || pname || '%'
        and o.status <> 'Envoyée sur WhatsApp' and o.status !~* 'annul|rembours'
    ) into v;
  end if;
  insert into reviews(product_id, product_name, name, rating, body, verified, user_id, photo)
  values (pid, left(pname, 80), n, rt, b, v, auth.uid(), p);
  return 'ok';
end $$;
revoke all on function public.review_add(int, text, text, int, text, text) from public;
grant execute on function public.review_add(int, text, text, int, text, text) to anon, authenticated;
