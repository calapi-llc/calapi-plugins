---
name: fc-settings
description: Set up and personalize Fat Controller - appearance themes, fonts and text size, layout and startup defaults, keyboard shortcuts, the Home screen, account and organization, API tokens for scripts, service keys, machines in your organization (including offline email alerts), and the local daemon's tray settings (updates, launch at startup). Use when the user wants FC to look or behave differently, needs credentials for code, wants to register a machine, or asks where a setting lives.
---

# Make Fat Controller yours

Fat Controller is a place people live in all day, so it bends to how you
work: your colors, your layout, your shortcuts, your start page. Most of it
is one page away and saves to your account, so it follows you to every
browser.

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

## Where everything lives (hosted app)

Type the page name in the command bar.

| Page / command | What you set |
|---|---|
| `APPEARANCE` | Theme (20+ presets: Classic, Color-blind safe, Terminal, Solarized, Dracula, Nord, Gruvbox, Tokyo Night, Catppuccin, One Dark, JetBrains/IntelliJ light and dark, Hacker Green/Red, ...), your own custom themes with live preview, font (must be installed on your computer) and text size. Saved to your account. |
| `DEFAULTS` | Layout: command bar, sidebar and what it shows. Startup: start page, console on startup, console height. Default organization. Keyboard shortcuts. |
| `/home` | What Home shows: the quote poster on or off, and which personas rotate. |
| `ACCOUNT` | Profile; organization, role and plan; service keys (org admins); this browser's local machine; whether remote pages are on for the org. |
| `/api` | Organization ID, personal access tokens (`fcpat_...`) and a ready-to-copy `.env` for scripts. |
| `/settings` | Show the current console settings. |
| `/personality` | Pick or rotate Personality Packs (fc-personality-packs skill). |
| `VESPER` | Connect Vesper (read-only or read + publish), see channels, download the Excel add-in. |

Make the app match the rest of your setup: HTML pages you build receive the
viewer's theme colors, so custom pages follow `APPEARANCE` automatically.

## Keyboard shortcuts (defaults; rebind in DEFAULTS)

| Action | Keys |
|---|---|
| Focus the command bar | Alt+K |
| New page tab / close tab | Alt+T / Alt+W |
| Previous / next tab | Ctrl+Shift+Left / Ctrl+Shift+Right |
| Show / hide the console | Alt+C |
| Console bigger / smaller | Ctrl+Shift+Up / Ctrl+Shift+Down |
| Show / hide the Pages sidebar | Alt+B |
| Show / hide Home's log | F7 |
| Open DEFAULTS | Alt+D |
| Open the REPL tab | Alt+R |
| Run /status, /jobs | F5, F6 |

Some browser shortcuts (Ctrl+T, Ctrl+W, ...) cannot be taken over.

## Machines and your organization

| Command | Does |
|---|---|
| `/machine` | This machine and the organization's machines |
| `/machine register [name]` | Register this machine with the organization (needed for remote pages, email from jobs, Bloomberg streams and the all-machines view) |
| `/machine status [machine]`, `/machine info [machine]` | Status and identity |
| `/machine rename <machine> <new-name>` | Rename |
| `/connect <machine>` | Work with that machine's jobs from the hosted app |
| `/team` | Members and invites |

### Offline alerts (email when a machine's Fat Controller stops reporting)

Needs a plan with email. Changes need an org admin. The OFFLINE ALERTS column in
`/machine` shows each machine's state.

| Command | Does |
|---|---|
| `/machine alerts` | Org settings and every machine's alert state |
| `/machine alerts <machine> on [email ...]` | Turn on; with no emails it uses the org's recipients |
| `/machine alerts <machine> off` | Turn off |
| `/machine alerts <machine> to <email ...\|org>` | This machine's own recipients, or back to the org's |
| `/machine alerts <machine> pause <30m\|2h\|1d\|until HH:MM>` | Snooze for a planned reboot; `resume` ends it |
| `/machine alerts org to <email ...\|none>` | Org-wide recipients |
| `/machine alerts org after <minutes>` | Minutes of silence before the DOWN email (default 10, minimum 5) |
| `/machine alerts org reminder <minutes>` | One reminder after this long still down (default 60; 0 = none) |

What gets sent, per outage: one DOWN email, at most one reminder, and a
RECOVERED email with how long it was down. Nothing repeats beyond that.

- A self-update restart is held for 15 minutes; if it comes back in time
  nobody is emailed. If it doesn't, the DOWN email says the update didn't
  come back.
- Quit from the tray alerts on the normal threshold, but the email says it
  was stopped cleanly rather than went silent.
- Snoozed machines get no DOWN or reminder. A RECOVERED email still follows
  a DOWN that already went out.
- Machine states: `on` (watching), `paused`, `updating` (restart in
  progress), `stopped cleanly`, `ALERTED` (DOWN sent), `no recipients`,
  `plan has no email`, `off`.

## The local Fat Controller (tray icon)

On each computer running FC, the tray icon's menu has:

- **Open Dashboard** (the local dashboard) and **Open REPL** (the hosted app).
- **Updates**: status, **Check now**, **Check for updates automatically**,
  **Automatically install updates**, retry, and **View log**.
- **Launch at Startup** - start FC when you sign in to the computer.
- **About** - version and install details.

FC updates are signed and verified before they install. When a machine runs
services other people depend on, set those jobs' `run_on_startup` so they come
back by themselves after an update or reboot (fc-jobs skill).

Agents can read the local state with `GET http://127.0.0.1:7654/api/about`
(version, install location, update status).

## Credentials, in one place

| Need | Get it from | Keep it in |
|---|---|---|
| Call FC page APIs from code | `/api` -> personal access token | environment variable |
| Publish/subscribe to Vesper from code | https://app.calapi.ai/keys | environment variable or org secret |
| Excel live values | Excel's Vesper tab -> Add account (browser) | the add-in (no key to copy) |
| Secrets for scheduled jobs | Organization secrets (org admin) | injected into the job's environment |
| AI and data keys for built-in pages | ACCOUNT -> Service keys (org admin) | organization secrets |

## Guardrails

- Never paste tokens or keys into pages, page JSON, workbooks, job commands or
  chat. Use the places in the table above.
- Organization-wide settings (service keys, remote pages, members) need an org
  admin; ask the user before changing anything that affects others.
- Do not edit files inside the FC install folder; updates replace them.
