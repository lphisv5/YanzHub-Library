const dns = require('dns');
dns.setDefaultResultOrder('ipv4first');

require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const http = require('http');
const https = require('https');
const net = require('net');
const { Agent, ProxyAgent, fetch: undiciFetch } = require('undici');
const { SocksProxyAgent } = require('socks-proxy-agent');

const app = express();
const PORT = process.env.PORT || 3000;

// รองรับ Cloudflare Proxy (Orange Cloud) และ Cloudflare Tunnel (cloudflared)
app.set('trust proxy', true);

app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'CF-Connecting-IP', 'X-Forwarded-For']
}));
app.use(express.json({ limit: '1mb' }));
app.use(express.static(path.join(__dirname, 'public')));

// ============================================================================
// รายชื่อ 27 บริการ Bypass (ซ่อน Upstream API URLs ไว้ฝั่ง Server เท่านั้น)
// ============================================================================
const UPSTREAM_PRIMARY = process.env.UPSTREAM_PRIMARY || 'https://api.bypass.vip/bypass';
const UPSTREAM_FALLBACK = process.env.UPSTREAM_FALLBACK || 'https://api.solar-x.top/api/v1/bypass';
const DEFAULT_CF_RELAY = process.env.CF_WORKER_RELAY || '';

const SERVICES = {
  // Link Bypass
  linkvertise:   { name: 'Linkvertise',          category: 'Link Bypass', placeholder: 'https://linkvertise.com/...',          apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  lootlabs:      { name: 'LootLabs / Loot-Link', category: 'Link Bypass', placeholder: 'https://loot-link.com/s?...',        apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  workink:       { name: 'Work.ink',             category: 'Link Bypass', placeholder: 'https://work.ink/...',                 apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  admaven:       { name: 'AdMaven',              category: 'Link Bypass', placeholder: 'https://best-links.org/...',           apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  boostink:      { name: 'Boost.ink',            category: 'Link Bypass', placeholder: 'https://boost.ink/...',                apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },

  // Social Lock
  sub2unlock:    { name: 'Sub2Unlock',           category: 'Social Lock', placeholder: 'https://sub2unlock.com/...',           apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  sub2get:       { name: 'Sub2Get',              category: 'Social Lock', placeholder: 'https://www.sub2get.com/...',          apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  mboost:        { name: 'Mboost.me',            category: 'Social Lock', placeholder: 'https://mboost.me/...',                apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  rekonise:      { name: 'Rekonise',             category: 'Social Lock', placeholder: 'https://rekonise.com/...',             apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  socialwolvez:  { name: 'SocialWolvez',         category: 'Social Lock', placeholder: 'https://socialwolvez.com/...',         apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  letsboost:     { name: "Let'sBoost",           category: 'Social Lock', placeholder: 'https://letsboost.net/...',            apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  ytsubme:       { name: 'Ytsubme',              category: 'Social Lock', placeholder: 'https://ytsubme.com/...',              apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },

  // Shortener
  tinylink:      { name: 'Tinylink',             category: 'Shortener',   placeholder: 'https://tinylink.onl/...',             apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  shrinkme:      { name: 'ShrinkMe.io',          category: 'Shortener',   placeholder: 'https://shrinkme.io/...',              apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  shrinkearn:    { name: 'ShrinkEarn',           category: 'Shortener',   placeholder: 'https://shrinkearn.com/...',           apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  ouoio:         { name: 'Ouo.io / Ouo.press',   category: 'Shortener',   placeholder: 'https://ouo.io/...',                   apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  exeio:         { name: 'Exe.io',               category: 'Shortener',   placeholder: 'https://exe.io/...',                   apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  bcvc:          { name: 'Bc.vc',                category: 'Shortener',   placeholder: 'https://bc.vc/...',                    apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  adfly:         { name: 'Adf.ly / LinkShrink',  category: 'Shortener',   placeholder: 'https://adf.ly/...',                   apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  unshorten:     { name: 'Bit.ly / TinyURL',     category: 'Shortener',   placeholder: 'https://bit.ly/...',                   apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },

  // Key System
  platoboost:    { name: 'PlatoBoost / Delta Key', category: 'Key System', placeholder: 'https://gateway.platoboost.com/...', apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  fluxus:        { name: 'Fluxus Key System',      category: 'Key System', placeholder: 'https://flux.li/android/external/...', apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  codex:         { name: 'Codex Key System',       category: 'Key System', placeholder: 'https://mobile.codex.lol/...',       apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  arceusx:       { name: 'Arceus X Key',           category: 'Key System', placeholder: 'https://spdmteam.com/key-system...', apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  hydrogen:      { name: 'Hydrogen Key',           category: 'Key System', placeholder: 'https://hydrogen.sh/...',            apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  trigon:        { name: 'Trigon Evo Key',         category: 'Key System', placeholder: 'https://trigonevo.com/...',          apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK },
  vegax:         { name: 'Vega X Key',             category: 'Key System', placeholder: 'https://pandadevelopment.net/...',   apiUrl: UPSTREAM_PRIMARY, fallbackUrl: UPSTREAM_FALLBACK }
};

// ============================================================================
// Cloudflare DNS-over-HTTPS (1.1.1.1) Resolver ป้องกัน ISP บล็อกโดเมน
// ============================================================================
const dohCache = new Map();

async function resolveViaCloudflareDoH(hostname) {
  if (net.isIP(hostname)) return hostname;

  const cached = dohCache.get(hostname);
  if (cached && cached.expires > Date.now()) {
    return cached.ip;
  }

  // ใช้ IP 1.1.1.1 โดยตรงเพื่อไม่ต้องพึ่งพา DNS ของ ISP
  const dohUrl = `https://1.1.1.1/dns-query?name=${encodeURIComponent(hostname)}&type=A`;
  const res = await fetch(dohUrl, {
    headers: { Accept: 'application/dns-json' },
    signal: AbortSignal.timeout(5000)
  });

  if (!res.ok) throw new Error('Cloudflare DoH lookup failed');
  const data = await res.json();
  const aRecord = Array.isArray(data.Answer)
    ? data.Answer.find((ans) => ans.type === 1 && net.isIPv4(ans.data))
    : null;

  if (!aRecord) throw new Error(`No A record found via 1.1.1.1 for ${hostname}`);

  dohCache.set(hostname, {
    ip: aRecord.data,
    expires: Date.now() + Math.max((aRecord.TTL || 60) * 1000, 30000)
  });

  return aRecord.data;
}

function cloudflareDohLookup(hostname, options, callback) {
  if (typeof options === 'function') {
    callback = options;
    options = {};
  }

  resolveViaCloudflareDoH(hostname)
    .then((ip) => {
      if (options && options.all) {
        callback(null, [{ address: ip, family: 4 }]);
      } else {
        callback(null, ip, 4);
      }
    })
    .catch(() => {
      // Fallback กลับไปใช้ System DNS หาก DoH ไม่สามารถเข้าถึงได้
      dns.lookup(hostname, { ...options, family: 4 }, callback);
    });
}

const cloudflareDohAgent = new Agent({
  connect: {
    family: 4,
    timeout: 15000,
    lookup: cloudflareDohLookup
  }
});

// ============================================================================
// ระบบส่ง Request ผ่าน VPN Proxy / Cloudflare Worker Relay / Cloudflare 1.1.1.1
// ============================================================================
async function sendThroughTunnel(targetUrl, routing = {}) {
  const {
    mode = 'auto',        // 'auto' | 'vpn-proxy' | 'cf-relay'
    vpnProxy = '',
    cfRelayUrl = ''
  } = routing;

  const defaultHeaders = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'en-US,en;q=0.9',
    'Cache-Control': 'no-cache'
  };

  // โหมด 1: วิ่งผ่าน Cloudflare Worker Edge Relay
  const activeRelay = (mode === 'cf-relay' ? (cfRelayUrl || DEFAULT_CF_RELAY) : '').trim();
  if (activeRelay) {
    const relayEndpoint = `${activeRelay.replace(/\/+$/, '')}/relay?target=${encodeURIComponent(targetUrl)}`;
    const relayRes = await undiciFetch(relayEndpoint, {
      method: 'GET',
      headers: defaultHeaders,
      dispatcher: cloudflareDohAgent,
      signal: AbortSignal.timeout(25000)
    });
    return {
      ok: relayRes.ok,
      status: relayRes.status,
      via: 'Cloudflare Worker Edge',
      text: async () => relayRes.text()
    };
  }

  // โหมด 2: วิ่งผ่าน VPN Proxy (HTTP / HTTPS / SOCKS5 เช่น WARP 127.0.0.1:40000)
  const activeProxy = (
    mode === 'vpn-proxy' && vpnProxy
      ? vpnProxy
      : (process.env.HTTPS_PROXY || process.env.HTTP_PROXY || process.env.ALL_PROXY || '')
  ).trim();

  if (activeProxy && /^socks/i.test(activeProxy)) {
    return new Promise((resolve, reject) => {
      const parsed = new URL(targetUrl);
      const isHttps = parsed.protocol === 'https:';
      const agent = new SocksProxyAgent(activeProxy);
      const transport = isHttps ? https : http;

      const req = transport.request(
        {
          hostname: parsed.hostname,
          port: parsed.port || (isHttps ? 443 : 80),
          path: parsed.pathname + parsed.search,
          method: 'GET',
          headers: defaultHeaders,
          agent,
          timeout: 25000
        },
        (res) => {
          let raw = '';
          res.setEncoding('utf8');
          res.on('data', (chunk) => { raw += chunk; });
          res.on('end', () => {
            resolve({
              ok: res.statusCode >= 200 && res.statusCode < 300,
              status: res.statusCode || 500,
              via: 'VPN SOCKS5 Tunnel',
              text: async () => raw
            });
          });
        }
      );

      req.on('timeout', () => req.destroy(new Error('VPN SOCKS5 tunnel timeout (25s)')));
      req.on('error', (err) => reject(err));
      req.end();
    });
  }

  if (activeProxy) {
    const proxyDispatcher = new ProxyAgent({
      uri: activeProxy,
      connect: { family: 4, timeout: 15000 }
    });
    const proxyRes = await undiciFetch(targetUrl, {
      method: 'GET',
      headers: defaultHeaders,
      dispatcher: proxyDispatcher,
      signal: AbortSignal.timeout(25000)
    });
    return {
      ok: proxyRes.ok,
      status: proxyRes.status,
      via: 'VPN HTTP Proxy',
      text: async () => proxyRes.text()
    };
  }

  // โหมด 3 (ค่าเริ่มต้น): Cloudflare 1.1.1.1 DoH + System VPN (WARP / WireGuard)
  const directRes = await undiciFetch(targetUrl, {
    method: 'GET',
    headers: defaultHeaders,
    dispatcher: cloudflareDohAgent,
    signal: AbortSignal.timeout(25000)
  });

  return {
    ok: directRes.ok,
    status: directRes.status,
    via: 'Cloudflare 1.1.1.1 DoH',
    text: async () => directRes.text()
  };
}

// ============================================================================
// API 1: ตรวจสอบสถานะ Server + Cloudflare + VPN (/api/health)
// ============================================================================
app.get('/api/health', async (req, res) => {
  const mode = typeof req.query.mode === 'string' ? req.query.mode : 'auto';
  const vpnProxy = typeof req.query.proxy === 'string' ? req.query.proxy.trim() : '';
  const cfRelayUrl = typeof req.query.relay === 'string' ? req.query.relay.trim() : '';
  const behindCloudflare = Boolean(req.headers['cf-ray'] || req.headers['cf-connecting-ip']);

  try {
    // ตรวจสอบผ่าน Cloudflare Trace (รวดเร็วและเสถียรกว่า ipify)
    const traceRes = await sendThroughTunnel('https://1.1.1.1/cdn-cgi/trace', {
      mode,
      vpnProxy,
      cfRelayUrl
    });
    const traceText = await traceRes.text();
    const lines = Object.fromEntries(
      traceText
        .trim()
        .split('\n')
        .map((line) => line.split('='))
        .filter((pair) => pair.length === 2)
    );

    const rawIp = lines.ip || '';
    const parts = rawIp.split('.');
    const maskedIp = parts.length === 4 ? `${parts[0]}.${parts[1]}.*.*` : (rawIp || 'Connected');
    const warpStatus = lines.warp && lines.warp !== 'off' ? ` • WARP: ${lines.warp.toUpperCase()}` : '';
    const colo = lines.colo ? ` (${lines.colo})` : '';

    return res.json({
      status: 'online',
      behindCloudflare,
      egressIp: `${maskedIp}${colo}${warpStatus}`,
      via: traceRes.via,
      servicesCount: Object.keys(SERVICES).length
    });
  } catch (err) {
    return res.json({
      status: 'online',
      behindCloudflare,
      egressIp: 'Tunnel Unreachable',
      warning: err.message,
      servicesCount: Object.keys(SERVICES).length
    });
  }
});

// ============================================================================
// API 2: ส่งรายชื่อ 27 บริการให้ Frontend (ไม่ส่ง apiUrl ออกไป)
// ============================================================================
app.get('/api/services', (req, res) => {
  const safeList = Object.entries(SERVICES).map(([id, cfg]) => ({
    id,
    name: cfg.name,
    category: cfg.category,
    placeholder: cfg.placeholder
  }));
  res.json({ services: safeList });
});

// ============================================================================
// API 3: ประมวลผล Bypass (/api/bypass)
// ============================================================================
app.post('/api/bypass', async (req, res) => {
  const { service, url, routingMode = 'auto', vpnProxy = '', cfRelayUrl = '' } = req.body || {};

  if (!service || !SERVICES[service]) {
    return res.status(400).json({ success: false, error: 'Invalid or unsupported bypass service.' });
  }

  if (!url || typeof url !== 'string' || !/^https?:\/\/.+/i.test(url.trim())) {
    return res.status(400).json({ success: false, error: 'Please enter a valid URL starting with http:// or https://' });
  }

  if (routingMode === 'vpn-proxy' && vpnProxy && !/^(https?|socks4|socks5):\/\/.+/i.test(vpnProxy.trim())) {
    return res.status(400).json({
      success: false,
      error: 'Invalid VPN Proxy format. Example: socks5://127.0.0.1:40000 or http://127.0.0.1:7890'
    });
  }

  if (routingMode === 'cf-relay' && !(cfRelayUrl || DEFAULT_CF_RELAY)) {
    return res.status(400).json({
      success: false,
      error: 'Please enter your Cloudflare Worker URL (e.g. https://yanz-relay.yourname.workers.dev).'
    });
  }

  const targetLink = url.trim();
  const svcConfig = SERVICES[service];
  const endpointsToTry = [svcConfig.apiUrl, svcConfig.fallbackUrl].filter(Boolean);
  let lastError = 'Upstream API did not respond.';

  for (const endpoint of endpointsToTry) {
    for (let attempt = 1; attempt <= 2; attempt++) {
      try {
        const queryUrl = `${endpoint}?url=${encodeURIComponent(targetLink)}`;
        const upstreamRes = await sendThroughTunnel(queryUrl, {
          mode: routingMode,
          vpnProxy,
          cfRelayUrl
        });
        const rawBody = await upstreamRes.text();

        let data;
        try {
          data = JSON.parse(rawBody);
        } catch (_) {
          if (upstreamRes.ok && rawBody && rawBody.trim().length > 0 && !rawBody.includes('<html')) {
            return res.json({
              success: true,
              result: rawBody.trim(),
              via: upstreamRes.via
            });
          }
          throw new Error(`Upstream returned HTTP ${upstreamRes.status} (Blocked or Non-JSON)`);
        }

        const resolvedValue =
          data.result ||
          data.destination ||
          data.bypassed ||
          data.key ||
          data.url ||
          (data.data && (data.data.result || data.data.url || data.data.key));

        if (upstreamRes.ok && resolvedValue) {
          return res.json({
            success: true,
            result: String(resolvedValue).trim(),
            via: upstreamRes.via
          });
        }

        lastError = data.message || data.error || `Upstream status ${upstreamRes.status}`;
      } catch (err) {
        lastError = err.message || 'Connection failed';
        await new Promise((r) => setTimeout(r, 400 * attempt));
      }
    }
  }

  return res.status(502).json({
    success: false,
    error: `Bypass failed (${lastError}). Switch Routing Mode to VPN Proxy or Cloudflare Worker Relay.`
  });
});

app.get('*', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

// Global JSON Error Handler (ป้องกัน Server ส่ง HTML Error กลับไปทำให้หน้าเว็บค้าง)
app.use((err, req, res, next) => {
  console.error('[YANZ Error]', err);
  res.status(500).json({
    success: false,
    error: err.message || 'Internal proxy error'
  });
});

app.listen(PORT, () => {
  console.log(`[YANZ] Server running on http://localhost:${PORT} (Cloudflare 1.1.1.1 DoH + VPN Ready)`);
});
