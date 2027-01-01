# Bounty matchmaking and UDP relay

This Node.js 20+ service provides the public Bounty matchmaking API and an authenticated UDP relay. When relay configuration is present, both game clients establish outbound UDP tunnels to the relay; the host's ENet server is bound to loopback and does not require inbound router port forwarding. The relay forwards bounded datagrams only between the two registered endpoints for the matched session.

## Deployment

Use one publicly reachable Linux host with a stable public DNS name or address. The host must allow inbound TCP for the HTTPS reverse proxy and inbound UDP on the relay port (default `24591`). No inbound game port is required on either player network.

Generate a long random shared secret (at least 24 characters) and use the exact same value for `RELAY_SHARED_SECRET` in both service processes. Configure:

- `PORT=8080` — HTTP API listening port.
- `RELAY_PORT=24591` — public UDP relay port.
- `RELAY_HOST=relay.yourdomain.example` — public DNS name returned to game clients.
- `RELAY_SHARED_SECRET` — shared HMAC key used to derive role-specific relay credentials.
- `SERVICE_TOKEN` — bearer token required by the matchmaking HTTP API.
- `MATCH_STATE_FILE` — optional durable ticket/queue snapshot path. Set this to a file on persistent storage to recover waiting and matched tickets after an API process restart.

Run directly:

```sh
cd services/bounty-matchmaking
PORT=8080 RELAY_PORT=24591 RELAY_HOST=relay.yourdomain.example \
RELAY_SHARED_SECRET='replace-with-a-long-random-secret' \
SERVICE_TOKEN='replace-with-a-separate-api-token' \\
MATCH_STATE_FILE='/var/lib/mech-jockeys/matchmaking-state.json' node start.js
```

Or build and run the container:

```sh
docker build -t mech-jockeys-public-network .
docker run -d --restart unless-stopped --name mech-jockeys-public-network \
  -p 8080:8080/tcp -p 24591:24591/udp \
  -e PORT=8080 -e RELAY_PORT=24591 \
  -e RELAY_HOST=relay.yourdomain.example \
  -e RELAY_SHARED_SECRET='replace-with-a-long-random-secret' \
  -e SERVICE_TOKEN='replace-with-a-separate-api-token' \
  mech-jockeys-public-network
```

Place an HTTPS reverse proxy in front of TCP port 8080 and point the game's matchmaking URL at the HTTPS API base URL. The UDP relay hostname must resolve publicly to the same host and its UDP port must be reachable. Do not expose the shared secret or API token in public logs or source control.

## One-host public deployment with automatic HTTPS

The repository includes `compose.yaml`, a Caddy reverse-proxy configuration and an environment template.

1. Point a public DNS A record for your chosen matchmaking hostname at the server's public IPv4 address.
2. Copy `services/bounty-matchmaking/.env.example` to `.env` in the repository root.
3. Replace the example domain and both example secrets. Use separate randomly generated values for `RELAY_SHARED_SECRET` and `SERVICE_TOKEN`; keep `.env` private and out of source control.
4. Allow inbound TCP 80 and 443 for automatic HTTPS certificate setup, plus inbound UDP 24591 (or your configured `RELAY_PORT`). Player networks need only outbound UDP.
5. Run `docker compose up -d --build`.

Caddy obtains and renews the HTTPS certificate automatically once DNS and TCP 80/443 are correctly configured. Enter `https://MATCHMAKING_DOMAIN` and the exact `SERVICE_TOKEN` in the game's public matchmaking fields. The relay uses `RELAY_HOST` and `RELAY_PORT` from the same environment.

## How the transport works

1. The HTTP queue pairs two compatible Bounty tickets and assigns host/client roles.
2. It creates a random relay session, separate HMAC-derived role credentials and a cryptographically random shared transport key for the two ticket holders.
3. Each game client binds a local UDP bridge and registers outbound with the public relay.
4. The host's local ENet server binds to loopback; its bridge forwards ENet datagrams through the relay. The joining client connects its local ENet peer to its own bridge, which forwards datagrams through the same relay session.
5. The relay forwards datagrams only between the authenticated host/client endpoints for that session. Registration refresh allows the relay to rebuild its in-memory endpoint map after restart while the two game clients remain connected.

The relay enforces a 1,472-byte maximum datagram size, role-specific HMAC credentials, one active endpoint per role, session capacity and per-role idle expiry. Game datagrams are encrypted end-to-end between clients with AES-256-CBC using a fresh random IV per packet, authenticated with HMAC-SHA256 in encrypt-then-MAC order, and protected by a 32-packet replay window. The shared transport key is issued per match by the HTTPS API; it is not sent to the relay. Each game client refreshes its authenticated registration every five seconds. A role can re-register from a changed UDP endpoint, and both still-connected clients reconstruct the relay session after a relay process restart without exposing a new credential. Sessions expire when either role stops refreshing or sending traffic for 120 seconds; an incomplete session also expires after 120 seconds. The transport is designed for the game's current single-rival Bounty session model, not general-purpose multi-peer hosting. The packet wrapper is a project-specific prototype protocol, not a substitute for an independently audited DTLS implementation. Keep the matchmaking API behind HTTPS, protect the state volume, and obtain an independent security review before public competitive deployment.

## HTTP API

- `GET /health` — service status and current queue length.
- `POST /queue` — accepts game/protocol/mode/platform/client fields and selected UDP port; returns a waiting ticket.
- `GET /queue/:ticket` — returns waiting or matched state. Relay-enabled matches include relay host, UDP port, session ID, the caller's role-specific credential and the shared per-match transport key. HTTPS is required to protect key delivery.
- `POST /cancel` — accepts `{ticket:"..."}` and removes that ticket.

When configured, HTTP authentication uses `Authorization: Bearer <SERVICE_TOKEN>`. Tickets expire after 90 seconds; waiting tickets expire after 15 seconds without polling. Queue capacity is bounded and each source address is limited to 12 queue requests per minute by default. Ticket and queue state can be persisted with `MATCH_STATE_FILE`; relay endpoint registrations remain in memory. Deploy one service instance for this single-process prototype.

## Verification

Run `node --test server.test.js` from this directory. Tests cover matchmaking, role-specific credential issuance, authentication, queue expiry, restart recovery, malformed state rejection, UDP registration rejection and bidirectional datagram forwarding.
