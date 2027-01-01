"use strict";

const dgram = require("node:dgram");
const crypto = require("node:crypto");

const DEFAULT_PORT = 24591;
const SESSION_TTL_MS = 120_000;
const MAX_DATAGRAM_BYTES = 1400;

function createRelayCredential(secret, sessionId, role) {
  return crypto.createHmac("sha256", secret).update(`${sessionId}:${role}`).digest("hex");
}

function safeEqual(left, right) {
  const a = Buffer.from(String(left || ""));
  const b = Buffer.from(String(right || ""));
  return a.length === b.length && a.length > 0 && crypto.timingSafeEqual(a, b);
}

function createRelay(options = {}) {
  const secret = String(options.secret ?? process.env.RELAY_SHARED_SECRET ?? "");
  if (secret.length < 24) throw new Error("RELAY_SHARED_SECRET must contain at least 24 characters");
  const port = Number(options.port ?? process.env.RELAY_PORT ?? DEFAULT_PORT);
  const host = options.host ?? "0.0.0.0";
  const ttlMs = options.ttlMs ?? SESSION_TTL_MS;
  const maxDatagramBytes = options.maxDatagramBytes ?? MAX_DATAGRAM_BYTES;
  const maxSessions = options.maxSessions ?? 5000;
  const now = options.now ?? Date.now;
  const sessions = new Map();
  const endpoints = new Map();
  const socket = dgram.createSocket("udp4");

  function endpointKey(rinfo) { return `${rinfo.address}:${rinfo.port}`; }
  function sendJson(message, rinfo) {
    const payload = Buffer.from(JSON.stringify(message));
    socket.send(payload, rinfo.port, rinfo.address);
  }
  function cleanExpired() {
    const cutoff = now() - ttlMs;
    for (const [id, session] of sessions) {
      if (session.updatedAt >= cutoff) continue;
      if (session.host) endpoints.delete(endpointKey(session.host));
      if (session.client) endpoints.delete(endpointKey(session.client));
      sessions.delete(id);
    }
  }

  socket.on("message", (message, rinfo) => {
    if (message.length > maxDatagramBytes) return;
    cleanExpired();
    let parsed = null;
    try { parsed = JSON.parse(message.toString("utf8")); } catch {}
    if (parsed && parsed.type === "MJ_RELAY_REGISTER") {
      const sessionId = String(parsed.session || "");
      const role = String(parsed.role || "");
      if (!/^[a-f0-9-]{36}$/i.test(sessionId) || !["host", "client"].includes(role)) return;
      const expected = createRelayCredential(secret, sessionId, role);
      if (!safeEqual(parsed.token, expected)) {
        sendJson({ type: "MJ_RELAY_REJECTED", reason: "invalid_credentials" }, rinfo);
        return;
      }
      let session = sessions.get(sessionId);
      if (!session) {
        if (sessions.size >= maxSessions) {
          sendJson({ type: "MJ_RELAY_REJECTED", reason: "capacity" }, rinfo);
          return;
        }
        session = { host: null, client: null, updatedAt: now() };
        sessions.set(sessionId, session);
      }
      const key = endpointKey(rinfo);
      const existing = session[role];
      if (existing && endpointKey(existing) !== key) {
        sendJson({ type: "MJ_RELAY_REJECTED", reason: "role_already_registered" }, rinfo);
        return;
      }
      const endpointOwner = endpoints.get(key);
      if (endpointOwner && (endpointOwner.sessionId !== sessionId || endpointOwner.role !== role)) {
        sendJson({ type: "MJ_RELAY_REJECTED", reason: "endpoint_already_registered" }, rinfo);
        return;
      }
      session[role] = { address: rinfo.address, port: rinfo.port };
      endpoints.set(key, { sessionId, role });
      session.updatedAt = now();
      sendJson({ type: "MJ_RELAY_REGISTERED", role }, rinfo);
      if (session.host && session.client) {
        sendJson({ type: "MJ_RELAY_READY" }, session.host);
        sendJson({ type: "MJ_RELAY_READY" }, session.client);
      }
      return;
    }

    const registration = endpoints.get(endpointKey(rinfo));
    if (!registration) return;
    const session = sessions.get(registration.sessionId);
    if (!session) return;
    const destination = session[registration.role === "host" ? "client" : "host"];
    if (!destination) return;
    session.updatedAt = now();
    socket.send(message, destination.port, destination.address);
  });

  return {
    socket,
    sessions,
    endpoints,
    listen() {
      return new Promise((resolve, reject) => {
        socket.once("error", reject);
        socket.bind(port, host, () => {
          socket.removeListener("error", reject);
          resolve(socket.address());
        });
      });
    },
    close() {
      return new Promise((resolve) => {
        if (!socket.address()) return resolve();
        socket.close(resolve);
      });
    },
  };
}

if (require.main === module) {
  const relay = createRelay();
  relay.listen().then((address) => {
    process.stdout.write(`Mech Jockeys UDP relay listening on ${address.address}:${address.port}\\n`);
  }).catch((error) => {
    process.stderr.write(`Relay failed: ${error.message}\\n`);
    process.exitCode = 1;
  });
}

module.exports = { createRelay, createRelayCredential, DEFAULT_PORT, SESSION_TTL_MS, MAX_DATAGRAM_BYTES };
