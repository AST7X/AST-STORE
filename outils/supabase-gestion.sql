-- AST Store : comptes clients (admin), rapport de la semaine, alertes « de retour en stock ».
-- Lancé le 05/12/2026. À relancer sans risque (tout est « create or replace » / « if not exists »).

------------------------------------------------------------------
-- 1) Comptes clients (admin.html > 👤 Comptes clients)
------------------------------------------------------------------
create or replace function public.fid_step2(st text) returns boolean language sql immutable as $$
  select coalesce(st, '') !~* '(annul|rembours)'
     and coalesce(st, '') ~* '(fournisseur|command[ée]e|achet|pr[ée]par|exp[ée]di|route|transit|arriv|bamako|livr|reçu|recu|remis)'
$$;

create or replace function public.acct_list() returns jsonb
language plpgsql stable security definer set search_path = public, auth as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return coalesce((
    select jsonb_agg(x order by x->>'last' desc nulls last) from (
      select jsonb_build_object(
        'id', u.id,
        'email', u.email,
        'name', coalesce(nullif(u.raw_user_meta_data->>'name', ''), nullif(u.raw_user_meta_data->>'full_name', ''), ''),
        'prov', coalesce(u.raw_app_meta_data->>'provider', 'email'),
        'created', u.created_at,
        'last', u.last_sign_in_at,
        'ok', u.email_confirmed_at is not null,
        'tel', coalesce(ud.ship->>'tel', ''),
        'ville', coalesce(ud.ship->>'ville', ''),
        'n', coalesce(o.n, 0),
        'paid_n', coalesce(o.pn, 0),
        'paid', coalesce(o.pt, 0),
        'last_order', o.lo,
        'pts', greatest(0, coalesce(o.earn, 0) - coalesce(o.used, 0)),
        'cart', coalesce(jsonb_array_length(case when jsonb_typeof(ud.cart) = 'array' then ud.cart else '[]'::jsonb end), 0)
              + coalesce((select count(*) from jsonb_object_keys(case when jsonb_typeof(ud.cart) = 'object' then ud.cart else '{}'::jsonb end)), 0)
      ) x
      from auth.users u
      left join public.user_data ud on ud.user_id = u.id
      left join lateral (
        select count(*) n,
               count(*) filter (where public.ref_paid(status)) pn,
               sum(total) filter (where public.ref_paid(status)) pt,
               max(created_at) lo,
               sum(floor(greatest(0, coalesce(total, 0) - coalesce(fee, 0)) / 1000)) filter (where public.fid_step2(status)) earn,
               sum(coalesce((regexp_match(coalesce(promo, ''), 'Fidélité : (\d+) pts'))[1]::int, 0)) filter (where coalesce(status, '') !~* '(annul|rembours)') used
        from public.orders where user_id = u.id
      ) o on true
    ) z), '[]'::jsonb);
end $$;
revoke all on function public.acct_list() from public, anon;
grant execute on function public.acct_list() to authenticated;

-- Commandes d'un client (pour ouvrir sa fiche)
create or replace function public.acct_orders(u uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('ref', ref, 'at', created_at, 'total', total, 'status', status, 'items', items, 'promo', promo) order by created_at desc)
    from public.orders where user_id = u), '[]'::jsonb);
end $$;
revoke all on function public.acct_orders(uuid) from public, anon;
grant execute on function public.acct_orders(uuid) to authenticated;

------------------------------------------------------------------
-- 2) Rapport de la semaine (email au gérant chaque lundi)
------------------------------------------------------------------
create or replace function public.weekly_report(d2 date default current_date) returns jsonb
language plpgsql security definer set search_path = public, auth as $$
declare d1 date := d2 - 7; dest text; r jsonb; x text; tops text; srcs text; f text;
  n int; pn int; ca numeric; att int; vis int; acc int; nl int; ck int; rv int; pca numeric; pvis int;
