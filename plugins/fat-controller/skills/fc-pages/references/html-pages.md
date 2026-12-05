# HTML pages

Your own markup, styles and JavaScript, running in a sandbox inside Fat
Controller. FC is the data broker: it streams the Vesper channels the page
lists into it, and carries publishes out after checking permissions. The page
never sees a key or ticket.

```json
{"mnemonic": "SPREADS", "title": "Spreads", "kind": "html", "visibility": "org",
 "definition": {
   "channels": ["alice/ust-2s10s", "alice/ust-5s30s"],
   "capabilities": {"vesper": {"publish": ["alice/spread-alert-level"]}},
   "html": "<div id='a'>--</div><script>fc.subscribe('alice/ust-2s10s', function (v) { document.getElementById('a').textContent = v; });</script>"
 }}
```

## The `fc` object (available to page scripts)

| Call | Does |
|---|---|
| `fc.subscribe("owner/channel", (value, timestamp, fields) => ...)` | Fires now if a value is known, then on every update |
| `fc.onUpdate((channel, value, timestamp, fields) => ...)` | Every update on any listed channel |
| `fc.values["owner/channel"]` | Latest `{value, timestamp}` |
| `await fc.publish("owner/channel", value)` | Publish; the channel must be in `capabilities.vesper.publish` (max 50) and the viewer must be allowed |
| `fc.theme`, `fc.onTheme(theme => ...)` | The viewer's FC colors so the page matches their Appearance settings: `theme.tokens["fc-bg"]`, `"fc-bg-panel"`, `"fc-text-body"`, `"fc-text-bright"`, `"fc-text-dim"`, `"fc-border"`, `"fc-accent"`, `"fc-success"`, `"fc-error"`, `"fc-warn"`; `theme.light` is true in light mode |
| `fc.prefs`, `fc.savePrefs({...})` | Per-viewer saved settings for this page (this browser, max 4 KB) |
| `fc.canEdit` | True when this viewer may save the page |
| `await fc.saveData("block-id", data)` | Rewrite the page's own `<script type="application/json" id="block-id">` in the saved page, for everyone |

## Rules of the sandbox

- Only channels in `definition.channels` reach the page (max 200).
- No `fetch`, XHR or WebSocket from the page. Scripts and styles may load from
  `cdn.jsdelivr.net` and `cdnjs.cloudflare.com`; fonts from Google Fonts.
  That is enough for Chart.js, D3, Lightweight Charts and friends.
- Values are strings; parse JSON yourself.
- Max 256 KB of HTML.
- Build with the theme tokens so the page looks right in dark and light.

## Patterns

- **Calculator that publishes**: inputs + a button calling
  `fc.publish("alice/hedge-ratio", String(ratio))`; everyone's Excel and pages
  update.
- **Editable list for the team**: keep data in a
  `<script type="application/json" id="watchlist">` block and save edits with
  `fc.saveData("watchlist", list)`.
- **Rich chart**: load a chart library from jsDelivr and feed it from
  `fc.subscribe`.
