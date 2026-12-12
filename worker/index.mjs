// Worker de Cloudflare: sirve la SPA y cachea en el borde el catálogo
// público y los archivos de media versionados. Las rutas privadas,
// autenticadas o que no son GET nunca pasan por la caché compartida.

const PUBLIC_API = /^\/v1\/(?:categories|catalog\/[a-z0-9-]+)\/?$/;
const CATALOG_POLICY = { fresh: 300, stale: 86400, immutable: false };
const MEDIA_POLICY = { fresh: 2592000, stale: 0, immutable: true };
const FORWARDED_HEADERS = ['Accept', 'Accept-Language', 'Authorization', 'Origin', 'User-Agent'];

export async function handle(request, env, ctx, deps = {}) {
  const cache = deps.cache ?? caches.default;
  const fetchOrigin = deps.fetch ?? fetch;
  const origin = (env.API_ORIGIN || '').replace(/\/+$/, '');
  const url = new URL(request.url);

  if (!origin || request.method !== 'GET') {
    return env.ASSETS.fetch(request);
  }
  if (url.pathname.startsWith('/media/')) {
    return cached(request, env, ctx, fetchOrigin, cache, MEDIA_POLICY);
  }
  if (PUBLIC_API.test(url.pathname)) {
    if (request.headers.get('Authorization')) {
      return fetchFromOrigin(request, env, fetchOrigin);
    }
    return cached(request, env, ctx, fetchOrigin, cache, CATALOG_POLICY);
  }
  return env.ASSETS.fetch(request);
}

export default {
  fetch(request, env, ctx) {
    return handle(request, env, ctx);
  },
};

async function cached(request, env, ctx, fetchOrigin, cache, policy) {
  const key = cacheKey(request);
  const hit = await cache.match(key);
  if (hit) {
    const storedAt = Number(hit.headers.get('x-pillara-cached-at') || 0);
    const age = (Date.now() - storedAt) / 1000;
    if (age <= policy.fresh) {
      return exposed(hit);
    }
    if (policy.stale > 0 && age <= policy.fresh + policy.stale) {
      ctx.waitUntil(revalidate(key, request, env, fetchOrigin, cache, policy));
      return exposed(hit);
    }
  }
  const response = await fetchFromOrigin(request, env, fetchOrigin);
  if (response.ok) {
    ctx.waitUntil(cache.put(key, stored(response.clone(), policy)));
  }
  return response;
}

async function revalidate(key, request, env, fetchOrigin, cache, policy) {
  try {
    const response = await fetchFromOrigin(request, env, fetchOrigin);
    if (response.ok) {
      await cache.put(key, stored(response, policy));
    }
  } catch {
    // Si la revalidación falla se conserva la copia vieja hasta su expiración.
  }
}

function fetchFromOrigin(request, env, fetchOrigin) {
  const url = new URL(request.url);
  const target = new URL(url.pathname + url.search, env.API_ORIGIN);
  const headers = new Headers();
  for (const name of FORWARDED_HEADERS) {
    const value = request.headers.get(name);
    if (value) headers.set(name, value);
  }
  return fetchOrigin(new Request(target, { method: request.method, headers }));
}

function cacheKey(request) {
  const url = new URL(request.url);
  url.searchParams.set('__pillara_origin', request.headers.get('Origin') || '');
  return new Request(url.toString(), { method: 'GET' });
}

function stored(response, policy) {
  const headers = new Headers(response.headers);
  headers.set(
    'Cache-Control',
    policy.immutable
      ? `public, max-age=${policy.fresh}, immutable`
      : `public, max-age=${policy.fresh + policy.stale}`,
  );
  headers.set('x-pillara-cached-at', String(Date.now()));
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

function exposed(response) {
  const headers = new Headers(response.headers);
  headers.delete('x-pillara-cached-at');
  headers.set('X-Pillara-Cache', 'HIT');
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}
