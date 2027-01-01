"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const { createService, DEFAULT_GAME, DEFAULT_PROTOCOL } = require("./server");
const dgram = require("node:dgram");
const { createRelay, createRelayCredential } = require("./relay");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");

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

test("returns role-specific relay credentials for a matched public session", async () => {
  await withService({ host: "203.0.113.8", relayHost: "relay.example.net", relayPort: 24591, relaySecret: "0123456789abcdef0123456789abcdef" }, async (base) => {
    const first = await (await post(base, "/queue", queuePayload())).json();
    const second = await (await post(base, "/queue", queuePayload())).json();
    const host = await (await get(base, `/queue/${first.ticket}`)).json();
    const client = await (await get(base, `/queue/${second.ticket}`)).json();
    assert.equal(host.relay_host, "relay.example.net");
    assert.equal(host.relay_port, 24591);
    assert.equal(host.relay_session, client.relay_session);
    assert.notEqual(host.relay_token, client.relay_token);
    assert.match(host.transport_key, /^[a-f0-9]{64}$/i);
    assert.equal(host.transport_key, client.transport_key);
    assert.equal(host.relay_token, createRelayCredential("0123456789abcdef0123456789abcdef", host.relay_session, "host"));
    assert.equal(client.relay_token, createRelayCredential("0123456789abcdef0123456789abcdef", client.relay_session, "client"));
  });
});

test("UDP relay authenticates both roles and forwards datagrams in both directions", async () => {
  const secret = "0123456789abcdef0123456789abcdef";
  const relay = createRelay({ secret, port: 0, host: "127.0.0.1" });
  const address = await relay.listen();
  const host = dgram.createSocket("udp4");
  const client = dgram.createSocket("udp4");
  const session = "12345678-1234-4234-8234-123456789abc";
  const waitForPacket = (socket) => new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("UDP packet timeout")), 1000);
    socket.once("message", (message) => { clearTimeout(timer); resolve(message.toString()); });
  });
  const send = (socket, value) => new Promise((resolve, reject) => socket.send(Buffer.from(value), address.port, "127.0.0.1", (error) => error ? reject(error) : resolve()));
  try {
    host.bind(0, "127.0.0.1");
    client.bind(0, "127.0.0.1");
    await Promise.all([
      new Promise((resolve) => host.once("listening", resolve)),
      new Promise((resolve) => client.once("listening", resolve)),
    ]);
    await send(host, JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "host", token: createRelayCredential(secret, session, "host") }));
    await send(client, JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "client", token: createRelayCredential(secret, session, "client") }));
    await new Promise((resolve) => setTimeout(resolve, 20));
    const hostPacket = waitForPacket(host);
    await send(client, "client-to-host");
    assert.equal(await hostPacket, "client-to-host");
    const clientPacket = waitForPacket(client);
    await send(host, "host-to-client");
    assert.equal(await clientPacket, "host-to-client");
  } finally {
    host.close();
    client.close();
    await relay.close();
  }
});

test("UDP relay prevents one endpoint from claiming both session roles", async () => {
  const secret = "0123456789abcdef0123456789abcdef";
  const relay = createRelay({ secret, port: 0, host: "127.0.0.1" });
  const address = await relay.listen();
  const socket = dgram.createSocket("udp4");
  const session = "12345678-1234-4234-8234-123456789abc";
  try {
    await new Promise((resolve) => socket.bind(0, "127.0.0.1", resolve));
    const firstResponse = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("registration response timeout")), 1000);
      socket.once("message", (message) => { clearTimeout(timer); resolve(JSON.parse(message.toString())); });
    });
    socket.send(Buffer.from(JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "host", token: createRelayCredential(secret, session, "host") })), address.port, "127.0.0.1");
    assert.equal((await firstResponse).type, "MJ_RELAY_REGISTERED");
    const secondResponse = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("collision response timeout")), 1000);
      socket.once("message", (message) => { clearTimeout(timer); resolve(JSON.parse(message.toString())); });
    });
    socket.send(Buffer.from(JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "client", token: createRelayCredential(secret, session, "client") })), address.port, "127.0.0.1");
    assert.equal((await secondResponse).reason, "endpoint_already_registered");
    assert.equal(relay.sessions.get(session).host.port, socket.address().port);
    assert.equal(relay.sessions.get(session).client, null);
  } finally {
    socket.close();
    await relay.close();
  }
});

