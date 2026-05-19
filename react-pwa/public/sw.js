/// <reference lib="webworker" />
/* eslint-disable no-restricted-globals */
const VERSION = "maak-sw-v1";
const CORE_CACHE = `${VERSION}-core`;
const MAP_CACHE = `${VERSION}-maps`;

const CORE_ASSETS = ["/", "/index.html", "/manifest.webmanifest", "/vite.svg"];

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches
      .open(CORE_CACHE)
      .then((cache) => cache.addAll(CORE_ASSETS))
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys.map((k) => {
            if (!k.startsWith(VERSION)) return caches.delete(k);
            return Promise.resolve();
          }),
        ),
      )
      .then(() => self.clients.claim()),
  );
});

function isMapTileRequest(url) {
  const u = url.hostname;
  return (
    u.includes("google.com") ||
    u.includes("googleapis.com") ||
    u.includes("gstatic.com") ||
    url.pathname.includes("/vt/") ||
    url.search.includes("map")
  );
}

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") return;

  const url = new URL(request.url);

  // Map tiles & static map assets: stale-while-revalidate for low bandwidth
  if (isMapTileRequest(url)) {
    event.respondWith(
      caches.open(MAP_CACHE).then(async (cache) => {
        const cached = await cache.match(request);
        const networkPromise = fetch(request)
          .then((res) => {
            if (res && res.ok) cache.put(request, res.clone());
            return res;
          })
          .catch(() => cached);
        return cached || networkPromise;
      }),
    );
    return;
  }

  // App shell / JS / CSS: network-first with cache fallback
  if (url.origin === self.location.origin) {
    event.respondWith(
      fetch(request)
        .then((res) => {
          const copy = res.clone();
          if (res.ok) {
            caches.open(CORE_CACHE).then((cache) => cache.put(request, copy));
          }
          return res;
        })
        .catch(() => caches.match(request).then((r) => r || caches.match("/index.html"))),
    );
  }
});
