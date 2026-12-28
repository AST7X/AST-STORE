#!/usr/bin/env python3
"""Pages de référencement local : une page par catégorie (boutique/<nom>.html).

https://ast-store.com/boutique/souris-gaming-bamako, …/clavier-gaming-mali, etc.
Vrai contenu lisible par Google (titre, texte, produits avec prix, livraison, paiement),
liens vers la fiche produit dans la boutique (/#p=ID).

À relancer après un changement de produit ou de prix (outils/genliens.py le lance aussi) :
    python3 outils/genseo.py
Met aussi à jour sitemap.xml (lignes des pages boutique/).
"""
import datetime, html, json, os, re, subprocess, urllib.parse

SITE = "https://ast-store.com"
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(R, "index.html"), encoding="utf-8").read()

def bloc(debut, fin="\n];"):
    i = SRC.index(debut); j = SRC.index(fin, i) + len(fin)
    return SRC[i:j]
js = "\n".join([
    re.search(r"^var IM=\{.*?\};", SRC, re.M).group(0),
    re.search(r"^var IMT=\{.*?\};", SRC, re.M).group(0),
    re.search(r"^var SZ1=.*$", SRC, re.M).group(0),
    re.search(r"^var SZX=.*$", SRC, re.M).group(0),
    re.search(r"^var SZD=.*$", SRC, re.M).group(0),
    re.search(r"^function szp\(a\).*$", SRC, re.M).group(0),
    bloc("var P=["),
    "console.log(JSON.stringify(P.map(function(x){var ps=x.pr!=null?[x.pr]:x.sz?x.sz.map(szp):x.cols.map(function(c){return c.p});"
    "return {id:x.id,n:x.n,d:x.d,c:x.c,dg:!!x.dg,out:!!x.out,min:Math.min.apply(0,ps),max:Math.max.apply(0,ps),"
    "im:IM[x.cols[0].im],t:IMT[x.cols[0].im],cols:x.cols.map(function(c){return c.n})}})))",
])
P = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
ATTR = {int(k): v for k, v in re.findall(r'(\d+):"([^"]*)"', re.search(r"^var ATTR=\{(.*?)\};", SRC, re.M).group(1))}
def var(n, d=""):
    m = re.search(r'^var ' + n + r'=("?)([^";]*)\1;', SRC, re.M); return m.group(2) if m else d
DELAI = var("DELAI", "3 à 4 semaines"); FREE = int(var("FREE", "75000"))
FR = re.search(r"^var FRAIS=\{1:(\d+)", SRC, re.M); FRAIS = int(FR.group(1)) if FR else 3000
WAVE = var("WAVE")
PAYE = "Orange Money" + (" ou Wave" if WAVE else "")

def fcfa(n): return f"{n:,}".replace(",", " ") + " FCFA"
e = lambda v: html.escape(str(v), quote=True)

# Produits retirés du site par le client (admin.html) : pas dans les pages Google
RET = set(json.load(open(os.path.join(R, "outils", "retires.json"))))

