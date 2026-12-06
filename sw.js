/* AST Store : service worker (permet d’installer l’appli). La boutique n’est jamais mise en cache : elle est toujours à jour.
   Seul l’espace gérant (admin.html, config.js, supabase-js) est gardé pour s’ouvrir sans réseau : réseau d’abord, copie si pas de réseau. */
self.addEventListener("install",function(){self.skipWaiting()});
self.addEventListener("activate",function(e){e.waitUntil(self.clients.claim())});
var AC="ast-adm-1";
self.addEventListener("fetch",function(e){var r=e.request;if(r.method!="GET")return;var u=new URL(r.url),k=null;
if(u.origin==self.location.origin){if(r.mode=="navigate"&&/^\/admin(\.html)?$/.test(u.pathname))k="/admin.html";else if(/^\/(config\.js|admin\.webmanifest)$/.test(u.pathname))k=u.pathname}
else if(u.hostname=="cdn.jsdelivr.net"&&/supabase-js@2/.test(u.pathname))k=r.url;
if(!k)return;
var fb=function(){return caches.open(AC).then(function(c){return c.match(k)})};
e.respondWith(new Promise(function(ok){var done=false,t=setTimeout(function(){fb().then(function(m){if(m&&!done){done=true;ok(m)}})},6000);
fetch(r).then(function(res){if((res.ok||res.type=="opaque")&&!res.redirected){var cp=res.clone();caches.open(AC).then(function(c){c.put(k,cp)})}if(!done){done=true;clearTimeout(t);ok(res)}})
.catch(function(){clearTimeout(t);fb().then(function(m){if(!done){done=true;ok(m||Response.error())}})})}))});
/* Notifications des clients (Web Push, outils/supabase-push.sql + fonction Edge « push ») */
self.addEventListener("push",function(e){var d={};try{d=e.data.json()}catch(x){d={title:"AST Store",body:e.data?e.data.text():""}}
e.waitUntil(self.registration.showNotification(d.title||"AST Store",{body:d.body||"",icon:"/icon-192.png",badge:"/icon-192.png",lang:"fr",data:{url:d.url||"/"}}))});
self.addEventListener("notificationclick",function(e){e.notification.close();var u=(e.notification.data&&e.notification.data.url)||"/";
e.waitUntil(self.clients.matchAll({type:"window",includeUncontrolled:true}).then(function(l){var ad=/admin\.html/.test(u),b=null;for(var i=0;i<l.length;i++){var c=l[i];if(c.url.indexOf(self.location.origin)==0&&"focus" in c&&/admin\.html/.test(c.url)==ad){b=c;break}}if(b){if("navigate" in b)b.navigate(u).catch(function(){});return b.focus()}return self.clients.openWindow(u)}))});
