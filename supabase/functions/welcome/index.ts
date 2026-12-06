// AST Store : e-mail de bienvenue avec un bouton qui connecte directement le client (lien magique Supabase).
// Appelée par la base (public.acct_welcome via pg_net) avec l'en-tête x-push-key = Vault « push_secret ».
// Le lien est créé ici (auth admin, clé service_role de la fonction), puis public.acct_welcome_send construit et envoie l'e-mail.
// Pourquoi : le bouton d'un e-mail s'ouvre dans Safari / le navigateur de l'appli mail, qui ne partage pas la connexion
// de l'appli installée sur l'écran d'accueil ; avec ce lien, le client arrive déjà connecté.
import { createClient } from "npm:@supabase/supabase-js@2";

const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const SITE = "https://ast-store.com/";
let secret = "";

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("POST", { status: 405 });
  if (!secret) {
    const r = await sb.rpc("push_cfg");
    secret = r.data?.secret || "";
    if (!secret) return new Response("config", { status: 500 });
  }
  if (req.headers.get("x-push-key") !== secret) return new Response("non", { status: 403 });
  const b = await req.json().catch(() => ({}));
  const uid = String(b.uid || "");
  if (!/^[0-9a-f-]{36}$/.test(uid)) return new Response("uid", { status: 400 });
  let link = SITE, magic = false;
  try {
    const u = await sb.auth.admin.getUserById(uid);
    const email = u.data?.user?.email;
    if (email) {
      const g = await sb.auth.admin.generateLink({ type: "magiclink", email, options: { redirectTo: SITE + "?src=email" } });
      const a = g.data?.properties?.action_link;
      if (a) { link = a; magic = true; }
    }
  } catch (_) { /* sans lien magique : bouton vers la boutique */ }
  const s = await sb.rpc("acct_welcome_send", { u: uid, lien: link });
  return Response.json({ ok: !s.error, magic, error: s.error?.message });
});
