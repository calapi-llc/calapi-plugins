---
name: fincal-ops-guards
description: Build market-day guards into scripts, cron jobs, schedulers, dashboards and spreadsheets using FinCal API - skip holidays, run at the early close instead of a fixed time, handle the day after a holiday, check settlement and cut-off timing, and show a day-type line on dashboards. Use when code or an automation must behave differently on closed days, early closes or settlement days.
---

# Market-day guards with FinCal API

Use the `fincal-market-calendar` skill for the endpoints and field meanings.
This skill is about wiring them into automation.

## Pick the guard

1. Scheduler: skip full holidays with the scheduler's business-days option.
   Cheap, but blind to early closes and to which calendar a job needs.
2. In the script: ask FinCal for today's session and exit quietly when the
   market is closed. Use the calendar the job depends on (NYSE for equities,
   SIFMA-US for Treasury or repo data).
3. Monitor: a dashboard check that every expected job ran in its slot, so a
   missed run is a visible red row.

## Patterns

- **Never hard-code the close.** Read `close_utc` from `/v1/day_profile` and
  gate on "now is within N minutes of close plus offset". One schedule then
  works on normal and early-close days. Run the job on a short interval around
  the plausible window and let the script decide.
- **Prior-day data.** Compute the expected as-of date with
  `/v1/previous_business_day`, not "yesterday". After a holiday expect a stale
  first print and a late first run.
- **Fail open or closed deliberately.** Monitors and polls fail open. Anything
  that sends or moves money fails closed. If FinCal is down and nothing is
  cached, fall back to a small built-in rule and log loudly.
- **Cache per date.** Write the first answer for a date to disk so an outage
  cannot change a day's behaviour mid-day. Fetch the year's holidays once with
  `/v1/holidays/range`.
- **Not ready is not broken.** Log once when waiting starts, retry slowly, and
  alert only after a deadline you set. Closed days skip; they do not alarm.
- **Dashboards.** Put one line from `/v1/day_profile` (`summary`, `day_type`,
  `calendar_mismatch`) at the top so a closed day is not read as an outage.
- **Cut-offs.** `/v1/cutoffs?system=FEDWIRE-SECURITIES&remaining=true` returns
  `next_event.minutes_from_now`. Flag jobs scheduled after the cut-off of the
  system they feed. `not_covered` means unknown.
- **Slots relative to the close.** `POST /v1/schedule` resolves job offsets
  to wall-clock times for one date, handling DST and early closes.

## Test guards before the calendar does

Keep fixed dates and the behaviour you expect, and pass `date=` to test:
2026-11-26 (full holiday), 2026-11-27 (early close after a holiday: NYSE 13:00,
SIFMA-US 14:00), 2026-10-12 (equities open, bonds closed), 2026-04-03
(equities closed, bonds close 12:00 ET).

## Keys

One key per integration, and a separate key for MCP. Never commit keys. In a
committed `.mcp.json`, keep the key out of the file: use a client setting that
prompts for it, or an environment-variable reference, never the key itself.
Patterns page: https://fincalapi.com/patterns
