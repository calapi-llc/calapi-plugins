# Reading pages from code

## Credentials

Run `/api` in the FC app. It shows your organization ID (`org_...`), lets you
create a personal access token (`fcpat_...`), and has a **Copy .env** button:

```dotenv
FC_API_URL=<from /api>
FC_ORG_ID=org_...
FC_PAT=fcpat_...
```

Treat the token like a password: environment variable or secret store, never
in a page, workbook or repository.

## Turn on Programmatic access

In the Page Designer set **Programmatic access** to on for the page (it is off
by default, even for admins). Seeing a page does not imply software may read it.

## Addresses

| Address | Selects |
|---|---|
| `<block>` | Whole block (by its `id`) |
| `<kv-block>/<label>` | One key/value field |
| `<table>/<row>` | One row (matches the first column's text) |
| `<table>/<row>/<column>` | One cell (column matches a heading) |

Case-insensitive; encode a `/` inside a label as `%2F`. Only `data` pages are
addressable. Ambiguous matches are refused, not guessed.

## Read a value

```python
import os, requests
base = f"{os.environ['FC_API_URL']}/api/organizations/{os.environ['FC_ORG_ID']}/pages/RATES"
auth = {"Authorization": f"Bearer {os.environ['FC_PAT']}"}
r = requests.get(f"{base}/resolve", params={"addr": "curve/2Y/Mid"}, headers=auth)
r.raise_for_status()
print(r.json())   # {"type": "cell", "cell": {"value": "4.12", "live": {...}}, ...}
```

Each cell is `{"value", "live", "error"?}`. Other shapes: `kv`, `table`,
`row`, `stat`, `text`.

| Status | Meaning |
|---|---|
| 403 | Programmatic access is off |
| 404 | No such page, block, row, column or label |
| 409 | Ambiguous, not a data page, or the page author has not connected Vesper |
| 502 | Vesper could not be read |

## Stream a value

```python
import json, websocket   # pip install websocket-client
t = requests.post(f"{base}/live-ticket", params={"addr": "curve/2Y/Mid"}, headers=auth).json()
ws = websocket.create_connection(f"{t['ws_url']}?token={t['ticket']}")
ws.send(json.dumps({"type": "subscribe", "channels": t["channels"]}))
while True:
    msg = json.loads(ws.recv())
    if msg["type"] in ("snapshot", "update"):
        print(msg["value"])
```

The ticket is single-use, lasts 60 seconds, can only subscribe, and covers
only that address's channels - get a new one on every reconnect. Your program
never holds anyone's Vesper key.

In the FC app the same thing is `/page get RATES curve/2Y/Mid` and
`/page watch RATES curve/2Y/Mid`. If those work, the code will too.
