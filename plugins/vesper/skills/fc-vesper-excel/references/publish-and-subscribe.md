# Publish and subscribe from code

Base URL `https://app.calapi.ai`. Every call needs an API key
(`Authorization: Bearer <key>`). The user creates keys at
https://app.calapi.ai/keys; a key needs `publish` to publish and `create` to
make new channels. If you use Python's built-in `urllib`, also send a `User-Agent` header (e.g. `my-script/1.0`): its default `Python-urllib/*` is blocked by Cloudflare with HTTP 403 `error code: 1010` before the request reaches Vesper (not a key problem). requests, httpx, curl and PowerShell are unaffected. Read the key from an environment variable - in an FC job,
from an organization secret.

## Publish

```text
POST https://app.calapi.ai/channels/{owner}/{name}/publish
{"value": "42.50"}
```

With named fields alongside the main value:

```json
{"value": "42.50", "fields": {"bid": "42.40", "ask": "42.60"}}
```

Response:

```json
{"channel": "alice/demo-price", "value": "42.50", "published_at": "2026-09-26T12:00:00Z", "created": false}
```

- `value` and every field value are strings.
- First publish to a new name in your namespace creates it (`created: true`).
- 300 publishes per minute per key.

```python
import os, httpx
httpx.post("https://app.calapi.ai/channels/alice/demo-price/publish",
           headers={"Authorization": f"Bearer {os.environ['VESPER_API_KEY']}"},
           json={"value": "42.50"}, timeout=10).raise_for_status()
```

```powershell
Invoke-RestMethod -Method Post -Uri "https://app.calapi.ai/channels/alice/demo-price/publish" `
  -Headers @{ Authorization = "Bearer $env:VESPER_API_KEY" } `
  -ContentType "application/json" -Body (@{ value = "42.50" } | ConvertTo-Json)
```

## Read the current value

```text
GET https://app.calapi.ai/api/channels/alice/demo-price
```

`last_value` and `last_published_at` hold the latest publish; `last_fields`
holds each field's latest value and time.

## Subscribe live (WebSocket)

1. Swap the key for a one-time ticket (valid 60 seconds; get a new one per
   connection): `POST https://app.calapi.ai/auth/ticket` -> `{"token": "..."}`.
   Ask for `{"scopes": ["subscribe"]}` when the ticket goes to a browser or
   another program.
2. Connect to `wss://app.calapi.ai/ws?token=<ticket>` and send
   `{"type": "subscribe", "channels": ["alice/demo-price"]}`.
3. You get a `snapshot` per channel right away, then an `update` on every
   publish: `{"type": "update", "channel": "...", "value": "...", "timestamp": "..."}`.

```python
import json, os, time, httpx
from websockets.sync.client import connect

KEY = os.environ["VESPER_API_KEY"]

def ticket():
    r = httpx.post("https://app.calapi.ai/auth/ticket", headers={"Authorization": f"Bearer {KEY}"})
    r.raise_for_status()
    return r.json()["token"]

delay = 1
while True:
    try:
        with connect(f"wss://app.calapi.ai/ws?token={ticket()}") as ws:
            ws.send(json.dumps({"type": "subscribe", "channels": ["alice/demo-price"]}))
            delay = 1
            for raw in ws:
                msg = json.loads(raw)
                if msg["type"] in ("snapshot", "update"):
                    print(msg["channel"], msg["value"])
    except Exception as exc:
        print("disconnected:", exc)
    time.sleep(delay)
    delay = min(delay * 2, 30)
```

A subscriber like this makes a good FC **service** job: FC keeps it running,
restarts it on failure and shows its state (fc-jobs skill, recipe 3).

For high-rate streaming, publish over the open socket instead of HTTP:
`{"type": "publish", "id": "p-1", "channel": "alice/demo-price", "value": "43.50"}`
(acknowledged with `publish_ack`; up to 20 per second per connection; the
channel must already exist).

Full reference: https://app.calapi.ai/docs/publish-subscribe
