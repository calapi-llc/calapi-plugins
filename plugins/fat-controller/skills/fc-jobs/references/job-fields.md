# Job fields

Send these to `POST /api/job-control/jobs` (create) or
`PUT /api/job-control/jobs/{id}` (replace).
`run_on_startup`, `depends_on_job_id` and `health_check` can also be changed
with `PATCH /api/jobs/{id}` while the job is running - they only matter at
the next FC start (or, for health checks, are read live). PUT replaces the whole definition:
send every field you want to keep, not just the changed one. Responses wrap
the job as `{"job": {...}}`; the job's `id` is what every other call uses.

| Field | Values | Default | Notes |
|---|---|---|---|
| `name` | text | required | Unique on the machine. People and agents find jobs by name. |
| `description` | text | none | Say what it does and who relies on it. No secrets. |
| `trigger_type` | `command`, `http` | required | |
| `command` | text | required for `command` | Runs in PowerShell on Windows (pwsh 7 if installed, else 5.1), `/bin/sh` elsewhere. Use absolute paths. |
| `http_url` | absolute http(s) URL | required for `http` | |
| `http_method` | `GET`, `POST`, ... | `POST` | |
| `http_payload` | JSON object | none | Sent as the request body. 2xx = success; anything else = failed with that status code. |
| `schedule_type` | `cron`, `interval`, `manual` | required | |
| `schedule_config` | JSON object | required for `cron`/`interval`; omit for `manual` | See `schedules.md`. |
| `kind` | `batch`, `service` | `batch` | `service` = long-running process; must be `command`. |
| `overlap_policy` | `skip`, `queue`, `allow` | `skip` | If a run is still going when the next is due: skip it, queue one follow-up, or run in parallel. |
| `run_on_startup` | true/false | false | Run (batch) or start (service) when FC itself starts, e.g. after a reboot or update. Set it on services that should always come back. |
| `depends_on_job_id` | id of a service job | none | Start after: when FC itself starts (reboot or update), this job waits until that service is running, and healthy if it has a health check, before it starts. Chains work (database -> API -> UI). Gives up after 10 minutes and records a skipped run. Manual starts and schedules are never held back. Send `""` to clear. FC 0.3.22+. |
| `restart_policy` | `never`, `on-failure`, `always` | `never` | Services only. `on-failure` relaunches after a failed exit, `always` after any exit (and starts it when FC starts). |
| `stop_command` | text | none | Optional graceful-stop command run before FC ends the process. |
| `stop_grace_seconds` | 1-300 | 10 | How long a stop waits before forcing the process tree down. |
| `windowed` | true/false | false | Windows only: run in a visible console window instead of hidden. |
| `health_check` | JSON object | none | Services only. See below. |
| `secrets_org_slug` | org slug | none | Inject that organization's secrets as environment variables. See recipe 7. |

## Health checks (services)

FC probes the service and shows healthy / unhealthy in status. Two types:

```json
{"type": "http", "url": "http://127.0.0.1:8000/health", "interval_s": 30, "timeout_s": 5,
 "start_period_s": 60, "failure_threshold": 3, "success_threshold": 1, "expect_status": [200]}
```

- `url` must be loopback (`127.0.0.1`, `::1`, `localhost`), no credentials.
- `interval_s` 5-3600, `timeout_s` 1-60 and less than `interval_s`,
  `start_period_s` 0-3600 (grace after start), thresholds 1-10.
  Everything except `type` and `url` has the defaults shown.

```json
{"type": "heartbeat_file", "paths": ["C:\\apps\\watcher\\heartbeat.txt"], "interval_s": 15,
 "stale_after_s": 120, "dead_after_s": 300}
```

- For processes without an HTTP endpoint: the program rewrites the file while
  it works; FC reads only its modification time. Absolute paths.

Unknown health-check fields are rejected, so a typo cannot silently disable a
threshold. Only `http` and `heartbeat_file` are supported.

## Validation

`POST /api/job-control/jobs/{id}/validate` returns:

```json
{"valid": true, "warnings": [], "errors": [],
 "checks_performed": ["stored_job_schema", "schedule_configuration", "payload_configuration"],
 "checks_not_performed": ["business_workload_execution", "shell_expansion", "network_connectivity", "credential_availability"]}
```

For command jobs it also checks that a quoted absolute path in the command
(for example `& "C:\apps\report\run.ps1"`) exists. Validation proves the job
is well-formed, not that the script works: that is what the `run_now` test is
for.
