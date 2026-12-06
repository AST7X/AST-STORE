-- AST Store : sauvegarde automatique chaque semaine (lundi 8 h 10) par e-mail au gérant (alerte_email).
-- Pièces jointes CSV (s'ouvrent dans Excel / Numbers / Google Sheets) : commandes, clients, inscrits e-mail, avis,
-- colis (coûts), dépenses, et catalogue.json (prix, produits ajoutés, réglages de la boutique). Lancé le 06/12/2026.
-- Commandes : colonnes « Colis » et « Coût (FCFA) » (order_costs) ajoutées le 06/12/2026.
-- Bouton « M'envoyer la sauvegarde maintenant » dans admin.html (rpc backup_now, réservé à is_admin()).

-- Champ CSV : entre guillemets, séparateur « ; » (Excel en français)
create or replace function public.csv_f(v text) returns text language sql immutable as $$
  select '"' || replace(replace(replace(coalesce(v, ''), '"', '""'), chr(13), ''), chr(10), ' ') || '"' $$;

-- Fichier → base64 (avec BOM UTF-8 pour que Excel lise bien les accents)
create or replace function public.b64_file(t text) returns text language sql immutable as $$
  select replace(encode(convert_to(chr(65279) || coalesce(t, ''), 'UTF8'), 'base64'), chr(10), '') $$;

-- Envoi d'un e-mail avec pièces jointes (Resend). att = [{filename, content(base64)}]
create or replace function public.mail_send_att(dest text, sujet text, html text, att jsonb, tag text default 'sauvegarde')
returns void language plpgsql security definer set search_path = public as $$
declare rk text; s text;
begin
  select decrypted_secret into rk from vault.decrypted_secrets where name = 'resend_api_key';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  if coalesce(rk, '') = '' then return; end if;
  perform net.http_post(
    url := 'https://api.resend.com/emails',
    headers := jsonb_build_object('Authorization', 'Bearer ' || rk, 'Content-Type', 'application/json'),
    body := jsonb_build_object(
      'from', 'AST Store <' || coalesce(nullif(s, ''), 'onboarding@resend.dev') || '>',
      'to', jsonb_build_array(dest), 'subject', sujet, 'html', html, 'attachments', att,
      'tags', jsonb_build_array(jsonb_build_object('name', 'type', 'value', tag))),
    timeout_milliseconds := 30000);
  insert into public.mail_log(tag) values (tag);
end $$;
revoke all on function public.mail_send_att(text, text, text, jsonb, text) from public, anon, authenticated;

create or replace function public.backup_send() returns jsonb
language plpgsql security definer set search_path = public, auth as $$
declare dest text; dj text := to_char(now() at time zone 'Africa/Bamako', 'YYYY-MM-DD');
  c1 text; c2 text; c3 text; c4 text; c5 text; c6 text; c7 text; n1 int; n2 int; n3 int; n4 int; n6 int; n7 int; x text;
begin
  select decrypted_secret into dest from vault.decrypted_secrets where name = 'alerte_email';
  if coalesce(dest, '') !~ '@' then return jsonb_build_object('ok', false, 'why', 'alerte_email manquant'); end if;

  select count(*), 'Date;Numéro;Nom;E-mail;Adresse et téléphone;Articles;Livraison (FCFA);Total (FCFA);Réduction;Étape;Code colis;Source;Colis;Coût (FCFA)' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(to_char(o.created_at at time zone 'Africa/Bamako', 'DD/MM/YYYY HH24:MI')), csv_f(o.ref), csv_f(o.name), csv_f(o.email), csv_f(o.address),
       csv_f((select string_agg(v, ' | ') from jsonb_array_elements_text(case when jsonb_typeof(o.items) = 'array' then o.items else '[]'::jsonb end) v)),
       coalesce(o.fee, 0)::text, coalesce(o.total, 0)::text, csv_f(o.promo), csv_f(o.status), csv_f(o.tracking), csv_f(o.src), csv_f(pa.name), coalesce(oc.cost::text, '')), chr(10) order by o.created_at desc), '')
    into n1, c1 from public.orders o left join public.parcels pa on pa.id = o.parcel_id left join public.order_costs oc on oc.order_id = o.id;

  select count(*), 'E-mail;Nom;Connexion;Compte créé le;Dernière connexion;Téléphone;Ville;Commandes;Payé (FCFA)' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(u.email), csv_f(coalesce(nullif(u.raw_user_meta_data->>'name', ''), u.raw_user_meta_data->>'full_name')),
       csv_f(coalesce(u.raw_app_meta_data->>'provider', 'email')), csv_f(to_char(u.created_at, 'DD/MM/YYYY')), csv_f(to_char(u.last_sign_in_at, 'DD/MM/YYYY')),
       csv_f(ud.ship->>'tel'), csv_f(ud.ship->>'ville'), coalesce(o.n, 0)::text, coalesce(o.pt, 0)::text), chr(10) order by u.created_at desc), '')
    into n2, c2
    from auth.users u left join public.user_data ud on ud.user_id = u.id
    left join lateral (select count(*) n, sum(total) filter (where public.ref_paid(status)) pt from public.orders where user_id = u.id) o on true;

  select count(*), 'E-mail;Inscrit le;Actif;Source;E-mails reçus' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(email), csv_f(to_char(created_at, 'DD/MM/YYYY')), csv_f(case when active then 'oui' else 'non' end), csv_f(source), coalesce(sent_count, 0)::text), chr(10) order by created_at desc), '')
    into n3, c3 from public.newsletter;

  select count(*), 'Date;Produit;Nom;Note;Avis;Achat vérifié;Statut;Réponse' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(to_char(created_at, 'DD/MM/YYYY')), csv_f(product_name), csv_f(name), rating::text, csv_f(body), csv_f(case when verified then 'oui' else 'non' end), csv_f(status), csv_f(reply)), chr(10) order by created_at desc), '')
    into n4, c4 from public.reviews;

  select count(*), 'Colis;Créé le;Code de suivi;Étape;Terminé;Achat fournisseur (FCFA);Transport (FCFA);Commandes' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(p.name), csv_f(to_char(p.created_at at time zone 'Africa/Bamako', 'DD/MM/YYYY')), csv_f(p.tracking), csv_f(p.status),
       csv_f(case when p.closed then 'oui' else 'non' end), coalesce(p.cost_goods::text, ''), coalesce(p.cost_ship::text, ''),
       csv_f((select string_agg(ref, ' ' order by id) from public.orders where parcel_id = p.id))), chr(10) order by p.created_at desc), '')
    into n6, c6 from public.parcels p;

  select count(*), 'Date;Dépense;Montant (FCFA)' || chr(10)
    || coalesce(string_agg(concat_ws(';', csv_f(to_char(e.d, 'DD/MM/YYYY')), csv_f(e.label), e.amount::text), chr(10) order by e.d desc, e.id desc), '')
    into n7, c7 from public.expenses e;

  select coalesce(jsonb_pretty(jsonb_agg(jsonb_build_object('id', c.id, 'd', c.d) order by c.id)), '[]') into c5 from public.catalog c;

  x := 'Ta sauvegarde de la semaine est en pièces jointes :<br><br>'
    || '📦 <b>commandes.csv</b> : ' || n1 || ' commandes<br>'
    || '👤 <b>clients.csv</b> : ' || n2 || ' comptes<br>'
    || '📧 <b>inscrits.csv</b> : ' || n3 || ' inscrits e-mail<br>'
    || '⭐ <b>avis.csv</b> : ' || n4 || ' avis<br>'
    || '🚚 <b>colis.csv</b> : ' || n6 || ' colis (avec leurs coûts)<br>'
    || '💸 <b>depenses.csv</b> : ' || n7 || ' dépenses<br>'
    || '🏷️ <b>catalogue.json</b> : prix, produits ajoutés et réglages de la boutique<br><br>'
    || 'Les fichiers .csv s’ouvrent dans Excel, Numbers ou Google Sheets. Garde cet e-mail : il contient les coordonnées de tes clients, ne le transfère pas.';
  perform public.mail_send_att(dest, 'Sauvegarde AST Store du ' || to_char(now() at time zone 'Africa/Bamako', 'DD/MM/YYYY'),
    regexp_replace(public.tx_html('Ta sauvegarde de la semaine 💾', x, 'Ouvrir l’espace gérant', 'https://ast-store.com/admin.html'),
      'Tu reçois cet email car tu as passé commande sur ast-store.com\.', 'Sauvegarde automatique envoyée chaque lundi au gérant.'),
    jsonb_build_array(
      jsonb_build_object('filename', 'commandes-' || dj || '.csv', 'content', b64_file(c1)),
      jsonb_build_object('filename', 'clients-' || dj || '.csv', 'content', b64_file(c2)),
      jsonb_build_object('filename', 'inscrits-' || dj || '.csv', 'content', b64_file(c3)),
      jsonb_build_object('filename', 'avis-' || dj || '.csv', 'content', b64_file(c4)),
      jsonb_build_object('filename', 'colis-' || dj || '.csv', 'content', b64_file(c6)),
      jsonb_build_object('filename', 'depenses-' || dj || '.csv', 'content', b64_file(c7)),
      jsonb_build_object('filename', 'catalogue-' || dj || '.json', 'content', replace(encode(convert_to(c5, 'UTF8'), 'base64'), chr(10), ''))));
  return jsonb_build_object('ok', true, 'commandes', n1, 'clients', n2, 'inscrits', n3, 'avis', n4, 'colis', n6, 'depenses', n7);
end $$;
revoke all on function public.backup_send() from public, anon, authenticated;

create or replace function public.backup_now() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return public.backup_send();
end $$;
revoke all on function public.backup_now() from public, anon;
grant execute on function public.backup_now() to authenticated;

do $$ begin perform cron.unschedule('sauvegarde-lundi'); exception when others then null; end $$;
select cron.schedule('sauvegarde-lundi', '10 8 * * 1', 'select public.backup_send()');
