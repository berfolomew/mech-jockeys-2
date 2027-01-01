# Bounty matchmaking service

This is a small self-hostable HTTP matchmaking queue for the Godot Bounty lobby. It pairs two compatible clients and assigns the first player as the ENet host. The second player receives the first player's public address and configured UDP port.

## Run

Requires Node.js 20 or newer. No third-party packages are required.

```sh
cd services/bounty-matchmaking
PORT=8080 MATCH_PORT=24590 MATCH_HOST=your.public.hostname SERVICE_TOKEN=replace-me node server.js
```

Container deployment is also supported:

```sh
docker build -t mech-jockeys-matchmaking .
docker run --rm -p 8080:8080 -e MATCH_HOST=your.public.hostname -e MATCH_PORT=24590 -e SERVICE_TOKEN=replace-me mech-jockeys-matchmaking
```

Enter `https://your.public.hostname:8080` as the matchmaking base URL in the game's Online Bounty lobby. If the service is behind a reverse proxy, set `MATCH_HOST` to the public DNS name or address. Configure TLS at the reverse proxy and set the same bearer token in the game lobby and `SERVICE_TOKEN` on the service.

The first queued player becomes host. Their router/firewall must permit inbound UDP on `MATCH_PORT` and forward it to the device running the game. The second queued player joins that endpoint. The service must be reachable over HTTPS (or HTTP on a trusted private network).

## API

- `GET /health` — service status and current queue length.
- `POST /queue` — accepts the game's game/protocol/mode/platform/client fields and a UDP `port`; returns `{status:"waiting",ticket:"..."}`.
- `GET /queue/:ticket` — returns waiting or matched state. A matched response includes `address`, `port`, and `role` (`host` or `client`).
- `POST /cancel` — accepts `{ticket:"..."}` and removes that ticket.

Optional authentication uses `Authorization: Bearer <SERVICE_TOKEN>`. Tickets expire after 90 seconds; waiting tickets also expire after 15 seconds without a poll. Queue capacity is bounded and each source address is limited to 12 queue requests per minute by default. The service keeps queue state in memory; use one service instance for a small deployment. Restarting the process clears active tickets.

## Transport boundary

This service provides matchmaking and role assignment, not a UDP relay or NAT traversal. Public Bounty matches currently require the selected host to expose/forward the configured UDP port. Direct IP and LAN connections remain available. A production relay/ICE layer would require a coordinated client transport implementation and is not claimed by this service.

## Verification

Run `node --test server.test.js` from this directory. Tests cover pairing, role assignment, protocol/port validation, cancellation, optional bearer authentication and ticket expiry.
