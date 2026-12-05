# Troubleshooting Vesper

Start at **Logs** on https://app.calapi.ai: it shows connected clients and
recent publishes, which tells you which side has the problem.

## Excel

| What you see | Check |
|---|---|
| `#N/A` | `=VESPER("vesper/status")` is `online`; the channel name is exact (`owner/name`, owner = channel owner's namespace); it has been published at least once; you have access (`=VESPER("vesper/whoami")`). |
| `offline` | Signed in? (account menu on the Vesper tab). Device signed out on the API Keys page? Sign in again with **Add account (browser)...**. Proxy or firewall blocking WebSockets to `app.calapi.ai`? |
| VESPER sheet publishes nothing | **Publisher** is on; the row's ENABLED is set; SHEET and CELL exist; read the row's STATUS. The sign-in needs `publish` (and `create` for new channels) - older sign-ins lack `create`: sign in again. |
| Download button disabled in FC | Connect Vesper on the VESPER page first; the download comes through that connection. |

For a support request, put `=VESPER("vesper/debug")` in a cell and include
its output.

## Publishing from code

| Response | Cause | Fix |
|---|---|---|
| 401 | Key missing, mistyped or revoked | Check the `Authorization: Bearer` header; make a new key |
| 403 | Key lacks `publish`, or no publisher grant on someone else's channel | Use a key with `publish`; ask the owner |
| 404 on a new name | Key cannot create channels | Use a key with `create` |
| 422 | `value` not a string, or body not JSON | Send `{"value": "42.5"}` as `application/json` |
| 429 | Over 300 publishes a minute | Publish less often |

## WebSocket

| What you see | Fix |
|---|---|
| Handshake refused (403) | Get a fresh ticket right before every connect; check the key has `subscribe` |
| Closed with 4001 | The device was signed out - sign in again |
| Closed with 1011 | Temporary server issue - reconnect after a short wait |
| `access denied` for one channel | No access to that channel; the others keep working |
