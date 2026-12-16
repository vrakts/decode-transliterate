// Offline support for the installed web app (PWA).
//
// Flutter's own flutter_service_worker.js only unregisters itself, so this
// worker caches what the app loads: pages are fetched from the network first
// (so a new deploy shows up), everything else is served from the cache and
// refreshed in the background.

const CACHE = 'decode-transliterate-v1';

const SHELL = [
  './',
  'index.html',
  'flutter_bootstrap.js',
  'main.dart.js',
  'manifest.json',
  'favicon.png',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) => cache.addAll(SHELL)).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

// The page sends the URLs it loaded before this worker took control.
self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'cache-urls') {
    const urls = event.data.urls.filter((url) => new URL(url).origin === self.location.origin);
    event.waitUntil(
      caches.open(CACHE).then((cache) =>
        Promise.all(urls.map((url) => cache.match(url).then((hit) => hit || cache.add(url).catch(() => {})))),
      ),
    );
  }
});

async function networkFirst(request) {
  const cache = await caches.open(CACHE);
  try {
    const response = await fetch(request);
    if (response.ok) cache.put(request, response.clone());
    return response;
  } catch (e) {
    return (await cache.match(request)) || (await cache.match('index.html'));
  }
}

async function staleWhileRevalidate(request, event) {
  const cache = await caches.open(CACHE);
  const cached = await cache.match(request);
  const update = fetch(request).then((response) => {
    if (response.ok) cache.put(request, response.clone());
    return response;
  });
  if (cached) {
    event.waitUntil(update.catch(() => {}));
    return cached;
  }
  return update;
}

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;

  const path = new URL(request.url).pathname;
  const isPage = request.mode === 'navigate'
    || path.endsWith('/') || path.endsWith('index.html')
    || path.endsWith('flutter_bootstrap.js') || path.endsWith('version.json');

  event.respondWith(isPage ? networkFirst(request) : staleWhileRevalidate(request, event));
});
