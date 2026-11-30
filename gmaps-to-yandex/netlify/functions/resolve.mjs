// Resolves a Google Maps link (short or long) to latitude/longitude.
const UA =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36";

const ALLOWED = /^(maps\.app\.goo\.gl|goo\.gl|g\.co|(www\.|maps\.)?google\.[a-z.]{2,6})$/i;

function checkUrl(u) {
  const url = new URL(u);
  if (url.protocol !== "https:" && url.protocol !== "http:") throw new Error("bad protocol");
  if (!ALLOWED.test(url.hostname)) throw new Error("not a Google Maps link");
  return url;
}

const num = (s) => Number.parseFloat(s);
const valid = (lat, lng) =>
  Number.isFinite(lat) && Number.isFinite(lng) && Math.abs(lat) <= 90 && Math.abs(lng) <= 180;

// Coordinates written directly in a Google Maps URL.
export function coordsFromUrl(href) {
  const s = decodeURIComponent(href);
  const pats = [
    /!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)/, // exact pin
    /[?&](?:q|query|ll|center|destination|daddr)=(-?\d+\.\d+)\s*,\s*(-?\d+\.\d+)/,
    /\/search\/(-?\d+\.\d+)\s*,\s*\+?(-?\d+\.\d+)/,
    /\/place\/(-?\d+\.\d+)\s*,\s*\+?(-?\d+\.\d+)/,
    /@(-?\d+\.\d+),(-?\d+\.\d+)/, // map view centre
  ];
  for (const p of pats) {
    const m = s.match(p);
    if (m && valid(num(m[1]), num(m[2]))) return { lat: num(m[1]), lng: num(m[2]), source: "url" };
  }
  return null;
}

function nameFromUrl(href) {
  const m = href.match(/\/place\/([^/@?]+)/);
  if (!m) return null;
  try {
    const n = decodeURIComponent(m[1].replace(/\+/g, " "));
    return /^-?\d+\.\d+,/.test(n) ? null : n;
  } catch {
    return null;
  }
}

async function get(url) {
  checkUrl(url);
  const res = await fetch(url, {
    redirect: "follow",
    headers: { "user-agent": UA, "accept-language": "en" },
  });
  return res;
}

// For place links without coordinates in the URL, ask Google's place preview data.
async function coordsFromPlacePage(href) {
  const page = await (await get(href)).text();
  const fromPage = coordsFromUrl(page.match(/https:\/\/[^"'\s]*!3d-?\d+\.\d+!4d-?\d+\.\d+[^"'\s]*/)?.[0] || "");
  if (fromPage) return fromPage;
  const link = page.match(/href="(\/maps\/preview\/place[^"]+)"/);
  if (!link) return null;
  const previewUrl = "https://www.google.com" + link[1].replace(/&amp;/g, "&");
  const data = await (await get(previewUrl)).text();
  // Place coordinates sit right before the place id: [null,null,LAT,LNG],"0x..:0x.."
  let m = data.match(/\[null,null,(-?\d+\.\d+),(-?\d+\.\d+)\],"0x[0-9a-f]+:0x[0-9a-f]+"/);
  if (m && valid(num(m[1]), num(m[2]))) return { lat: num(m[1]), lng: num(m[2]), source: "place" };
  // Fallback: viewport [[alt,LNG,LAT],...] at the start of the response.
  m = data.match(/^\)\]\}'\s*\[null,null,null,null,\[\[[\d.]+,(-?\d+\.\d+),(-?\d+\.\d+)\]/);
  if (m && valid(num(m[2]), num(m[1]))) return { lat: num(m[2]), lng: num(m[1]), source: "viewport" };
  return null;
}

export async function resolve(input) {
  const found = String(input || "").match(/https?:\/\/[^\s"'<>]+/);
  if (!found) throw new Error("no link");
  const start = checkUrl(found[0]).href;
  const res = await get(start);
  const finalUrl = res.url || start;
  checkUrl(finalUrl);
  const name = nameFromUrl(finalUrl);
  const c = coordsFromUrl(finalUrl) || (await coordsFromPlacePage(finalUrl));
  if (!c) throw new Error("no coordinates");
  const lat = Math.round(c.lat * 1e6) / 1e6;
  const lng = Math.round(c.lng * 1e6) / 1e6;
  return { lat, lng, name, source: c.source, finalUrl };
}

export default async (req) => {
  let input = new URL(req.url).searchParams.get("url");
  if (!input && req.method === "POST") {
    try { input = (await req.json()).url; } catch {}
  }
  try {
    return Response.json(await resolve(input));
  } catch (e) {
    return Response.json({ error: String(e.message || e) }, { status: 400 });
  }
};

export const config = { path: "/api/resolve" };