# Catégories : adresse, titres, texte (honnête : rien d'inventé sur les produits)
CAT = [
 ("souris", "souris-gaming-bamako", "Souris gaming à Bamako", "Souris gaming au Mali",
  "Souris gaming sans fil et légères à Bamako : Attack Shark X3 et X11. Prix en FCFA, livraison à Bamako, paiement " + PAYE + ".",
  ["Des souris gaming sans fil choisies pour le jeu compétitif : légères, précises et avec une bonne autonomie. "
   "Toutes les souris de la boutique ont un vrai capteur gaming (PAW3395 sur la X3) et se connectent en 2.4G sans fil.",
   "Tu commandes en ligne ou sur WhatsApp, tu paies par " + PAYE + ", et on te livre à Bamako."]),
 ("clavier", "clavier-gaming-mali", "Claviers gaming à Bamako", "Clavier gaming au Mali",
  "Claviers gaming mécaniques et magnétiques (Rapid Trigger) à Bamako : Attack Shark 68HE, MAD 60 HE, K61. Livraison à Bamako.",
  ["Claviers mécaniques et claviers magnétiques à effet Hall (Rapid Trigger) pour jouer plus vite à Valorant, CS2 ou Fortnite. "
   "Formats compacts 60 % et 65 % pour garder de la place pour la souris.",
   "Chaque clavier est présenté avec ses coloris et son prix en FCFA. Commande en ligne, paiement " + PAYE + ", livraison à Bamako."]),
 ("casque", "casque-gaming-bamako", "Casques et écouteurs gaming à Bamako", "Casque gaming au Mali",
  "Casques gaming sans fil et filaires, écouteurs intra-auriculaires à Bamako : MCHOSE V9 Pro, TANGZU Wan’er SG. Prix en FCFA, livraison à Bamako.",
  ["Casques gaming avec micro pour jouer et discuter avec ton équipe, et écouteurs Hi-Fi pour le jeu sur téléphone ou console.",
   "Commande en ligne, livraison à Bamako, paiement " + PAYE + "."]),
 ("tapis", "tapis-de-souris-bamako", "Tapis de souris gaming à Bamako", "Tapis de souris au Mali",
  "Tapis de souris gaming à Bamako, plusieurs tailles et épaisseurs : X-Raypad Equate Plus V2, ATK Dragon japonais, tapis topographique. Dès 13 000 FCFA.",
  ["Grands tapis de bureau et tapis gaming en plusieurs tailles et épaisseurs. Le prix dépend de la taille choisie : plus le tapis est grand ou épais, plus il coûte.",
   "Livraison à Bamako, paiement " + PAYE + "."]),
 ("ecran", "ecran-gaming-bamako", "Écrans gaming à Bamako", "Écran gaming au Mali",
  "Écran PC gaming KTC 24 pouces, Full HD, 144 Hz, dalle IPS, à Bamako. Prix en FCFA, commande sur WhatsApp, livraison à Bamako, paiement " + PAYE + ".",
  ["Un écran gaming 24 pouces Full HD 144 Hz à dalle IPS (image fluide, belles couleurs, nette même vue de côté) pour compléter ton setup PC, livré avec son pied.",
   "Une question avant de commander ? Écris-nous sur WhatsApp. Paiement " + PAYE + ", livraison à Bamako."]),
 ("manette", "accessoires-manette-ps5-mali", "Accessoires manette PS5 au Mali", "Accessoires manette au Mali",
  "Accessoires pour manette PS5 au Mali : rehausseurs de joysticks, anneaux de précision, housses en silicone. Petits prix en FCFA, livraison à Bamako.",
  ["Des accessoires pour améliorer ta prise en main et ta précision à la manette : les Contrôle Freak (rehausseurs de joysticks) seuls, ou le Pack Manette PS5 avec la housse en silicone, les Contrôle Freak et les anneaux Precision Ring.",
   "Parfait en complément d’une commande ou en cadeau. Paiement " + PAYE + ", livraison à Bamako."]),
 ("cartes", "carte-playstation-mali", "Cartes PlayStation, V-Bucks et cadeaux au Mali", "Cartes cadeaux au Mali",
  "Cartes PlayStation Store, V-Bucks Fortnite, Apple et Google Play au Mali, payées par " + PAYE + ". Code numérique envoyé sur WhatsApp.",
  ["Cartes cadeaux numériques pour recharger ton compte PlayStation, acheter des V-Bucks sur Fortnite ou payer sur l’App Store et Google Play.",
   "Tu paies par " + PAYE + " depuis le Mali et le code t’est envoyé sur WhatsApp : pas de livraison à attendre."]),
]

# Bouton du bas : ouvre la boutique directement au bon rayon (/#rayon=…), jamais en haut de l'accueil
CHOIX = {"souris": "Choisir ma souris", "clavier": "Choisir mon clavier", "casque": "Choisir mon casque",
         "tapis": "Choisir mon tapis", "ecran": "Choisir mon écran", "manette": "Choisir mes accessoires", "cartes": "Choisir ma carte"}

