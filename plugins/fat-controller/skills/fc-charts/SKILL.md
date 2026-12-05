---
name: fc-charts
description: Chart markets and your own data in Fat Controller - the CHART page (TradingView chart for any symbol), the CHARTLW page (Lightweight Charts with indicators, drawings and live bars), live chart blocks on pages fed by Vesper channels, custom charts in HTML pages, and turning TradingView alert webhooks into live signals on pages, in Excel and in jobs. Use when the user wants a chart, a live plot of their own numbers, indicators, or to bring TradingView alerts into Fat Controller.
---

# Charts in Fat Controller

Three ways to chart, from zero-setup to fully custom - and every one of them
can be fed live by Vesper, so your own numbers chart as easily as a ticker.

| You want | Use |
|---|---|
| Any listed symbol, TradingView's full chart | **CHART** page |
| Our own market data with indicators and drawing tools | **CHARTLW** page |
| Your own numbers, live, on a team page | a `chart` block on a data page |
| Anything custom (markers, multiple panes, your layout) | an HTML page with a chart library |
| TradingView alerts as live signals everywhere | webhook relay -> Vesper (recipe below) |

<!-- shared:connect:start -->
## The Calapi platform in one minute

- **Fat Controller (FC)** runs your work: scripts, scheduled tasks, always-on
  services, and HTTP calls, on your own computers. A small FC daemon runs on
  each machine; the hosted app at https://repl.fatcontroller.app gives you
  pages, charts, team sharing and a view across all your machines.
- **Vesper** is the live data fabric. Anything can publish a value to a
  channel, and every subscriber (an Excel cell, an FC page, a chart, another
  script) sees it update in real time. It is the easiest way to get a number
  from where it is made to everyone who needs it.
- **FinCal API** knows market calendars: whether a date is open, a holiday or
  an early close on a given calendar (NYSE, NASDAQ, SIFMA-US and more),
  upcoming holidays and settlement dates. https://fincalapi.com
- **Vesper** lives at https://app.calapi.ai; inside FC you use it from the
  **VESPER** page.

They are built to work together: an FC job computes something, publishes it
to Vesper, and it shows up live in Excel, on a page and on a chart, on the
days FinCal says the market is open.

## Reaching Fat Controller

| Surface | Where | Use it for |
|---|---|---|
| Local daemon API | `http://127.0.0.1:7654` on the machine running FC | Creating, testing and running jobs on that machine. No login; only reachable from that machine. |
| Local dashboard | `http://127.0.0.1:7654/` in a browser on that machine | Seeing and clicking the same things. |
| Hosted app | https://repl.fatcontroller.app (sign in) | Pages, charts, the Vesper page, team and settings, and all your machines in one place. |

If you are an agent: check you can reach the daemon first with
`GET http://127.0.0.1:7654/api/health`. If that fails, you are not on the
machine running FC (or FC is not running) - say so and work through the
hosted app or ask the user to start FC.

On Windows the examples use PowerShell's `Invoke-RestMethod`, which works the
same on Windows PowerShell 5.1 and PowerShell 7. Build JSON bodies with
`ConvertTo-Json -Depth 10` rather than hand-quoting strings: quoting JSON for
`curl.exe` breaks on Windows PowerShell 5.1.
<!-- shared:connect:end -->

## CHART - TradingView's chart

Type `CHART` in the FC app. Enter a symbol such as `NASDAQ:QQQ`, `FX:EURUSD` or
`COINBASE:BTCUSD` and pick an interval. It is TradingView's own chart and feed
(US stocks delayed; FX and crypto real-time), with TradingView's indicators
and drawing tools. Your last symbol and interval are remembered.

## CHARTLW - Lightweight Charts on FC market data

Type `CHARTLW`. Pick a **source** (Coinbase live bars, or Simulated for demos
and offline work), a symbol and an interval (1m, 5m, 15m, 30m, 1h, 4h, D, W,
M).

- Indicators: SMA, EMA, VWAP, Bollinger Bands, RSI, MACD.
- Drawing tools: trend line, horizontal and vertical lines, price/date notes.
- Time zone selector, snapshot, live clock; candles stream in as they form.
- Settings are saved per browser.

## Chart your own data

Anything published to a Vesper channel as a number can be charted live. Add a
`chart` block to a data page (fc-pages skill):

```json
{"type": "chart", "id": "spread-chart", "title": "2s10s today", "height": 300, "window": 900,
 "series": [
   {"vesper": "alice/ust-2s10s", "label": "2s10s", "style": "area"},
   {"vesper": "alice/ust-5s30s", "label": "5s30s", "color": "#4fc3f7"}]}
```

- Up to 8 series; `style` `line` or `area`; `field` picks a number out of a
  JSON value; `window` is how many points to keep (10-5000).
- Points build up while the page is open, starting from the latest value -
  great for "today", live monitoring and wall screens.
- Feed it from a Fat Controller job that publishes on a schedule (fc-jobs),
  from Excel (fc-vesper-excel), or from a Bloomberg stream.

For full control - candles from your own OHLC JSON, signal markers, multiple
panes - write an HTML page that loads Lightweight Charts from jsDelivr and
feeds it with `fc.subscribe` (`references/custom-charts.md`).

## TradingView alerts as live signals

TradingView's paid plans can send an alert to a webhook URL. Route it into
Vesper and the signal is instantly on your pages, charts, Excel and in any
Fat Controller job that subscribes - one alert, everywhere.

TradingView cannot add an `Authorization` header, so it posts to a tiny relay
you host (for example a Cloudflare Worker) that checks a shared secret and
publishes to Vesper with your key. Full recipe: `references/tradingview-webhooks.md`.

## Guardrails

- Values on Vesper are strings; publish numbers as plain text (`"4.31"`) or
  JSON, and use `field` to pick numbers out of JSON.
- Chart blocks do not store history; for history, keep it in your own store
  and draw it in an HTML page.
- Respect data licences: only publish and share market data you are allowed
  to redistribute.
