#!/usr/bin/env python3
"""Crée une page par produit (p/<nom>.html) + son image d'aperçu (img/og/<nom>.jpg).

Le lien https://ast-store.com/p/<nom> montre dans WhatsApp, Facebook, TikTok…
la photo, le nom et le prix du produit, puis ouvre la fiche dans la boutique (#p=ID).

À relancer après un changement de produit, de prix ou de photo :
    python3 outils/genliens.py
(Nécessite Node.js et Pillow.) Relance aussi outils/genseo.py (pages boutique/ + sitemap).
"""
import html, json, os, re, subprocess, unicodedata, urllib.parse
from PIL import Image, ImageDraw, ImageFont

SITE = "https://ast-store.com"
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(R, "index.html"), encoding="utf-8").read()

# Données du site (IM, tailles, P) lues directement dans index.html
def bloc(debut, fin="\n];"):
    i = SRC.index(debut); j = SRC.index(fin, i) + len(fin)
    return SRC[i:j]
js = "\n".join([
    re.search(r"^var IM=\{.*?\};", SRC, re.M).group(0),
    re.search(r"^var SZ1=.*$", SRC, re.M).group(0),
    re.search(r"^var SZX=.*$", SRC, re.M).group(0),
    re.search(r"^var SZD=.*$", SRC, re.M).group(0),
    re.search(r"^function szp\(a\).*$", SRC, re.M).group(0),
    bloc("var P=["),
    "console.log(JSON.stringify(P.map(function(x){var ps=x.pr!=null?[x.pr]:x.sz?x.sz.map(szp):x.cols.map(function(c){return c.p});"
    "return {id:x.id,n:x.n,d:x.d,c:x.c,dg:!!x.dg,min:Math.min.apply(0,ps),var:!!(x.pr==null&&new Set(ps).size>1),"
    "im:IM[x.cols[0].im],cols:x.cols.map(function(c){return c.n})}})))",
])
WAVE = (re.search(r'^var WAVE="(\d*)"', SRC, re.M) or [None, ""])[1]
P = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)

def slug(s):
    s = unicodedata.normalize("NFKD", s.replace("’", "")).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")
def fcfa(n): return f"{n:,}".replace(",", " ") + " FCFA"

FT = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
def font(w, s):
    try: return ImageFont.truetype(FT.format(w), s)
    except OSError: return ImageFont.load_default()

def wrap(d, txt, f, w):
    lines, cur = [], ""
    for m in txt.split():
        t = (cur + " " + m).strip()
        if d.textlength(t, font=f) <= w or not cur: cur = t
        else: lines.append(cur); cur = m
    return lines + [cur]

