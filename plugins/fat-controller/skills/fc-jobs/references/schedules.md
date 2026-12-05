# Schedules, time zones and market calendars

## Cron

```json
{"minute": "0", "hour": "16", "day_of_week": "mon-fri", "tz": "America/New_York"}
```

| Key | Meaning | Default |
|---|---|---|
| `minute` | 0-59 | `*` |
| `hour` | 0-23 | `*` |
| `day` | day of month 1-31 | `*` |
| `month` | 1-12 | `*` |
| `day_of_week` | `mon`-`sun` names, ranges like `mon-fri`, lists like `mon,wed,fri` | `*` |
| `tz` | IANA time zone name, e.g. `America/New_York`, `Europe/London`, `Asia/Tokyo` | UTC |
| `business_days` | FinCal calendar code, e.g. `SIFMA-US`, `NYSE` | none |
| `business_days_unknown` | `run` or `skip` | `run` |

Values can be strings or whole numbers. Standard cron syntax works in every
field: `*`, lists `1,15`, ranges `9-16`, steps `*/5`. Use day names rather
than numbers for `day_of_week`.

### Time zones - the rule that matters most

- Put the zone in **`schedule_config.tz`** and write times as the local wall
  clock there. "4 PM New York" is `hour: "16"` with
  `tz: "America/New_York"` - all year. FC works out the UTC offset for each
  run, so daylight saving changes need no edits.
- Without `tz` the fields are UTC. That is the default for compatibility, and
  status says so: "... UTC (no time zone set)".
- `tz` anywhere else (top level, `timezone`, `TZ`, in the description) is
  ignored. An invalid zone name is rejected when you save.
- Never convert times to UTC yourself and never add your own DST logic.
- Around DST changes, a local time that happens twice runs once, and a local
  time that does not exist that day may be skipped. Avoid scheduling between
  1:00 and 3:00 AM local if that matters.

Check what you built: `GET /v1/jobs/{id}/status` -> `status.schedule`:

```json
{"state": "enabled", "type": "cron", "tz": "America/New_York", "tz_explicit": true,
 "human": "Weekdays at 4:00 PM EDT", "next_run_at": "2026-09-30T20:00:00Z",
 "next_run_local": "Wed Sep 30, 4:00 PM EDT"}
```

`next_run_at` is UTC; `next_run_local` is in the job's zone.

### Market calendars (FinCal)

Add `business_days` and the job only runs on days that calendar is open -
holidays handled for you, years ahead, with nothing to maintain:

```json
{"minute": "0", "hour": "16", "day_of_week": "mon-fri", "tz": "America/New_York",
 "business_days": "SIFMA-US"}
```

- The date checked is the run's date in the job's own `tz`.
- If FinCal cannot answer (offline, or no data that far ahead), the job runs
  anyway and records why; set `"business_days_unknown": "skip"` to skip
  instead.
- Common codes: `NYSE`, `NASDAQ`, `SIFMA-US` (US bond market). The full list
  is at https://fincalapi.com, which also answers early closes, upcoming
  holidays and settlement dates if your script needs them directly.

## Interval

```json
{"seconds": 300}
```

Runs every N seconds (default 60) from when it is enabled. Good for polling,
health pings and inbox checks. Keep it at 30 seconds or more unless you need
faster.

## Manual

No `schedule_config`. The job runs only when someone presses run (dashboard,
hosted app, or `run_now`) - or, for a service, when started.
