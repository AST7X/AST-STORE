# AST Store (ex « AST Gaming ») – boutique en ligne

Site statique publié sur Cloudflare Pages, adresse officielle **https://ast-store.com/** (depuis le 03/12/2026 ; aststore.com était déjà pris). Domaine acheté chez **Namecheap** (compte du client, renouvellement auto), serveurs DNS pointés vers Cloudflare (zone `ast-store.com` sur le compte Cloudflare, plan gratuit), relié au projet Pages « aststore » (domaines personnalisés `ast-store.com` + `www.ast-store.com`), qui se redéploie à chaque push sur main. Les anciennes adresses https://aststore.pages.dev/, https://ast7x.github.io/AST-STORE/ et www.ast-store.com redirigent vers https://ast-store.com/ (script en haut de `index.html` et `admin.html`). Supabase : URL de redirection `https://ast-store.com/**` et `https://www.ast-store.com/**` ajoutées.
Boutique d’accessoires gaming au Mali (souris, claviers, casques, tapis, accessoires manette, cartes cadeaux).
Langue du site et des échanges : **français**.

## Structure
- `index.html` : toute la boutique (CSS et JS inline). Données principales dans le script :
  - `var P=[...]` produits (`id`, `c` catégorie, `n` nom, `d` description, `pr` prix, `cols` coloris avec clé d’image `im`, `sz` tailles)
  - `var PK=[...]` packs, `var OFFRE` / `PROMOS` codes promo, `var SPECS` / `ATTR` fiches techniques, `var IM` / `IMT` chemins d’images
  - Commande via WhatsApp (+223 79 30 38 41), paiement Orange Money, compte client optionnel via Supabase (`config.js` : URL du projet + clé publishable seulement ; tables et règles créées par `outils/supabase-installation.sql`).
- `css/x3.css` + `js/x3.js` : intro 3D de la souris Attack Shark X3 (section `#x3h` en haut de la boutique, vraies photos `img/x3/*.webp` détourées sur fond transparent, effets CSS 3D) et animations 3D du site (inclinaison des cartes, titres, fenêtres).
  Les points des étiquettes (clics, molette…) sont en % de la photo dans `AP` de `js/x3.js`.
- `img/` photos produits (`img/t/` miniatures, `img/c/` détourées), en WebP.

## Règles
- Pas de build : on édite les fichiers directement, Cloudflare Pages (et GitHub Pages pour la redirection) servent la branche principale.
- Garder le site léger sur mobile (la majorité des clients) et tester en 390 px de large.
- Respecter `prefers-reduced-motion` pour toute nouvelle animation.
- Tester en local : `python3 -m http.server` puis ouvrir http://localhost:8000.