PAGE = """<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
<link rel="canonical" href="{url}">
<meta name="robots" content="index, follow, max-image-preview:large">
<meta name="geo.region" content="ML"><meta name="geo.placename" content="Bamako">
<meta property="og:type" content="website"><meta property="og:site_name" content="AST Store"><meta property="og:locale" content="fr_FR">
<meta property="og:title" content="{title}"><meta property="og:description" content="{desc}"><meta property="og:url" content="{url}">
<meta property="og:image" content="{ogimg}"><meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#ffffff"><link rel="icon" href="/icon-192.png?v=4" type="image/png">
<script type="application/ld+json">{ld}</script>
<style>
*{{box-sizing:border-box}}body{{margin:0;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;background:#fff;color:#111;line-height:1.5}}
a{{color:inherit}}.w{{max-width:1040px;margin:0 auto;padding:0 18px}}
header{{border-bottom:1px solid #eee}}header .w{{display:flex;align-items:center;justify-content:space-between;height:60px}}
.lg{{font-weight:800;font-size:1.15rem;text-decoration:none;letter-spacing:-.02em}}.hb{{font-size:.9rem;font-weight:600;text-decoration:none;padding:9px 16px;border-radius:999px;background:#111;color:#fff}}
.bc{{font-size:.82rem;color:#777;margin:18px 0 0}}.bc a{{text-decoration:none}}
h1{{font-size:clamp(1.7rem,6vw,2.6rem);line-height:1.1;letter-spacing:-.03em;margin:10px 0 12px}}
.in p{{color:#444;max-width:720px;margin:0 0 10px}}
.pts{{display:flex;flex-wrap:wrap;gap:8px;margin:16px 0 6px;padding:0;list-style:none}}.pts li{{font-size:.85rem;padding:7px 12px;border:1px solid #e5e5e5;border-radius:999px;background:#fafafa}}
.g{{display:grid;grid-template-columns:repeat(2,1fr);gap:12px;margin:22px 0 8px}}@media(min-width:720px){{.g{{grid-template-columns:repeat(3,1fr)}}}}@media(min-width:1000px){{.g{{grid-template-columns:repeat(4,1fr)}}}}
.c{{display:flex;flex-direction:column;border:1px solid #eee;border-radius:18px;overflow:hidden;text-decoration:none;background:#fff}}
.c img{{width:100%;height:auto;aspect-ratio:1/1;object-fit:cover;background:#f5f5f7;display:block}}
.c div{{padding:10px 12px 14px;display:flex;flex-direction:column;gap:3px;flex:1}}.c h2{{font-size:.98rem;margin:0;line-height:1.25}}
.c small{{color:#777;font-size:.78rem}}.c b{{margin-top:auto;padding-top:6px;font-size:1.05rem}}.go{{margin-top:8px;padding:11px 10px;border-radius:999px;background:#111;color:#fff;text-align:center;font-weight:600;font-size:.92rem}}.c:active .go{{opacity:.75}}
h3{{font-size:1.2rem;margin:34px 0 10px;letter-spacing:-.02em}}
.info{{display:grid;gap:10px}}@media(min-width:720px){{.info{{grid-template-columns:repeat(3,1fr)}}}}
.info div{{border:1px solid #eee;border-radius:16px;padding:14px 16px;background:#fafafa}}.info b{{display:block;margin-bottom:4px}}.info p{{margin:0;color:#555;font-size:.92rem}}
.cta{{display:flex;flex-wrap:wrap;gap:10px;margin:26px 0}}.cta a{{flex:1 1 220px;text-align:center;padding:14px 18px;border-radius:999px;font-weight:600;text-decoration:none;background:#111;color:#fff}}.cta a.wa{{background:#25d366;color:#fff}}
.ot{{display:flex;flex-wrap:wrap;gap:8px;padding:0;list-style:none}}.ot a{{display:block;padding:8px 14px;border-radius:999px;border:1px solid #ddd;text-decoration:none;font-size:.9rem}}
footer{{margin-top:40px;border-top:1px solid #eee;padding:22px 0 40px;font-size:.8rem;color:#777}}
</style>
</head><body>
<header><div class="w"><a class="lg" href="/">ast.store</a><a class="hb" href="/">Voir la boutique</a></div></header>
<main class="w">
<nav class="bc" aria-label="Fil d’Ariane"><a href="/">AST Store</a> › {h1s}</nav>
<h1>{h1}</h1>
<div class="in">{intro}</div>
<ul class="pts"><li>{livt}</li>{freeli}<li>📱 Paiement {paye}</li><li>💬 Commande sur WhatsApp</li></ul>
<div class="g">{cards}</div>
<h3>Commande et livraison</h3>
<div class="info">
<div><b>Livraison</b><p>{liv}</p></div>
<div><b>Paiement</b><p>Par {paye} sur le +223 79 30 38 41, avec le montant indiqué au moment de la commande.</p></div>
<div><b>Suivi</b><p>Chaque commande a un numéro : tu suis chaque étape sur la page « Suivre ma commande » de la boutique.</p></div>
</div>
<div class="cta"><a href="/#rayon={c}">{choix}</a><a class="wa" href="https://wa.me/22379303841?text={wtxt}" rel="noopener">Une question sur WhatsApp</a></div>
<h3>Autres catégories</h3>
<ul class="ot">{others}</ul>
</main>
<footer><div class="w">© AST Store · boutique en ligne d’accessoires gaming au Mali · Bamako · WhatsApp +223 79 30 38 41</div></footer>
<script src="/config.js"></script><script src="/js/rayon.js?v=20261228a" defer></script>
</body></html>
"""

