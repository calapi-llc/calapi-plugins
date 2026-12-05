# Operating jobs

## See everything

| Call | Gives you |
|---|---|
| `GET /api/health` | Is FC up on this machine |
| `GET /v1/jobs/status` | One status record per job (the best overview) |
| `GET /v1/jobs/{id}/status` | One job: `{"status": {...}}` |
| `GET /v1/jobs/{id}/runs` | That job's run history |
| `GET /api/job-control/jobs` | Every job's full definition |
| `GET /api/job-control/jobs/{id}` | One job's definition |
| `GET /api/about` | FC version, install location, update state |

Jobs can be found by name: list them and match on `name`.

### Reading a status record

The parts that matter most:

- `lifecycle.state` - what the process is doing now (`running`, `idle`, ...).
- `outcome` - how the last run ended (`succeeded`, `failed`, `cancelled`, ...)
  with `exit_code`.
- `health` - for services with a health check: healthy / unhealthy and why.
- `schedule` - `human`, `next_run_local`, `tz_explicit`.
- `last_run` - newest finished run with start, finish, duration, exit code.
- `last_dispatch_skip` - a scheduled run that was skipped and why (overlap,
  not a business day, ...).
- `blockers` - anything preventing launch, in plain words.
- `valid_actions` - what you can do right now, with `enabled` and a `reason`
  when you cannot.
- `presentation.label` / `short_label` / `color` - a ready-made summary to
  show the user.

Read `valid_actions` before acting; it already accounts for running,
overlap and duplicate rules.

## Act

`POST /v1/jobs/{id}/actions/{verb}`:

| Verb | For | Effect |
|---|---|---|
| `run_now` | batch | One run now; schedule untouched. Works while the schedule is off. |
| `stop_run` | batch | Stop the current run. |
| `start_service` | service | Turn on and start. |
| `stop_service` | service | Turn off and stop. |
| `restart_service` | service | Stop and relaunch. |

Results include `outcome` (`triggered`, `queued`, `stopped`, `not_running`,
`restarted`) and the fresh status. A refused action returns 409 with the reason.

Schedule on/off: `POST /api/job-control/jobs/{id}/enable` and `/disable`.
Turning a schedule off does not stop a run already in progress.

## Change a job

1. Disable it (`/disable`); for a running service also `stop_service`.
2. `GET /api/job-control/jobs/{id}`, change what you need, `PUT` the whole
   definition back.
3. Validate, test with `run_now`, re-enable (or `start_service`).

Edits to an enabled or running job are refused with 409 - that protects the
run in progress.

Delete: `DELETE /api/jobs/{id}` (only jobs you created, or with the user's OK).

## When something looks wrong

| Symptom | Likely cause | Fix |
|---|---|---|
| Ran 4-5 hours early or late | No `tz`, or `tz` in the wrong place | Put `tz` in `schedule_config`; status should say `tz_explicit: true` |
| Did not run on a weekday | `business_days` says it was a holiday, or overlap skip | Check `last_dispatch_skip` |
| Status shows a blocker or `orphaned` | FC restarted while a run was active and cannot prove the old process ended | Read `blockers`; if the process is gone, `POST /api/runs/{run_id}/resolve` clears it |
| Run "failed" but script seemed fine | Non-zero exit code | Have the script log to a file; check `exit_code` |
| Service shows unhealthy | Health URL not answering within `timeout_s` | Hit the URL yourself; consider a longer `start_period_s` |
| Service did not come back after reboot/update | `run_on_startup` is false | Set it (job must be stopped and disabled to edit) |
| 409 on edit | Job enabled or running | Disable / stop first |
| `422` on create | Validation error | The message says which field and why |

Console output is not captured by FC. Scripts that matter should write a log
file, publish their headline result to Vesper, or email a summary.
