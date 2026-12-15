// Génère infos.html : copie fixe (lisible sans JavaScript, pour Google et les clients) de « Infos & aide »
// et des « Questions fréquentes » de la boutique. À relancer après un changement de ces textes,
// des frais, du délai ou de la garantie :  python3 -m http.server 8765 &  puis  node outils/geninfos.js
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch(), c = await b.newContext();
  await c.route(/supabase|jsdelivr|unpkg|googleapis|gstatic|wa\.me/, r => r.abort());
  const p = await c.newPage();
  await p.goto('http://localhost:8765/'); await p.waitForTimeout(1500);
  const d = await p.evaluate(() => {
    tab('info'); openFaq();
    const clean = el => {
      const x = el.cloneNode(true);
      x.querySelectorAll('summary,script,.ttl,svg').forEach(e => e.remove());
      x.querySelectorAll('button').forEach(bt => { const s = document.createElement('span'); s.textContent = bt.textContent; bt.replaceWith(s); });
      x.querySelectorAll('*').forEach(e => { [...e.attributes].forEach(a => { if (!/^(href|target|rel)$/.test(a.name)) e.removeAttribute(a.name); }); });
      x.querySelectorAll('a').forEach(a => { const h = a.getAttribute('href') || ''; if (!/^(https?:|\/|mailto:|tel:)/.test(h)) { a.removeAttribute('href'); } });
      return x.innerHTML.trim();
    };
    const sec = root => [...document.querySelectorAll(root + ' details')].map(dt => ({
      id: dt.id || (dt.querySelector('[id]') || {}).id || '', t: (dt.querySelector('summary') || {}).textContent || '', h: clean(dt)
    })).filter(s => s.t && s.h);
    return { info: sec('#v-info'), faq: sec('#v-faq') };
  });
  await b.close();
  const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
  const S = s => `<section${s.id ? ` id="${s.id}"` : ''}><h2>${esc(s.t.trim())}</h2>${s.h}</section>`;
  const html = `<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<title>Infos, conditions de vente et questions fréquentes | AST Store</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="description" content="AST Store, accessoires gaming au Mali : comment commander, paiement Orange Money ou Wave, livraison, garantie, retours et remboursements, conditions de vente, confidentialité, mentions légales et questions fréquentes.">
<link rel="canonical" href="https://ast-store.com/infos">
<link rel="icon" href="/icon-192.png?v=4" type="image/png"><meta name="theme-color" content="#ffffff">
<style>body{margin:0;font:16px/1.6 system-ui,-apple-system,sans-serif;color:#1d1d1f;background:#fff}main{max-width:760px;margin:0 auto;padding:20px 18px 60px}
header{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:14px 18px;border-bottom:1px solid #e5e5ea;position:sticky;top:0;background:#fff}
header a{color:#1d1d1f;text-decoration:none;font-weight:800;font-size:1.15rem}.bk{font-weight:600!important;font-size:.92rem!important;background:#1d1d1f;color:#fff!important;padding:10px 16px;border-radius:999px}
h1{font-size:1.7rem;letter-spacing:-.02em;margin:18px 0 6px}h2{font-size:1.2rem;margin:34px 0 8px;padding-top:6px}h3{font-size:1.02rem}
nav.toc{display:flex;flex-wrap:wrap;gap:8px;margin:16px 0}nav.toc a{font-size:.85rem;padding:7px 12px;border:1px solid #d2d2d7;border-radius:999px;color:#1d1d1f;text-decoration:none}
section{border-bottom:1px solid #f0f0f2;padding-bottom:10px;scroll-margin-top:80px}#faq{scroll-margin-top:80px}a{color:#0a58ca}.wa{display:inline-block;margin-top:24px;background:#25d366;color:#fff;font-weight:700;padding:13px 22px;border-radius:999px;text-decoration:none}</style>
</head><body><header><a href="/">ast.store</a><a class="bk" href="/">Retour à la boutique</a></header><main>
<h1>Infos & aide</h1><p>Tout ce qu’il faut savoir avant de commander chez AST Store.</p>
<nav class="toc">${d.info.filter(s => s.id).map(s => `<a href="#${s.id}">${esc(s.t.trim())}</a>`).join('')}<a href="#faq">Questions fréquentes</a></nav>
${d.info.map(S).join('\n')}
<h1 id="faq">Questions fréquentes</h1>
${d.faq.map(S).join('\n')}
<a class="wa" href="https://wa.me/22379303841?text=${encodeURIComponent('Bonjour AST Store, j’ai une question.')}">Une question ? Écris-nous sur WhatsApp</a>
</main></body></html>
`;
  fs.writeFileSync(path.join(__dirname, '..', 'infos.html'), html);
  console.log('infos.html :', d.info.length, 'sections,', d.faq.length, 'questions');
})();
