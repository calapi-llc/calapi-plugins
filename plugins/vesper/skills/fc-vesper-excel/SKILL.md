---
name: fc-vesper-excel
description: Connect live data between Excel, scripts, Fat Controller jobs, pages and people with Vesper - install and sign in to the Vesper Excel add-in, stream channels into cells with =VESPER(), publish cells and ranges from a workbook, publish from Python/PowerShell/FC jobs, stream Bloomberg fields to channels, and share channels. Use when the user wants live values in Excel, wants to share numbers with a team, or mentions Vesper, channels, RTD or the Excel add-in.
---

# Live data everywhere with Vesper

Vesper is the wiring between everything that makes a number and everyone who
needs it. Publish once; every subscriber updates instantly - an Excel cell, a
Fat Controller page, a chart, a script on another machine, a colleague's
workbook. No files to email, no refresh button, no "which version is right".

What people do with it on day one:

- **A live Excel sheet with no macros.** `=VESPER("alice/ust-2s10s")` in a
  cell, and it updates on its own every time the value is published.
- **Share a model's output with the team.** Publish a cell or a whole range
  from your workbook; colleagues subscribe from their own Excel.
- **Turn a script into a live feed.** An FC job computes something on a
  schedule and publishes it; it lands in Excel, on pages and on charts at once.
- **Bloomberg to everyone.** On a machine with a Bloomberg terminal, FC can
  stream a security's field to a channel, live for everyone you share it
  with (within your Bloomberg licence terms).
- **A number on a wall screen.** A view link shows one live value to anyone,
  no account needed.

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

## Set up Excel (about five minutes)

Needs Windows 10 or 11 and 64-bit desktop Excel. No admin rights.

1. **Connect Vesper in FC.** In the FC app open the **VESPER** page (type
   `VESPER`) and click **Connect Vesper (read + publish)**, or run
   `/vesper connect publish` in the command bar. Approve in the browser popup.
2. **Download the add-in.** On the VESPER page, **Excel add-in** section,
   click **Download Excel add-in** (it is enabled once Vesper is connected).
   It is a signed Windows installer. The same installer is on
   https://app.calapi.ai/downloads.
3. **Close Excel and open the downloaded installer**, then open Excel.
4. **Sign in from Excel.** On the **Vesper** ribbon tab open the account menu
   and choose **Add account (browser)...**; approve in the browser. No key to
   copy.
5. **Check.** In any cell: `=VESPER("vesper/status")` shows `online`, and
   `=VESPER("vesper/whoami")` shows who Excel is signed in as.

If you are an agent driving the screen: steps 1-2 are clicks in the FC app,
step 3 needs the user to allow the installer, step 4 needs the user to
approve the sign-in in their browser. Tell the user what to expect at each.

## Read live values in Excel

```text
=VESPER("owner/channel-name")
```

- The owner is the channel owner's namespace: the part of their sign-in email
  before the `@`, lowercased (`alice@example.com` -> `alice`).
- The cell updates by itself on every publish. While offline it keeps its last
  value; `#N/A` means it has never received one (check the name and access).
- Built-ins: `vesper/status`, `vesper/whoami`, `vesper/debug`.

See every channel you can read, with live values, on the FC **VESPER** page
or with `/vesper channels`.

## Publish from Excel

Click **Vesper Sheet** on the ribbon. Each row of the **VESPER** sheet
publishes one cell or range:

| CHANNEL | SHEET | CELL | ENABLED | OPTIONS |
|---|---|---|---|---|
| `alice/desk-risk` | `Risk` | `B2` | TRUE | `decimals=2` |
| `alice/desk-positions` | `Positions` | `A1:F40` | TRUE | `every=5s` |

Then turn on **Publisher** on the ribbon. The add-in fills in LAST VALUE,
LAST ACCEPTED and STATUS per row.

Options: `decimals=2`, `commas`, `every=5s` (or `500ms`), `text` (publish the
formatted text), `noheader` (ranges: first row is data). A range publishes as
one JSON value with column names and rows (max 256 KB).

Never publish from a cell that itself reads the same channel with
`=VESPER()` - it would loop.

## Publish from anywhere else

- **FC app:** `/vesper publish alice/demo-price 42.5`, or the Publish box on
  the VESPER page.
- **Code or an FC job:** see `references/publish-and-subscribe.md`. In short:

```powershell
Invoke-RestMethod -Method Post -Uri "https://app.calapi.ai/channels/alice/demo-price/publish" `
  -Headers @{ Authorization = "Bearer $env:VESPER_API_KEY" } `
  -ContentType "application/json" -Body (@{ value = "42.50" } | ConvertTo-Json)
```

  Publishing to a new name in your own namespace creates the channel. To run
  it on a schedule, make it a Fat Controller job (fc-jobs skill) and keep the
  key in an organization secret.
- **Bloomberg:** on a machine with a Bloomberg terminal and FC, `/bbg NVDA US
  Equity PX_LAST alice/nvda-last` (after `/connect <machine>`) starts a live
  stream to that channel; `/bbg streams` lists them, `/bbg stop <channel>`
  stops one. The **BLOOMBERG** page does the same with buttons.

## Share

Owners share from **Channels** at https://app.calapi.ai:

| How | For | Needs a Vesper account |
|---|---|---|
| Public | Anyone on Vesper may read | yes |
| Grant (subscriber or publisher) | A named colleague by email | yes |
| Invite link | Send access by link | yes (claims it on sign-in) |
| View link | One live value on a screen or QR code | no |

Details and the API for each: `references/sharing.md`.

## Guardrails

- Never put an API key in a workbook, page, script or job definition. Excel
  signs in with the browser; scripts read the key from an environment variable
  or organization secret.
- Values are strings. Publish `"42.50"`, not `42.5`.
- Channels are `owner/name`; you can only create channels in your own
  namespace. Publishing to someone else's needs their publisher grant.
- Limits: 300 HTTP publishes per minute per key. In Excel use `every=`.
- Troubleshooting: `references/troubleshooting.md`.
