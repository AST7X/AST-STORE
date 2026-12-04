/* AST Store : service worker minimal (permet d’installer l’appli). Ne met rien en cache : le site est toujours à jour. */
self.addEventListener("install",function(){self.skipWaiting()});
self.addEventListener("activate",function(e){e.waitUntil(self.clients.claim())});
