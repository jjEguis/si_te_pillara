import assert from 'node:assert/strict';
import test from 'node:test';

import { handle } from './index.mjs';

function fakeCache() {
  const entries = new Map();
  return {
    entries,
    async match(request) {
      const hit = entries.get(request.url);
      return hit ? hit.clone() : undefined;
    },
    async put(request, response) {
      entries.set(request.url, response.clone());
    },
  };
}

function fakeAssets() {
  const calls = [];
  return {
    calls,
    fetch(request) {
      calls.push(request);
      return Promise.resolve(new Response('asset', { status: 200 }));
    },
  };
}

function fakeContext() {
  const pending = [];
  return {
    pending,
    waitUntil(promise) {
      pending.push(promise);
    },
  };
}

function setup(origin = () => originResponse()) {
  const cache = fakeCache();
  const assets = fakeAssets();
  const ctx = fakeContext();
  const calls = [];
  const fetch = async (request) => {
    calls.push(request);
    return origin(request);
  };
  const env = { API_ORIGIN: 'https://api.test', ASSETS: assets };
  const run = (path, init = {}) =>
    handle(new Request('https://app.test' + path, init), env, ctx, { cache, fetch });
  return { cache, assets, ctx, calls, run };
}

function originResponse(body = '{"ok":true}', headers = {}) {
  return new Response(body, {
    status: 200,
    headers: { 'Content-Type': 'application/json', ...headers },
  });
}

async function flush(ctx) {
  await Promise.all(ctx.pending);
  ctx.pending.length = 0;
}

test('cachea el catálogo público', async () => {
  const { run, calls, ctx } = setup();
  const first = await run('/v1/categories');
  assert.equal(first.headers.get('X-Pillara-Cache'), null);
  await flush(ctx);

  const second = await run('/v1/categories');
  assert.equal(second.headers.get('X-Pillara-Cache'), 'HIT');
  assert.equal(calls.length, 1);
  assert.equal(calls[0].headers.get('Authorization'), null);
});

test('no cachea rutas privadas, autenticadas ni POST', async () => {
  const { run, calls, assets } = setup();
  await run('/v1/games');
  await run('/v1/categories', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
  });
  assert.equal(calls.length, 0);
  assert.equal(assets.calls.length, 2);
});

test('una ruta pública autenticada va al origen sin caché', async () => {
  const { run, calls } = setup();
  await run('/v1/categories', { headers: { Authorization: 'Bearer token' } });
  assert.equal(calls.length, 1);
  assert.equal(calls[0].headers.get('Authorization'), 'Bearer token');
});

test('revalida en segundo plano la copia vieja', async () => {
  const { run, calls, cache, ctx } = setup();
  await run('/v1/catalog/trick');
  await flush(ctx);
  assert.equal(calls.length, 1);

  const [key, entry] = [...cache.entries.entries()][0];
  const headers = new Headers(entry.headers);
  headers.set('x-pillara-cached-at', String(Date.now() - 400_000));
  cache.entries.set(key, new Response(entry.body, { status: entry.status, headers }));

  const stale = await run('/v1/catalog/trick');
  assert.equal(stale.headers.get('X-Pillara-Cache'), 'HIT');
  assert.equal(ctx.pending.length, 1);

  await flush(ctx);
  assert.equal(calls.length, 2);
});

test('cachea media versionada como inmutable', async () => {
  const { run, cache, ctx } = setup(
    () => new Response('png', { status: 200, headers: { 'Content-Type': 'image/png' } }),
  );
  await run('/media/categories/trick/v1/emblem.png');
  await flush(ctx);
  const entry = [...cache.entries.values()][0];
  assert.equal(entry.headers.get('Cache-Control'), 'public, max-age=2592000, immutable');
});

test('separa la caché por origen CORS', async () => {
  const { run, calls, cache, ctx } = setup();
  await run('/v1/categories', { headers: { Origin: 'https://one.test' } });
  await flush(ctx);
  await run('/v1/categories', { headers: { Origin: 'https://two.test' } });
  await flush(ctx);
  assert.equal(calls.length, 2);
  assert.equal(cache.entries.size, 2);
});

test('no cachea respuestas de error', async () => {
  const { run, cache, ctx } = setup(() => new Response('boom', { status: 500 }));
  await run('/v1/categories');
  await flush(ctx);
  assert.equal(cache.entries.size, 0);
});

test('sirve assets cuando no hay API_ORIGIN configurado', async () => {
  const assets = fakeAssets();
  const ctx = fakeContext();
  const request = new Request('https://app.test/v1/categories');
  const response = await handle(
    request,
    { API_ORIGIN: '', ASSETS: assets },
    ctx,
    { cache: fakeCache(), fetch: () => assert.fail('no debe llamar al origen') },
  );
  assert.equal(await response.text(), 'asset');
  assert.equal(assets.calls.length, 1);
});
