"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const { createService, DEFAULT_GAME, DEFAULT_PROTOCOL } = require("./server");

async function withService(options, run) {
  const service = createService(options);
  await new Promise((resolve) => service.server.listen(0, "127.0.0.1", resolve));
  const address = service.server.address();
  const base = `http://127.0.0.1:${address.port}`;
  try { await run(base, service); }
  finally { await new Promise((resolve) => service.server.close(resolve)); }
}

async function post(base, path, body, token = "") {
  return fetch(base + path, {
    method: "POST",
    headers: { "content-type": "application/json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify(body),
  });
}

async function get(base, path, token = "") {
  return fetch(base + path, { headers: token ? { authorization: `Bearer ${token}` } : {} });
}

const queuePayload = (port = 24590) => ({
  game: DEFAULT_GAME, protocol: DEFAULT_PROTOCOL, mode: "BOUNTY", platform: "test", client: "MECH_JOCKEYS", port,
});

test("pairs two tickets and returns host/client roles with the host UDP endpoint", async () => {
  await withService({ host: "203.0.113.8" }, async (base) => {
    const firstResponse = await post(base, "/queue", queuePayload(24600));
    const first = await firstResponse.json();
    assert.equal(first.status, "waiting");
    const secondResponse = await post(base, "/queue", queuePayload(24590));
    const second = await secondResponse.json();
    const host = await (await get(base, `/queue/${first.ticket}`)).json();
    const client = await (await get(base, `/queue/${second.ticket}`)).json();
    assert.equal(host.status, "matched");
    assert.equal(host.role, "host");
    assert.equal(host.address, "203.0.113.8");
    assert.equal(host.port, 24600);
    assert.equal(client.status, "matched");
    assert.equal(client.role, "client");
    assert.equal(client.address, "203.0.113.8");
    assert.equal(client.port, 24600);
  });
});

test("uses the configured default UDP port when a client omits it", async () => {
  await withService({ host: "203.0.113.8", port: 24650 }, async (base) => {
    const created = await (await post(base, "/queue", { ...queuePayload(), port: undefined })).json();
    await post(base, "/queue", queuePayload());
    const matched = await (await get(base, `/queue/${created.ticket}`)).json();
    assert.equal(matched.status, "matched");
    assert.equal(matched.port, 24650);
  });
});

test("rejects incompatible protocols and invalid ports", async () => {
  await withService({ host: "203.0.113.8" }, async (base) => {
    const badProtocol = await post(base, "/queue", { ...queuePayload(), protocol: 99 });
    assert.equal(badProtocol.status, 400);
    const badPort = await post(base, "/queue", queuePayload(70000));
    assert.equal(badPort.status, 400);
  });
});

test("supports cancellation and reports expired or unknown tickets", async () => {
  await withService({ host: "203.0.113.8" }, async (base) => {
    const created = await (await post(base, "/queue", queuePayload())).json();
    assert.equal((await post(base, "/cancel", { ticket: created.ticket })).status, 200);
    assert.equal((await get(base, `/queue/${created.ticket}`)).status, 404);
  });
});

test("enforces optional bearer authentication", async () => {
  await withService({ host: "203.0.113.8", token: "test-secret" }, async (base) => {
    assert.equal((await get(base, "/health")).status, 401);
    assert.equal((await get(base, "/health", "test-secret")).status, 200);
    assert.equal((await post(base, "/queue", queuePayload(), "wrong")).status, 401);
  });
});

test("rate limits repeated queue requests from one address", async () => {
  await withService({ host: "203.0.113.8", maxQueueRequestsPerMinute: 2 }, async (base) => {
    assert.equal((await post(base, "/queue", queuePayload())).status, 200);
    assert.equal((await post(base, "/queue", queuePayload())).status, 200);
    assert.equal((await post(base, "/queue", queuePayload())).status, 429);
  });
});

test("expires waiting tickets when their owner stops polling", async () => {
  let clock = 1000;
  await withService({ host: "203.0.113.8", ttlMs: 90_000, now: () => clock }, async (base) => {
    const created = await (await post(base, "/queue", queuePayload())).json();
    clock += 15_001;
    assert.equal((await get(base, `/queue/${created.ticket}`)).status, 404);
    const health = await (await get(base, "/health")).json();
    assert.equal(health.queued, 0);
  });
});

test("expires stale queue tickets", async () => {
  let clock = 1000;
  await withService({ host: "203.0.113.8", ttlMs: 100, now: () => clock }, async (base) => {
    const created = await (await post(base, "/queue", queuePayload())).json();
    clock += 101;
    assert.equal((await get(base, `/queue/${created.ticket}`)).status, 404);
    const health = await (await get(base, "/health")).json();
    assert.equal(health.queued, 0);
  });
});
