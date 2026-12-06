-- AST Store : contrôle de sécurité Supabase (conseiller « Security Advisor »), lancé le 06/12/2026.
-- 1) Fonctions internes qu'un visiteur pouvait appeler par l'API : réservées au serveur (pg_cron et triggers marchent toujours).
revoke execute on function public.carts_cleanup() from public, anon, authenticated;
revoke execute on function public.nl_campaign_run_all() from public, anon, authenticated;
revoke execute on function public.order_status_push() from public, anon, authenticated;
revoke execute on function public.orders_admin_push() from public, anon, authenticated;

-- 2) Chemin de recherche figé (empêche de détourner une fonction en créant un objet du même nom ailleurs)
alter function public.ref_val() set search_path = public;
alter function public.catalog_touch() set search_path = public;
alter function public.is_admin() set search_path = public;
alter function public.ref_paid(text) set search_path = public;
alter function public.orders_step_log() set search_path = public;
alter function public.ref_used_amt(text, text) set search_path = public;
alter function public.nl_html(text, text, text, text, text, uuid) set search_path = public;
alter function public.orders_src_clean() set search_path = public;
alter function public.mail_src(text) set search_path = public;
alter function public.nl_camp_html(public.nl_campaigns, uuid) set search_path = public;
alter function public.tx_html(text, text, text, text) set search_path = public;
alter function public.src_norm(text) set search_path = public;
alter function public.fid_step2(text) set search_path = public;
alter function public.csv_f(text) set search_path = public;
alter function public.b64_file(text) set search_path = public;

-- Vérifié et laissé tel quel :
-- - tables sans règle (carts, mail_log, push_subs, referrals…) : RLS activée = aucun accès direct, seulement par les fonctions prévues ;
-- - fonctions publiques du site (cart_save, nl_subscribe, track_order, order_receipt, review_add, promo_get, push_save, pv_add, src_add…) : voulues ;
-- - fonctions du gérant (acct_list, backup_now, push_admin_*, pv_stats, src_stats…) : toutes vérifient is_admin() ;
-- - pg_net dans le schéma public : le déplacer casserait les envois, risque faible.
