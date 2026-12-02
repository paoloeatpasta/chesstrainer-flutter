// Kill switch dei vecchi service worker.
// Le prime versioni dell'app registravano un service worker che ora serve
// build obsolete. Questo script lo sostituisce, cancella le sue cache e
// poi si disinstalla: dal caricamento successivo l'app arriva sempre fresca.
self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((names) => Promise.all(names.map((n) => caches.delete(n))))
      .then(() => self.registration.unregister())
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  // niente intercettazioni: tutte le richieste vanno alla rete
});
