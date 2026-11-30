# Google Maps → Yandex Maps converter

Live: https://gmaps-to-yandex.netlify.app (Netlify site `gmaps-to-yandex`)

Paste a Google Maps link (short `maps.app.goo.gl` or full) and get latitude,
longitude and a Yandex Maps link.

- `public/index.html` — the page (Arabic, RTL).
- `netlify/functions/resolve.mjs` — `/api/resolve?url=...` follows the short
  link, reads coordinates from the URL, or for place links without them,
  from Google's place preview data. Only Google hosts are fetched.

Deploy: from this folder, `netlify deploy --prod` (it is a standalone site; the
repo root's Next.js app is unaffected).
