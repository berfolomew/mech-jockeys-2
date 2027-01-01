"use strict";

const http = require("node:http");
const crypto = require("node:crypto");
const { createRelayCredential } = require("./relay");
const { loadMatchState, saveMatchState } = require("./state_store");

const DEFAULT_PORT = 8080;
const DEFAULT_GAME = "MECH_JOCKEYS_BOUNTY";
const DEFAULT_PROTOCOL = 1;
const TICKET_TTL_MS = 90_000;
const WAITING_TICKET_IDLE_MS = 15_000;
const MAX_BODY_BYTES = 16_384;

function createService(options = {}) {
  const tickets = new Map();
  const queue = [];
  const requestTimes = new Map();
  const maxQueueSize = options.maxQueueSize ?? 2000;
  const maxQueueRequestsPerMinute = options.maxQueueRequestsPerMinute ?? 12;
  const token = options.token ?? process.env.SERVICE_TOKEN ?? "";
  const game = options.game ?? DEFAULT_GAME;
  const protocol = options.protocol ?? DEFAULT_PROTOCOL;
  const ttlMs = options.ttlMs ?? TICKET_TTL_MS;
  const host = options.host ?? process.env.MATCH_HOST ?? "";
  const port = Number(options.port ?? process.env.MATCH_PORT ?? 24590);
  const relayHost = options.relayHost ?? process.env.RELAY_HOST ?? "";
  const relayPort = Number(options.relayPort ?? process.env.RELAY_PORT ?? 24591);
  const relaySecret = String(options.relaySecret ?? process.env.RELAY_SHARED_SECRET ?? "");
  const relayEnabled = Boolean(relayHost && Number.isInteger(relayPort) && relayPort > 0 && relayPort <= 65535 && relaySecret.length >= 24);
  const now = options.now ?? Date.now;
  const stateFile = options.stateFile ?? process.env.MATCH_STATE_FILE ?? "";
  const restoredState = loadMatchState(stateFile, { now, ttlMs });
  for (const ticket of restoredState.tickets) tickets.set(ticket.id, ticket);
  queue.push(...restoredState.queue);

  function persistState() {
    saveMatchState(stateFile, tickets, queue);
  }

  function cleanExpired() {
    const currentTime = now();
    const cutoff = currentTime - ttlMs;
    for (const [id, ticket] of tickets) {
      if (ticket.createdAt < cutoff || (ticket.status === "waiting" && currentTime - Number(ticket.lastPollAt || ticket.createdAt) > WAITING_TICKET_IDLE_MS)) {
        tickets.delete(id);
        const index = queue.indexOf(id);
        if (index >= 0) queue.splice(index, 1);
      }
    }
    for (const [address, times] of requestTimes) {
      const active = times.filter((time) => currentTime - time < 60_000);
      if (active.length === 0) requestTimes.delete(address);
      else requestTimes.set(address, active);
    }
  }

  function authorized(req) {
    if (!token) return true;
    const supplied = String(req.headers.authorization || "");
    const expected = `Bearer ${token}`;
    const a = Buffer.from(supplied);
    const b = Buffer.from(expected);
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  }

  function send(res, status, body) {
    const data = JSON.stringify(body);
    res.writeHead(status, {
      "content-type": "application/json; charset=utf-8",
      "content-length": Buffer.byteLength(data),
      "cache-control": "no-store",
      "access-control-allow-origin": "*",
      "access-control-allow-headers": "authorization, content-type",
      "access-control-allow-methods": "GET, POST, OPTIONS",
    });
    res.end(data);
  }

  async function readBody(req) {
    const chunks = [];
    let size = 0;
    for await (const chunk of req) {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) throw new Error("body_too_large");
      chunks.push(chunk);
    }
    const raw = Buffer.concat(chunks).toString("utf8");
    if (!raw) return {};
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error("invalid_json");
    return parsed;
  }

  function remoteAddress(req) {
    const address = String(req.socket.remoteAddress || "").replace(/^::ffff:/, "");
    return address;
  }

  function queueTicket(req, payload, res) {
    cleanExpired();
    const requester = remoteAddress(req);
    const recent = (requestTimes.get(requester) || []).filter((time) => now() - time < 60_000);
    if (recent.length >= maxQueueRequestsPerMinute) return send(res, 429, { error: "queue_rate_limited" });
    recent.push(now());
    requestTimes.set(requester, recent);
    if (payload.game !== game || payload.protocol !== protocol || payload.mode !== "BOUNTY") {
      return send(res, 400, { error: "unsupported_game_or_protocol" });
    }
    if (!host && !remoteAddress(req)) return send(res, 503, { error: "host_address_unavailable" });
    const requestedPort = payload.port === undefined ? port : payload.port;
    if (!Number.isInteger(requestedPort) || requestedPort < 1 || requestedPort > 65535) {
      return send(res, 400, { error: "invalid_host_port" });
    }
    const id = crypto.randomUUID();
    const ticket = {
      id,
      createdAt: now(),
      lastPollAt: now(),
      status: "waiting",
      address: host || remoteAddress(req),
      port: requestedPort,
      role: "host",
    };
    const waitingId = queue.find((candidate) => tickets.get(candidate)?.status === "waiting");
    if (waitingId) {
      const waiting = tickets.get(waitingId);
      const waitingIndex = queue.indexOf(waitingId);
      const waitingSnapshot = { ...waiting };
      waiting.status = "matched";
      if (relayEnabled) {
        const relaySession = crypto.randomUUID();
        waiting.relay = { relay_host: relayHost, relay_port: relayPort, relay_session: relaySession, relay_token: createRelayCredential(relaySecret, relaySession, "host") };
      }
      const transportKey = relayEnabled ? crypto.randomBytes(32).toString("hex") : "";
      if (relayEnabled) waiting.transport_key = transportKey;
      const client = {
        id,
        createdAt: now(),
        lastPollAt: now(),
        status: "matched",
        address: waiting.address,
        port: waiting.port,
        role: "client",
      };
      if (relayEnabled) {
        client.relay = { relay_host: relayHost, relay_port: relayPort, relay_session: waiting.relay.relay_session, relay_token: createRelayCredential(relaySecret, waiting.relay.relay_session, "client") };
        client.transport_key = transportKey;
      }
      tickets.set(id, client);
      queue.splice(waitingIndex, 1);
      try {
        persistState();
      } catch {
        tickets.delete(id);
        Object.keys(waiting).forEach((key) => delete waiting[key]);
        Object.assign(waiting, waitingSnapshot);
        queue.splice(waitingIndex, 0, waitingId);
        return send(res, 503, { error: "matchmaking_state_unavailable" });
      }
      return send(res, 200, { status: "waiting", ticket: id });
    }
    if (queue.length >= maxQueueSize) return send(res, 503, { error: "queue_full" });
    tickets.set(id, ticket);
    queue.push(id);
    try {
      persistState();
    } catch {
      queue.pop();
      tickets.delete(id);
      return send(res, 503, { error: "matchmaking_state_unavailable" });
    }
    return send(res, 200, { status: "waiting", ticket: id });
  }

  const server = http.createServer(async (req, res) => {
    if (req.method === "OPTIONS") return send(res, 204, {});
    if (!authorized(req)) return send(res, 401, { error: "unauthorized" });
    const pathname = new URL(req.url, "http://localhost").pathname;
    if (req.method === "GET" && pathname === "/health") {
      cleanExpired();
      return send(res, 200, { status: "ok", queued: queue.length });
    }
    if (req.method === "POST" && pathname === "/queue") {
      try {
        return queueTicket(req, await readBody(req), res);
      } catch (error) {
        return send(res, error.message === "body_too_large" ? 413 : 400, { error: error.message === "body_too_large" ? "body_too_large" : "invalid_json" });
      }
    }
    const match = pathname.match(/^\/queue\/([a-f0-9-]{36})$/i);
    if (req.method === "GET" && match) {
      cleanExpired();
      const ticket = tickets.get(match[1]);
      if (!ticket) return send(res, 404, { error: "ticket_not_found_or_expired" });
      if (ticket.status === "waiting") {
        const previousPollAt = ticket.lastPollAt;
        ticket.lastPollAt = now();
        try {
          persistState();
        } catch {
          ticket.lastPollAt = previousPollAt;
          return send(res, 503, { error: "matchmaking_state_unavailable" });
        }
        return send(res, 200, { status: "waiting", ticket: ticket.id });
      }
      return send(res, 200, { status: "matched", ticket: ticket.id, address: ticket.address, port: ticket.port, role: ticket.role, ...(ticket.relay || {}), ...(ticket.transport_key ? { transport_key: ticket.transport_key } : {}) });
    }
    if (req.method === "POST" && pathname === "/cancel") {
      try {
        const payload = await readBody(req);
        const ticket = tickets.get(String(payload.ticket || ""));
        if (ticket) {
          const index = queue.indexOf(ticket.id);
          tickets.delete(ticket.id);
          if (index >= 0) queue.splice(index, 1);
          try {
            persistState();
          } catch {
            tickets.set(ticket.id, ticket);
            if (index >= 0) queue.splice(index, 0, ticket.id);
            return send(res, 503, { error: "matchmaking_state_unavailable" });
          }
        }
        return send(res, 200, { status: "cancelled" });
      } catch {
        return send(res, 400, { error: "invalid_json" });
      }
    }
    return send(res, 404, { error: "not_found" });
  });

  return { server, tickets, queue };
}

if (require.main === module) {
  const service = createService();
  const port = Number(process.env.PORT || DEFAULT_PORT);
  service.server.listen(port, "0.0.0.0", () => {
    process.stdout.write(`Mech Jockeys matchmaking listening on :${port}\\n`);
  });
}

module.exports = { createService, DEFAULT_GAME, DEFAULT_PROTOCOL, TICKET_TTL_MS, WAITING_TICKET_IDLE_MS };