## Thème « Studio » (actuel, 30/11/2026)
- `css/studio.css`, chargé en dernier, activé par `data-skin="studio"` sur `<html>`. **Clair au démarrage, toujours** (décision du client 04/12/2026 : ni l'heure ni le réglage du téléphone ne changent rien) ; sombre seulement si le client appuie sur ☾ (choix gardé dans `localStorage` `ast_mode2`="dark", posé par le script du haut). `<meta name="color-scheme">` vaut `only light` (et `color-scheme:only light` dans le CSS) pour empêcher les navigateurs (appli Google, Chrome « thème sombre automatique ») d'assombrir le site eux-mêmes en inversant les photos ; `modeR()` le passe à `dark` en mode sombre.
- Couleurs en variables CSS (`--bg`, `--sf`, `--tx`, `--mut`, `--ac` accent, `--pbg` boutons…) définies pour le clair et le sombre en haut du fichier. Depuis le 01/12/2026 : **noir et blanc** par défaut (`data-tone="nb"` écrit dans le HTML) ; le client peut changer dans le menu « Changer les couleurs » (`togTone()`, liste `TONES` : noir et blanc → argent (pas d'attribut) → bleu nuit `bleu` → vert émeraude `vert`, clé `localStorage` `ast_tone2`). Plus de doré. L'intro X3 (`.x3h`) garde toujours les couleurs du mode clair pour être identique en sombre. Logo : sac de boutique avec point + « ast.store » (`.mk`, `.aw`). Titres en « Inter Tight » (Google Fonts), texte en police système. Aucune rotation, scènes produits éclairées (X3, Dragonfly).
- Avec ce thème, `css/dark.css` n’est pas chargé. Pour revenir à l’ancien thème crème / noir et or : retirer `data-skin="studio" data-mode="dark"` de `<html>`, remplacer le lien `studio.css` + Google Fonts par `css/dark.css`, et remettre la clé `ast_mode` (voir le commit 64881c0).

## Mode sombre (ancien thème), fidélité, contact
- Mode sombre : bouton ☾/☀ en haut (`togMode()`, attribut `data-mode="dark"` sur `<html>`, choix gardé dans `localStorage` `ast_mode`). Le clair reste le mode par défaut.
- `css/dark.css` est **généré** : après un changement de couleurs dans `index.html` ou `css/x3.css`, lancer `python3 outils/gendark.py` (retouches manuelles dans `outils/dark_extra.css`), puis changer son `?v=`.
- Fidélité « AST Club » : `var FID` (1 point / 1 000 FCFA hors livraison, 100 points = 5 000 FCFA). Points calculés depuis les commandes du compte : crédités quand la commande atteint « Commandée chez le fournisseur » (ou plus loin). Côté Supabase, `outils/supabase-fidelite.sql` (colonnes `orders.fid_at` / `orders.fid_pts`, trigger `orders_fid_credit`) note ce crédit une seule fois ; le site les lit (`fa`/`fp` dans `mapOrder`) et, sans ces colonnes, se base sur `tStep()>=2`. Points utilisés notés dans le champ `promo` (« Fidélité : N pts »). Commande annulée ou remboursée = pas de points. Sur téléphone (< 900 px) le bloc « Programme fidélité » (`#club`) est déplacé tout en bas de la boutique (`clubPos()`).
- Section « Tu ne trouves pas ton produit ? » (`askR()`, aussi quand une recherche ne donne rien) : envoie le nom du produit sur WhatsApp.

## Suivi de commande, pages légales, espace gérant
- Page « Suivre ma commande » : vue `#v-suivi` (`openTrk()`, `trkR()`, `trkGo()`), lien direct `https://ast-store.com/#suivi=MG-XXXXXX` (ajouté au message WhatsApp de commande). Étapes déduites du statut de la commande par `tStep()` : « Envoyée sur WhatsApp » → « Paiement confirmé » → « Commandée chez le fournisseur » → « En route vers le Mali » → « Arrivée à Bamako » → « Livrée » (« Annulée » / « Rembours… » = arrêt). Commandes sans compte gardées sur l’appareil dans `localStorage` `mg_gorders`. Date de chaque étape : colonne `orders.steps` (liste `{s, at}`) remplie automatiquement par un trigger Supabase à chaque changement de statut (`outils/supabase-etapes.sql`, renvoyée aussi par `track_order`), affichée par `stDates()`. Dans `admin.html`, bouton « Étape suivante » par commande : enregistre l’étape puis ouvre WhatsApp avec le message prêt pour le client. Plus de remboursement dès « Commandée chez le fournisseur » : bouton client caché, option « Remboursée » retirée dans admin.html, `request_refund` limité aux 2 premières étapes (`outils/supabase-remboursement.sql`).
- Pages légales dans « Infos & aide » (`infoR()`) avec ancres `info-cgv`, `info-ret`, `info-conf`, `info-ml`, liens en bas de page (`openInfo(id)`). Mentions légales à jour le 02/12/2026 (hébergeur Cloudflare Pages, Supabase, Brevo, paiement). RCCM / NIF : « en cours d’immatriculation » tant que `var LEG={rccm:"",nif:""}` est vide (décision du client) ; les remplir quand il les aura.
- `admin.html` (non référencée, non liée) : générateur de message WhatsApp pour prévenir un client + liste des commandes Supabase avec changement d’étape et champ « code de suivi colis » (colonne `orders.tracking`, affichée au client dans « Suivre ma commande » avec lien 17track). Commandes sans compte aussi enregistrées (`user_id` null, règle « invité ») ; suivi par numéro depuis n’importe quel appareil via la fonction `track_order`. Pour qu’un compte gérant voie et modifie toutes les commandes, il faut une règle RLS côté Supabase (à faire par le client, rien n’a été changé dans la base), par exemple :
  `create policy "admin lit" on orders for select using (auth.jwt()->>'email' = 'EMAIL_GERANT');`
  `create policy "admin modifie" on orders for update using (auth.jwt()->>'email' = 'EMAIL_GERANT');`

## Relances email (newsletter)
- Bloc « Reste au courant » (`nlR()`, `#nl`, sous « On le trouve pour toi ») : le visiteur laisse son email sans compte → `rpc/nl_subscribe` (fetch direct, pas besoin de supabase-js). Désinscription : `#stop=JETON` → `nlStop()` → `rpc/nl_unsubscribe`.
- Côté Supabase : `outils/supabase-relances.sql` (table `newsletter`, email de bienvenue, `nl_weekly()` lancée chaque jour à 10 h par pg_cron : chaque inscrit reçoit 1 email tous les 7 jours, 4 thèmes à tour de rôle selon `sent_count`, max 280/jour). Envoi par l’API Brevo via pg_net ; clé et expéditeur dans le Vault (`brevo_api_key`, `nl_sender`), jamais dans le dépôt. Images des emails : `img/mail/*.jpg`. Pour changer les textes, modifier `nl_weekly()` et relancer le fichier.

## Mise en ligne
- **Décision du client (04/12/2026) : chaque changement demandé est mis en ligne tout de suite, sans redemander.** Après avoir testé : commit sur la branche de travail, push de la branche, puis fusion dans `main` et `git push origin HEAD:main` (Cloudflare Pages redéploie en 1 à 2 min). Si `main` a avancé : `git fetch origin main && git merge --no-edit FETCH_HEAD` avant de pousser, jamais de force-push.
- Après chaque modification de `css/x3.css`, `css/dark.css` ou `js/x3.js`, changer le `?v=` dans `index.html` pour que les téléphones chargent la nouvelle version (GitHub Pages garde les fichiers en cache 10 min).

## Référencement (SEO)
- Référencement local (04/12/2026) : pages catégories `boutique/<nom>.html` (souris-gaming-bamako, clavier-gaming-mali, casque-gaming-bamako, tapis-de-souris-bamako, accessoires-manette-ps5-mali, carte-playstation-mali) générées par `outils/genseo.py` (lancé aussi par `genliens.py`, met à jour `sitemap.xml`), liées en bas de la boutique. Textes par catégorie dans `CAT` du script : rien d'inventé sur les produits.
- `<head>` : titre, description, Open Graph, canonical et données structurées de la boutique (`OnlineStore`, Bamako, Mali) en JSON-LD.
- Les fiches produits pour Google (`Product`, prix en FCFA/XOF) sont générées automatiquement à partir de `P` par `seoLD()` : rien à faire quand un produit change.
- `sitemap.xml` liste la page et les photos produits : y ajouter la photo d’un nouveau produit (et mettre à jour `lastmod`).

## Fiche produit (02/12/2026)
- Ordre : photo, nom, note moyenne (`rvLine`), coloris, **disponibilité** (`avH` : en stock / plus que N / sur commande avec dates / épuisé + « préviens-moi » WhatsApp), caractéristiques, avis clients (`rvH`), « Produits similaires » (même catégorie, prix proche) et « Va bien avec » (`CMP` : catégories complémentaires), barre prix + panier collée en bas. Sur ordinateur (≥ 900 px) la fiche passe en deux colonnes, photo fixe à gauche.
- Stock à Bamako : `var STOCK={id:quantité}` dans `index.html` (ex. `{2:3}`) ; « Plus que N en stock » à 3 ou moins. L’ancien `ENSTOCK` / `EN_STOCK` marche toujours (= en stock sans quantité).
- **Prix et stock modifiables par le client dans `admin.html`** (rubrique « 🏷️ Prix et stock », 04/12/2026) : table Supabase `catalog` (`id`, `d` = `{pr, sp:[prix par taille], stock, out, co:[coloris épuisés]}`, `outils/supabase-catalogue.sql`, déjà lancé). Le site la lit au démarrage (`catLoad()` / `catApply()`, copie dans `localStorage` `ast_cat`) et remplace les valeurs de `P` / `STOCK`. La liste des produits de admin.html est lue dans `index.html` (de `var SZ1=` à la fin de `var P=[...]`) : garder ce bloc d'un seul tenant. Les pages `p/` et `boutique/` gardent les prix du code (relancer `genliens.py` si on veut les aligner).
- Avis clients : **uniquement de vrais avis**, jamais d’avis inventés. Table `reviews` créée par `outils/supabase-avis.sql` ; le client dépose via `rpc/review_add` (avec ou sans compte, « Achat vérifié » si son compte a une commande payée de ce produit, 1 avis par compte et par produit). Un avis reste « en attente » jusqu’à « Publier » dans `admin.html` (rubrique « Avis clients », réponse de la boutique possible). Les étoiles s’affichent aussi sur les cartes produits. Quand une commande est « Livrée », la page « Suivre ma commande » propose « Noter » pour chaque produit.

## WhatsApp flottant et statistiques (02/12/2026)
- Bouton rond WhatsApp `#waf` (`wafUp()`, styles en bas de `css/studio.css`) : caché pendant l’intro X3 et dans le panier, message prérempli selon la page, petite étiquette « Une question ? » une fois par visite.
- Vues produits / visites : `pvAdd(id)` (0 = visite du site, une fois par session) → `rpc/pv_add`. SQL : `outils/supabase-stats.sql` (table `product_views` par jour, `pv_stats` et `pv_days` réservées à `is_admin()`).
- `admin.html` rubrique « Statistiques » : période, chiffre d’affaires (commandes payées = statut après « Envoyée sur WhatsApp », hors annulées/remboursées), panier moyen, attente de paiement, visites, courbe des ventes, produits les plus commandés (lu dans le texte des `items`) et les plus vus.

## Panier et paiement (02/12/2026)
- Vue `#v-cart` en 3 étapes numérotées (`.ckh`/`.ckn`) : 1 Mon panier, 2 Livraison (✓ quand l’adresse est complète, `#ckn2.ok`), 3 Paiement. Sur ordinateur (≥ 900 px) : panier + livraison à gauche, paiement à droite (`.ckg`). Livraison et paiement cachés quand le panier est vide (`ckShow()`).
- Bloc Orange Money `#paybox` rendu par `payR(total, tp, ok)` à chaque `render()` : montant à envoyer, numéro + bouton « Copier », 4 étapes, lien « Déjà payé ? Envoyer la preuve ». Bouton final « Commander sur WhatsApp » (`.cta`, icône `WAI`) sous le paiement. Styles en bas de `css/studio.css`.
- Livraison guidée : champs avec intitulés (`.fld`, ids `f-adr`, `f-nom`, `f-tel`), ✓ vert quand un champ est bon, encadré « Où doit-on te livrer ? / Encore N informations » (`shipChk()`). Si le client appuie sur « Commander » sans tout remplir : message « Il manque : … » (`shipMiss()`) et `shipGo()` amène au champ manquant (bordure rouge). « Complète ton setup » (`#sug`) est tout en bas du panier.

## Packs et carnet d'adresses (02/12/2026)
- Packs (`packsR()`) : en-tête avec 3 atouts (`PKP`), cartes `.pkc.pk2` dans une grille `.pkgr` (1 colonne téléphone, 2 dès 760 px, 3 dès 1180 px ; `#v-pack` reçoit `display:block` de `tab()`, d'où la grille intérieure). Photos en tuiles arrondies (`.pkv`), liste du contenu (`.pki`), couleur du clavier, bouton « Ajouter le pack au panier » + bouton rond Partager (`.pksh`). Apparition en fondu au défilement (`pkObs()`, une seule fois par pack). Styles en bas de `css/studio.css`.
- Carnet d'adresses : `var adrs=[{id,lb,ville,adr,tel,nom,note}]` (max 6). Invité : gardé sur l'appareil dans `mg_guest.adrs` (fusionné dans le compte à la connexion) ; compte Supabase : colonne `user_data.adrs` (`outils/supabase-adresses.sql`, déjà lancé). Dans « Livraison » : cartes « Mes adresses » (`#adrl`, `adrUse()` / `adrNew()`) et encadré « Enregistrer cette adresse ? » avec étiquette Maison / Bureau / Famille / Autre (`#adrsv`, `adrSave()`), rendus par `adrR()` depuis `shipChk()`. La première adresse est enregistrée toute seule (« Maison ») à la première commande ; quand le formulaire est vide, la première adresse le remplit (`adrFill()`). Liste + « Retirer » dans Mon compte (`adrsH()`).

## Liens produits et Wave (02/12/2026)
- Chaque produit a son lien : `https://ast-store.com/p/<nom>` (pages `p/*.html` + images d'aperçu `img/og/*.jpg` 1200×630, photo + nom + prix, pour WhatsApp / Facebook / TikTok). La page renvoie vers la boutique `/#p=ID`, qui ouvre la fiche (`hashR()`) ; ouvrir une fiche met `#p=ID` dans l'adresse. Le bouton « Partager » d'un produit (`shrP`) envoie ce lien (table `var PL` id → nom, écrite par le script).
- **Après un changement de produit, de prix ou de photo : `python3 outils/genliens.py`** (régénère pages, images et `PL`), puis ajouter les nouvelles pages dans `sitemap.xml`.
- Paiement : Orange Money reste le principal (« Recommandé »), Wave en second choix dans le bloc paiement (`PAYS`, `pay`, `setPay()`, clé `localStorage` `ast_pay`). Le numéro Wave est dans `var WAVE="..."` (même numéro que Orange Money, 79 30 38 41) : vide = Wave caché partout. Penser à relancer `outils/genliens.py` si on le change.

## Tapis de souris et alerte commande (04/12/2026)
- Tapis : prix selon la taille, de 13 000 à 24 000 FCFA (4e valeur de chaque taille dans `SZ1`/`SZX`/`SZD`, listes triées du plus petit au plus grand, plus de `pr` sur les produits 6, 9, 10). Le prix est affiché dans la liste des tailles.
- Alerte du gérant à chaque nouvelle commande : trigger `orders_alert` (`outils/supabase-alerte.sql`, déjà lancé) → notification sur l'appli **ntfy** (canal secret `ntfy_topic` dans le Vault) et, si la clé Brevo est ajoutée, email (`alerte_email` ou `nl_sender`). Ni téléphone ni adresse du client dans le message. `admin.html` ouvert vérifie aussi toutes les 45 s (son + notification + titre de l'onglet, `watchNew()`).
- Le Vault ne contient pas encore `brevo_api_key` / `nl_sender` : les emails (newsletter, alerte) ne partent pas tant que le client ne les a pas ajoutés.
- `sw.js` : service worker minimal sans cache (le site le demandait, il manquait).

## Paniers abandonnés (02/12/2026)
- Le site enregistre le panier dès qu'il contient des produits **et** un téléphone (`cartSync()` appelée par `render()`, 2,5 s après le dernier changement) → `rpc/cart_save` (clé aléatoire par appareil `localStorage` `ast_ck`). Panier vidé = ligne effacée ; commande envoyée = `cart_done` (`placeOrder()`).
- `admin.html` rubrique « 🛒 Paniers abandonnés » (`ckLoad()`, `cart_list` réservé à `is_admin()`) : nom, téléphone, contenu, total, « Relancer sur WhatsApp » (message prêt `ckMsg()`, note « relancé » via `cart_mark`) et « Retirer ».
- SQL : `outils/supabase-paniers.sql` (table `carts`, paniers effacés après 60 jours). Mention ajoutée dans Confidentialité.

## Parrainage (02/12/2026)
- « Invite un ami : 1 000 FCFA pour toi et pour lui » (montant baissé de 2 000 à 1 000 par le client) (`var REF={val:1000,min:2000,days:10}`, `refSt`, `refH()` dans Mon compte, `refLoad()` / `refClaim()` / `refIn()`). Lien `https://ast-store.com/#ref=CODE` (gardé dans `localStorage` `ast_ref` jusqu'à la connexion) ou code tapé dans Mon compte avant la 1re commande.
- L’ami : 1 000 FCFA sur une commande (« Parrainage bienvenue : −1 000 FCFA » dans `promo`). Le parrain : 1 000 FCFA, une seule fois par ami, quand l’ami a une commande payée OU est actif 10 jours différents sur au moins 30 jours (`referrals.seen_days`, compté par `ref_my`), utilisés dans le panier (« Crédit parrainage : −N FCFA »). Compte requis pour les deux.
- **Règle du client** : parrainage et points fidélité ne s'appliquent que s'il reste au moins `REF.min` (2 000 FCFA) de produits à payer après réduction, hors cartes cadeaux (`room` dans `render()`).
- SQL : `outils/supabase-parrainage.sql` (tables `ref_codes`, `referrals`, fonctions `ref_my`, `ref_claim`, `ref_list` gérant ; déjà lancé le 02/12). Anti-abus : pas soi-même, pas à deux sens, pas un compte qui a déjà commandé, max 10 filleuls/jour/parrain. `admin.html` rubrique « 🎁 Parrainages » (`rfLoad()`).

## Images des catégories (02/12/2026)
- Tuiles catégories (`landR()`) et boutons raccourcis `#qn` : `img/cat/<catégorie>.webp` (640×480) et `img/cat/<catégorie>-s.webp` (112×112). Vraies photos détourées (R1 noire, K61 noir, tapis topographique, V9 noir, housse manette noire, carte PlayStation), produit droit sur un panneau clair identique dans tous les thèmes. Styles en bas de `css/studio.css`.

## Compatibilité des produits (02/12/2026)
- Bloc « Compatible avec » sur la fiche produit (`cpH(x)`, entre la disponibilité et les caractéristiques) : badges sobres (`.cpb`, icônes SVG `CPI`, styles en bas de `css/studio.css`), « Pas de … » en pointillés pour ce qui ne marche pas, petite précision dessous.
- Données : `var CPT={id:{ok:[clés],no:[textes],n:"précision"}}`, libellés dans `CPK`. **Ne mettre que ce que le fabricant confirme** (vérifié sur les fiches fabricants le 02/12). Un nouveau produit sans entrée dans `CPT` n'affiche simplement pas le bloc.
- La recherche trouve aussi les produits par compatibilité (« ps5 », « mac », « android »…) grâce à `cpTx()`.

## Questions fréquentes (03/12/2026)
- Vue `#v-faq` (`faqR()` rendue à la 1re ouverture par `openFaq()`, recherche `faqF()`), lien direct `https://ast-store.com/#faq`, dans le menu ☰ (« QUESTIONS FRÉQUENTES ») et en bas de page. Questions par thème dans `G` de `faqR()` ; chiffres repris des variables (`DELAI`, `FRAIS`, `FREE`, `OFFRE`, `PROMOS`, `REF`, `FID`, `WAVE`). Styles `.fq*` en bas de `css/studio.css`.
- Garantie : pas encore de question, durée non décidée par le client (ne pas inventer).

## Téléphone, intro X3, connexion (03/12/2026)
- Intro X3 : la vidéo montre la **vraie X3 blanche unie** (`img/x3/x3wp.webp`, photo fournisseur envoyée par le client le 03/12, détourée et calée sur les points `AP` ; une version recoloriée avait été refusée), plus de changement de coloris pendant la vidéo, **1,5 s par étape** (`DUR`, dernier écran « Choisis ta couleur » 12 s), les 7 coloris du produit au dernier écran (`COLS` de `js/x3.js`, même ordre que `cols` du produit 2 ; photos intro `img/x3/x3kp`, `x3wp`, `x3vp` détourées depuis les captures fournisseur, pastilles rayées = « motifs »). Ouverture « cinéma » raccourcie (~1 s).
- iPhone : pas de flou, `drop-shadow`, `backdrop-filter` ni 3D sur écran tactile (bloc en bas de `css/studio.css`) ; le passage clair/sombre et le changement de couleurs font un fondu de toute la page (`mFade()`), plus de transitions de couleur élément par élément (restaient bloquées sur Safari). Le grand titre de l'accueil n'a plus l'effet lettre par lettre.
- Connexion : session Supabase gardée sur l'appareil (`persistSession`). En venant d'une ancienne adresse (aststore.pages.dev, github.io, www) le script du haut transmet la session par `#rt=` (retiré de l'adresse aussitôt, `__rt` → `refreshSession`). Limites : les navigateurs intégrés (WhatsApp, Instagram, TikTok) ont leur propre mémoire, et Safari efface les données d'un site non ouvert depuis 7 jours (sauf site ajouté à l'écran d'accueil).