begin
  select count(*), count(*) filter (where public.ref_paid(status)), coalesce(sum(total) filter (where public.ref_paid(status)), 0),
         count(*) filter (where status = 'Envoyée sur WhatsApp')
    into n, pn, ca, att from public.orders where created_at >= d1 and created_at < d2;
  select coalesce(sum(total) filter (where public.ref_paid(status)), 0) into pca from public.orders where created_at >= d1 - 7 and created_at < d1;
  select coalesce(sum(views), 0) into vis from public.product_views where product_id = 0 and day >= d1 and day < d2;
  select coalesce(sum(views), 0) into pvis from public.product_views where product_id = 0 and day >= d1 - 7 and day < d1;
  select count(*) into acc from auth.users where created_at >= d1 and created_at < d2;
  select count(*) into nl from public.newsletter where created_at >= d1 and created_at < d2 and active;
  select count(*) into ck from public.carts where ordered_ref is null and updated_at >= d1;
  select count(*) into rv from public.reviews where status = 'pending';
  select string_agg(replace(replace(name, '&', '&amp;'), '<', '&lt;') || ' · ' || v || ' vues', '<br>') into tops from (
    select max(name) name, sum(views) v from public.product_views where product_id > 0 and day >= d1 and day < d2
    group by product_id order by 2 desc limit 5) t;
  select string_agg(replace(replace(src, '&', '&amp;'), '<', '&lt;') || ' · ' || v, '<br>') into srcs from (
    select src, sum(visits) v from public.visit_sources where day >= d1 and day < d2 group by src order by 2 desc limit 6) t;
  f := 'FM999G999G999';
  x := '<b>Du ' || to_char(d1, 'DD/MM') || ' au ' || to_char(d2 - 1, 'DD/MM') || '</b><br><br>'
    || '💰 Ventes payées : <b>' || trim(to_char(ca, f)) || ' FCFA</b> (semaine d’avant : ' || trim(to_char(pca, f)) || ')<br>'
    || '📦 Commandes : <b>' || n || '</b> dont ' || pn || ' payées · ' || att || ' en attente de paiement<br>'
    || '👀 Visites : <b>' || vis || '</b> (semaine d’avant : ' || pvis || ')<br>'
    || '👤 Nouveaux comptes : <b>' || acc || '</b> · nouveaux inscrits emails : ' || nl || '<br>'
    || '🛒 Paniers abandonnés à relancer : <b>' || ck || '</b><br>'
    || case when rv > 0 then '⭐ Avis en attente de publication : <b>' || rv || '</b><br>' else '' end
    || '<br><b>Produits les plus vus</b><br>' || coalesce(tops, 'Aucune vue cette semaine')
    || '<br><br><b>D’où viennent les visiteurs</b><br>' || coalesce(srcs, 'Pas encore de données');
  r := jsonb_build_object('ca', ca, 'n', n, 'paid', pn, 'visits', vis, 'accounts', acc);
  perform public.ntfy_send('Rapport de la semaine', 'Ventes payées : ' || trim(to_char(ca, f)) || ' FCFA · ' || n || ' commandes · ' || vis || ' visites', 3, 'bar_chart');
  select decrypted_secret into dest from vault.decrypted_secrets where name = 'alerte_email';
  if coalesce(dest, '') ~ '@' then
    perform public.mail_send(dest, 'Rapport de la semaine · ' || trim(to_char(ca, f)) || ' FCFA de ventes',
      regexp_replace(public.tx_html('Ta semaine sur AST Store 📊', x, 'Ouvrir l’espace gérant', 'https://ast-store.com/admin.html'),
        'Tu reçois cet email car tu as passé commande sur ast-store.com\.', 'Rapport automatique envoyé chaque lundi au gérant.'), 'rapport');
  end if;
  return r;
end $$;
revoke all on function public.weekly_report(date) from public, anon, authenticated;

do $$ begin
  perform cron.unschedule('rapport-lundi');
exception when others then null; end $$;
select cron.schedule('rapport-lundi', '55 7 * * 1', 'select public.weekly_report()');

-- Envoi du rapport à la demande depuis admin.html (bouton « M'envoyer le rapport maintenant »)
create or replace function public.weekly_report_now() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return public.weekly_report(current_date + 1);
end $$;
revoke all on function public.weekly_report_now() from public, anon;
grant execute on function public.weekly_report_now() to authenticated;

------------------------------------------------------------------
-- 3) Alertes « de retour en stock » par email
------------------------------------------------------------------
create table if not exists public.stock_alerts (
  id bigserial primary key,
  created_at timestamptz not null default now(),
  email text not null,
  pid int not null,
  col int,                       -- coloris (index), null = n'importe lequel
  pname text,
  cname text,
  ready_at timestamptz,          -- produit revenu : à envoyer
  sent_at timestamptz
);
create unique index if not exists stock_alerts_u on public.stock_alerts (lower(email), pid, coalesce(col, -1)) where sent_at is null;
alter table public.stock_alerts enable row level security;
drop policy if exists "stock gerant" on public.stock_alerts;
create policy "stock gerant" on public.stock_alerts for select using (public.is_admin());
grant select on public.stock_alerts to authenticated;

