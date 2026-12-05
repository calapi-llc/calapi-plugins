# Local daemon REST API

Written against **daemon v0.3.x**. Verified by `scripts/fc-contract-test.ps1`. If the
contract test fails, this file needs updating.

Base URL: `http://127.0.0.1:7654/api` (loopback only). All bodies are JSON.

## Endpoints

| Method | Path | Notes |
|---|---|---|
| `GET` | `/api/health` | `200` → `{"status":"ok","version":"0.3.1"}`. Note: `/api/health`, not `/health`. |
| `GET` | `/api/jobs` | `200` → array of job objects. |
| `POST` | `/api/jobs` | Create. `201` → the created job object (with `id`). Body = **JobCreate** below. |
| `GET` | `/api/jobs/{id}` | `200` → one job object. `404` if unknown. |
| `PATCH` | `/api/jobs/{id}` | Partial update (JSON merge). `200` → updated job. `409` if the job has an in-flight run. |
| `DELETE` | `/api/jobs/{id}` | `204` on success. `404` if unknown. `409` if the job has an in-flight run. |
| `POST` | `/api/jobs/{id}/enable` | `200` → job with `enabled:true`. |
| `POST` | `/api/jobs/{id}/disable` | `200` → job with `enabled:false`. |
| `POST` | `/api/jobs/{id}/trigger` | **Returns `307` redirect** — follow it (`curl -L`). Then `200` → `{"run_id":"...","status":"triggered"}`. Fires the job once, out of schedule. |
| `POST` | `/api/jobs/{id}/kill` | Kills the currently-running process for the job. For `windowed` jobs only the top-level shell is tracked, not its children. |
| `GET` | `/api/runs` | `200` → array of run objects, newest first. A `?job_id=` query param may be **ignored** by this daemon version — filter client-side. |
| `GET` | `/api/runs/{id}` | One run object. |
| `GET` | `/api/jobs/{id}/runs` | Per-job run history. Observed to return `[]` on v0.3.1 even for jobs with history — prefer `/api/runs` + client-side filter. |

`PUT /api/jobs/{id}` is **not supported** (`404`). Use `PATCH`.
`/api/jobs/import` and `/api/jobs/export` are **not implemented** by the daemon.

## JobCreate body

```jsonc
{
  "name": "string",                 // REQUIRED. Unique. This is the identity used for upserts.
  "description": "string|null",

  "trigger_type": "command",        // REQUIRED. "command" | "http"
  "command": "string|null",         // REQUIRED when trigger_type == "command"
  "http_url": "string|null",        // REQUIRED when trigger_type == "http"
  "http_method": "POST",            // "GET" | "POST" | ... default "POST"
  "http_payload": { },              // object, sent as the request body for http triggers

  "schedule_type": "manual",        // REQUIRED. "cron" | "interval" | "manual"
  "schedule_config": null,          // see below; null for "manual"

  "overlap_policy": "skip",         // "skip" | "queue" | "allow"  (default "skip")
  "depends_on_job_id": null,        // string|null. Field exists; dependency logic is reserved / not enforced.
  "windowed": false,                // bool. true = run in a visible terminal window/tab instead of headless.
  "run_on_startup": false,          // bool. true = fire once when the daemon starts.
  "enabled": true                   // bool. default true. A disabled job is never scheduled.
}
```

### `schedule_config` by `schedule_type`

| `schedule_type` | `schedule_config` shape |
|---|---|
| `manual` | `null` — only runs via `/trigger` or the CLI `/run`. |
| `interval` | `{ "seconds": 300 }` |
| `cron` | `{ "minute": "0", "hour": "2", "day_of_week": "mon-fri", "day": "*", "month": "*", "tz": "America/New_York" }` — cron-style string fields; `tz` is an IANA name and round-trips (verify it is actually honoured on your daemon version with the contract test). Omit fields you don't constrain. |

### Fields the daemon adds on output (v0.3.x)

These come back on every job object. They are not required in a create body; several
are only settable via the CLI `/edit` (see `cli.md`):

| Field | Observed default | Meaning (inferred) |
|---|---|---|
| `id` | uuid | Job id. |
| `created_at`, `updated_at` | RFC3339 (`...Z`) | Timestamps. |
| `kind` | `"batch"` | Job kind. `"batch"` = runs to completion. (Other kinds likely exist for long-lived services.) |
| `singleton` | `false` | Whether only one instance may exist/run. |
| `restart_policy` | `"never"` | Auto-restart behaviour for the run. |
| `stop_command` | `null` | Optional command used to stop the job gracefully. |
| `stop_grace_seconds` | `10` | Grace period before a hard kill. |
| `secrets_org_slug` | `null` | Binds the job to an organization's secret scope. Settable via `/edit`. |

## Run object

```jsonc
{
  "id": "uuid",
  "job_id": "uuid",
  "status": "success",              // "running" | "success" | "failed" | "skipped" | "orphaned"
  "exit_code": 0,                   // null while running; 0 == success by convention
  "pid": 12345,                     // null for windowed jobs' child processes
  "started_at": "2026-01-01T02:00:00.0000000Z",
  "finished_at": "2026-01-01T02:00:01.0000000Z", // null while running
  "triggered_by": "scheduler"       // "scheduler" | "api"
}
```

`status: "orphaned"` — a run the daemon lost track of across an unclean shutdown. On
v0.3.x an orphaned (or still-"running") run **blocks the job from launching again** and
blocks `PATCH`/`DELETE` on the job. See `troubleshooting.md`.

## Minimal working examples

Manual job that launches a tray app:
```json
{
  "name": "My Tray App",
  "trigger_type": "command",
  "command": "& 'C:\\Program Files\\MyApp\\MyApp.exe'",
  "schedule_type": "manual",
  "windowed": true
}
```

Nightly Python script (headless, skip if the previous run is still going):
```json
{
  "name": "Nightly Backup",
  "description": "runs backup.py at 02:00 local",
  "trigger_type": "command",
  "command": "& 'C:\\proj\\.venv\\Scripts\\python.exe' C:\\proj\\backup.py",
  "schedule_type": "cron",
  "schedule_config": { "minute": "0", "hour": "2" },
  "overlap_policy": "skip",
  "windowed": false,
  "enabled": true
}
```

HTTP healthcheck every 5 minutes:
```json
{
  "name": "Ping Internal API",
  "trigger_type": "http",
  "http_url": "http://localhost:8080/health",
  "http_method": "GET",
  "schedule_type": "interval",
  "schedule_config": { "seconds": 300 }
}
```
