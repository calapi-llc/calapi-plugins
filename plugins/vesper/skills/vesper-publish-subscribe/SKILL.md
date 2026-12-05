---
name: vesper-publish-subscribe
description: Publish values to Vesper channels (calapi.ai) and watch them arrive live - create channels, publish over REST, read the last value, subscribe over WebSocket with a ticket, and stream agent events over SSE. Use when the user wants live values, a shared feed between scripts, agents, Excel or dashboards, or wants to push data to Vesper.
---

# Publish and subscribe with Vesper

Vesper (https://calapi.ai) is a live-value network: named channels hold the
latest value and push updates to subscribers. Channel names look like
`owner/name`.

## Credentials

Send an API key as a bearer token: `Authorization: Bearer vsp_live_...`. Read it
from an environment variable (for example `VESPER_KEY`); never write a key
into a file you commit. Scopes: `publish`, `subscribe`, `read`, `create`
(auto-create a channel by publishing to a new name), `manage`. Prefer a key
with only the scopes the job needs. Python's default `urllib` User-Agent is
blocked by Cloudflare (HTTP 403, code 1010); send your own User-Agent, or use
`requests`, `httpx` or `curl`.

## Publish

```bash
curl -s https://app.calapi.ai/channels/acme/demo-price/publish \
  -H "Authorization: Bearer $VESPER_KEY" \
  -H "Content-Type: application/json" \
  -d '{"value": "42.50"}'
```

This creates `acme/demo-price` (private, owned by the caller) if it does not
exist and the key has the `create` scope.

## Read the last value

```bash
curl -s https://app.calapi.ai/api/channels/acme/demo-price \
  -H "Authorization: Bearer $VESPER_KEY"
```

`last_value` holds the latest published value.

## Subscribe over WebSocket

1. `POST https://app.calapi.ai/auth/ticket` with the bearer key. The response
   `token` is a 60-second, single-use ticket.
2. Connect to `wss://app.calapi.ai/ws?token=<ticket>`.
3. Send `{"type": "subscribe", "channels": ["acme/demo-price"]}`.
4. Frames of type `update` arrive as values are published.

Get a fresh ticket for every connection, including reconnects.

## Agent event channels

`POST /agents/{agent_id}/publish` publishes an event to an agent channel and
`GET /agents/{agent_id}/stream` subscribes with Server-Sent Events.

## Reference

Docs: https://calapi.ai . Route list and shapes: the OpenAPI spec the Vesper
MCP server exposes through `list_api_routes` and `get_api_route_schema`.
For the Excel add-in and live cells see the `fc-vesper-excel` skill.
