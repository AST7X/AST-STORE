-- Garde des commandes envoyées par le site (07/12/2026, déjà lancé).
-- Un client (ou un robot) qui appelle l'API directement ne peut plus :
--  - mettre une fausse date, un code de suivi, un colis ou l'e-mail de quelqu'un d'autre ;
--  - réutiliser le numéro de commande d'un autre client (numéro unique) ;
--  - envoyer des textes géants ;
--  - inonder la boutique de fausses commandes (au plus 25 commandes en 10 minutes, hors gérant),
--    ce qui épuiserait aussi les 100 e-mails par jour de Resend (alerte gérant à chaque commande).
-- Le gérant (is_admin) garde la main sur tout.

create unique index if not exists orders_ref_uniq on public.orders (upper(ref)) where ref is not null;

create or replace function public.orders_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare n int; je text := lower(coalesce(auth.jwt()->>'email', ''));
begin
  if public.is_admin() then return new; end if;
  new.created_at := now();
  new.tracking := null;
  new.parcel_id := null;
  new.status := 'Envoyée sur WhatsApp';
  new.email := case when new.user_id is not null and je <> '' then je else null end;
  if new.ref is null or upper(new.ref) !~ '^MG-[A-Z0-9]{4,12}$' then raise exception 'numéro de commande invalide'; end if;
  new.ref := upper(new.ref);
  new.name := left(coalesce(new.name, ''), 80);
  new.address := left(coalesce(new.address, ''), 600);
  new.promo := left(coalesce(new.promo, ''), 300);
  if new.items is null or jsonb_typeof(new.items) <> 'array' or jsonb_array_length(new.items) = 0
     or jsonb_array_length(new.items) > 60 or length(new.items::text) > 10000 then
    raise exception 'articles invalides';
  end if;
  if coalesce(new.total, -1) < 0 or new.total > 50000000 then raise exception 'total invalide'; end if;
  new.fee := greatest(0, least(coalesce(new.fee, 0), 200000));
  select count(*) into n from public.orders where created_at > now() - interval '10 minutes';
  if n >= 25 then raise exception 'trop de commandes en même temps, réessaie dans quelques minutes'; end if;
  return new;
end $$;
revoke all on function public.orders_guard() from public, anon, authenticated;

drop trigger if exists orders_guard on public.orders;
create trigger orders_guard before insert on public.orders for each row execute function public.orders_guard();

-- Performance (même jour, déjà lancé) : index sur user_id et règles RLS évaluées une seule fois.
create index if not exists orders_user_idx on public.orders(user_id);
create index if not exists reviews_user_idx on public.reviews(user_id);
alter policy "client lit ses commandes" on public.orders using (user_id = (select auth.uid()));
alter policy "client ajoute ses commandes" on public.orders with check ((user_id = (select auth.uid())) and (status = 'Envoyée sur WhatsApp'::text));
alter policy "client gère ses données" on public.user_data using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
