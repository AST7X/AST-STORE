-- AST Store : notifications ntfy au gérant (lancé le 04/12/2026), en plus de l'alerte commande (supabase-alerte.sql / order_alert)
-- • connexion d'un client (nouveau compte ou connexion, Google ou e-mail) : prénom seulement, jamais l'e-mail ni le téléphone
-- • tous les 5 visiteurs (une visite = une session sur le site, comptée par src_add) : total du jour + d'où ils viennent
-- Canal secret : vault « ntfy_topic » (le même que les commandes). Un envoi raté ne bloque jamais rien.

create or replace function public.ntfy_send(titre text, msg text, prio int default 3, tag text default 'bell')
returns void language plpgsql security definer set search_path = public as $$
declare tp text;
begin
  select decrypted_secret into tp from vault.decrypted_secrets where name = 'ntfy_topic';
  if coalesce(tp, '') = '' then return; end if;
  perform net.http_post(url := 'https://ntfy.sh/', headers := jsonb_build_object('Content-Type', 'application/json'),
    body := jsonb_build_object('topic', tp, 'title', titre, 'message', msg, 'priority', prio,
      'tags', jsonb_build_array(tag), 'click', 'https://ast-store.com/admin.html'));
exception when others then null;
end $$;
revoke all on function public.ntfy_send(text, text, int, text) from public, anon, authenticated;

-- Connexions : auth.users.last_sign_in_at change à chaque vraie connexion (pas au simple renouvellement de session)
create or replace function public.acct_login_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare nm text; via text; neuf boolean;
begin
  if new.last_sign_in_at is null or new.last_sign_in_at is not distinct from old.last_sign_in_at then return new; end if;
  nm := nullif(split_part(trim(coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'nom', '')), ' ', 1), '');
  via := case when coalesce(new.raw_app_meta_data->>'provider', '') = 'google' then 'Google' else 'e-mail' end;
  neuf := new.created_at > now() - interval '2 minutes';
  perform public.ntfy_send(case when neuf then 'Nouveau compte client' else 'Connexion client' end,
    coalesce(nm, 'Un client') || case when neuf then ' vient de créer son compte' else ' s''est connecté' end || ' (' || via || ')',
    case when neuf then 3 else 2 end, case when neuf then 'tada' else 'bust_in_silhouette' end);
  return new;
exception when others then return new;
end $$;
revoke all on function public.acct_login_notify() from public, anon, authenticated;
drop trigger if exists acct_login_notify on auth.users;
create trigger acct_login_notify after update of last_sign_in_at on auth.users for each row execute function public.acct_login_notify();

-- Visiteurs : à chaque 5e visite du jour (5, 10, 15…)
create or replace function public.visits_notify() returns trigger
language plpgsql security definer set search_path = public as $$
declare tot int; det text;
begin
  if new.day <> current_date then return new; end if;
  select coalesce(sum(visits), 0) into tot from public.visit_sources where day = current_date;
  if tot = 0 or tot % 5 <> 0 then return new; end if;
  select string_agg(initcap(src) || ' ' || visits, ' · ' order by visits desc) into det
    from public.visit_sources where day = current_date;
  perform public.ntfy_send('+5 visiteurs sur le site', tot || ' visites aujourd''hui · ' || coalesce(det, ''), 2, 'eyes');
  return new;
exception when others then return new;
end $$;
revoke all on function public.visits_notify() from public, anon, authenticated;
drop trigger if exists visits_notify on public.visit_sources;
create trigger visits_notify after insert or update of visits on public.visit_sources for each row execute function public.visits_notify();
