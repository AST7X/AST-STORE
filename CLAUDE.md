# AST Gaming – boutique en ligne

Site statique publié sur GitHub Pages : https://ast7x.github.io/AST-STORE/
Boutique d’accessoires gaming au Mali (souris, claviers, casques, tapis, accessoires manette, cartes cadeaux).
Langue du site et des échanges : **français**.

## Structure
- `index.html` : toute la boutique (CSS et JS inline). Données principales dans le script :
  - `var P=[...]` produits (`id`, `c` catégorie, `n` nom, `d` description, `pr` prix, `cols` coloris avec clé d’image `im`, `sz` tailles)
  - `var PK=[...]` packs, `var OFFRE` / `PROMOS` codes promo, `var SPECS` / `ATTR` fiches techniques, `var IM` / `IMT` chemins d’images
  - Commande via WhatsApp (+223 79 30 38 41), paiement Orange Money, compte client optionnel via Supabase (`config.js`, non versionné ici).
- `css/x3.css` + `js/x3.js` : intro 3D de la souris Attack Shark X3 (section `#x3h` en haut de la boutique, vraies photos `img/x3/*.webp` détourées sur fond transparent, effets CSS 3D) et animations 3D du site (inclinaison des cartes, titres, fenêtres).
  Les points des étiquettes (clics, molette…) sont en % de la photo dans `AP` de `js/x3.js`.
- `img/` photos produits (`img/t/` miniatures, `img/c/` détourées), en WebP.

## Règles
- Pas de build : on édite les fichiers directement, GitHub Pages sert la branche principale.
- Garder le site léger sur mobile (la majorité des clients) et tester en 390 px de large.
- Respecter `prefers-reduced-motion` pour toute nouvelle animation.
- Tester en local : `python3 -m http.server` puis ouvrir http://localhost:8000.

## Mise en ligne
- Après chaque modification de `css/x3.css` ou `js/x3.js`, changer le `?v=` dans `index.html` pour que les téléphones chargent la nouvelle version (GitHub Pages garde les fichiers en cache 10 min).

## Référencement (SEO)
- `<head>` : titre, description, Open Graph, canonical et données structurées de la boutique (`OnlineStore`, Bamako, Mali) en JSON-LD.
- Les fiches produits pour Google (`Product`, prix en FCFA/XOF) sont générées automatiquement à partir de `P` par `seoLD()` : rien à faire quand un produit change.
- `sitemap.xml` liste la page et les photos produits : y ajouter la photo d’un nouveau produit (et mettre à jour `lastmod`).
