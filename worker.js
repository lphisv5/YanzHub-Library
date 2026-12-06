// ============================================================================
// YANZ Bypass & Edge Relay — Cloudflare Worker (ES Module)
// รองรับทั้ง /api/services, /api/bypass, /api/health และ /relay
// ============================================================================

const UPSTREAM_PRIMARY = 'https://api.bypass.vip/bypass';
const UPSTREAM_FALLBACK = 'https://api.solar-x.top/api/v1/bypass';

const SERVICES = {
  linkvertise:   { name: 'Linkvertise',            category: 'Link Bypass', placeholder: 'https://linkvertise.com/...' },
  lootlabs:      { name: 'LootLabs / Loot-Link',   category: 'Link Bypass', placeholder: 'https://loot-link.com/s?...' },
  workink:       { name: 'Work.ink',               category: 'Link Bypass', placeholder: 'https://work.ink/...' },
  admaven:       { name: 'AdMaven',                category: 'Link Bypass', placeholder: 'https://best-links.org/...' },
  boostink:      { name: 'Boost.ink',              category: 'Link Bypass', placeholder: 'https://boost.ink/...' },
  sub2unlock:    { name: 'Sub2Unlock',             category: 'Social Lock', placeholder: 'https://sub2unlock.com/...' },
  sub2get:       { name: 'Sub2Get',                category: 'Social Lock', placeholder: 'https://www.sub2get.com/...' },
  mboost:        { name: 'Mboost.me',              category: 'Social Lock', placeholder: 'https://mboost.me/...' },
  rekonise:      { name: 'Rekonise',               category: 'Social Lock', placeholder: 'https://rekonise.com/...' },
  socialwolvez:  { name: 'SocialWolvez',           category: 'Social Lock', placeholder: 'https://socialwolvez.com/...' },
  letsboost:     { name: "Let'sBoost",             category: 'Social Lock', placeholder: 'https://letsboost.net/...' },
  ytsubme:       { name: 'Ytsubme',                category: 'Social Lock', placeholder: 'https://ytsubme.com/...' },
  tinylink:      { name: 'Tinylink',               category: 'Shortener',   placeholder: 'https://tinylink.onl/...' },
  shrinkme:      { name: 'ShrinkMe.io',            category: 'Shortener',   placeholder: 'https://shrinkme.io/...' },
  shrinkearn:    { name: 'ShrinkEarn',             category: 'Shortener',   placeholder: 'https://shrinkearn.com/...' },
  ouoio:         { name: 'Ouo.io / Ouo.press',     category: 'Shortener',   placeholder: 'https://ouo.io/...' },
  exeio:         { name: 'Exe.io',                 category: 'Shortener',   placeholder: 'https://exe.io/...' },
  bcvc:          { name: 'Bc.vc',                  category: 'Shortener',   placeholder: 'https://bc.vc/...' },
  adfly:         { name: 'Adf.ly / LinkShrink',    category: 'Shortener',   placeholder: 'https://adf.ly/...' },
  unshorten:     { name: 'Bit.ly / TinyURL',       category: 'Shortener',   placeholder: 'https://bit.ly/...' },
  platoboost:    { name: 'PlatoBoost / Delta Key', category: 'Key System',  placeholder: 'https://gateway.platoboost.com/...' },
  fluxus:        { name: 'Fluxus Key System',      category: 'Key System',  placeholder: 'https://flux.li/android/external/...' },
  codex:         { name: 'Codex Key System',       category: 'Key System',  placeholder: 'https://mobile.codex.lol/...' },
  arceusx:       { name: 'Arceus X Key',           category: 'Key System',  placeholder: 'https://spdmteam.com/key-system...' },
  hydrogen:      { name: 'Hydrogen Key',           category: 'Key System',  placeholder: 'https://hydrogen.sh/...' },
  trigon:        { name: 'Trigon Evo Key',         category: 'Key System',  placeholder: 'https://trigonevo.com/...' },
  vegax:         { name: 'Vega X Key',             category: 'Key System',  placeholder: 'https://pandadevelopment.net/...' }
};

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization'
};

function jsonResponse(payload, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS_HEADERS }
  });
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const primaryApi = env.UPSTREAM_PRIMARY || UPSTREAM_PRIMARY;
    const fallbackApi = env.UPSTREAM_FALLBACK || UPSTREAM_FALLBACK;

    // 1. Health Check
    if (url.pathname === '/api/health') {
      const colo = request.cf?.colo || 'EDGE';
      return jsonResponse({
        status: 'online',
        behindCloudflare: true,
        egressIp: `Cloudflare Edge (${colo})`,
        via: 'Cloudflare Workers',
        servicesCount: Object.keys(SERVICES).length
      });
    }

    // 2. Service List (ซ่อน Upstream URLs)
    if (url.pathname === '/api/services') {
      const services = Object.entries(SERVICES).map(([id, cfg]) => ({ id, ...cfg }));
      return jsonResponse({ services });
    }

    // 3. Edge Relay สำหรับให้ server.js ส่งคำขอผ่าน Cloudflare
    if (url.pathname === '/relay') {
      const target = url.searchParams.get('target');
      if (!target || !/^https?:\/\/.+/i.test(target)) {
        return jsonResponse({ error: 'Invalid relay target' }, 400);
      }
      const upstream = await fetch(target, {
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36',
          'Accept': 'application/json, text/plain, */*'
        }
      });
      const bodyText = await upstream.text();
      return new Response(bodyText, {
        status: upstream.status,
        headers: { 'Content-Type': 'application/json; charset=utf-8', ...CORS_HEADERS }
      });
    }

    // 4. Direct Bypass API บน Cloudflare Worker
    if (url.pathname === '/api/bypass' && request.method === 'POST') {
      const body = await request.json().catch(() => ({}));
      const { service, url: targetLink } = body;

      if (!service || !SERVICES[service]) {
        return jsonResponse({ success: false, error: 'Unsupported service selected.' }, 400);
      }
      if (!targetLink || !/^https?:\/\/.+/i.test(targetLink.trim())) {
        return jsonResponse({ success: false, error: 'Invalid target URL.' }, 400);
      }

      for (const endpoint of [primaryApi, fallbackApi]) {
        try {
          const res = await fetch(`${endpoint}?url=${encodeURIComponent(targetLink.trim())}`, {
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36',
              'Accept': 'application/json, text/plain, */*'
            }
          });
          const text = await res.text();
          let data;
          try {
            data = JSON.parse(text);
          } catch (_) {
            if (res.ok && text.trim() && !text.includes('<html')) {
              return jsonResponse({ success: true, result: text.trim(), via: 'Cloudflare Workers Edge' });
            }
            continue;
          }

          const result = data.result || data.destination || data.bypassed || data.key || data.url;
          if (res.ok && result) {
            return jsonResponse({ success: true, result: String(result).trim(), via: 'Cloudflare Workers Edge' });
          }
        } catch (_) {}
      }

      return jsonResponse({ success: false, error: 'All upstream endpoints failed on Cloudflare Edge.' }, 502);
    }

    return jsonResponse({ error: 'Not Found' }, 404);
  }
};
