/* AST Store – intro 3D Attack Shark X3 + animations 3D du site */
(function () {
  "use strict";
  var RM = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  var FINE = window.matchMedia && matchMedia("(hover: hover) and (pointer: fine)").matches;

  /* ---------- 1. Animations 3D sur tout le site ---------- */
  function scan3d(root) {
    (root || document).querySelectorAll(".t3-none").forEach(function (el) {
      el.classList.add("t3");
    });
    (root || document).querySelectorAll(".ttl:not(.f3),h2.s:not(.f3)").forEach(function (el) {
      if (el.closest(".x3h")) return;
      el.classList.add("f3");
      if (fO) fO.observe(el); else el.classList.add("xin");
    });
  }
  var fO = window.IntersectionObserver ? new IntersectionObserver(function (es) {
    es.forEach(function (en) { if (en.isIntersecting) { en.target.classList.add("xin"); fO.unobserve(en.target); } });
  }, { threshold: 0.2 }) : null;
  /* filet de sécurité : un titre déjà à l'écran (onglet Panier, Mon compte…) s'affiche même si l'observateur ne l'a pas vu */
  function f3Chk() {
    var h = innerHeight;
    document.querySelectorAll(".f3:not(.xin)").forEach(function (el) {
      var r = el.getBoundingClientRect();
      if (r.height && r.bottom > 0 && r.top < h) { el.classList.add("xin"); if (fO) fO.unobserve(el); }
    });
  }
  var f3T = 0;
  function f3Soon() { if (!f3T) f3T = setTimeout(function () { f3T = 0; f3Chk(); }, 120); }
  addEventListener("scroll", f3Soon, { passive: true });
  addEventListener("hashchange", f3Soon);
  document.addEventListener("click", function () { setTimeout(f3Chk, 350); }, true);

  if (FINE && !RM) {
    var cur3 = null;
    document.addEventListener("pointermove", function (e) {
      var el = e.target.closest && e.target.closest(".t3");
      if (cur3 && cur3 !== el) reset3(cur3);
      cur3 = el;
      if (!el) return;
      var r = el.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height;
      var m = el.classList.contains("ban") ? 6 : 12;
      el.classList.add("tilt");
      el.style.transform = "perspective(800px) rotateX(" + ((0.5 - y) * m).toFixed(2) + "deg) rotateY(" + ((x - 0.5) * m).toFixed(2) + "deg) translateZ(8px)";
      el.style.setProperty("--gx", (x * 100).toFixed(1) + "%");
      el.style.setProperty("--gy", (y * 100).toFixed(1) + "%");
    }, { passive: true });
    document.addEventListener("pointerleave", function () { if (cur3) reset3(cur3); cur3 = null; });
  }
  function reset3(el) { el.classList.remove("tilt"); el.style.transform = ""; }

  /* ---------- 1b. Vitrine 3D tournante, coverflow, compte à rebours ---------- */
  function ring3d() {
    var box = document.querySelector(".hero2 .pxs");
    if (!box || box.querySelector(".rg3")) return;
    var L = [["img/x3/x3o.webp", "souris"], ["img/c/tz3.webp", "casque"], ["img/x3/x3b.webp", "souris"], ["img/c/hb.webp", "casque"], ["img/x3/x3r.webp", "souris"], ["img/x3/x3w.webp", "souris"]];
    var rg = document.createElement("div"); rg.className = "rg3";
    rg.innerHTML = '<div class="flr"></div><div class="flr b"></div>' + L.map(function (x) { return '<div class="it" data-c="' + x[1] + '"><img src="' + x[0] + '" alt="" loading="lazy" decoding="async"></div>'; }).join("");
    box.appendChild(rg);
    var its = [].slice.call(rg.querySelectorAll(".it")), a = 0, vis = true, drag = null, v = 0.0035;
    its.forEach(function (el) { el.onclick = function () { if (window.go) go(el.dataset.c); }; });
    if (window.IntersectionObserver) new IntersectionObserver(function (e) { vis = e[0].isIntersecting; if (vis) requestAnimationFrame(fr); }, {}).observe(box);
    box.addEventListener("pointerdown", function (e) { drag = e.clientX; });
    addEventListener("pointermove", function (e) { if (drag == null) return; var d = e.clientX - drag; drag = e.clientX; a += d * 0.008; v = d * 0.0006 || v; }, { passive: true });
    addEventListener("pointerup", function () { drag = null; });
    function fr() {
      if (!vis) return; requestAnimationFrame(fr);
      if (drag == null && !RM) { a += v; v += (0.0035 - v) * 0.02; }
      var w = box.clientWidth, R = Math.min(w * 0.4, 230), iw = Math.max(130, Math.min(200, w * 0.42));
      rg.style.setProperty("--iw", iw + "px");
      its.forEach(function (el, i) {
        var t = a + i / its.length * Math.PI * 2, x = Math.sin(t) * R, z = Math.cos(t) * R, k = (z / R + 1) / 2;
        el.style.transform = "translate3d(" + x.toFixed(1) + "px," + (Math.sin(t * 2 + a) * 6 + (k - 0.5) * R * 0.5).toFixed(1) + "px," + z.toFixed(1) + "px) rotateY(" + (Math.sin(t) * 25).toFixed(1) + "deg)";
        el.style.opacity = (0.35 + k * 0.65).toFixed(2);
        el.style.zIndex = Math.round(k * 100);
        el.style.filter = "brightness(" + (0.75 + k * 0.25).toFixed(2) + ")";
      });
    }
    requestAnimationFrame(fr);
  }

  /* ---------- 1c. Barre de progression, bandeau avantages, lumière sur les catégories ---------- */
  function extras() {
    if (!document.querySelector(".pgbar")) {
      var pg = document.createElement("div"); pg.className = "pgbar"; document.body.appendChild(pg);
      var pr0 = 0;
      addEventListener("scroll", function () { if (pr0) return; pr0 = requestAnimationFrame(function () { pr0 = 0; var h = document.documentElement.scrollHeight - innerHeight; pg.style.transform = "scaleX(" + (h > 0 ? scrollY / h : 0).toFixed(4) + ")"; }); }, { passive: true });
    }
    var land = document.getElementById("land");
    if (land && !document.querySelector(".adv")) {
      var fr = ""; try { if (window.f && window.FREE > 0) fr = f(FREE); } catch (e) {}
      var it = [fr ? "🚚 Livraison offerte dès " + fr : "🚚 Livraison à Bamako", "🧡 Paiement Orange Money", "💬 Commande sur WhatsApp", "🎁 Cartes cadeaux : code envoyé par WhatsApp", "⭐ Packs setup complets", "📍 Cartes cadeaux partout au Mali"];
      var h = it.map(function (x) { return "<span>" + x + "</span>"; }).join("");
      var d = document.createElement("div"); d.className = "adv"; d.setAttribute("aria-label", "Nos avantages");
      d.innerHTML = '<div class="tr">' + h + h + "</div>";
      land.parentNode.insertBefore(d, land);
    }
  }
  document.addEventListener("pointermove", function (e) {
    var t = e.target.closest && e.target.closest(".lg.l5 .tl"); if (!t) return;
    var r = t.getBoundingClientRect(); t.style.setProperty("--mx", (e.clientX - r.left) + "px"); t.style.setProperty("--my", (e.clientY - r.top) + "px");
  }, { passive: true });

  /* ---------- 1d. Apparitions en cascade (style Apple) ---------- */
  var rO = window.IntersectionObserver ? new IntersectionObserver(function (es) {
    es.forEach(function (en) { if (en.isIntersecting) { en.target.classList.add("xin"); rO.unobserve(en.target); } });
  }, { threshold: 0.12, rootMargin: "0px 0px -6% 0px" }) : null;
  function reveal() {
    document.querySelectorAll(".lg.l5 .tl:not(.xrv),#why .tl:not(.xrv),.ban:not(.xrv),.sb:not(.xrv),.hero2 .hl:not(.xrv),.hero2 .hs:not(.xrv),.hero2 .hc:not(.xrv),.adv:not(.xrv),.cd:not(.xrv)").forEach(function (el) {
      el.classList.add("xrv");
      var sib = el.parentElement ? [].indexOf.call(el.parentElement.children, el) : 0;
      el.style.setProperty("--d", Math.min(sib, 6) * 90 + "ms");
      if (rO) rO.observe(el); else el.classList.add("xin");
    });
  }
  function cover() {
    if (RM) return;
    document.querySelectorAll(".car:not(.wrap):not([data-cf])").forEach(function (c) {
      c.dataset.cf = 1;
      var raf = 0;
      function up() {
        raf = 0;
        var r = c.getBoundingClientRect(), cx = r.left + r.width / 2;
        c.querySelectorAll(".pc").forEach(function (p) {
          if (p.classList.contains("tilt")) return;
          var q = p.getBoundingClientRect(), d = ((q.left + q.width / 2) - cx) / (r.width / 2);
          d = Math.max(-1.2, Math.min(1.2, d));
          p.style.rotate = "y " + (-d * 22).toFixed(1) + "deg";
          p.style.scale = (1 - Math.abs(d) * 0.08).toFixed(3);
        });
      }
      c.addEventListener("scroll", function () { if (!raf) raf = requestAnimationFrame(up); }, { passive: true });
      addEventListener("resize", up);
      setTimeout(up, 400);
    });
  }
  function cdFlip() {
    ["cd-d", "cd-h", "cd-m", "cd-s"].forEach(function (id) {
      var el = document.getElementById(id); if (!el || el.dataset.fl) return; el.dataset.fl = 1;
      var last = el.textContent;
      new MutationObserver(function () { if (el.textContent === last) return; last = el.textContent; el.classList.remove("fl"); void el.offsetWidth; el.classList.add("fl"); }).observe(el, { childList: true, characterData: true, subtree: true });
    });
  }

  function watch() {
    scan3d(); cdFlip(); extras(); reveal();
    var t = 0;
    new MutationObserver(function () {
      if (t) return;
      t = setTimeout(function () { t = 0; scan3d(); reveal(); setTimeout(f3Chk, 250); }, 60);
    }).observe(document.body, { childList: true, subtree: true });
    // petit effet "flip" sur le compteur du panier
    var cnt = document.getElementById("cnt");
    if (cnt) new MutationObserver(function () {
      cnt.classList.remove("flip3"); void cnt.offsetWidth; cnt.classList.add("flip3");
    }).observe(cnt, { childList: true, characterData: true, subtree: true });
  }

  /* ---------- 2. Intro 3D de la souris (photos réelles) ---------- */
  var H = document.getElementById("x3h");
  if (!H) { ready(watch); return; }

  // même ordre que les coloris du produit 2 dans index.html (idx[2] = numéro du coloris)
  var COLS = [["Orange", "#ff6a14", "x3o"], ["Rouge motifs", "#c8141e", "x3r"], ["Noir motifs", "#1c1c1f", "x3b"], ["Blanc motifs", "#ecebe6", "x3w"], ["Noir", "#111113", "x3kp"], ["Blanc", "#ffffff", "x3wp"], ["Violet", "#cdb8e6", "x3vp"]];
  // points sur la photo (en % de l'image)
  var AP = { L: [19, 50], R: [34, 23], W: [27, 35], S1: [59, 49], S2: [68, 42], USB: [16, 78], DG: [78, 90] };
  var LAB = {
    L: ["Clic gauche", "Tir principal"], R: ["Clic droit", "Visée"], W: ["Molette", "Défilement cranté"],
    S1: ["Bouton arrière", "Sous le pouce"], S2: ["Bouton avant", "Sous le pouce"],
    USB: ["Port USB-C", "Charge et mode filaire"], DG: ["Dongle 2.4G", "Sans fil sans latence"]
  };
  var STEPS = [
    { t: "Attack Shark <b>X3</b>", n: "Nouveau chez AST Store", s: "La souris sans fil ultra-légère, présentée sous tous les angles.", li: ["49 g", "26 000 DPI", "Tri-mode"], a: [], cam: { f: [50, 50], s: 1, ry: -10, rx: 6 }, auto: 1 },
    { t: "Clic gauche et <b>clic droit</b>", n: "01 · Les clics", s: "Deux grands boutons pour un clic net et rapide à chaque tir.", a: ["L", "R"], cam: { f: [36, 44], s: 1.3, ry: 12, rx: 10 } },
    { t: "La <b>molette</b>", n: "02 · Molette", s: "Défilement cranté et précis pour changer d’arme, avec un clic central.", a: ["W"], cam: { f: [34, 40], s: 1.55, ry: 16, rx: 14 } },
    { t: "Boutons <b>latéraux</b>", n: "03 · Sous le pouce", s: "Deux boutons sur le côté : avancer, reculer, ou tes raccourcis en jeu.", a: ["S1", "S2"], cam: { f: [58, 46], s: 1.4, ry: -16, rx: 4 } },
    { t: "Sans fil <b>tri-mode</b>", n: "04 · Connexion", s: "Dongle 2.4G pour jouer sans latence, Bluetooth pour le reste, et câble USB-C pour charger ou jouer en filaire.", a: ["USB", "DG"], cam: { f: [48, 60], s: 1.12, ry: 8, rx: 6 } },
    { t: "Légère et <b>précise</b>", n: "05 · Performances", s: "Le capteur PixArt PAW3395 suit chaque mouvement, même les plus rapides.", st: [["49 g", "Ultra-légère"], ["26K", "DPI max"], ["3395", "Capteur PixArt"]], a: [], cam: { f: [50, 50], s: 0.92, ry: -20, rx: 10 } },
    { t: "Choisis ta <b>couleur</b>", n: "06 · À toi de jouer", s: "", a: [], cam: { f: [50, 50], s: 1.05, ry: -4, rx: 4 }, buy: 1 }
  ];
  // la vidéo montre la vraie X3 blanche unie (img/x3/x3wp.webp, photo fournisseur) ; les coloris au dernier écran
  var ci = -1, N = STEPS.length, pre = 0;
  function preCols() { if (pre) return; pre = 1; COLS.forEach(function (c) { var i = new Image(); i.src = "img/x3/" + c[2] + ".webp"; }); }

  var txt = H.querySelector(".x3txt"), dots = H.querySelector(".x3dots"), lab = H.querySelector(".x3lab"), bar = H.querySelector(".x3bar");
  var stage = H.querySelector(".x3stage"), cam = H.querySelector(".x3cam"), tilt = H.querySelector(".x3t"), im = H.querySelector(".x3im"), rfl = H.querySelector(".x3rf img"), shine = H.querySelector(".x3sh"), big = H.querySelector(".x3big");
  var anc = {};
  Object.keys(AP).forEach(function (k) { var d = document.createElement("i"); d.className = "x3a"; d.style.left = AP[k][0] + "%"; d.style.top = AP[k][1] + "%"; tilt.appendChild(d); anc[k] = d; });

  var pan = [];
  STEPS.forEach(function (s, i) {
    var d = document.createElement("div");
    d.className = "x3p";
    var h = '<div class="x3n">' + s.n + '</div><h2>' + s.t + '</h2>' + (s.s ? '<p>' + s.s + '</p>' : "");
    if (s.li) h += '<ul>' + s.li.map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ul>";
    if (s.st) h += '<div class="x3st">' + s.st.map(function (x) { return "<div><b>" + x[0] + "</b><span>" + x[1] + "</span></div>"; }).join("") + "</div>";
    if (s.buy) {
      h += '<div class="x3sw">' + COLS.map(function (c, k) { return '<button type="button" data-c="' + k + '" aria-label="' + c[0] + '" style="background:' + (/motifs/.test(c[0]) ? "repeating-linear-gradient(135deg," + c[1] + " 0 5px,#ffffffaa 5px 7px)," : "") + c[1] + '"></button>'; }).join("") + '</div><div class="x3cn"></div><div class="x3pr"></div>' +
        '<div class="x3cta"><button type="button" class="btn" data-act="add">Ajouter au panier</button><button type="button" class="btn gh" data-act="see">Voir la fiche</button></div>';
    }
    d.innerHTML = h; txt.appendChild(d); pan.push(d);
    var b = document.createElement("button");
    b.type = "button"; b.setAttribute("aria-label", s.t.replace(/<[^>]+>/g, ""));
    b.onclick = function () { goStep(i); };
    dots.appendChild(b);
  });

  /* changement de coloris avec un tour 3D */
  var flipping = 0;
  function setColor(k, fast) {
    if (k === ci && !fast) return;
    ci = k;
    var src = "img/x3/" + (k < 0 ? "x3wp" : COLS[k][2]) + ".webp";
    function swap() {
      im.src = src; rfl.src = src; shine.style.setProperty("--mk", "url(" + new URL(src, location.href).href + ")");
      im.classList.add("in0"); im.classList.remove("out"); void im.offsetWidth; im.classList.remove("in0");
      setTimeout(function () { flipping = 0; }, 560);
    }
    if (RM || fast) { swap(); return; }
    flipping = 1; im.classList.add("out"); setTimeout(swap, 520);
    syncBuy();
  }
  shine.style.setProperty("--mk", "url(" + new URL("img/x3/x3wp.webp", location.href).href + ")");

  var buyP = pan[N - 1];
  function syncBuy() {
    buyP.querySelectorAll(".x3sw button").forEach(function (b, k) { b.classList.toggle("on", k === ci); });
    buyP.querySelector(".x3cn").textContent = ci < 0 ? "Choisis un coloris" : "Coloris : " + COLS[ci][0];
    var t = "";
    try { var x = window.pr && pr(2); if (x && window.price && window.f) t = f(price(x, Math.max(0, ci), 0)); } catch (e) {}
    buyP.querySelector(".x3pr").textContent = t;
  }
  buyP.addEventListener("click", function (e) {
    var b = e.target.closest("button"); if (!b) return;
    if (b.dataset.c != null) { setColor(+b.dataset.c); syncBuy(); return; }
    if (ci < 0) { if (window.openP) openP(2); return; }
    try { if (window.idx) idx[2] = ci; } catch (er) {}
    if (b.dataset.act === "add" && window.addP) addP(2);
    if (b.dataset.act === "see" && window.openP) openP(2);
  });
  H.querySelector(".x3skip").onclick = function () {
    var l = document.getElementById("land");
    // sur téléphone #land est caché : aller au premier bloc visible après l'intro (avant, le bouton ne faisait rien)
    if (!l || !l.offsetHeight) { l = H.nextElementSibling; while (l && !l.offsetHeight) l = l.nextElementSibling; }
    if (l) window.scrollTo({ top: l.getBoundingClientRect().top + scrollY - (innerWidth < 900 ? 76 : 10), behavior: "smooth" });
  };

  /* ---- lecture automatique, comme une vidéo ---- */
  var DUR = [1500, 1500, 1500, 1500, 1500, 1500, 12000]; // 1,5 s par étape (demande du client), dernier écran « Choisis ta couleur » plus long
  var COLAT = {}; // la X3 reste blanche pendant toute la vidéo (demande du client, 03/12/2026)
  var step = -1, el = 0, playing = true, stopEnd = false, onScreen = true, last = 0;
  var seg = H.querySelector(".x3seg"), pp = H.querySelector(".x3pp");
  seg.innerHTML = STEPS.map(function () { return "<span><i></i></span>"; }).join("");
  var segs = [].slice.call(seg.children);
  var TOUCH = window.matchMedia && matchMedia("(hover: none)").matches;
  segs.forEach(function (sp, i) { sp.onclick = function () { if (!TOUCH) setStep(i); }; });
  function goStep(i) { setStep(i); }
  function applyCam() {
    var s = STEPS[step], c = s.cam, mob = innerWidth < 820;
    var sc = mob ? Math.min(c.s, 1.2) : Math.min(c.s, 1.3), k = mob ? 0.55 : 1;
    var tx = -(c.f[0] - 50) * sc * k, ty = -(c.f[1] - 50) * sc * k;
    cam.style.transform = "translate(" + tx.toFixed(2) + "%," + ty.toFixed(2) + "%) scale(" + sc + ")" + (mob ? "" : " rotateY(" + c.ry + "deg) rotateX(" + c.rx + "deg)");
    big.style.transform = "translateX(" + (-step * 3) + "vw)";
  }
  function countUp(p) {
    p.querySelectorAll(".x3st b").forEach(function (b) {
      var fin = b.dataset.v || (b.dataset.v = b.textContent), m = fin.match(/\d+/); if (!m || RM) return;
      var n = +m[0], t0 = performance.now();
      (function f(t) { var k = Math.min(1, (t - t0) / 1200); k = 1 - Math.pow(1 - k, 3); b.textContent = fin.replace(m[0], Math.round(n * k)); if (k < 1) requestAnimationFrame(f); })(t0);
    });
  }
  function setStep(s) {
    step = s; el = 0;
    pan.forEach(function (p, i) { p.classList.toggle("on", i === s); p.classList.toggle("gone", i < s); });
    dots.querySelectorAll("button").forEach(function (b, i) { b.classList.toggle("on", i === s); });
    segs.forEach(function (sp, i) { sp.firstChild.style.transform = "scaleX(" + (i < s ? 1 : 0) + ")"; });
    if (STEPS[s].buy) { preCols(); syncBuy(); }
    H.classList.toggle("buy", !!STEPS[s].buy); if (typeof goTx == "function" && go) goTx();
    if (STEPS[s].st) countUp(pan[s]);
    if (COLAT[s] != null && COLAT[s] !== ci) setColor(COLAT[s]);
    if (s === 0 && ci !== -1) setColor(-1);
    if (s === 0 && !RM) { H.classList.remove("cine"); void H.offsetWidth; H.classList.add("cine"); setTimeout(function () { H.classList.remove("cine"); }, 1300); }
    var m = H.querySelector(".x3m"); m.classList.remove("kb"); void m.offsetWidth; m.classList.add("kb");
    applyCam();
  }
  function setPlay(v) { playing = v; pp.textContent = v ? "❚❚" : "▶"; pp.setAttribute("aria-label", v ? "Pause" : "Lecture"); H.classList.toggle("paused", !v); }
  pp.onclick = function () { if (step === N - 1 && el >= DUR[step]) { stopEnd = false; setStep(0); setPlay(true); return; } setPlay(!playing); };
  function tick(ts) {
    requestAnimationFrame(tick);
    var dt = last ? Math.min(100, ts - last) : 0; last = ts;
    if (!playing || !onScreen || document.hidden) return;
    el += dt;
    var d = DUR[step];
    segs[step].firstChild.style.transform = "scaleX(" + Math.min(1, el / d).toFixed(4) + ")";
    bar.style.transform = "scaleX(" + ((step + Math.min(1, el / d)) / N).toFixed(4) + ")";
    if (el >= d) {
      if (step < N - 1) setStep(step + 1);
      else if (!stopEnd) setStep(0);
      else { el = d; setPlay(false); }
    }
  }
  if (window.IntersectionObserver) new IntersectionObserver(function (es) { onScreen = es[0].isIntersecting; }, { threshold: 0.35 }).observe(H);
  // toucher l'image : à droite = suivant, à gauche = précédent (comme les stories)
  H.querySelector(".x3s").addEventListener("click", function (e) {
    if (TOUCH || e.target.closest("button,.x3p,a,.x3seg")) return;
    var r = H.getBoundingClientRect(), right = e.clientX > r.left + r.width / 2;
    setStep(right ? Math.min(N - 1, step + 1) : Math.max(0, step - 1));
  });
  buyP.addEventListener("click", function () { stopEnd = true; });
  /* prix de la X3 visible pendant toute la vidéo, un toucher ouvre la fiche (22/12/2026) */
  var go = document.createElement("button"); go.type = "button"; go.className = "x3go";
  function goTx() { var t = ""; try { var x = window.pr && pr(2); if (x) t = f(price(x, 0, 0)); } catch (e) {} go.innerHTML = "<b>" + t + "</b>›"; go.setAttribute("aria-label", "Voir la souris Attack Shark X3, " + t); }
  go.onclick = function () { if (window.openP) openP(2); };
  H.querySelector(".x3s").appendChild(go); goTx();
  setStep(0); setPlay(true); requestAnimationFrame(tick);

  /* tours automatiques sur l'écran d'accueil : retirés, la X3 blanche reste affichée */
  if (0) setInterval(function () {
    if (RM || document.hidden || flipping || !playing || !onScreen || !STEPS[step] || !STEPS[step].auto || el < 2400) return;
    setColor((ci + 1) % COLS.length);
  }, 2200);

  /* inclinaison à la souris / au doigt, et lancer pour faire un tour */
  var tx0 = 0, ty0 = 0, dragX = null, spin = 0, vx = 0;
  function setTilt() { tilt.style.transform = "rotateY(" + (tx0 + spin).toFixed(2) + "deg) rotateX(" + ty0.toFixed(2) + "deg)"; }
  if (!RM) {
    H.addEventListener("pointermove", function (e) {
      if (dragX != null) { var dx = e.clientX - dragX; dragX = e.clientX; vx = dx; spin = Math.max(-40, Math.min(40, spin + dx * 0.35)); setTilt(); return; }
      if (e.pointerType !== "mouse") return;
      var r = stage.getBoundingClientRect();
      tx0 = ((e.clientX - r.left) / r.width - 0.5) * 16; ty0 = -((e.clientY - r.top) / r.height - 0.5) * 12; setTilt();
    }, { passive: true });
    stage.addEventListener("pointerdown", function (e) { if (e.pointerType !== "mouse") return; dragX = e.clientX; vx = 0; tilt.style.transition = "none"; });
    addEventListener("pointercancel", function () { dragX = null; spin = 0; tilt.style.transition = ""; setTilt(); });
    addEventListener("pointerup", function () {
      if (dragX == null) return; dragX = null; tilt.style.transition = "";
      if (Math.abs(vx) > 6 || Math.abs(spin) > 30) setColor((ci + (vx < 0 ? COLS.length - 1 : 1)) % COLS.length);
      spin = 0; setTilt();
    });
    H.addEventListener("pointerleave", function () { tx0 = ty0 = 0; setTilt(); });
  }

  /* étiquettes reliées aux vraies touches */
  var svgNS = "http://www.w3.org/2000/svg", svg = document.createElementNS(svgNS, "svg"); lab.appendChild(svg);
  var LB = {};
  Object.keys(LAB).forEach(function (k) {
    var gE = document.createElementNS(svgNS, "g"); gE.style.transition = "opacity .35s"; gE.style.opacity = 0;
    var ln = document.createElementNS(svgNS, "line"), dt = document.createElementNS(svgNS, "circle"), rg = document.createElementNS(svgNS, "circle");
    dt.setAttribute("r", 5); rg.setAttribute("r", 6); rg.setAttribute("class", "rg");
    gE.appendChild(ln); gE.appendChild(rg); gE.appendChild(dt); svg.appendChild(gE);
    var el = document.createElement("div"); el.className = "x3l"; el.innerHTML = LAB[k][0] + "<small>" + LAB[k][1] + "</small>"; lab.appendChild(el);
    LB[k] = { g: gE, ln: ln, d: dt, rg: rg, el: el };
  });
  var vis = true;
  if (window.IntersectionObserver) new IntersectionObserver(function (es) { vis = es[0].isIntersecting; if (vis) requestAnimationFrame(labels); }, { rootMargin: "60px" }).observe(H);
  var OFF = { L: [-1, 0.6], R: [-0.4, -1], W: [0.3, -1], S1: [0.4, 1], S2: [1, -0.5], USB: [-1, 0.4], DG: [0.8, 0.8] };
  function labels() {
    if (!vis) return;
    requestAnimationFrame(labels);
    var s = STEPS[step] || STEPS[0], hr = H.querySelector(".x3s").getBoundingClientRect(), mob = hr.width < 820;
    Object.keys(LB).forEach(function (k) {
      var o = LB[k], on = s.a.indexOf(k) > -1;
      o.g.style.opacity = on ? 1 : 0; o.el.classList.toggle("on", on);
      if (!on) return;
      var r = anc[k].getBoundingClientRect(), x = r.left - hr.left, y = r.top - hr.top, d = OFF[k], len = mob ? 62 : 110;
      var lx = Math.min(hr.width - 70, Math.max(70, x + d[0] * len)), ly = Math.min(hr.height - 100, Math.max(64, y + d[1] * len * 0.7));
      o.ln.setAttribute("x1", x); o.ln.setAttribute("y1", y); o.ln.setAttribute("x2", lx); o.ln.setAttribute("y2", ly);
      o.d.setAttribute("cx", x); o.d.setAttribute("cy", y); o.rg.setAttribute("cx", x); o.rg.setAttribute("cy", y);
      o.el.style.transform = "translate(" + lx.toFixed(1) + "px," + ly.toFixed(1) + "px)";
    });
  }
  requestAnimationFrame(labels);
  ready(watch);
  window.__x3 = { step: function () { return step; } };

  function ready(fn) { if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", fn); else fn(); }
})();
