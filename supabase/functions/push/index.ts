// AST Store : envoi des notifications Web Push aux clients (et au gérant : corps « adm »).
// Appelée par la base (public.push_send via pg_net) avec l'en-tête x-push-key = Vault « push_secret ».
// Les clés VAPID sont lues dans le Vault par public.push_cfg() (réservée à service_role).
import webpush from "npm:web-push@3.6.7";
import { createClient } from "npm:@supabase/supabase-js@2";

const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
let cfg: { pub: string; priv: string; secret: string } | null = null;

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("POST", { status: 405 });
  if (!cfg) {
    const r = await sb.rpc("push_cfg");
    if (r.error || !r.data?.priv) return new Response("config", { status: 500 });
    cfg = r.data;
    webpush.setVapidDetails("mailto:contact@ast-store.com", cfg!.pub, cfg!.priv);
  }
  if (req.headers.get("x-push-key") !== cfg!.secret) return new Response("non", { status: 403 });
  const b = await req.json().catch(() => ({}));
  const title = String(b.title || "AST Store").slice(0, 60), body = String(b.body || "").slice(0, 180);
  const url = /^https:\/\/ast-store\.com\//.test(b.url || "") ? b.url : "https://ast-store.com/";
  let q = sb.from("push_subs").select("endpoint,p256dh,auth");
  if (b.adm) {
    q = q.eq("adm", true); // téléphones du gérant (outils/supabase-push-gerant.sql)
  } else if (!b.all) {
    const ors: string[] = [];
    if (b.uid && /^[0-9a-f-]{36}$/.test(b.uid)) ors.push(`user_id.eq.${b.uid}`);
    if (b.ref && /^MG-[A-Z0-9]{4,12}$/.test(b.ref)) ors.push(`refs.cs.{${b.ref}}`);
    if (!ors.length) return Response.json({ sent: 0 });
    q = q.or(ors.join(","));
  }
  const { data, error } = await q.limit(5000);
  if (error) return Response.json({ error: error.message }, { status: 500 });
  const payload = JSON.stringify({ title, body, url });
  let sent = 0, gone = 0;
  const dead: string[] = [];
  for (let i = 0; i < (data || []).length; i += 50) {
    await Promise.all(data!.slice(i, i + 50).map(async (s) => {
      try {
        await webpush.sendNotification({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }, payload, { TTL: 86400, urgency: "high" });
        sent++;
      } catch (e) {
        const c = (e as { statusCode?: number }).statusCode;
        if (c === 404 || c === 410) { dead.push(s.endpoint); gone++; }
      }
    }));
  }
  if (dead.length) await sb.from("push_subs").delete().in("endpoint", dead);
  return Response.json({ sent, gone });
});