os.makedirs(os.path.join(R, "boutique"), exist_ok=True)
pages = []
for c, slug, h1, h1s, desc, intro in CAT:
    L = [x for x in P if x["c"] == c and x["id"] not in RET]
    if not L: continue
    url = f"{SITE}/boutique/{slug}"
    cards = ""
    for x in L:
        prix = ("Dès " if x["max"] > x["min"] else "") + fcfa(x["min"])
        sub = ATTR.get(x["id"], x["d"])
        cards += (f'<a class="c" data-id="{x["id"]}" data-pr="{x["min"] if x["max"] == x["min"] else 0}" href="/#p={x["id"]}"><img src="/{e(x["im"])}" alt="{e(x["n"])}" loading="lazy" decoding="async" width="300" height="300">'
                  f'<div><h2>{e(x["n"])}</h2><small>{e(sub)}</small>'
                  + (f'<small>{len(x["cols"])} coloris</small>' if len(x["cols"]) > 1 else "")
                  + f'<b>{"Épuisé" if x["out"] else e(prix)}</b><span class="go">{"Voir" if x["out"] else "Commander"}</span></div></a>')
    liv = (("Code envoyé sur WhatsApp juste après le paiement, aucun frais de livraison."
            if c == "cartes" else
            f"À Bamako seulement, en {DELAI}. Livraison : {fcfa(FRAIS)}{(", offerte dès "+fcfa(FREE)+" d’achat") if FREE else ""}. Les produits en stock à Bamako partent tout de suite."))
    items = [{"@type": "ListItem", "position": i + 1, "url": f"{SITE}/#p={x['id']}", "item": {
        "@type": "Product", "name": x["n"], "description": x["d"], "image": f"{SITE}/{x['im']}", "sku": f"AST-{x['id']}",
        "offers": ({"@type": "AggregateOffer", "lowPrice": x["min"], "highPrice": x["max"], "priceCurrency": "XOF"} if x["max"] > x["min"]
                   else {"@type": "Offer", "price": x["min"], "priceCurrency": "XOF"}) | {
            "availability": "https://schema.org/" + ("OutOfStock" if x["out"] else "InStock"), "url": f"{SITE}/#p={x['id']}"}}}
        for i, x in enumerate(L)]
    ld = {"@context": "https://schema.org", "@graph": [
        {"@type": "CollectionPage", "@id": url, "url": url, "name": h1, "description": desc, "inLanguage": "fr",
         "isPartOf": {"@id": SITE + "/#site"}, "about": {"@id": SITE + "/#boutique"}},
        {"@type": "BreadcrumbList", "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "AST Store", "item": SITE + "/"},
            {"@type": "ListItem", "position": 2, "name": h1s, "item": url}]},
        {"@type": "ItemList", "name": h1, "itemListElement": items}]}
    others = "".join(f'<li><a href="/boutique/{s2}">{e(t2)}</a></li>' for c2, s2, t2, *_ in CAT if c2 != c)
    out = PAGE.format(c=c, choix=e(CHOIX[c]),
                      title=e(f"{h1} – prix en FCFA | AST Store"), desc=e(desc), url=url, h1=e(h1), h1s=e(h1s),
                      intro="".join(f"<p>{e(p)}</p>" for p in intro), livt=("⚡ Code envoyé sur WhatsApp partout au Mali" if c == "cartes" else "🚚 Livraison à Bamako"), freeli=(f"<li>📦 Offerte dès {e(fcfa(FREE))}</li>" if FREE else ""), paye=e(PAYE), cards=cards, liv=e(liv),
                      wtxt=urllib.parse.quote("Bonjour, j’ai une question sur : " + h1s),
                      others=others, ogimg=f"{SITE}/og-image.png",
                      ld=json.dumps(ld, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/"))
    open(os.path.join(R, "boutique", slug + ".html"), "w", encoding="utf-8").write(out)
    pages.append(slug)

# sitemap.xml : remplace les lignes des pages boutique/
sm_p = os.path.join(R, "sitemap.xml"); sm = open(sm_p, encoding="utf-8").read()
sm = re.sub(r"\s*<url>\s*<loc>https://ast-store\.com/boutique/[^<]*</loc>.*?</url>", "", sm, flags=re.S)
today = datetime.date.today().isoformat()
add = "".join(f"\n  <url>\n    <loc>{SITE}/boutique/{s}</loc>\n    <lastmod>{today}</lastmod>\n    <changefreq>weekly</changefreq>\n    <priority>0.8</priority>\n  </url>" for s in pages)
sm = sm.replace("\n</urlset>", add + "\n</urlset>")
open(sm_p, "w", encoding="utf-8").write(sm)
print(len(pages), "pages dans boutique/ :", ", ".join(pages))
