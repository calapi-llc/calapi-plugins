# Recipes

Every recipe uses the same loop: draft -> validate -> `run_now` -> check
status -> enable. `$fc = "http://127.0.0.1:7654"` throughout. Names, paths and
channels are examples - replace them with the user's.

A helper that keeps the examples short:

```powershell
$fc = "http://127.0.0.1:7654"
function New-FcJob($draft) {
  (Invoke-RestMethod -Method Post -Uri "$fc/api/job-control/jobs" `
     -ContentType "application/json" -Body ($draft | ConvertTo-Json -Depth 10)).job
}
```

## 1. Market-close capture, business days only

```powershell
$job = New-FcJob @{
  name            = "close-prices-capture"
  description     = "Captures closing prices at 4:05 PM ET on NYSE trading days"
  trigger_type    = "command"
  command         = "& 'C:\apps\capture\.venv\Scripts\python.exe' 'C:\apps\capture\capture.py'"
  schedule_type   = "cron"
  schedule_config = @{ minute = "5"; hour = "16"; day_of_week = "mon-fri";
                       tz = "America/New_York"; business_days = "NYSE" }
}
```

Holidays come from FinCal; DST is automatic. Once enabled, status reads
"Weekdays at 4:05 PM EDT, NYSE business days only".

## 2. Publish a result to Vesper - live in Excel, pages and charts

This is the step that turns a script into something the whole team sees.
Vesper channels are named `owner/channel-name`; publishing to a channel you
own creates it on first use.

1. The user creates a Vesper API key with publish scope at
   https://app.calapi.ai/keys (or connects Vesper from the **VESPER** page in
   the FC app, which shows their channels streaming live).
2. Store the key as an organization secret (for example `VESPER_API_KEY`) so
   it never sits in a script or job definition, and set the job's
   `secrets_org_slug` (recipe 7).
3. Publish from the script:

```powershell
# inside the job's script
$body = @{ value = "{0:N2}" -f $spread } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "https://app.calapi.ai/channels/jdoe/ust-2s10s/publish" `
  -Headers @{ Authorization = "Bearer $env:VESPER_API_KEY" } `
  -ContentType "application/json" -Body $body
```

```python
# or in Python
import os, requests
requests.post("https://app.calapi.ai/channels/jdoe/ust-2s10s/publish",
              headers={"Authorization": f"Bearer {os.environ['VESPER_API_KEY']}"},
              json={"value": f"{spread:.2f}"}, timeout=10)
```

If you use Python's built-in `urllib`, also send a `User-Agent` header (e.g. `my-script/1.0`): its default `Python-urllib/*` is blocked by Cloudflare with HTTP 403 `error code: 1010` before the request reaches Vesper (not a key problem). requests, httpx, curl and PowerShell are unaffected.

`value` is a string. Now the number is live everywhere: an Excel cell via the
Vesper add-in (see the fc-vesper-excel skill), an FC page, a chart, or
another job. Share the channel with teammates from Vesper instead of emailing
spreadsheets.

## 3. Always-on service with health check and auto-restart

```powershell
$job = New-FcJob @{
  name             = "pricing-api"
  description      = "Internal pricing API on port 8000"
  kind             = "service"
  trigger_type     = "command"
  command          = "Set-Location 'C:\apps\pricing-api'; & '.\.venv\Scripts\python.exe' -m uvicorn app:app --port 8000"
  schedule_type    = "manual"
  run_on_startup   = $true
  restart_policy   = "on-failure"
  health_check     = @{ type = "http"; url = "http://127.0.0.1:8000/health" }
}
# Start it (also sets it to desired-on)
Invoke-RestMethod -Method Post -Uri "$fc/v1/jobs/$($job.id)/actions/start_service"
```

`run_on_startup` brings it back after reboots and FC updates. Status shows
running + healthy, or red with the reason. Services are always single-instance.

Services that need another one up first (a UI that needs its API, an API that
needs its database service) start in order with `depends_on_job_id`:

```powershell
# the API starts only once the database service is running and healthy
Invoke-RestMethod -Method Patch -Uri "$fc/api/jobs/$($api.id)" -ContentType "application/json" `
  -Body (@{ run_on_startup = $true; depends_on_job_id = $db.id } | ConvertTo-Json)
```

This works while the services are running - nothing needs a restart.

## 4. Email alerts and reports from any job

A job (or any script on the machine) can send email through FC with no mail
credentials. The machine must be registered to an organization in the FC app.

```powershell
$mail = @{
  subject = "Daily recon: 3 breaks"
  html    = "<p>3 breaks found. Details attached.</p>"
  to      = "desk@example.com"     # optional if the org has a default recipient
  attachments = @(@{ filename = "breaks.csv"; content_type = "text/csv";
                     content_base64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\apps\recon\breaks.csv")) })
} | ConvertTo-Json -Depth 10
Invoke-RestMethod -Method Post -Uri "$fc/api/notify" -ContentType "application/json" -Body $mail
```

`subject` and `html` are required; `text` is optional. For a number people
check all day, publish it to Vesper instead (recipe 2) and email only the
exceptions.

## 5. Email-triggered processing

Each organization has an FC inbox address (an org admin can see it in the FC
app). A polling job reads new mail:

```powershell
$since = (Get-Date).ToUniversalTime().AddMinutes(-10).ToString("o")
$r = Invoke-RestMethod -Uri "$fc/api/inbox?since=$([uri]::EscapeDataString($since))"
foreach ($m in $r.messages) { "$($m.received_at) $($m.from_address): $($m.subject)" }
```

Messages carry `from_address`, `to_address`, `subject`, `text_body`,
`html_body`, `received_at`, and attachment names and sizes. Run it as an
interval job (`@{ seconds = 120 }`), keep track of what you processed, and
reply with recipe 4 or publish the outcome with recipe 2.

## 6. Scheduled HTTP call

```powershell
$job = New-FcJob @{
  name            = "refresh-cache"
  trigger_type    = "http"
  http_url        = "http://127.0.0.1:8000/admin/refresh"
  http_method     = "POST"
  http_payload    = @{ scope = "all" }
  schedule_type   = "interval"
  schedule_config = @{ seconds = 900 }
}
```

A 2xx response counts as success; anything else fails the run with that status
code.

## 7. Secrets without hard-coding

Organization secrets (API keys, passwords) are stored encrypted in the FC app
by an org admin. Set `secrets_org_slug` on a job and each secret arrives in
the job's environment under its own name - `$env:VESPER_API_KEY` in
PowerShell, `os.environ["VESPER_API_KEY"]` in Python. Nothing secret goes in
the command, the description or the script.

## 8. Several machines

Each machine runs its own FC and its own jobs. Register each one to your
organization in the FC app and the hosted app shows every machine's jobs and
status in one place. To pass results between machines, publish to Vesper on
one and read it on the other.