create or replace function public.stock_alert_add(e text, p int, c int, pn text, cn text) returns text
language plpgsql security definer set search_path = public as $$
begin
  e := lower(trim(coalesce(e, '')));
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or length(e) > 120 then return 'email'; end if;
  if (select count(*) from public.stock_alerts where lower(email) = e and sent_at is null) >= 20 then return 'max'; end if;
  insert into public.stock_alerts(email, pid, col, pname, cname)
    values (e, p, c, left(coalesce(pn, ''), 80), left(coalesce(cn, ''), 40))
    on conflict do nothing;
  return 'ok';
end $$;
grant execute on function public.stock_alert_add(text, int, int, text, text) to anon, authenticated;

-- Envoie les alertes prêtes (dans la limite d'emails du jour ; la suite part avec la tâche « campagnes »)
create or replace function public.stock_alert_run() returns int
language plpgsql security definer set search_path = public as $$
declare a record; k int := 0; t text; lien text; nm text;
begin
  for a in select * from public.stock_alerts where ready_at is not null and sent_at is null order by ready_at, id limit greatest(0, public.mail_left() - 10) loop
    nm := replace(replace(coalesce(nullif(a.pname, ''), 'Ton produit'), '&', '&amp;'), '<', '&lt;')
       || case when coalesce(a.cname, '') <> '' and a.col is not null then ' (' || replace(replace(a.cname, '&', '&amp;'), '<', '&lt;') || ')' else '' end;
    lien := 'https://ast-store.com/#p=' || a.pid;
    t := 'Bonne nouvelle : <b>' || nm || '</b> est de nouveau disponible sur AST Store.<br><br>Les quantités sont limitées, commande vite pour ne pas le rater.';
    perform public.mail_send(a.email, coalesce(nullif(a.pname, ''), 'Ton produit') || ' est de retour 🔥',
      regexp_replace(public.tx_html('Il est de retour ✅', t, 'Voir le produit', lien),
        'Tu reçois cet email car tu as passé commande sur ast-store.com\.', 'Tu reçois cet email car tu as demandé à être prévenu du retour de ce produit sur ast-store.com.'), 'stock');
    update public.stock_alerts set sent_at = now() where id = a.id;
    k := k + 1;
  end loop;
  return k;
end $$;
revoke all on function public.stock_alert_run() from public, anon, authenticated;

-- Quand le gérant remet un produit / un coloris en vente dans « Prix et stock »
create or replace function public.catalog_stock_back() returns trigger
language plpgsql security definer set search_path = public as $$
declare d jsonb; co jsonb; v_pid int;
begin
  if tg_op = 'DELETE' then v_pid := old.id; d := '{}'::jsonb; else v_pid := new.id; d := coalesce(new.d, '{}'::jsonb); end if;
  if coalesce((d->>'out')::boolean, false) or coalesce((d->>'hide')::boolean, false) then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  co := case when jsonb_typeof(d->'co') = 'array' then d->'co' else '[]'::jsonb end;
  update public.stock_alerts set ready_at = now()
    where pid = v_pid and sent_at is null and ready_at is null
      and (col is null or not co @> to_jsonb(col));
  if found then perform public.stock_alert_run(); end if;
  return case when tg_op = 'DELETE' then old else new end;
exception when others then
  return case when tg_op = 'DELETE' then old else new end;
end $$;
drop trigger if exists catalog_stock_back on public.catalog;
create trigger catalog_stock_back after insert or update or delete on public.catalog
  for each row execute function public.catalog_stock_back();

-- Les alertes qui n'ont pas pu partir (limite du jour) repartent toutes les heures
create or replace function public.nl_campaign_run_all() returns int
language plpgsql security definer set search_path = public as $$
begin
  return coalesce(public.nl_campaign_run(), 0) + coalesce(public.stock_alert_run(), 0);
end $$;
do $$ begin
  perform cron.unschedule('campagnes');
exception when others then null; end $$;
select cron.schedule('campagnes', '5 * * * *', 'select public.nl_campaign_run_all()');
