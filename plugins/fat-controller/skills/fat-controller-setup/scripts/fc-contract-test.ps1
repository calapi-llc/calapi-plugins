#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Verify that the live Fat Controller daemon still matches this repo's documented API.

.DESCRIPTION
  Creates a throwaway job on the target daemon, exercises the CRUD + trigger + runs
  surface, and asserts field names, enum values, and status codes against
  references/daemon-api.md. Cleans up after itself.

  Run this after any daemon upgrade. In CI it needs a self-hosted runner that actually
  has a daemon installed and signed in.

  Exit 0 = contract holds. Non-zero = drift; update references/ in the same PR.

.PARAMETER BaseUrl
  Daemon base URL. Default http://127.0.0.1:7654.

.PARAMETER KeepOnFailure
  Don't delete the probe job if an assertion fails (for debugging).
#>
[CmdletBinding()]
param(
    [string]$BaseUrl,
    [switch]$KeepOnFailure
)

. "$PSScriptRoot/_fc-common.ps1"

$fails = [System.Collections.Generic.List[string]]::new()
function check($cond, $msg) {
    if ($cond) { Write-Host "  ok   $msg" }
    else { Write-Host "  FAIL $msg" -ForegroundColor Red; $fails.Add($msg) }
}

if (-not (Test-FcDaemon -BaseUrl $BaseUrl)) {
    Write-Error "Daemon not reachable at $(Get-FcBaseUrl -BaseUrl $BaseUrl)."
    exit 1
}

# --- health ---
Write-Host "health"
$h = Invoke-FcApi -Method GET -Path '/api/health' -BaseUrl $BaseUrl
check ($h.StatusCode -eq 200) "GET /api/health -> 200"
check ($h.Body.status -eq 'ok') "health.status == 'ok'"
check ($null -ne $h.Body.version) "health.version present ($($h.Body.version))"

$probeName = "zzz-fc-contract-" + [guid]::NewGuid().ToString('N').Substring(0,8)
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) "$probeName.json"
@{
    name           = $probeName
    description     = "contract probe - safe to delete"
    trigger_type    = "command"
    command         = "& 'C:\Windows\System32\whoami.exe'"
    schedule_type   = "cron"
    schedule_config = @{ minute = "0"; hour = "2"; day_of_week = "mon-fri"; tz = "America/New_York" }
    overlap_policy  = "skip"
    windowed        = $false
    run_on_startup  = $false
    enabled         = $true
} | ConvertTo-Json -Depth 10 | Set-Content -Path $tmp -Encoding utf8

$jobId = $null
try {
    # --- create ---
    Write-Host "create"
    $c = Invoke-FcApi -Method POST -Path '/api/jobs' -BaseUrl $BaseUrl -InFile $tmp
    check ($c.StatusCode -eq 201) "POST /api/jobs -> 201 (got $($c.StatusCode))"
    $job = $c.Body
    $jobId = $job.id
    check ($null -ne $jobId) "response has .id"

    $expectedKeys = @('id','name','description','trigger_type','command','http_url','http_method',
                      'http_payload','schedule_type','schedule_config','overlap_policy',
                      'depends_on_job_id','windowed','run_on_startup','enabled','created_at',
                      'updated_at','secrets_org_slug','kind','singleton','restart_policy',
                      'stop_command','stop_grace_seconds')
    $actualKeys = $job.PSObject.Properties.Name
    foreach ($k in $expectedKeys) { check ($actualKeys -contains $k) "job object has field '$k'" }
    $extra = $actualKeys | Where-Object { $_ -notin $expectedKeys }
    if ($extra) { Write-Host "  note new field(s): $($extra -join ', ') -- add to daemon-api.md" -ForegroundColor Yellow }

    check ($job.schedule_config.tz -eq 'America/New_York') "cron schedule_config.tz round-trips"
    check ($job.overlap_policy -eq 'skip') "overlap_policy round-trips"
    check ($job.kind -is [string]) "kind is a string ($($job.kind))"

    # --- get one ---
    Write-Host "read"
    $g = Invoke-FcApi -Method GET -Path "/api/jobs/$jobId" -BaseUrl $BaseUrl
    check ($g.StatusCode -eq 200) "GET /api/jobs/{id} -> 200"

    # --- patch ---
    Write-Host "patch"
    $p = Invoke-FcApi -Method PATCH -Path "/api/jobs/$jobId" -BaseUrl $BaseUrl -Body @{ description = "patched by contract test" }
    check ($p.StatusCode -eq 200) "PATCH /api/jobs/{id} -> 200"
    check ($p.Body.description -eq "patched by contract test") "PATCH applied the field"

    # --- PUT should not exist ---
    $put = Invoke-FcApi -Method POST -Path "/api/jobs/$jobId" -BaseUrl $BaseUrl -Body @{}   # wrong method on the collection item
    check ($put.StatusCode -ge 400) "POST /api/jobs/{id} (no such route) -> 4xx/5xx"

    # --- trigger (expect redirect-then-200 with run_id) ---
    Write-Host "trigger"
    $t = Invoke-FcApi -Method POST -Path "/api/jobs/$jobId/trigger" -BaseUrl $BaseUrl
    check ($t.StatusCode -eq 200) "POST /api/jobs/{id}/trigger -> 200 after redirect"
    check ($null -ne $t.Body.run_id) "trigger response has .run_id"
    check ($t.Body.status -eq 'triggered') "trigger response .status == 'triggered'"

    # --- runs ---
    Write-Host "runs"
    Start-Sleep -Seconds 2
    $runs = @(Get-FcRuns -BaseUrl $BaseUrl -JobId $jobId)
    check ($runs.Count -ge 1) "run recorded for the probe job"
    if ($runs.Count -ge 1) {
        $r0 = $runs[0]
        foreach ($k in @('id','job_id','status','exit_code','pid','started_at','finished_at','triggered_by')) {
            check ($r0.PSObject.Properties.Name -contains $k) "run object has field '$k'"
        }
        check ($r0.status -in @('running','success','failed','skipped','orphaned')) "run.status is a known value ($($r0.status))"
    }

    # --- wait for the run to settle so delete is allowed ---
    $deadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $deadline) {
        $open = @(Get-FcRuns -BaseUrl $BaseUrl -JobId $jobId | Where-Object { $_.status -in @('running') })
        if ($open.Count -eq 0) { break }
        Start-Sleep -Milliseconds 750
    }
}
finally {
    if ($jobId -and (-not ($KeepOnFailure -and $fails.Count -gt 0))) {
        Write-Host "cleanup"
        for ($i = 0; $i -lt 5; $i++) {
            $d = Invoke-FcApi -Method DELETE -Path "/api/jobs/$jobId" -BaseUrl $BaseUrl
            if ($d.StatusCode -eq 204) { check $true "DELETE /api/jobs/{id} -> 204"; break }
            if ($d.StatusCode -eq 409) { Start-Sleep -Seconds 2; continue }   # in-flight run
            check $false "DELETE returned $($d.StatusCode) (expected 204)"; break
        }
    } elseif ($jobId) {
        Write-Host "left probe job '$probeName' ($jobId) in place (-KeepOnFailure)"
    }
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
}

Write-Host ""
if ($fails.Count -eq 0) {
    Write-Host "CONTRACT OK -- daemon matches references/daemon-api.md" -ForegroundColor Green
    exit 0
} else {
    Write-Host "CONTRACT DRIFT -- $($fails.Count) assertion(s) failed:" -ForegroundColor Red
    $fails | ForEach-Object { Write-Host "  - $_" }
    Write-Host ""
    Write-Host "Update references/ to match, in the same PR."
    exit 1
}
