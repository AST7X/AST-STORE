-- AST Store : email au client à chaque changement d'étape de sa commande (lancé le 04/12/2026 ; délai et avis Google lus dans catalog id 0 le 06/12/2026)
-- Seulement si la commande a un email (commandes passées avec un compte). Utilise mail_send() et nl_html().

-- Email « transactionnel » : même mise en page que les relances, sans lien de désinscription
create or replace function public.tx_html(titre text, texte text, bouton text, lien text) returns text language sql stable as $$
  select regexp_replace(public.nl_html(titre, texte, null, bouton, lien, '00000000-0000-0000-0000-000000000000'),
    'Tu reçois cet email car tu t’es inscrit sur ast-store.com\. <a [^>]*>Se désinscrire</a>',
    'Tu reçois cet email car tu as passé commande sur ast-store.com.') $$;

create or replace function public.order_status_mail() returns trigger
language plpgsql security definer set search_path = public as $$
declare st text := coalesce(new.status, ''); ref text := coalesce(new.ref, '#' || new.id); t text; x text; sj text;
        nm text; prods text; lien text; esc_ref text; cf jsonb; grev text; dl text;
begin
  if new.email is null or new.email !~ '@' or st is not distinct from coalesce(old.status, '') then return new; end if;
  esc_ref := replace(replace(ref, '&', '&amp;'), '<', '&lt;');
  -- Réglages de admin.html (⚙️ Réglages de la boutique) : délai affiché et lien d'avis Google
  select d->'cfg' into cf from public.catalog where id = 0;
  dl := coalesce(nullif(left(cf->>'delai', 40), ''), '3 à 4 semaines');
  grev := cf->>'grev';
  if grev !~ '^https://(g\.page|maps\.app\.goo\.gl|(www\.)?google\.[a-z.]+|search\.google\.com|goo\.gl)/[^"<> ]*$' then grev := null; end if;
  if st ~* '^paiement confirm' then
    sj := 'Paiement reçu pour ta commande ' || ref; t := 'Paiement reçu ✅';
    x := 'Ton paiement pour la commande <b>' || esc_ref || '</b> est bien reçu. Nous lançons ta commande tout de suite.';
  elsif st ~* 'command[ée]e chez le fournisseur' then
    sj := 'Ta commande ' || ref || ' est lancée'; t := 'Commande lancée 🛍️';
    x := 'Ta commande <b>' || esc_ref || '</b> est passée chez notre fournisseur. Livraison estimée : ' || replace(replace(dl, '&', '&amp;'), '<', '&lt;') || '. On te prévient à chaque étape.';
  elsif st ~* 'en route' then
    sj := 'Ta commande ' || ref || ' est en route vers le Mali'; t := 'En route vers le Mali ✈️';
    x := 'Bonne nouvelle : ta commande <b>' || esc_ref || '</b> est en route vers le Mali.'
      || case when coalesce(new.tracking, '') <> '' then '<br>Code de suivi du colis : <b>' || replace(replace(new.tracking, '&', '&amp;'), '<', '&lt;') || '</b>' else '' end;
  elsif st ~* 'arriv' then
    sj := 'Ta commande ' || ref || ' est arrivée à Bamako'; t := 'Arrivée à Bamako 📍';
    x := 'Ta commande <b>' || esc_ref || '</b> est arrivée à Bamako. On te contacte très vite sur WhatsApp pour convenir de la livraison.';
  elsif st ~* '^livr' then
    sj := 'Ta commande ' || ref || ' est livrée'; t := 'Commande livrée 🎉';
    x := 'Ta commande <b>' || esc_ref || '</b> est livrée. Merci pour ta confiance et bon jeu ! '
      || 'Si tu as 1 minute, laisse ton avis sur ce que tu as reçu depuis la page de suivi, ça aide beaucoup les autres joueurs.'
      || case when grev is not null then '<br><br>⭐ <a href="' || grev || '" style="color:#111;font-weight:700">Laisse-nous aussi un avis sur Google</a> : 30 secondes, et ça aide énormément la boutique 🙏' else '' end;
  elsif st ~* 'annul' then
    sj := 'Ta commande ' || ref || ' est annulée'; t := 'Commande annulée';
    x := 'Ta commande <b>' || esc_ref || '</b> est annulée. Écris-nous sur WhatsApp au +223 79 30 38 41 si tu as la moindre question.';
  elsif st ~* 'rembours' then
    sj := 'Remboursement de ta commande ' || ref; t := 'Remboursement';
    x := 'Le remboursement de ta commande <b>' || esc_ref || '</b> est en cours ou effectué. Merci de ta patience.';
  else
    return new;
  end if;
  nm := nullif(split_part(trim(coalesce(new.name, '')), ' ', 1), '');
  if nm is not null then x := 'Bonjour ' || replace(replace(nm, '&', '&amp;'), '<', '&lt;') || ',<br><br>' || x; end if;
  begin
    select string_agg('• ' || replace(replace(v, '&', '&amp;'), '<', '&lt;'), '<br>') into prods
      from (select jsonb_array_elements_text(case when jsonb_typeof(new.items) = 'array' then new.items else '[]'::jsonb end) v limit 8) z;
  exception when others then prods := null; end;
  if prods is not null then x := x || '<br><br><span style="font-size:13px;color:#6e6e73">' || prods || '</span>'; end if;
  lien := 'https://ast-store.com/#suivi=' || replace(ref, '#', '');
  perform public.mail_send(new.email, sj, public.tx_html(t, x, 'Suivre ma commande', lien), 'suivi');
  return new;
exception when others then
  return new; -- un email raté ne bloque jamais le changement d'étape
end $$;
revoke all on function public.order_status_mail() from public, anon, authenticated;

drop trigger if exists orders_status_mail on public.orders;
create trigger orders_status_mail after update of status on public.orders for each row execute function public.order_status_mail();
