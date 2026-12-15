-- Noël 2026 (15/12/2026) : e-mail aux inscrits + notification aux téléphones abonnés,
-- envoyés tout seuls le mardi 22/12/2026 à 18 h (heure du Mali = UTC), jour de la pub.
-- Une seule fois : la tâche pg_cron « noel-cartes » s'efface après l'envoi.
create or replace function public.noel_send() returns void
language plpgsql security definer set search_path = public as $$
declare c public.nl_campaigns;
begin
  if exists (select 1 from public.nl_campaigns where subject like '🎄 Un cadeau pour Noël%') then
    perform cron.unschedule('noel-cartes'); return;
  end if;
  if public.mail_ready() then
    insert into public.nl_campaigns(subject, title, body, img, button, link, total)
    values ('🎄 Un cadeau pour Noël ? Il est encore temps',
            'Les cartes cadeaux arrivent à temps pour Noël',
            'Tu cherches un cadeau pour un gamer ? Les cartes cadeaux PlayStation, V-Bucks, Apple et Google Play ne demandent aucune livraison : le code est envoyé par WhatsApp le jour même de ton paiement.'
            || chr(10) || chr(10) || 'Choisis la carte et le montant sur le site, envoie ta commande sur WhatsApp, et le code arrive directement sur ton téléphone. Joyeuses fêtes de la part d''AST Store !',
            'cartes', 'Voir les cartes cadeaux', 'https://ast-store.com/?src=noel',
            (select count(*) from public.newsletter where active))
    returning * into c;
    perform public.nl_campaign_run();
  end if;
  perform public.push_send('🎄 Un cadeau pour Noël ?',
    'Cartes PlayStation, V-Bucks, Apple, Google Play : code envoyé par WhatsApp le jour même, pas de livraison à attendre.',
    'https://ast-store.com/?src=noel', null, null, true);
  perform cron.unschedule('noel-cartes');
end $$;
revoke all on function public.noel_send() from public, anon, authenticated;
select cron.schedule('noel-cartes', '0 18 22 12 *', 'select public.noel_send()');
