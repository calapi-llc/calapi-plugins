# TradingView alerts -> Vesper -> everywhere

```text
TradingView alert --HTTPS POST--> your relay --Vesper publish--> alice/tv-signals
                                                                   |-> FC page (stat, table, chart block)
                                                                   |-> Excel =VESPER("alice/tv-signals")
                                                                   '-> FC service job that acts on signals
```

## What TradingView requires

Check TradingView's current help page ("How to configure webhook alerts")
before relying on these:

- A paid plan that includes webhook alerts, and two-factor authentication
  turned on.
- The URL must be HTTPS/HTTP on port 443 or 80; IPv6 is not supported.
- Your endpoint must answer within about 3 seconds.
- The body is the alert's message text; if the message is valid JSON it is
  sent as JSON. You cannot add custom headers - hence the relay.

## The relay (Cloudflare Worker example)

The relay holds your Vesper key as a secret, accepts only requests carrying
your shared secret, only publishes to channels you allow, and answers fast.

```js
// wrangler secret put VESPER_API_KEY ; wrangler secret put TV_SECRET
const ALLOWED = new Set(["alice/tv-signals", "alice/tv-btc"]);

export default {
  async fetch(req, env, ctx) {
    if (req.method !== "POST") return new Response("POST only", { status: 405 });
    let msg;
    try { msg = await req.json(); } catch { return new Response("JSON body required", { status: 400 }); }
    if (msg.secret !== env.TV_SECRET) return new Response("forbidden", { status: 403 });
    if (!ALLOWED.has(msg.channel)) return new Response("channel not allowed", { status: 403 });

    const { secret, channel, ...signal } = msg;
    const body = JSON.stringify({ value: JSON.stringify({ ...signal, received_at: new Date().toISOString() }) });
    ctx.waitUntil(fetch(`https://app.calapi.ai/channels/${channel}/publish`, {
      method: "POST",
      headers: { Authorization: `Bearer ${env.VESPER_API_KEY}`, "Content-Type": "application/json" },
      body,
    }));
    return new Response("ok");
  },
};
```

Use a Vesper key with only `publish` (and `create` for the first publish), for
this relay alone, so you can revoke it independently.

## The TradingView alert

Webhook URL: your relay's HTTPS URL. Message (TradingView fills the
`{{...}}` placeholders):

```text
{"secret": "<your TV_SECRET>", "channel": "alice/tv-signals",
 "symbol": "{{ticker}}", "action": "{{strategy.order.action}}",
 "price": "{{close}}", "time": "{{timenow}}", "note": "{{strategy.order.comment}}"}
```

Use `{{strategy.order.action}}` only in strategy alerts; for indicator alerts,
write the action yourself (`"action": "buy"`).

## Show and use the signal

- **Page**: a key/value block with cells `{"vesper": "alice/tv-signals", "field": "action"}`,
  `"field": "price"`, `"field": "symbol"`, `"field": "time"`; a stat block for
  the latest action; a chart block on `"field": "price"`.
- **Excel**: `=VESPER("alice/tv-signals")` shows the JSON; parse it with
  Excel's text or JSON functions, or have a job publish clean per-field
  channels.
- **Act on it**: a Fat Controller **service** job subscribes to the channel
  (fc-vesper-excel skill, publish-and-subscribe reference) and does the work -
  log it, email it (`/api/notify`), update a model, or hand it to your
  execution system. Fat Controller keeps it running and shows its health.

## Test without TradingView

```powershell
$body = @{ secret = "<your TV_SECRET>"; channel = "alice/tv-signals"; symbol = "BTCUSD";
           action = "buy"; price = "62150.5"; time = (Get-Date).ToUniversalTime().ToString("o") } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "https://<your-relay>/" -ContentType "application/json" -Body $body
```

## Guardrails

- Never put the Vesper key in the TradingView alert; only the relay's shared
  secret goes there. Rotate the secret if an alert is shared.
- Treat signals as untrusted input: validate symbol, action and price before
  any job acts on them, and keep a human in the loop before anything trades.
