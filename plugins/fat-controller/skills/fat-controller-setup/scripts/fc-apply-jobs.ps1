#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Idempotently apply a directory of job JSON files to a Fat Controller daemon.

.DESCRIPTION
  For each *.json file under -Path, matches the daemon's jobs by "name":
    - missing        -> POST /api/jobs
    - present, differ -> PATCH /api/jobs/{id} for changed fields, and /enable|/disable
    - present, same   -> skipped
    - on daemon only  -> left alone, unless -Prune (then DELETE)

  Never triggers a job. Validates each file against schema/fc-job.schema.json first if
  a JSON-schema validator is available (ajv, or python jsonschema); otherwise does a
  structural sanity check.

.PARAMETER Path
  A directory of *.json job files, or a single *.json file. Default: ./jobs

.PARAMETER BaseUrl
  Daemon base URL. Default http://127.0.0.1:7654 (or $env:FATCONTROLLER_BASE_URL).

.PARAMETER Prune
  Delete jobs on the daemon whose name is not represented by a file. Off by default.

.PARAMETER WhatIf
  Show what would change without calling the API.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Path = "./jobs",
    [string]$BaseUrl,
    [switch]$Prune
)

. "$PSScriptRoot/_fc-common.ps1"

$repoRoot   = Split-Path $PSScriptRoot -Parent
$schemaPath = Join-Path $repoRoot 'schema/fc-job.schema.json'

if (-not (Test-FcDaemon -BaseUrl $BaseUrl)) {
    throw "Daemon not reachable at $(Get-FcBaseUrl -BaseUrl $BaseUrl). Run fc-doctor.ps1 / fc-install.ps1."
}

# Collect files
$files = @()
if (Test-Path $Path -PathType Container) {
    $files = @(Get-ChildItem -Path $Path -Filter *.json -File | Sort-Object Name)
} elseif (Test-Path $Path -PathType Leaf) {
    $files = @(Get-Item $Path)
} else {
    throw "Path not found: $Path"
}
if (-not $files) { Write-Host "No *.json job files under $Path -- nothing to do."; return }

# Optional schema validation
function Test-JobSchema {
    param([string]$file)
    if (Get-Command ajv -ErrorAction SilentlyContinue) {
        & ajv validate -s $schemaPath -d $file --spec=draft2020 2>&1 | Out-Null
        return $LASTEXITCODE -eq 0
    }
    if (Get-Command python -ErrorAction SilentlyContinue) {
        $py = @"
import json,sys
try:
    import jsonschema
except Exception:
    sys.exit(3)
s=json.load(open(r'''$schemaPath''')); d=json.load(open(r'''$file'''))
jsonschema.validate(d,s); print('ok')
"@
        $out = $py | python - 2>&1
        if ($LASTEXITCODE -eq 0) { return $true }
        if ($LASTEXITCODE -eq 3) { return $null }   # no validator lib
        Write-Warning "schema: $out"
        return $false
    }
    return $null
}

$existing = @{}
foreach ($j in @(Get-FcJobs -BaseUrl $BaseUrl)) { $existing[$j.name] = $j }

# Fields we manage via PATCH (everything except identity/computed/enabled).
$patchFields = @('description','trigger_type','command','http_url','http_method',
                 'http_payload','schedule_type','schedule_config','overlap_policy',
                 'depends_on_job_id','windowed','run_on_startup','secrets_org_slug')

$seen = [System.Collections.Generic.HashSet[string]]::new()
$created = 0; $updated = 0; $unchanged = 0; $pruned = 0

foreach ($f in $files) {
    $def = Get-Content $f.FullName -Raw | ConvertFrom-Json
    if (-not $def.name) { Write-Warning "$($f.Name): no 'name' -- skipped"; continue }
    [void]$seen.Add($def.name)

    $v = Test-JobSchema -file $f.FullName
    if ($v -eq $false) { Write-Warning "$($f.Name): failed schema validation -- skipped"; continue }
    if ($v -eq $null)  { Write-Verbose "$($f.Name): no schema validator available, skipping validation" }

    $cur = $existing[$def.name]
    if (-not $cur) {
        if ($PSCmdlet.ShouldProcess($def.name, "CREATE job")) {
            $r = Invoke-FcApi -Method POST -Path '/api/jobs' -BaseUrl $BaseUrl -InFile $f.FullName
            if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 300) { Write-Host "created  $($def.name)  ($($r.Body.id))"; $created++ }
            else { Write-Warning "create $($def.name) -> HTTP $($r.StatusCode): $($r.Body | ConvertTo-Json -Compress)" }
        } else { Write-Host "would create  $($def.name)" }
        continue
    }

    # Diff managed fields
    $delta = @{}
    foreach ($k in $patchFields) {
        if (-not ($def.PSObject.Properties.Name -contains $k)) { continue }
        $want = $def.$k
        $have = $cur.$k
        $wj = ($want | ConvertTo-Json -Depth 20 -Compress)
        $hj = ($have | ConvertTo-Json -Depth 20 -Compress)
        if ($wj -ne $hj) { $delta[$k] = $want }
    }
    $enableWant = if ($def.PSObject.Properties.Name -contains 'enabled') { [bool]$def.enabled } else { $true }
    $enableChange = ($enableWant -ne [bool]$cur.enabled)

    if ($delta.Count -eq 0 -and -not $enableChange) { Write-Host "ok       $($def.name)"; $unchanged++; continue }

    if ($PSCmdlet.ShouldProcess($def.name, "UPDATE [$([string]::Join(',', $delta.Keys))]$(if($enableChange){' enabled='+$enableWant})")) {
        if ($delta.Count -gt 0) {
            $r = Invoke-FcApi -Method PATCH -Path "/api/jobs/$($cur.id)" -BaseUrl $BaseUrl -Body $delta
            if ($r.StatusCode -eq 409) { Write-Warning "patch $($def.name) -> 409 (in-flight run). Kill/await it, then re-apply."; continue }
            if ($r.StatusCode -ge 300) { Write-Warning "patch $($def.name) -> HTTP $($r.StatusCode)"; continue }
        }
        if ($enableChange) {
            $verb = if ($enableWant) { 'enable' } else { 'disable' }
            Invoke-FcApi -Method POST -Path "/api/jobs/$($cur.id)/$verb" -BaseUrl $BaseUrl | Out-Null
        }
        Write-Host "updated  $($def.name)"
        $updated++
    } else {
        Write-Host "would update  $($def.name)  [$([string]::Join(',', $delta.Keys))]"
    }
}

if ($Prune) {
    foreach ($name in @($existing.Keys)) {
        if ($seen.Contains($name)) { continue }
        $job = $existing[$name]
        if ($PSCmdlet.ShouldProcess($name, "DELETE job (prune)")) {
            $r = Invoke-FcApi -Method DELETE -Path "/api/jobs/$($job.id)" -BaseUrl $BaseUrl
            if ($r.StatusCode -eq 204) { Write-Host "pruned   $name"; $pruned++ }
            elseif ($r.StatusCode -eq 409) { Write-Warning "prune $name -> 409 (in-flight run)" }
            else { Write-Warning "prune $name -> HTTP $($r.StatusCode)" }
        } else { Write-Host "would prune  $name" }
    }
}

Write-Host ""
Write-Host "created $created, updated $updated, unchanged $unchanged$(if($Prune){", pruned $pruned"})"