def og(x, out):
    W, H = 1200, 630
    im = Image.new("RGB", (W, H), "#f5f5f7"); d = ImageDraw.Draw(im)
    d.rounded_rectangle((30, 30, 600, 600), 36, fill="#ffffff")
    ph = Image.open(os.path.join(R, x["im"])).convert("RGBA"); ph.thumbnail((500, 500), Image.LANCZOS)
    im.paste(ph, (315 - ph.width // 2, 315 - ph.height // 2), ph)
    X = 660
    d.text((X, 70), "ast.store", font=font("SemiBold", 30), fill="#6e6e73")
    f = font("Bold", 58); y = 150
    for l in wrap(d, x["n"], f, 500)[:3]:
        d.text((X, y), l, font=f, fill="#111111"); y += 70
    y += 18
    d.text((X, y), ("Dès " if x["var"] else "") + fcfa(x["min"]), font=font("Bold", 46), fill="#111111"); y += 72
    sub = "Code envoyé sur WhatsApp" if x["dg"] else "Livraison à Bamako"
    d.text((X, y), sub, font=font("Medium", 30), fill="#6e6e73")
    d.rounded_rectangle((X, 500, X + 360, 568), 34, fill="#111111")
    d.text((X + 180, 534), "Commander", font=font("SemiBold", 30), fill="#ffffff", anchor="mm")
    im.save(out, "JPEG", quality=82, optimize=True, progressive=True)

PAGE = """<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<title>{t}</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="{desc}">
{rob}<link rel="canonical" href="{url}">
<meta property="og:type" content="product"><meta property="og:site_name" content="AST Store">
<meta property="og:locale" content="fr_FR">
<meta property="og:title" content="{t}"><meta property="og:description" content="{desc}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{img}"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta property="og:image:alt" content="{n}">
<meta property="product:price:amount" content="{min}"><meta property="product:price:currency" content="XOF">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:image" content="{img}">
<meta name="theme-color" content="#000000"><link rel="icon" href="/icon-192.png?v=4" type="image/png">
<script>var q=location.search,r="";try{{r=document.referrer?new URL(document.referrer).hostname:""}}catch(e){{}}if(r&&!/ast-store\\.com$/.test(r))q+=(q?"&":"?")+"rf="+encodeURIComponent(r);location.replace("/"+q+"#p={id}")</script>
<style>body{{margin:0;font-family:system-ui,-apple-system,sans-serif;background:#000;color:#f5f5f7;display:grid;place-items:center;min-height:100vh;text-align:center;padding:16px;box-sizing:border-box}}img{{width:min(320px,80vw);height:auto;border-radius:24px;background:#fff}}a{{display:inline-block;margin-top:16px;padding:14px 26px;border-radius:999px;background:#fff;color:#000;font-weight:600;text-decoration:none}}p{{color:#a1a1a6}}a.wa{{background:#25d366;color:#fff;margin-top:10px}}.sm{{font-size:.85rem}}a.ln{{display:inline;margin:0;padding:0;background:none;color:#f5f5f7;text-decoration:underline;font-weight:400}}</style>
</head><body><main><img src="/{im}" alt="{n}"><h1>{n}</h1><p>{price} · {sub}</p><a href="/#p={id}">Acheter sur AST Store</a><br><a class="wa" href="{wa}">Commander sur WhatsApp</a><p class="sm">Paiement après confirmation · <a class="ln" href="/infos">Conditions et garantie</a></p></main></body></html>
"""

os.makedirs(os.path.join(R, "p"), exist_ok=True); os.makedirs(os.path.join(R, "img/og"), exist_ok=True)
# Produits retirés du site (admin.html) : la page reste (vieux liens) mais sort de Google
RET = set(json.load(open(os.path.join(R, "outils", "retires.json"))))
liens = {}
for x in P:
    s = slug(x["n"]); liens[x["id"]] = s
    og(x, os.path.join(R, "img/og", s + ".jpg"))
    price = ("Dès " if x["var"] else "") + fcfa(x["min"])
    sub = "code envoyé sur WhatsApp" if x["dg"] else "livraison à Bamako"
    cols = " Coloris : " + ", ".join(x["cols"]) + "." if len(x["cols"]) > 1 else ""
    e = lambda v: html.escape(str(v), quote=True)
    open(os.path.join(R, "p", s + ".html"), "w", encoding="utf-8").write(PAGE.format(
        rob='<meta name="robots" content="noindex">' if x["id"] in RET else "",
        t=e(f"{x['n']} – {price} | AST Store"), n=e(x["n"]), id=x["id"], im=e(x["im"]), min=x["min"],
        desc=e(f"{x['d']}. {price}, {sub}. Paiement Orange Money{' ou Wave' if WAVE else ''}.{cols}"),
        url=f"{SITE}/p/{s}", img=f"{SITE}/img/og/{s}.jpg", price=e(price), sub=sub,
        wa=e("https://wa.me/22379303841?text=" + urllib.parse.quote(f"Bonjour AST Store, je voudrais commander : {x['n']} ({price}). {SITE}/p/{s}"))))

# Table id → nom de page, utilisée par le bouton Partager (var PL dans index.html)
pl = "var PL=" + json.dumps({str(k): v for k, v in liens.items()}, separators=(",", ":")) + ";"
src = re.sub(r"^var PL=\{.*?\};$", pl, SRC, flags=re.M)
src = re.sub(r"^var RET0=\[.*?\];$", "var RET0=" + json.dumps(sorted(RET), separators=(",", ":")) + ";", src, flags=re.M)
if src != SRC: open(os.path.join(R, "index.html"), "w", encoding="utf-8").write(src)
print(len(P), "pages créées dans p/ ;", pl[:80], "…")
subprocess.run(["python3", os.path.join(R, "outils", "genseo.py")], check=True)
