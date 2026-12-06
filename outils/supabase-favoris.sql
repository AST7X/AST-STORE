-- AST Store : alertes sur les favoris (06/12/2026, déjà lancé).
-- Quand le gérant baisse un prix (« 🏷️ Prix et stock ») ou crée un code promo sur un produit (« 🎟️ Codes promo »),
-- admin.html appelle fav_alert : chaque client qui a ce produit en favori (user_data.fav, comptes seulement)
-- reçoit une notification sur son téléphone (s'il les a activées) et un e-mail. Au plus 1 alerte par client et par produit tous les 3 jours.
create table if not exists public.fav_notices (
  user_id uuid not null,
  product_id integer not null,
  at timestamptz not null default now(),
  primary key (user_id, product_id)
);
alter table public.fav_notices enable row level security;  -- aucun accès direct

create or replace function public.fav_alert(pid integer, pname text, titre text, msg text) returns jsonb
language plpgsql security definer set search_path = public, auth as $$
declare r record; n int := 0; m int := 0; lien text := 'https://ast-store.com/#p=' || pid; t text; x text;
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  t := left(coalesce(titre, ''), 60); x := left(coalesce(msg, ''), 180);
  if t = '' or x = '' then return jsonb_build_object('ok', false); end if;
  for r in
    select ud.user_id, u.email, coalesce(nullif(split_part(trim(coalesce(u.raw_user_meta_data->>'name', u.raw_user_meta_data->>'full_name', '')), ' ', 1), ''), '') prenom
    from public.user_data ud join auth.users u on u.id = ud.user_id
    where jsonb_typeof(ud.fav) = 'object' and coalesce(ud.fav->>(pid::text), '') not in ('', '0', 'false')
      and not exists (select 1 from public.fav_notices f where f.user_id = ud.user_id and f.product_id = pid and f.at > now() - interval '3 days')
  loop
    perform public.push_send(t, x, lien, r.user_id, null, false);
    if r.email ~ '@' and public.mail_left() > 10 then
      perform public.mail_send(r.email, t,
        public.tx_html(replace(replace(t, '&', '&amp;'), '<', '&lt;'),
          case when r.prenom <> '' then 'Bonjour ' || replace(replace(r.prenom, '&', '&amp;'), '<', '&lt;') || ',<br><br>' else '' end
          || replace(replace(x, '&', '&amp;'), '<', '&lt;')
          || '<br><br><span style="font-size:13px;color:#6e6e73">Tu reçois ce message car ce produit est dans tes favoris ❤️ sur ast-store.com.</span>',
          'Voir le produit', lien), 'favori');
      m := m + 1;
    end if;
    insert into public.fav_notices(user_id, product_id, at) values (r.user_id, pid, now())
      on conflict (user_id, product_id) do update set at = excluded.at;
    n := n + 1;
  end loop;
  return jsonb_build_object('ok', true, 'clients', n, 'emails', m);
end $$;
revoke all on function public.fav_alert(integer, text, text, text) from public, anon;
grant execute on function public.fav_alert(integer, text, text, text) to authenticated;

-- Nombre de clients (comptes) qui ont chaque produit en favori : {"2": 5, "13": 1}
create or replace function public.fav_counts() returns jsonb
language plpgsql security definer set search_path = public as $$
declare j jsonb;
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  select coalesce(jsonb_object_agg(k, c), '{}'::jsonb) into j from (
    select e.key k, count(*) c from public.user_data ud, jsonb_each_text(case when jsonb_typeof(ud.fav) = 'object' then ud.fav else '{}'::jsonb end) e
    where e.value not in ('', '0', 'false') group by e.key) z;
  return j;
end $$;
revoke all on function public.fav_counts() from public, anon;
grant execute on function public.fav_counts() to authenticated;
