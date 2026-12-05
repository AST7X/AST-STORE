// Garde la session du client dans un cookie HttpOnly sur ast-store.com (1 an).
// Safari peut effacer le stockage du site, pas ce cookie posé par le serveur :
// le site le relit au démarrage si sa session a disparu.
const N = "ast_rt", OK = "https://ast-store.com";
const H = { "content-type": "application/json", "cache-control": "no-store" };
function ck(req) { const m = (req.headers.get("cookie") || "").match(/(?:^|;\s*)ast_rt=([^;]+)/); return m ? decodeURIComponent(m[1]) : ""; }
function same(req) { const s = req.headers.get("sec-fetch-site"); const o = req.headers.get("origin"); return (!s || s === "same-origin") && (!o || o === OK); }
export async function onRequestGet({ request }) {
  if (!same(request)) return new Response("{}", { status: 403, headers: H });
  return new Response(JSON.stringify({ t: ck(request) }), { headers: H });
}
export async function onRequestPost({ request }) {
  if (!same(request) || request.headers.get("origin") !== OK) return new Response("{}", { status: 403, headers: H });
  let t = "";
  try { t = String((await request.json()).t || ""); } catch (e) {}
  if (t && !/^[A-Za-z0-9._-]{8,400}$/.test(t)) return new Response("{}", { status: 400, headers: H });
  const c = t ? `${N}=${encodeURIComponent(t)}; Path=/api/s; Max-Age=31536000; HttpOnly; Secure; SameSite=Strict`
              : `${N}=; Path=/api/s; Max-Age=0; HttpOnly; Secure; SameSite=Strict`;
  return new Response("{}", { headers: { ...H, "set-cookie": c } });
}