test("UDP relay rejects incorrect role credentials", async () => {
  const secret = "0123456789abcdef0123456789abcdef";
  const relay = createRelay({ secret, port: 0, host: "127.0.0.1" });
  const address = await relay.listen();
  const socket = dgram.createSocket("udp4");
  try {
    socket.bind(0, "127.0.0.1");
    await new Promise((resolve) => socket.once("listening", resolve));
    const response = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("UDP response timeout")), 1000);
      socket.once("message", (message) => { clearTimeout(timer); resolve(JSON.parse(message.toString())); });
    });
    socket.send(Buffer.from(JSON.stringify({ type: "MJ_RELAY_REGISTER", session: "12345678-1234-4234-8234-123456789abc", role: "host", token: "wrong" })), address.port, "127.0.0.1");
    assert.equal((await response).type, "MJ_RELAY_REJECTED");
    assert.equal(relay.sessions.size, 0);
  } finally {
    socket.close();
    await relay.close();
  }
});


test("restores a waiting ticket after restart and persists the completed match", async () => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "mj-match-state-"));
  const stateFile = path.join(directory, "state", "matchmaking.json");
  try {
    let waitingTicket = "";
    const serviceOptions = { host: "203.0.113.8", stateFile, relayHost: "relay.example.net", relayPort: 24591, relaySecret: "0123456789abcdef0123456789abcdef" };
    await withService(serviceOptions, async (base) => {
      const created = await (await post(base, "/queue", queuePayload(24600))).json();
      waitingTicket = created.ticket;
      assert.ok(fs.existsSync(stateFile));
      const stored = JSON.parse(fs.readFileSync(stateFile, "utf8"));
      assert.equal(stored.version, 2);
      assert.deepEqual(stored.queue, [waitingTicket]);
      assert.equal(stored.tickets[0].status, "waiting");
    });

    let persistedTransportKey = "";
    await withService(serviceOptions, async (base, service) => {
      assert.ok(service.tickets.has(waitingTicket));
      assert.deepEqual(service.queue, [waitingTicket]);
      const restored = await (await get(base, `/queue/${waitingTicket}`)).json();
      assert.equal(restored.status, "waiting");

      const second = await (await post(base, "/queue", queuePayload(24590))).json();
      const host = await (await get(base, `/queue/${waitingTicket}`)).json();
      const client = await (await get(base, `/queue/${second.ticket}`)).json();
      assert.equal(host.status, "matched");
      assert.equal(host.role, "host");
      assert.equal(host.port, 24600);
      assert.equal(client.status, "matched");
      assert.equal(client.role, "client");
      assert.equal(host.transport_key, client.transport_key);
      assert.match(host.transport_key, /^[a-f0-9]{64}$/i);
      persistedTransportKey = host.transport_key;
      assert.equal(service.queue.length, 0);

      const stored = JSON.parse(fs.readFileSync(stateFile, "utf8"));
      assert.deepEqual(stored.queue, []);
      assert.equal(stored.tickets.length, 2);
      assert.ok(stored.tickets.every((ticket) => ticket.status === "matched"));
    });

    await withService(serviceOptions, async (base) => {
      const restoredHost = await (await get(base, `/queue/${waitingTicket}`)).json();
      assert.equal(restoredHost.status, "matched");
      assert.equal(restoredHost.role, "host");
      assert.equal(restoredHost.transport_key, persistedTransportKey);
    });
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});

test("refuses to silently replace a malformed matchmaking state file", () => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "mj-match-state-invalid-"));
  const stateFile = path.join(directory, "state.json");
  try {
    fs.writeFileSync(stateFile, "{not-json", "utf8");
    assert.throws(() => createService({ stateFile }), /Unable to load matchmaking state/);
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});


test("pairs a new ticket even when the waiting queue is at capacity", async () => {
  await withService({ host: "203.0.113.8", maxQueueSize: 1 }, async (base) => {
    const first = await (await post(base, "/queue", queuePayload(24600))).json();
    const secondResponse = await post(base, "/queue", queuePayload(24590));
    assert.equal(secondResponse.status, 200);
    const second = await secondResponse.json();
    const host = await (await get(base, `/queue/${first.ticket}`)).json();
    const client = await (await get(base, `/queue/${second.ticket}`)).json();
    assert.equal(host.status, "matched");
    assert.equal(client.status, "matched");
    assert.equal(host.role, "host");
    assert.equal(client.role, "client");
  });
});


