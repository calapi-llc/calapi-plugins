#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Print a one-glance status block for the local Fat Controller daemon.

.DESCRIPTION
  Run this first. It reports whether the daemon is up, its version, the signed-in
  identity, the enrolled runner + organization, job / run counts, and any orphaned
  runs that would block launches.

  Exit code 0 = daemon reachable and healthy. 1 = not reachable. 2 = reachable but
  degraded (e.g. orphaned runs present).

.PARAMETER BaseUrl
  Override the daemon base URL (default http://127.0.0.1:7654, or $env:FATCONTROLLER_BASE_URL).

.PARAMETER Json
  Emit the status as a JSON object instead of the text block.
#>
[CmdletBinding()]
param(
    [string]$BaseUrl,
    [switch]$Json
)

. "$PSScriptRoot/_fc-common.ps1"

$status = [ordered]@{
    daemon_up       = $false
    base_url        = (Get-FcBaseUrl -BaseUrl $BaseUrl)
    daemon_version  = $null
    cli_version     = $null
    email           = $null
    org_slug        = $null
    runner_name     = $null
    jobs_total      = $null
    jobs_enabled    = $null
    runs_running    = $null
    runs_orphaned   = $null
    auto_install    = $null
    data_dir        = (Get-FcDataDir)
    install_dir     = (Get-FcInstallDir)
}

# Health
try {
    $h = Invoke-FcApi -Method GET -Path '/api/health' -BaseUrl $BaseUrl -TimeoutSec 4
    if ($h.StatusCode -ge 200 -and $h.StatusCode -lt 300) {
        $status.daemon_up = $true
        $status.daemon_version = $h.Body.version
    }
} catch {}

# Jobs + runs
if ($status.daemon_up) {
    try {
        $jobs = @(Get-FcJobs -BaseUrl $BaseUrl)
        $status.jobs_total   = $jobs.Count
        $status.jobs_enabled = @($jobs | Where-Object { $_.enabled }).Count
    } catch {}
    try {
        $runs = @(Get-FcRuns -BaseUrl $BaseUrl)
        $status.runs_running  = @($runs | Where-Object { $_.status -eq 'running'  }).Count
        $status.runs_orphaned = @($runs | Where-Object { $_.status -eq 'orphaned' }).Count
    } catch {}
}

# Identity / runner (never prints tokens)
$id = ConvertFrom-FcRunnerJson
$status.email       = $id.email
$status.org_slug    = $id.org_slug
$status.runner_name = $id.runner_name

# CLI version + update setting (best effort, local only)
$cli = Join-Path (Get-FcInstallDir) 'fat-controller-cli.exe'
if (Test-Path $cli) {
    try {
        $v = & $cli -c "/version" 2>$null | Out-String
        if ($v -match 'CLI:\s*(v[0-9.]+)') { $status.cli_version = $Matches[1] }
    } catch {}
}
$upd = Join-Path (Get-FcDataDir) 'update_settings.json'
if (Test-Path $upd) {
    try { $status.auto_install = (Get-Content $upd -Raw | ConvertFrom-Json).auto_install } catch {}
}

if ($Json) {
    [pscustomobject]$status | ConvertTo-Json
    if (-not $status.daemon_up) { exit 1 }
    if ($status.runs_orphaned) { exit 2 }
    exit 0
}

function line($k, $v) { "{0,-16} {1}" -f $k, $v }

Write-Host ""
Write-Host "Fat Controller  --  $($status.base_url)"
Write-Host ("-" * 52)
if ($status.daemon_up) {
    Write-Host (line "daemon"  "up  ($($status.daemon_version))")
} else {
    Write-Host (line "daemon"  "DOWN / unreachable")
    Write-Host ""
    Write-Host "  Install & start it:  pwsh $PSScriptRoot/fc-install.ps1"
    Write-Host ""
    exit 1
}
Write-Host (line "cli"        ($status.cli_version ?? "not found in install dir"))
Write-Host (line "auth"       ($status.email ?? "NOT SIGNED IN  ->  fat-controller-cli -c `"/login`""))
Write-Host (line "runner"     ($status.runner_name ?? "(not enrolled)"))
Write-Host (line "org"        ($status.org_slug ?? "(none)"))
Write-Host (line "jobs"       "$($status.jobs_total) total, $($status.jobs_enabled) enabled")
Write-Host (line "runs"       "$($status.runs_running) running, $($status.runs_orphaned) orphaned")
Write-Host (line "auto_install" ($status.auto_install))
Write-Host (line "data dir"   $status.data_dir)
Write-Host ""

if ($status.runs_orphaned -gt 0) {
    Write-Host "WARNING: $($status.runs_orphaned) orphaned run(s) present -- these block affected jobs from launching."
    Write-Host "         See references/troubleshooting.md"
    Write-Host ""
    exit 2
}
exit 0
