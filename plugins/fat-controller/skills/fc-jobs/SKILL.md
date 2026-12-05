---
name: fc-jobs
description: Build automations with Fat Controller - scheduled scripts, always-on services, HTTP calls, market-calendar-aware schedules (FinCal), email alerts and email-triggered work, and results published live to Vesper for Excel, pages and charts. Use when the user wants something to run on a schedule, keep running, react to something, or wants to create, test, fix or understand a Fat Controller job.
---

# Build with Fat Controller jobs

Fat Controller turns "I wish this just happened" into something that does.
A job is any command or HTTP call; FC runs it when you say, keeps it alive if
it is a service, records every run, and shows its state everywhere you look.

Things people build in their first hour:

- **A 4:00 PM ET capture that only runs on market days.** Cron in New York
  time plus a FinCal business-day calendar - no holiday list to maintain, no
  DST edits ever.
- **A live number the whole team watches.** A job computes a value and
  publishes it to a Vesper channel; it appears instantly in Excel, on an FC
  page and on a chart. No files to pass around, no "can you resend that".
- **An API or dashboard that is always up.** A service job with a health
  check; FC starts it, watches it and shows red the moment it stops answering.
- **An email in, report out workflow.** A job polls the FC inbox, processes
  attachments, and emails the result back - no mail credentials in your script.
- **A morning digest.** Pull from a few HTTP APIs, format, email it at 7:30
  on business days.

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

## Your first job in five minutes

The safe, fast loop is **draft -> validate -> run once -> check -> turn on**.
New jobs are created switched off, so nothing fires until you decide.

```powershell
$fc = "http://127.0.0.1:7654"

# 1. Draft (created disabled)
$draft = @{
  name           = "hello-fc"
  description    = "First job: writes a timestamp"
  trigger_type   = "command"
  command        = 'Get-Date | Out-File -Append "$env:TEMP\hello-fc.txt"'
  schedule_type  = "cron"
  schedule_config = @{ minute = "*/5"; hour = "9-16"; day_of_week = "mon-fri"; tz = "America/New_York" }
}
$job = (Invoke-RestMethod -Method Post -Uri "$fc/api/job-control/jobs" `
          -ContentType "application/json" -Body ($draft | ConvertTo-Json -Depth 10)).job

# 2. Validate
Invoke-RestMethod -Method Post -Uri "$fc/api/job-control/jobs/$($job.id)/validate"

# 3. Run once now (works while the schedule is still off)
Invoke-RestMethod -Method Post -Uri "$fc/v1/jobs/$($job.id)/actions/run_now"

# 4. Check (give the run a few seconds): last run, exit code, schedule
Start-Sleep -Seconds 5
$s = (Invoke-RestMethod -Uri "$fc/v1/jobs/$($job.id)/status").status
$s.last_run; $s.schedule.human; $s.schedule.next_run_local

# 5. Turn the schedule on - only when the user wants it running
Invoke-RestMethod -Method Post -Uri "$fc/api/job-control/jobs/$($job.id)/enable"

# Practice job? Remove it instead:
# Invoke-RestMethod -Method Delete -Uri "$fc/api/jobs/$($job.id)"
```

On macOS and Linux the same calls work with `curl` and the command runs in
`/bin/sh`. On Windows, commands run in PowerShell 7 if installed, otherwise
Windows PowerShell 5.1.

## From the hosted app (when you are not on the FC machine)

If `127.0.0.1:7654` is not reachable - a cloud agent, or the user is on
another computer - work in the hosted app at https://repl.fatcontroller.app
(the machine must be registered to the organization):

| Command | Does |
|---|---|
| `/machine` | List the organization's machines |
| `/connect <machine>` | Target that machine for the commands below |
| `/jobs` | All jobs on it; open one to see and edit its fields |
| `/create` | Job wizard (jobs created this way start disabled) |
| `/run <name>` | Run once now |
| `/runs`, `/run-status <run_id>` | Recent runs, one run's detail |
| `/machine schedule <machine> enable\|disable <job>` | Turn a schedule on or off |
| `/machine service <machine> start\|stop\|restart <job>` | Control a service |

Time zones and market calendars: the hosted app cannot set them yet. The
`/create` wizard's cron field has no time zone (a cron job created there runs
on UTC) and `schedule_config` is read-only in the job view. For any schedule
that needs `tz` or `business_days`, create or update the job through the local
API on the FC machine itself (the steps above). The hosted app is fine for
running, watching and switching jobs on and off.

## Pick the shape

| You want | kind | trigger_type | schedule_type |
|---|---|---|---|
| Run a script at set times | `batch` | `command` | `cron` |
| Run every N seconds | `batch` | `command` or `http` | `interval` |
| Call a URL on a schedule | `batch` | `http` | `cron` / `interval` |
| A button you press when needed | `batch` | either | `manual` |
| Something that stays running (API, watcher, stream) | `service` | `command` | `manual` (start it) |

Full field list: `references/job-fields.md`.
Schedules, time zones and market calendars: `references/schedules.md`.

## Recipes

`references/recipes.md` has complete, adaptable builds:

1. Market-close capture on business days (cron + `tz` + FinCal)
2. Publish a result to Vesper so it is live in Excel, pages and charts
3. Always-on service with a health check and auto-restart
4. Email alerts and reports from any job (`/api/notify`)
5. Email-triggered processing (`/api/inbox`)
6. Scheduled HTTP call (webhook, refresh endpoint, API ping)
7. Secrets without hard-coding (organization secrets as environment variables)

## Ship it

Before telling the user a job is done:

1. `POST /api/job-control/jobs/{id}/validate` returns `"valid": true`.
2. A `run_now` test finished with the expected outcome (or, for a service,
   status shows it running and healthy).
3. `GET /v1/jobs/{id}/status` -> `schedule.next_run_local` is the next time
   the user expects, in their zone (e.g. "Wed Oct 14, 4:00 PM EDT"), and
   `schedule.tz_explicit` is `true`. `schedule.human` describes the schedule
   ("Weekdays at 4:00 PM EDT" for simple ones). If it mentions "UTC (no time
   zone set)", the `tz` key is missing or misplaced.
4. Enable it, and tell the user where to watch it: the local dashboard, the
   hosted app, or the Vesper channel it publishes to.

Operating, status, runs and fixing problems: `references/operate.md`.

## Guardrails

- Put the time zone in `schedule_config.tz`. Any other spelling or location
  is ignored and the job runs on UTC.
- Write hours and minutes as local wall-clock time in that zone. Never
  pre-convert to UTC; FC handles DST.
- You can freely create, test and change jobs you made for this user. Ask
  before changing, stopping or deleting jobs that already existed - other
  people may depend on them.
- A job's definition can only be edited while it is disabled and not running.
  Disable (and stop, for a service) first, edit, then re-enable.
- FC does not capture a command's console output. Have scripts write their own
  log file, publish to Vesper, or email a summary.
- Keep secrets out of commands and descriptions; use organization secrets.
