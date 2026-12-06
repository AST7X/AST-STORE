-- AST Store : e-mail de bienvenue avec bouton « connecté directement » (06/12/2026, déjà lancé).
-- acct_welcome (trigger sur auth.users, voir supabase-campagnes.sql) appelle la fonction Edge « welcome »
-- (supabase/functions/welcome/index.ts) qui crée un lien magique Supabase puis appelle acct_welcome_send.
-- Sans clé push_secret ou si la fonction Edge ne répond pas : e-mail envoyé avec un bouton normal vers la boutique.

create or replace function public.acct_welcome_send(u uuid, lien text) returns void
language plpgsql security definer set search_path = public, auth as $$
declare em text; nm text; html text; magic boolean;
begin
  magic := coalesce(lien, '') ~ '^https://ntoiuwezrjwvoqpiqtay\.supabase\.co/auth/v1/verify\?[A-Za-z0-9_=&%.:/?-]+$';
  if not magic then lien := 'https://ast-store.com/'; end if;
  select email, nullif(split_part(trim(coalesce(raw_user_meta_data->>'name', raw_user_meta_data->>'full_name', raw_user_meta_data->>'nom', '')), ' ', 1), '')
    into em, nm from auth.users where id = u;
  if em is null then return; end if;
  html := public.nl_html(
    'Bienvenue' || coalesce(' ' || replace(replace(nm, '<', ''), '&', ''), '') || ' !',
    'Ton compte AST Store est prêt. Tu peux maintenant suivre tes commandes, garder tes adresses de livraison, '
    || 'gagner des points fidélité (1 point par tranche de 1 000 FCFA) et inviter tes amis : 1 000 FCFA pour toi et pour eux.'
    || case when magic then '<br><br><span style="font-size:13px;color:#6e6e73">Le bouton t’ouvre la boutique déjà connecté à ton compte (lien personnel, valable peu de temps : ne transfère pas cet e-mail).</span>' else '' end,
    'x3', 'Voir la boutique', lien, '00000000-0000-0000-0000-000000000000');
  html := regexp_replace(html, 'Tu reçois cet email car tu t’es inscrit sur ast-store.com\. <a [^>]*>Se désinscrire</a>',
    'Tu reçois cet email car tu as créé ton compte sur ast-store.com.');
  perform public.mail_send(em, 'Bienvenue chez AST Store', html, 'bienvenue-compte');
end $$;
revoke all on function public.acct_welcome_send(uuid, text) from public, anon, authenticated;
grant execute on function public.acct_welcome_send(uuid, text) to service_role;

create or replace function public.acct_welcome() returns trigger
language plpgsql security definer set search_path = public as $$
declare s text;
begin
  if new.email is null or new.email_confirmed_at is null then return new; end if;
  if tg_op = 'UPDATE' and old.email_confirmed_at is not null then return new; end if;
  insert into public.welcome_sent(user_id) values (new.id) on conflict do nothing;
  if not found then return new; end if;
  select decrypted_secret into s from vault.decrypted_secrets where name = 'push_secret';
  if coalesce(s, '') = '' then
    perform public.acct_welcome_send(new.id, null);
  else
    perform net.http_post(
      url := 'https://ntoiuwezrjwvoqpiqtay.supabase.co/functions/v1/welcome',
      headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-key', s),
      body := jsonb_build_object('uid', new.id),
      timeout_milliseconds := 20000);
  end if;
  return new;
exception when others then
  return new;
end $$;
