# Job recipes

Copy the closest one, change the paths and the name, validate against
`schema/fc-job.schema.json`, then `POST /api/jobs`.

Rules of thumb:

- **`name` is the identity.** `fc-apply-jobs.ps1` upserts by `name`. Keep it stable and
  human-readable.
- Windows command → `"& '<exe>' <args>"`, backslashes doubled in JSON.
- `windowed: true` when a human needs to see the console or interact with a TUI;
  `false` for anything that should run headless and have its exit code tracked.
- Do **not** set `enabled: false` unless you want it parked. It defaults to enabled.
- Leave `run_on_startup: false` unless the job is a long-lived watcher that must come
  back after a reboot.

---

## 1. Launch a desktop / tray app on demand (manual, windowed)

```json
{
  "name": "My Tray App",
  "description": "Launches the tray app. Manual only.",
  "trigger_type": "command",
  "command": "& 'C:\\Users\\me\\AppData\\Local\\Programs\\MyApp\\MyApp.exe'",
  "schedule_type": "manual",
  "overlap_policy": "skip",
  "windowed": true,
  "run_on_startup": false,
  "enabled": true
}
```

Run it with `fat-controller-cli -c "/run My Tray App"` or the dashboard Trigger button. The
windowed shell tab stays open as the handle the daemon tracks; closing it or `/kill`
stops the app.

---

## 2. Nightly script on a cron schedule (headless)

```json
{
  "name": "Nightly Backup",
  "description": "backup.py at 02:00 local, skip if the prior run is still going",
  "trigger_type": "command",
  "command": "& 'C:\\proj\\.venv\\Scripts\\python.exe' C:\\proj\\backup.py --quiet",
  "schedule_type": "cron",
  "schedule_config": { "minute": "0", "hour": "2" },
  "overlap_policy": "skip",
  "windowed": false,
  "run_on_startup": false,
  "enabled": true
}
```

Add `"day_of_week": "mon-fri"` for weekdays only. Add `"tz": "America/New_York"` to
pin a timezone (confirm your daemon honours it — the contract test checks round-trip,
not firing).

---

## 3. HTTP healthcheck / webhook on an interval

```json
{
  "name": "Ping Internal API",
  "trigger_type": "http",
  "http_url": "http://localhost:8080/health",
  "http_method": "GET",
  "schedule_type": "interval",
  "schedule_config": { "seconds": 300 },
  "overlap_policy": "skip",
  "enabled": true
}
```

For a POST webhook, set `"http_method": "POST"` and `"http_payload": { ... }`.
A non-2xx response marks the run failed.

---

## 4. Long-running watcher that survives reboots

```json
{
  "name": "Intake Folder Watcher",
  "description": "watches a share for drop files; restarts with the daemon",
  "trigger_type": "command",
  "command": "& 'C:\\proj\\.venv\\Scripts\\python.exe' C:\\proj\\watcher.py",
  "schedule_type": "manual",
  "schedule_config": null,
  "overlap_policy": "skip",
  "windowed": true,
  "run_on_startup": true,
  "enabled": true
}
```

`schedule_type: "manual"` + `run_on_startup: true` = "don't fire on a clock, but always
be running". The run shows as `running` indefinitely — that's expected for a watcher.

> If the watcher script prompts on stdin (`input()`), it will die with `EOFError` under
> a windowed job — there is no interactive stdin. Use a non-interactive variant.

---

## 5. Job that waits for another (dependency field)

```json
{
  "name": "Post-Backup Upload",
  "trigger_type": "command",
  "command": "& 'C:\\proj\\.venv\\Scripts\\python.exe' C:\\proj\\upload.py",
  "schedule_type": "cron",
  "schedule_config": { "minute": "30", "hour": "2" },
  "depends_on_job_id": "<id of Nightly Backup>",
  "overlap_policy": "skip",
  "enabled": true
}
```

`depends_on_job_id` is accepted and stored, but **dependency enforcement is not
guaranteed** on current daemon versions — treat it as documentation, and stagger the
schedules as a real safeguard.
