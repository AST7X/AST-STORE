/* AST Store : service worker minimal (permet d’installer l’appli). Ne met rien en cache : le site est toujours à jour. */
self.addEventListener("install",function(){self.skipWaiting()});
self.addEventListener("activate",function(e){e.waitUntil(self.clients.claim())});
/* Notifications des clients (Web Push, outils/supabase-push.sql + fonction Edge « push ») */
self.addEventListener("push",function(e){var d={};try{d=e.data.json()}catch(x){d={title:"AST Store",body:e.data?e.data.text():""}}
e.waitUntil(self.registration.showNotification(d.title||"AST Store",{body:d.body||"",icon:"/icon-192.png",badge:"/icon-192.png",lang:"fr",data:{url:d.url||"/"}}))});
self.addEventListener("notificationclick",function(e){e.notification.close();var u=(e.notification.data&&e.notification.data.url)||"/";
e.waitUntil(self.clients.matchAll({type:"window",includeUncontrolled:true}).then(function(l){var ad=/admin\.html/.test(u),b=null;for(var i=0;i<l.length;i++){var c=l[i];if(c.url.indexOf(self.location.origin)==0&&"focus" in c&&/admin\.html/.test(c.url)==ad){b=c;break}}if(b){if("navigate" in b)b.navigate(u).catch(function(){});return b.focus()}return self.clients.openWindow(u)}))});
