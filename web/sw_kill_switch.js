// Permanent kill-switch service worker for myoning.
//
// Older deploys registered a Flutter PWA service worker that aggressively
// cached the bundle. With `--pwa-strategy=none` Flutter no longer
// registers one, but devices that visited before the switch still have
// the old SW alive. This file is what Meta serves at the same URL the
// old SW was loaded from, so on the next page load each browser:
//
//   1. fetches this file as part of its SW update check,
//   2. installs it (skipWaiting → no "waiting" stall),
//   3. on activate, takes control of every open tab, wipes its caches,
//      unregisters itself, and forces a reload of each tab so they hit
//      the network bundle without any SW in the way.
//
// The fetch handler explicitly hits the network — guarantees no Safari
// or Chrome flavour serves a stale response on the way out.
//
// Source of truth: this file. The deploy script copies it over the
// auto-generated `build/web/flutter_service_worker.js` after every
// `flutter build web`.

self.addEventListener('install', (event) => {
  event.waitUntil(self.skipWaiting());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    await self.clients.claim();
    const keys = await caches.keys();
    await Promise.all(keys.map((k) => caches.delete(k)));
    await self.registration.unregister();
    const clients = await self.clients.matchAll({ type: 'window' });
    for (const client of clients) {
      try {
        await client.navigate(client.url);
      } catch (_e) {
        // Some browsers reject navigate() during activate; reload from
        // the next page render still picks up the new bundle.
      }
    }
  })());
});

self.addEventListener('fetch', (event) => {
  event.respondWith(fetch(event.request));
});
