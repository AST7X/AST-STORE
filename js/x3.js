/* AST Gaming – intro 3D Attack Shark X3 + animations 3D du site */
(function () {
  "use strict";
  var RM = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  var FINE = window.matchMedia && matchMedia("(hover: hover) and (pointer: fine)").matches;

  /* ---------- 1. Animations 3D sur tout le site ---------- */
  function scan3d(root) {
    (root || document).querySelectorAll(".pc:not(.t3),.tl:not(.t3),.ban:not(.t3),.pkc:not(.t3)").forEach(function (el) {
      el.classList.add("t3");
    });
    (root || document).querySelectorAll(".ttl:not(.f3),h2.s:not(.f3)").forEach(function (el) {
      if (el.closest(".x3h")) return;
      el.classList.add("f3");
      if (fO) fO.observe(el); else el.classList.add("in");
    });
  }
  var fO = window.IntersectionObserver ? new IntersectionObserver(function (es) {
    es.forEach(function (en) { if (en.isIntersecting) { en.target.classList.add("in"); fO.unobserve(en.target); } });
  }, { threshold: 0.2 }) : null;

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

  function watch() {
    scan3d();
    var t = 0;
    new MutationObserver(function () {
      if (t) return;
      t = setTimeout(function () { t = 0; scan3d(); }, 60);
    }).observe(document.body, { childList: true, subtree: true });
    // petit effet "flip" sur le compteur du panier
    var cnt = document.getElementById("cnt");
    if (cnt) new MutationObserver(function () {
      cnt.classList.remove("flip3"); void cnt.offsetWidth; cnt.classList.add("flip3");
    }).observe(cnt, { childList: true, characterData: true, subtree: true });
  }

  /* ---------- 2. Intro 3D de la souris ---------- */
  var H = document.getElementById("x3h");
  if (!H) { ready(watch); return; }

  var STEPS = [
    { t: "Attack Shark X3", n: "Nouveau", s: "49 grammes de vitesse pure. Fais défiler pour découvrir chaque détail de la souris.", li: ["49 g", "26 000 DPI", "Tri-mode"], a: [], pose: { rx: 0.42, ry: 0, d: 7.2 }, spin: 1 },
    { t: "Clic gauche et clic droit", n: "01 · Les clics", s: "Deux boutons séparés de la coque, pour un clic net et rapide à chaque tir.", a: ["L", "R"], pose: { rx: 0.75, ry: Math.PI - 0.45, d: 4.6, fz: 0.6 }, lift: 1 },
    { t: "La molette", n: "02 · Molette", s: "Défilement cranté et précis pour changer d’arme, avec un clic central.", a: ["W"], pose: { rx: 0.55, ry: Math.PI + 0.6, d: 3.6, fz: 0.7 }, wheel: 1 },
    { t: "Bouton DPI", n: "03 · Sensibilité", s: "Change la sensibilité en un clic, jusqu’à 26 000 DPI, sans quitter la partie.", a: ["D"], pose: { rx: 1.05, ry: Math.PI - 0.2, d: 3.6, fz: 0.4 }, dpi: 1 },
    { t: "Boutons latéraux", n: "04 · Côté", s: "Deux boutons sous le pouce : avancer, reculer, ou tes raccourcis en jeu.", a: ["S1", "S2"], pose: { rx: 0.2, ry: Math.PI / 2 + 0.3, d: 5.8 } },
    { t: "Capteur PAW3395", n: "05 · Dessous", s: "Capteur PixArt PAW3395, patins de glisse et sélecteur 2.4G, Bluetooth ou filaire.", li: ["PixArt PAW3395", "Patins PTFE", "2.4G · BT · USB-C"], a: ["SE", "FT", "MS"], pose: { rx: -1.2, ry: 0.3, d: 5.4 } },
    { t: "Choisis ta couleur", n: "06 · À toi de jouer", s: "", a: [], pose: { rx: 0.38, ry: 0, d: 6.4 }, spin: 1, buy: 1 }
  ];
  var LAB = {
    L: ["Clic gauche", "Tir principal"], R: ["Clic droit", "Visée"], W: ["Molette", "Défilement cranté"], D: ["Bouton DPI", "Jusqu’à 26 000"],
    S1: ["Bouton avant", "Côté pouce"], S2: ["Bouton arrière", "Côté pouce"], SE: ["PAW3395", "Capteur optique"], FT: ["Patins", "Glisse fluide"], MS: ["Sélecteur", "2.4G · BT · filaire"]
  };
  var COLS = [["Orange", "#ff6a14"], ["Rouge", "#c8141e"], ["Noir", "#1c1c1f"], ["Blanc", "#ecebe6"]];
  var ci = 0, N = STEPS.length;

  /* --- interface --- */
  var txt = H.querySelector(".x3txt"), dots = H.querySelector(".x3dots"), lab = H.querySelector(".x3lab"), bar = H.querySelector(".x3bar"), hint = H.querySelector(".x3hint");
  var pan = [];
  STEPS.forEach(function (s, i) {
    var d = document.createElement("div");
    d.className = "x3p";
    var h = '<div class="x3n">' + s.n + '</div><h2>' + s.t + '</h2>' + (s.s ? '<p>' + s.s + '</p>' : "");
    if (s.li) h += '<ul>' + s.li.map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ul>";
    if (s.buy) {
      h += '<div class="x3sw">' + COLS.map(function (c, k) { return '<button type="button" data-c="' + k + '" aria-label="' + c[0] + '" style="background:' + c[1] + '"></button>'; }).join("") + '</div><div class="x3cn"></div><div class="x3pr"></div>' +
        '<div class="x3cta"><button type="button" class="btn" data-act="add">Ajouter au panier</button><button type="button" class="btn gh" data-act="see">Voir la fiche</button></div>';
    }
    d.innerHTML = h; txt.appendChild(d); pan.push(d);
    var b = document.createElement("button");
    b.type = "button"; b.setAttribute("aria-label", s.t);
    b.onclick = function () { goStep(i); };
    dots.appendChild(b);
  });
  var buyP = pan[N - 1];
  function syncBuy() {
    buyP.querySelectorAll(".x3sw button").forEach(function (b, k) { b.classList.toggle("on", k === ci); });
    buyP.querySelector(".x3cn").textContent = "Coloris : " + COLS[ci][0];
    var t = "";
    try { var x = window.pr && pr(2); if (x && window.price && window.f) t = f(price(x, ci, 0)); } catch (e) {}
    buyP.querySelector(".x3pr").textContent = t;
  }
  buyP.addEventListener("click", function (e) {
    var b = e.target.closest("button"); if (!b) return;
    if (b.dataset.c != null) { ci = +b.dataset.c; setColor(ci); syncBuy(); return; }
    try { if (window.idx) idx[2] = ci; } catch (er) {}
    if (b.dataset.act === "add" && window.addP) addP(2);
    if (b.dataset.act === "see" && window.openP) openP(2);
  });
  H.querySelector(".x3skip").onclick = function () {
    var l = document.getElementById("land") || H.nextElementSibling;
    if (l) window.scrollTo({ top: l.getBoundingClientRect().top + scrollY - 10, behavior: "smooth" });
  };
  function total() { return Math.max(1, H.offsetHeight - innerHeight); }
  function goStep(i) {
    var top = H.getBoundingClientRect().top + scrollY;
    window.scrollTo({ top: top + (i + 0.5) / N * total(), behavior: "smooth" });
  }

  var step = -1, prog = 0;
  function readScroll() {
    var r = H.getBoundingClientRect();
    prog = Math.min(1, Math.max(0, -r.top / total()));
    var s = Math.min(N - 1, Math.floor(prog * N));
    bar.style.transform = "scaleX(" + prog.toFixed(4) + ")";
    hint.style.opacity = prog > 0.02 ? 0 : 1;
    if (s !== step) {
      step = s;
      pan.forEach(function (p, i) { p.classList.toggle("on", i === s); p.classList.toggle("gone", i < s); });
      dots.querySelectorAll("button").forEach(function (b, i) { b.classList.toggle("on", i === s); });
      if (STEPS[s].buy) syncBuy();
    }
  }
  addEventListener("scroll", readScroll, { passive: true });
  addEventListener("resize", readScroll);
  readScroll();

  /* --- 3D --- */
  var gl = null;
  try { var tc = document.createElement("canvas"); gl = tc.getContext("webgl2") || tc.getContext("webgl"); } catch (e) {}
  if (!gl) { H.classList.add("nogl"); ready(watch); return; }
  var s3 = document.createElement("script");
  s3.src = "js/vendor/three.min.js";
  s3.onload = function () { try { init3d(); } catch (e) { console.error(e); H.classList.add("nogl"); } };
  s3.onerror = function () { H.classList.add("nogl"); };
  document.head.appendChild(s3);
  ready(watch);

  var setColor = function () {};

  function init3d() {
    var T = window.THREE, cv = H.querySelector("canvas");
    var R = new T.WebGLRenderer({ canvas: cv, antialias: true, alpha: true, powerPreference: "high-performance" });
    R.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
    R.outputEncoding = T.sRGBEncoding;
    R.toneMapping = T.ACESFilmicToneMapping;
    R.toneMappingExposure = 1.05;
    var S = new T.Scene(), C = new T.PerspectiveCamera(30, 1, 0.1, 100);

    /* éclairage studio (environnement généré) */
    var es = new T.Scene();
    es.add(new T.Mesh(new T.SphereGeometry(20, 32, 16), new T.MeshBasicMaterial({ color: 0x161412, side: T.BackSide })));
    function box(w, h, x, y, z, c) { var m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ color: c, side: T.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); es.add(m); }
    box(12, 6, 0, 10, 2, 0xffffff); box(3, 10, -9, 2, 4, 0xfff1cc); box(3, 10, 9, 1, -3, 0xd8a83a); box(10, 2, 0, -2, -10, 0x777777);
    var pm = new T.PMREMGenerator(R);
    S.environment = pm.fromScene(es, 0.04).texture;

    var key = new T.DirectionalLight(0xffffff, 1.6); key.position.set(3, 6, 4); S.add(key);
    var rim = new T.DirectionalLight(0xf0c050, 1.4); rim.position.set(-5, 2, -4); S.add(rim);
    S.add(new T.HemisphereLight(0xfff6e0, 0x1a1408, 0.35));

    /* ---- modèle procédural de la souris ---- */
    var L = 1.2, W = 0.62, HT = 0.6, BOT = 0.13;
    // grille alignée sur la souris : u le long (avant→arrière), v autour de l'axe long
    var NU = 180, NV = 256;
    function shape(u, v) {
      var tz = -Math.cos(u), r = Math.sin(u), cx = Math.cos(v) * r, cy = Math.sin(v) * r;
      var e = 0.7, x = Math.sign(cx) * Math.pow(Math.abs(cx), e), z = Math.sign(tz) * Math.pow(Math.abs(tz), 0.85);
      var waist = 1 - 0.06 * Math.exp(-Math.pow((z - 0.05) / 0.35, 2));
      var X = x * W * waist * (1 - 0.04 * z);
      var prof = Math.max(0.22, 1 - 0.6 * Math.pow(z - 0.2, 2));
      var Y = cy > 0 ? Math.pow(cy, 0.85) * HT * prof : cy * BOT;
      return [X, Y, z * L];
    }
    var pos = [], ind = [];
    pos.push.apply(pos, shape(0, 0));
    for (var i = 1; i < NU; i++) for (var j = 0; j < NV; j++) pos.push.apply(pos, shape(i / NU * Math.PI, j / NV * Math.PI * 2));
    pos.push.apply(pos, shape(Math.PI, 0));
    var last = 1 + (NU - 1) * NV;
    function vi(i, j) { return i <= 0 ? 0 : i >= NU ? last : 1 + (i - 1) * NV + ((j % NV) + NV) % NV; }
    // classification par case de la grille (bords nets)
    var TOPC = NV / 4; // v = π/2 → dessus
    var zcutRow = 0; for (i = 1; i < NU; i++) if (-Math.cos(i / NU * Math.PI) < -0.14) zcutRow = i;
    var wellA = 0, wellB = 0; for (i = 1; i < NU; i++) { var tz0 = -Math.cos(i / NU * Math.PI); if (tz0 < -0.74) wellA = i; if (tz0 < -0.46) wellB = i; }
    var SIDE = 44; // colonnes de part et d'autre du centre couvertes par les boutons
    function cls(i, j) { // case entre les rangées i,i+1 et colonnes j,j+1
      var dj = j - TOPC; // -SIDE..SIDE autour du dessus
      if (i >= zcutRow + 1 || dj < -SIDE - 1 || dj > SIDE) return "B";
      if (i === zcutRow || dj === -SIDE - 1 || dj === SIDE) return "G";
      if (dj === -1 || dj === 0) return "G";
      if (i > wellA && i <= wellB && dj >= -4 && dj <= 3) return "G";
      return dj < 0 ? "R" : "L"; // v croissant → x diminue : dj<0 = côté x>0 (droite)
    }
    var IDX = { B: [], L: [], R: [], G: [] };
    for (j = 0; j < NV; j++) IDX.B.push(0, vi(1, j + 1), vi(1, j));
    for (i = 1; i < NU - 1; i++) for (j = 0; j < NV; j++) { var a = vi(i, j), b = vi(i + 1, j), c = vi(i + 1, j + 1), d = vi(i, j + 1); IDX[cls(i, j)].push(a, d, b, b, d, c); }
    for (j = 0; j < NV; j++) IDX.B.push(last, vi(NU - 1, j), vi(NU - 1, j + 1));
    var g0 = new T.BufferGeometry(); g0.setAttribute("position", new T.Float32BufferAttribute(pos, 3));
    g0.setIndex([].concat(IDX.B, IDX.L, IDX.R, IDX.G)); g0.computeVertexNormals();
    var NRM = g0.attributes.normal.array;
    function geo(list, inset) {
      var p = new Float32Array(pos), n = new Float32Array(NRM);
      if (inset) for (var k = 0; k < p.length; k++) p[k] -= n[k] * inset;
      var g = new T.BufferGeometry(); g.setAttribute("position", new T.BufferAttribute(p, 3)); g.setAttribute("normal", new T.BufferAttribute(n, 3)); g.setIndex(list); return g;
    }
    function lin(h) { return new T.Color(h).convertSRGBToLinear(); }
    var shell = new T.MeshPhysicalMaterial({ color: lin(COLS[0][1]), roughness: 0.42, metalness: 0, clearcoat: 0.35, clearcoatRoughness: 0.4, side: T.DoubleSide });
    var dark = new T.MeshStandardMaterial({ color: lin("#0b0b0c"), roughness: 0.75 });
    var rub = new T.MeshStandardMaterial({ color: lin("#151517"), roughness: 0.9 });
    var ptfe = new T.MeshStandardMaterial({ color: lin("#e9e5d8"), roughness: 0.35 });
    var G = new T.Group(), M = new T.Group(); G.add(M); S.add(G);
    var mats = {};
    function part(name, g, m) { var mm = m.clone(); mats[name] = mm; var o = new T.Mesh(g, mm); M.add(o); return o; }
    var mB = part("B", geo(IDX.B), shell), mL = part("L", geo(IDX.L), shell), mR = part("R", geo(IDX.R), shell);
    var mG = new T.Mesh(geo(IDX.G, 0.012), dark); M.add(mG);

    var rc = new T.Raycaster(), hitList = [mB, mL, mR, mG];
    function hit(o, d) { rc.set(o, d); var h = rc.intersectObjects(hitList)[0]; return h ? { p: h.point.clone(), n: h.face.normal.clone() } : null; }
    function top(x, z) { return hit(new T.Vector3(x, 3, z), new T.Vector3(0, -1, 0)); }
    M.updateMatrixWorld(true);

    // molette
    var wz = -0.57 * L, wt = top(0, wz), wy = (wt ? wt.p.y : 0.4) - 0.06;
    var wheel = new T.Group(); wheel.position.set(0, wy, wz); M.add(wheel);
    var wcyl = new T.Mesh(new T.CylinderGeometry(0.13, 0.13, 0.075, 48), rub); wcyl.rotation.z = Math.PI / 2; wheel.add(wcyl);
    for (i = 0; i < 24; i++) { var rib = new T.Mesh(new T.BoxGeometry(0.078, 0.012, 0.03), rub); var an = i / 24 * Math.PI * 2; rib.position.set(0, Math.cos(an) * 0.132, Math.sin(an) * 0.132); rib.rotation.x = an; wheel.add(rib); }
    var wmat = rub.clone(); mats.W = wmat; wcyl.material = wmat; wheel.children.forEach(function (c) { c.material = wmat; });
    // bouton DPI
    var dz = -0.27 * L, dt = top(0, dz), dpi = new T.Mesh(new T.BoxGeometry(0.06, 0.035, 0.13), dark.clone());
    mats.D = dpi.material;
    if (dt) { dpi.position.copy(dt.p).addScaledVector(dt.n, 0.008); dpi.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), dt.n); }
    M.add(dpi);
    // boutons latéraux (côté gauche)
    var side = [];
    [-0.36, -0.02].forEach(function (z, k) {
      var h = hit(new T.Vector3(-3, 0.17, z * L), new T.Vector3(1, 0, 0));
      var sb = new T.Mesh(new T.SphereGeometry(1, 32, 16), shell.clone());
      sb.scale.set(0.028, 0.05, 0.17);
      if (h) { sb.position.copy(h.p).addScaledVector(h.n, 0.006); sb.rotation.z = Math.atan2(h.n.y, -h.n.x) * -1 + 0; }
      mats["S" + (k + 1)] = sb.material; M.add(sb); side.push(sb);
    });
    // dessous : patins, capteur, sélecteur
    var minY = Infinity; for (i = 1; i < pos.length; i += 3) if (pos[i] < minY) minY = pos[i];
    function rr(w, h, r) { var s = new T.Shape(), x = -w / 2, y = -h / 2; s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r); s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h); s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r); s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y); return new T.ExtrudeGeometry(s, { depth: 0.012, bevelEnabled: false }); }
    var feet = new T.Group(); feet.position.y = minY - 0.004; M.add(feet);
    var fm = ptfe.clone(); mats.FT = fm;
    [[0, -0.86, 0.62, 0.1], [0, 0.88, 0.62, 0.1]].forEach(function (f) { var m = new T.Mesh(rr(f[2], f[3], 0.045), fm); m.rotation.x = Math.PI / 2; m.position.set(f[0], 0, f[1] * L * 0.9); feet.add(m); });
    var sens = new T.Group(); sens.position.set(0, minY - 0.006, 0.04); M.add(sens);
    var ring = new T.Mesh(new T.CylinderGeometry(0.12, 0.12, 0.01, 48), fm); sens.add(ring);
    var smat = dark.clone(); mats.SE = smat;
    var sh = new T.Mesh(new T.CylinderGeometry(0.085, 0.085, 0.014, 48), smat); sh.position.y = -0.002; sens.add(sh);
    var lens = new T.Mesh(new T.CylinderGeometry(0.03, 0.03, 0.016, 32), new T.MeshStandardMaterial({ color: 0x220000, emissive: 0xff2a1a, emissiveIntensity: 1.2 })); lens.position.y = -0.004; sens.add(lens);
    var msw = new T.Group(); msw.position.set(0, minY - 0.005, 0.46); M.add(msw);
    var smm = dark.clone(); mats.MS = smm;
    msw.add(new T.Mesh(new T.BoxGeometry(0.22, 0.01, 0.07), smm));
    var knob = new T.Mesh(new T.BoxGeometry(0.06, 0.02, 0.05), ptfe); knob.position.set(-0.06, -0.008, 0); msw.add(knob);
    // port USB-C
    var fh = hit(new T.Vector3(0, 0.06, -3), new T.Vector3(0, 0, 1));
    if (fh) { var usb = new T.Mesh(new T.BoxGeometry(0.1, 0.035, 0.03), dark); usb.position.copy(fh.p).addScaledVector(fh.n, -0.008); M.add(usb); }
    M.position.y = -0.12;

    // ombre douce
    var sc = document.createElement("canvas"); sc.width = sc.height = 128;
    var sx = sc.getContext("2d"), gr = sx.createRadialGradient(64, 64, 4, 64, 64, 64);
    gr.addColorStop(0, "rgba(0,0,0,.75)"); gr.addColorStop(1, "rgba(0,0,0,0)"); sx.fillStyle = gr; sx.fillRect(0, 0, 128, 128);
    var shadow = new T.Mesh(new T.PlaneGeometry(2.4, 3.4), new T.MeshBasicMaterial({ map: new T.CanvasTexture(sc), transparent: true, depthWrite: false }));
    shadow.rotation.x = -Math.PI / 2; shadow.position.y = -0.95; S.add(shadow);

    // particules dorées
    var pc = 420, pp = new Float32Array(pc * 3);
    for (i = 0; i < pc; i++) { pp[i * 3] = (Math.random() - 0.5) * 16; pp[i * 3 + 1] = (Math.random() - 0.5) * 9; pp[i * 3 + 2] = -Math.random() * 10 - 1; }
    var pg = new T.BufferGeometry(); pg.setAttribute("position", new T.BufferAttribute(pp, 3));
    var pts = new T.Points(pg, new T.PointsMaterial({ color: 0xf0c050, size: 0.045, transparent: true, opacity: 0.7, depthWrite: false }));
    S.add(pts);
    // anneaux autour de la souris
    var halo = new T.Mesh(new T.TorusGeometry(1.75, 0.006, 8, 160), new T.MeshBasicMaterial({ color: 0xc9a227, transparent: true, opacity: 0.55 }));
    halo.rotation.x = Math.PI / 2; halo.position.y = -0.9; S.add(halo);
    var halo2 = halo.clone(); halo2.scale.setScalar(1.3); halo2.material = halo.material.clone(); halo2.material.opacity = 0.25; S.add(halo2);

    setColor = function (k) {
      var c = lin(COLS[k][1]);
      [mB, mL, mR].concat(side).forEach(function (m) { m.material.color.copy(c); });
      var white = k === 3; [mats.D].forEach(function (m) { m.color.copy(lin(white ? "#d9d7d0" : "#0b0b0c")); });
    };

    /* ---- étiquettes ---- */
    var AN = {
      L: function () { var h = top(-0.3, -0.62 * L); return h ? h.p : new T.Vector3(-0.3, 0.4, -0.7); },
      R: function () { var h = top(0.3, -0.62 * L); return h ? h.p : new T.Vector3(0.3, 0.4, -0.7); },
      W: function () { return new T.Vector3(0, wy + 0.13, wz); },
      D: function () { return dpi.position.clone(); },
      S1: function () { return side[0].position.clone(); }, S2: function () { return side[1].position.clone(); },
      SE: function () { return new T.Vector3(0, minY - 0.02, 0.04); },
      FT: function () { return new T.Vector3(0.2, minY - 0.02, -0.86 * L * 0.9); },
      MS: function () { return new T.Vector3(0, minY - 0.02, 0.46); }
    };
    var anc = {}; Object.keys(AN).forEach(function (k) { anc[k] = AN[k](); anc[k].y -= 0; });
    var svgNS = "http://www.w3.org/2000/svg", svg = document.createElementNS(svgNS, "svg"); lab.appendChild(svg);
    var LB = {};
    Object.keys(LAB).forEach(function (k) {
      var gE = document.createElementNS(svgNS, "g"); gE.style.transition = "opacity .35s"; gE.style.opacity = 0;
      var ln = document.createElementNS(svgNS, "line"), dt2 = document.createElementNS(svgNS, "circle"), rg = document.createElementNS(svgNS, "circle");
      dt2.setAttribute("r", 4); rg.setAttribute("r", 6); rg.setAttribute("class", "rg");
      gE.appendChild(ln); gE.appendChild(rg); gE.appendChild(dt2); svg.appendChild(gE);
      var el = document.createElement("div"); el.className = "x3l"; el.innerHTML = LAB[k][0] + "<small>" + LAB[k][1] + "</small>"; lab.appendChild(el);
      LB[k] = { g: gE, ln: ln, d: dt2, rg: rg, el: el };
    });

    /* ---- interaction ---- */
    var drag = 0, lx = 0, uyaw = 0, vyaw = 0;
    cv.addEventListener("pointerdown", function (e) { drag = 1; lx = e.clientX; vyaw = 0; });
    addEventListener("pointermove", function (e) { if (!drag) return; var dx = e.clientX - lx; lx = e.clientX; uyaw += dx * 0.012; vyaw = dx * 0.012; }, { passive: true });
    addEventListener("pointerup", function () { drag = 0; });
    addEventListener("pointercancel", function () { drag = 0; });

    var vw = 1, vh = 1, mob = false;
    function size() {
      vw = cv.clientWidth; vh = cv.clientHeight; mob = vw < 820;
      R.setSize(vw, vh, false); C.aspect = vw / vh;
      if (mob) C.setViewOffset(vw, vh, 0, vh * 0.2, vw, vh); else C.setViewOffset(vw, vh, -vw * 0.17, 0, vw, vh);
      C.updateProjectionMatrix();
    }
    addEventListener("resize", size); size();

    var vis = true;
    if (window.IntersectionObserver) new IntersectionObserver(function (es) { vis = es[0].isIntersecting; if (vis) loop(); }, { rootMargin: "100px" }).observe(H);

    var cur = { rx: 0.4, ry: 0, d: 8, fz: 0 }, spinA = 0, clock = new T.Clock(), running = false, tA = 0;
    function wrap(a) { while (a > Math.PI) a -= Math.PI * 2; while (a < -Math.PI) a += Math.PI * 2; return a; }
    var v3 = new T.Vector3(), c3 = new T.Vector3();
    function loop() { if (running) return; running = true; requestAnimationFrame(frame); }
    function frame() {
      if (!vis || document.hidden) { running = false; return; }
      requestAnimationFrame(frame);
      var dt = Math.min(clock.getDelta(), 0.05); tA += dt;
      var s = STEPS[Math.max(0, step)], k = 1 - Math.pow(0.0025, dt), frac = prog * N - Math.max(0, step);
      if (s.spin && !RM) spinA += dt * 0.55;
      var tgRy = s.spin ? spinA : s.pose.ry + (frac - 0.5) * 0.35;
      if (!s.spin) spinA = cur.ry;
      if (!drag) { uyaw += vyaw; vyaw *= 0.92; if (!s.spin) uyaw *= Math.pow(0.08, dt); }
      cur.ry += wrap(tgRy - cur.ry) * (s.spin ? 1 : k);
      cur.rx += (s.pose.rx - cur.rx) * k;
      var dd = s.pose.d * (mob ? Math.max(1, 0.82 / C.aspect) : 1); cur.d += (dd - cur.d) * k;
      cur.fz += ((s.pose.fz || 0) - cur.fz) * k; M.position.z = cur.fz;
      G.rotation.set(cur.rx, cur.ry + uyaw, 0);
      G.position.y = RM ? 0 : Math.sin(tA * 1.3) * 0.05;
      C.position.set(0, 0.2, cur.d); C.lookAt(0, 0, 0);
      // animations des pièces
      var lift = s.lift ? 0.02 - Math.max(0, Math.sin(tA * 5)) * 0.02 : 0;
      mL.position.y += (lift - mL.position.y) * k; mR.position.y += (lift - mR.position.y) * k;
      if (s.wheel && !RM) wheel.rotation.x -= dt * 4;
      var dp = s.dpi ? Math.max(0, Math.sin(tA * 4)) * 0.012 : 0; dpi.position.copy(anc.D).addScaledVector(dt3n, -dp);
      var glow = 0.35 + Math.sin(tA * 4) * 0.2;
      Object.keys(mats).forEach(function (m) { var on = s.a.indexOf(m) > -1; mats[m].emissive && mats[m].emissive.copy(on ? GOLD : BLACK).multiplyScalar(on ? glow : 0); });
      halo.rotation.z += dt * 0.2; halo2.rotation.z -= dt * 0.12;
      halo.material.opacity = 0.55 * Math.max(0, 1 - Math.abs(cur.rx) * 0.4);
      shadow.material.opacity = Math.max(0, Math.cos(cur.rx));
      pts.rotation.y = tA * 0.02; pts.position.y = prog * 3;
      R.render(S, C);
      // étiquettes
      G.updateMatrixWorld(true);
      c3.set(0, 0, 0).applyMatrix4(M.matrixWorld).project(C);
      var cxp = (c3.x + 1) / 2 * vw, cyp = (1 - c3.y) / 2 * vh;
      Object.keys(LB).forEach(function (key) {
        var o = LB[key], on = s.a.indexOf(key) > -1;
        o.g.style.opacity = on ? 1 : 0; o.el.classList.toggle("on", on);
        if (!on) return;
        v3.copy(anc[key]).applyMatrix4(M.matrixWorld).project(C);
        var x = (v3.x + 1) / 2 * vw, y = (1 - v3.y) / 2 * vh, dx = x - cxp, dy = y - cyp, l = Math.hypot(dx, dy) || 1;
        if (key === "S2" || key === "FT") { dy += 30; }
        var off = mob ? 70 : 110, lxp = x + dx / l * off, lyp = y + dy / l * off - 14;
        lxp = Math.min(vw - 80, Math.max(80, lxp)); lyp = Math.min(vh - 90, Math.max(70, lyp));
        o.ln.setAttribute("x1", x); o.ln.setAttribute("y1", y); o.ln.setAttribute("x2", lxp); o.ln.setAttribute("y2", lyp);
        o.d.setAttribute("cx", x); o.d.setAttribute("cy", y); o.rg.setAttribute("cx", x); o.rg.setAttribute("cy", y);
        o.el.style.transform = "translate(" + lxp.toFixed(1) + "px," + lyp.toFixed(1) + "px)";
      });
    }
    var GOLD = new T.Color(0xc9a227), BLACK = new T.Color(0), dt3n = dt ? dt.n.clone() : new T.Vector3(0, 1, 0);
    anc.D = dpi.position.clone();
    document.addEventListener("visibilitychange", function () { if (!document.hidden) { clock.getDelta(); loop(); } });
    H.classList.add("gl3"); loop();
    window.__x3 = { step: function () { return step; } };
  }

  function ready(fn) { if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", fn); else fn(); }
})();
