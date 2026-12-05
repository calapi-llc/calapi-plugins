---
name: fc-pages
description: Build Fat Controller pages - live team dashboards, big-number tiles, tables and charts fed by Vesper channels, custom HTML/JavaScript pages, pages that show internal web services from a machine on your network, and pages other programs can read by address. Use when the user wants a dashboard, a screen for the team, a live table, a custom web view inside Fat Controller, or to read a page value from code or Excel.
---

# Build Fat Controller pages

A page is a screen in the Fat Controller app that anyone in your
organization opens by typing its short name - `RISK`, `RATES`, `MORNING`. Cells
can be live: point one at a Vesper channel and it updates the instant a value
is published, from a job, a script, Excel or Bloomberg. Pages turn "can you
send me the latest" into "type RATES".

What people build first:

- **A team dashboard** - big-number tiles for the figures everyone asks
  about, a table of positions, a live chart, all streaming from Vesper.
- **A custom HTML page** - your own layout and JavaScript (charts libraries,
  calculators, forms that publish back to Vesper) running safely inside FC.
- **A window into an internal tool** - a remote page shows a web report that
  lives on a machine inside your network, with no tunnel or firewall change.
- **A data source for code and Excel** - every cell has an address like
  `RATES curve/2Y`, readable and streamable by programs.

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

## The five-minute live page

In the FC app (https://repl.fatcontroller.app):

1. `/vesper connect publish` - link Vesper (approve in the popup).
2. `/vesper publish you/practice-price 101.25` - creates the channel. Use your
   own namespace (your sign-in email before the `@`).
3. Type `DESIGNER` to open the Page Designer: new **data** page, mnemonic
   `PRACTICE`; add a key/value block with id `quote`, a field `Last` whose
   value is live from channel `you/practice-price`; save.
4. Type `PRACTICE`. Then `/vesper publish you/practice-price 101.50` and watch
   it change.
5. `/page get PRACTICE quote/Last` reads the cell; `/page watch PRACTICE
   quote/Last` streams it (`/page watch stop` to end).

## Page kinds

| Kind | What it is | Reference |
|---|---|---|
| `data` | Blocks: key/value, table, text, big-number stat, live chart. No code. | `references/data-pages.md` |
| `html` | Your own HTML/CSS/JS in a sandbox; FC streams Vesper values in and can publish out. | `references/html-pages.md` |
| `embed` | Another https site in a frame. | `{"url": "https://..."}` |
| `remote` | A page fetched by an FC machine from a service on its own network. | `references/remote-pages.md` |

Pages are written as JSON. In the Page Designer you can build with the block
editor, **Edit as JSON**, **Upload .json** and **Download .json**:

```json
{"mnemonic": "RATES", "title": "Rates", "kind": "data", "visibility": "org",
 "definition": {"v": 1, "blocks": [
   {"type": "stat", "id": "spread", "label": "2s10s (bp)",
    "value": {"vesper": "alice/ust-2s10s", "decimals": 1}},
   {"type": "chart", "id": "spread-chart", "title": "2s10s today",
    "series": [{"vesper": "alice/ust-2s10s", "label": "2s10s"}]}
 ]}}
```

An agent can write the whole JSON file for the user to upload - the fastest
way to go from an idea to a working page.

## Who can make what

- **Team pages** (shared with your organization, can stream live Vesper
  values): created by organization admins.
- **Personal pages** (only you, in every org): anyone; live values stream on
  team pages only for now.
- Visibility on team pages: `org` (everyone in the org) or `private`.
- Built-in names (`HOME`, `PAGES`, `DESIGNER`, `VESPER`, `ACCOUNT`, `CHART`,
  `CHARTLW`, `FINCALAPI`, ...) are reserved.

## Read pages from code and Excel

Turn on **Programmatic access** for the page, then any program with an FC
personal access token can read a cell by address or stream it - without ever
holding the page author's Vesper key. Details: `references/page-api.md`.

## Guardrails

- Publish structured data to Vesper as JSON text inside `value` and pick parts
  with a cell's `field` path (`"field": "last"`, `"rows.0.1"`).
- Never paste API keys or tokens into a page. HTML pages cannot make network
  calls; FC brokers data in and out.
- Give blocks stable `id`s so addresses survive reordering.
- A page streams at most 200 distinct channels; a chart has at most 8 series.