test("allows an authenticated relay role to re-register from a changed UDP endpoint", async () => {
  const secret = "0123456789abcdef0123456789abcdef";
  const relay = createRelay({ secret, port: 0, host: "127.0.0.1" });
  const address = await relay.listen();
  const oldHost = dgram.createSocket("udp4");
  const newHost = dgram.createSocket("udp4");
  const client = dgram.createSocket("udp4");
  const session = "12345678-1234-4234-8234-123456789abc";
  const bind = (socket) => new Promise((resolve) => socket.bind(0, "127.0.0.1", resolve));
  const receiveJson = (socket) => new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("relay registration response timeout")), 1000);
    socket.once("message", (message) => {
      clearTimeout(timer);
      resolve(JSON.parse(message.toString()));
    });
  });
  const send = (socket, value) => new Promise((resolve, reject) => {
    socket.send(Buffer.from(value), address.port, "127.0.0.1", (error) => error ? reject(error) : resolve());
  });
  try {
    await Promise.all([bind(oldHost), bind(newHost), bind(client)]);
    await send(oldHost, JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "host", token: createRelayCredential(secret, session, "host") }));
    await receiveJson(oldHost);
    await send(client, JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "client", token: createRelayCredential(secret, session, "client") }));
    await receiveJson(client);
    await receiveJson(oldHost);

    const reconnected = receiveJson(newHost);
    await send(newHost, JSON.stringify({ type: "MJ_RELAY_REGISTER", session, role: "host", token: createRelayCredential(secret, session, "host") }));
    assert.equal((await reconnected).type, "MJ_RELAY_REGISTERED");
    assert.equal(relay.sessions.get(session).host.port, newHost.address().port);
    assert.equal(relay.endpoints.has(`127.0.0.1:${oldHost.address().port}`), false);

    const forwarded = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("re-registered relay forwarding timeout")), 1000);
      newHost.once("message", (message) => { clearTimeout(timer); resolve(message.toString()); });
    });
    await send(client, "after-reregistration");
    assert.equal(await forwarded, "after-reregistration");
  } finally {
    oldHost.close();
    newHost.close();
    client.close();
    await relay.close();
  }
});


test("rolls back a match when durable state cannot be written", async () => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "mj-match-state-failure-"));
  const stateFile = path.join(directory, "matchmaking.json");
  try {
    await withService({ host: "203.0.113.8", stateFile }, async (base, service) => {
      const first = await (await post(base, "/queue", queuePayload(24600))).json();
      fs.unlinkSync(stateFile);
      fs.mkdirSync(stateFile);
      const failedMatch = await post(base, "/queue", queuePayload(24590));
      assert.equal(failedMatch.status, 503);
      assert.equal(service.queue.length, 1);
      assert.deepEqual(service.queue, [first.ticket]);
      assert.equal(service.tickets.size, 1);
      assert.equal(service.tickets.get(first.ticket).status, "waiting");
      assert.equal(service.tickets.has(""), false);
    });
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});


test("migrates legacy waiting tickets and discards legacy matched relay tickets", () => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "mj-match-state-v1-"));
  const stateFile = path.join(directory, "legacy.json");
  const waitingId = "12345678-1234-4234-8234-123456789abc";
  const matchedId = "12345678-1234-4234-8234-123456789abd";
  try {
    fs.writeFileSync(stateFile, JSON.stringify({
      version: 1,
      tickets: [
        { id: waitingId, createdAt: 1000, lastPollAt: 1000, status: "waiting", address: "203.0.113.8", port: 24600, role: "host" },
        { id: matchedId, createdAt: 1000, lastPollAt: 1000, status: "matched", address: "203.0.113.8", port: 24600, role: "host", relay: { relay_host: "relay.example.net", relay_port: 24591, relay_session: matchedId, relay_token: "a".repeat(64) } },
      ],
      queue: [waitingId],
    }), "utf8");
    const { loadMatchState } = require("./state_store");
    const restored = loadMatchState(stateFile, { now: () => 1000 });
    assert.deepEqual(restored.queue, [waitingId]);
    assert.deepEqual(restored.tickets.map((ticket) => ticket.id), [waitingId]);
  } finally {
    fs.rmSync(directory, { recursive: true, force: true });
  }
});
