"use strict";

const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");

const STATE_VERSION = 2;
const UUID_PATTERN = /^[a-f0-9-]{36}$/i;
const HEX_TOKEN_PATTERN = /^[a-f0-9]{64}$/i;

function validTicket(ticket, now, ttlMs) {
  if (!ticket || typeof ticket !== "object" || Array.isArray(ticket)) return false;
  if (typeof ticket.id !== "string" || !UUID_PATTERN.test(ticket.id)) return false;
  if (!Number.isFinite(ticket.createdAt) || !Number.isFinite(ticket.lastPollAt)) return false;
  if (ticket.createdAt > now + 60_000 || ticket.lastPollAt > now + 60_000) return false;
  if (!["waiting", "matched"].includes(ticket.status)) return false;
  if (typeof ticket.address !== "string" || ticket.address.length < 1 || ticket.address.length > 253) return false;
  if (!Number.isInteger(ticket.port) || ticket.port < 1 || ticket.port > 65535) return false;
  if (ticket.status === "waiting" && ticket.role !== "host") return false;
  if (ticket.status === "matched" && !["host", "client"].includes(ticket.role)) return false;
  if (ticket.transport_key !== undefined &&
      (typeof ticket.transport_key !== "string" || !HEX_TOKEN_PATTERN.test(ticket.transport_key))) return false;
  if (ticket.relay !== undefined) {
    if (!ticket.transport_key) return false;
    const relay = ticket.relay;
    if (!relay || typeof relay !== "object" || Array.isArray(relay)) return false;
    if (typeof relay.relay_host !== "string" || relay.relay_host.length < 1 || relay.relay_host.length > 253) return false;
    if (!Number.isInteger(relay.relay_port) || relay.relay_port < 1 || relay.relay_port > 65535) return false;
    if (typeof relay.relay_session !== "string" || !UUID_PATTERN.test(relay.relay_session)) return false;
    if (typeof relay.relay_token !== "string" || !HEX_TOKEN_PATTERN.test(relay.relay_token)) return false;
  }
  return true;
}

function loadMatchState(file, options = {}) {
  if (!file) return { tickets: [], queue: [] };
  const now = options.now ?? Date.now;
  const ttlMs = options.ttlMs ?? 90_000;
  let parsed;
  try {
    parsed = JSON.parse(fs.readFileSync(path.resolve(file), "utf8"));
  } catch (error) {
    if (error.code === "ENOENT") return { tickets: [], queue: [] };
    throw new Error("Unable to load matchmaking state: " + error.message);
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed) ||
      ![1, STATE_VERSION].includes(parsed.version) || !Array.isArray(parsed.tickets) ||
      !Array.isArray(parsed.queue) || parsed.tickets.length > 10_000 ||
      parsed.queue.length > 2_000) {
    throw new Error("Matchmaking state file has an unsupported or invalid schema");
  }

  const tickets = new Map();
  const expiredIds = new Set();
  const currentTime = now();
  for (const ticket of parsed.tickets) {
    if (parsed.version === 1 && ticket && typeof ticket === "object" && ticket.status === "matched") {
      if (typeof ticket.id !== "string" || !UUID_PATTERN.test(ticket.id) || tickets.has(ticket.id) || expiredIds.has(ticket.id)) {
        throw new Error("Legacy matchmaking state contains an invalid or duplicate ticket");
      }
      expiredIds.add(ticket.id);
      continue;
    }
    if (!validTicket(ticket, currentTime, ttlMs) || tickets.has(ticket.id) || expiredIds.has(ticket.id)) {
      throw new Error("Matchmaking state file contains an invalid or duplicate ticket");
    }
    if (ticket.createdAt < currentTime - ttlMs ||
        (ticket.status === "waiting" && currentTime - ticket.lastPollAt > 15_000)) {
      expiredIds.add(ticket.id);
      continue;
    }
    tickets.set(ticket.id, ticket);
  }

  const queue = [];
  const queued = new Set();
  for (const id of parsed.queue) {
    if (typeof id !== "string" || queued.has(id)) {
      throw new Error("Matchmaking state file contains an invalid queue entry");
    }
    if (expiredIds.has(id)) continue;
    const ticket = tickets.get(id);
    if (!ticket || ticket.status !== "waiting") {
      throw new Error("Matchmaking state file contains a dangling queue entry");
    }
    queued.add(id);
    queue.push(id);
  }
  for (const ticket of tickets.values()) {
    if (ticket.status === "waiting" && !queued.has(ticket.id)) {
      throw new Error("Matchmaking state file contains an unqueued waiting ticket");
    }
  }
  return { tickets: [...tickets.values()], queue };
}

function saveMatchState(file, tickets, queue) {
  if (!file) return;
  const destination = path.resolve(file);
  const directory = path.dirname(destination);
  fs.mkdirSync(directory, { recursive: true });
  const payload = JSON.stringify({
    version: STATE_VERSION,
    tickets: [...tickets.values()],
    queue: [...queue],
  });
  const temporary = destination + "." + process.pid + "." + crypto.randomUUID() + ".tmp";
  let descriptor = -1;
  try {
    descriptor = fs.openSync(temporary, "wx", 0o600);
    fs.writeFileSync(descriptor, payload, "utf8");
    fs.fsyncSync(descriptor);
    fs.closeSync(descriptor);
    descriptor = -1;
    fs.renameSync(temporary, destination);
    try {
      const directoryDescriptor = fs.openSync(directory, "r");
      try { fs.fsyncSync(directoryDescriptor); } finally { fs.closeSync(directoryDescriptor); }
    } catch {}
  } catch (error) {
    if (descriptor >= 0) fs.closeSync(descriptor);
    try { fs.unlinkSync(temporary); } catch {}
    throw new Error("Unable to persist matchmaking state: " + error.message);
  }
}

module.exports = { loadMatchState, saveMatchState, STATE_VERSION };
