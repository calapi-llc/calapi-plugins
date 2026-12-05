#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Download, verify, and install the Fat Controller daemon and CLI, then start the daemon.

.DESCRIPTION
  Reads pinned versions/hashes from versions.json at the repo root. Downloads each
  binary, verifies its SHA-256, installs it, optionally adds a Startup shortcut
  (Windows), starts the daemon, and waits for /api/health.

  A hash mismatch is fatal unless -SkipHashCheck is given: dl.fatcontroller.app/latest/
  moves, so a mismatch means versions.json is stale (bump it) or the download is
  suspect.

.PARAMETER InstallDir
  Where to place the binaries. Default: %LOCALAPPDATA%\Programs\FatController (Windows).

.PARAMETER CliOnly
  Install only the CLI (e.g. on an admin box that talks to a remote daemon over a tunnel).

.PARAMETER DaemonUrl / CliUrl
  Override the download URLs (e.g. for macOS builds).

.PARAMETER NoStart
  Install but don't start the daemon.

.PARAMETER NoAutostart
  Don't create the Startup-folder shortcut.

.PARAMETER SkipHashCheck
  Install even if the SHA-256 doesn't match versions.json. Not recommended.

.PARAMETER PinAutoUpdate
  Write update_settings.json = {check_automatically:true, auto_install:false} so the
  daemon won't silently upgrade itself.
#>
[CmdletBinding()]
param(
    [string]$InstallDir,
    [switch]$CliOnly,
    [string]$DaemonUrl,
    [string]$CliUrl,
    [switch]$NoStart,
    [switch]$NoAutostart,
    [switch]$SkipHashCheck,
    [switch]$PinAutoUpdate
)

. "$PSScriptRoot/_fc-common.ps1"

$repoRoot = Split-Path $PSScriptRoot -Parent
$versions = Get-Content (Join-Path $repoRoot 'versions.json') -Raw | ConvertFrom-Json

if (-not $InstallDir) { $InstallDir = Get-FcInstallDir }
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Write-Host "Install dir: $InstallDir"

function Install-One {
    param($spec, [string]$urlOverride)
    $url  = if ($urlOverride) { $urlOverride } else { $spec.url }
    $name = $spec.binary
    $dest = Join-Path $InstallDir $name
    $tmp  = Join-Path ([System.IO.Path]::GetTempPath()) ("fc-dl-" + [guid]::NewGuid().ToString('N') + "-" + $name)

    Write-Host ""
    Write-Host "== $name ($($spec.version)) =="
    Write-Host "   GET $url"
    Invoke-WebRequest -Uri $url -OutFile $tmp -MaximumRedirection 5

    $got = Get-FileSha256 -Path $tmp
    $want = $spec.sha256.ToLowerInvariant()
    if ($got -ne $want) {
        Write-Host "   sha256 expected : $want"
        Write-Host "   sha256 actual   : $got"
        if (-not $SkipHashCheck) {
            Remove-Item $tmp -Force -ErrorAction SilentlyContinue
            throw "SHA-256 mismatch for $name. versions.json is stale (bump it per the CI version-check issue) or the download is suspect. Re-run with -SkipHashCheck only if you understand the risk."
        }
        Write-Host "   -SkipHashCheck: continuing despite mismatch"
    } else {
        Write-Host "   sha256 ok ($got)"
    }

    if (Test-Path $dest) {
        Copy-Item $dest "$dest.old" -Force -ErrorAction SilentlyContinue
    }
    Move-Item $tmp $dest -Force
    Write-Host "   installed -> $dest"
    return $dest
}

$cliPath = Install-One -spec $versions.cli -urlOverride $CliUrl
$daemonPath = $null
if (-not $CliOnly) {
    $daemonPath = Install-One -spec $versions.daemon -urlOverride $DaemonUrl
}

# Pin auto-update
if ($PinAutoUpdate) {
    $dataDir = Get-FcDataDir
    New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
    $updFile = Join-Path $dataDir 'update_settings.json'
    '{ "check_automatically": true, "auto_install": false }' | Set-Content -Path $updFile -Encoding utf8
    Write-Host ""
    Write-Host "Pinned auto-update off -> $updFile"
}

# Autostart shortcut (Windows only)
if ($daemonPath -and -not $NoAutostart -and ($IsWindows -or $null -eq $IsWindows)) {
    try {
        $startup = [Environment]::GetFolderPath('Startup')
        $lnk = Join-Path $startup 'Fat Controller.lnk'
        $ws = New-Object -ComObject WScript.Shell
        $sc = $ws.CreateShortcut($lnk)
        $sc.TargetPath = $daemonPath
        $sc.WorkingDirectory = $InstallDir
        $sc.Description = 'Fat Controller daemon'
        $sc.Save()
        Write-Host "Autostart shortcut -> $lnk"
    } catch {
        Write-Warning "Could not create Startup shortcut: $_"
    }
}

# Start the daemon
if ($daemonPath -and -not $NoStart) {
    if (Test-FcDaemon) {
        Write-Host ""
        Write-Host "Daemon already responding on $(Get-FcBaseUrl)."
    } else {
        Write-Host ""
        Write-Host "Starting daemon..."
        Start-Process -FilePath $daemonPath -WorkingDirectory $InstallDir | Out-Null
        $deadline = (Get-Date).AddSeconds(30)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 750
            if (Test-FcDaemon) { break }
        }
        if (Test-FcDaemon) { Write-Host "Daemon is up." }
        else { Write-Warning "Daemon did not report healthy within 30s. Check $(Join-Path (Get-FcDataDir) 'fatcontroller.log')." }
    }
}

Write-Host ""
Write-Host "Next:"
Write-Host "  1. Sign in (one-time, interactive):   `"$cliPath`" -c `"/login`""
Write-Host "  2. Confirm setup:                     pwsh `"$PSScriptRoot/fc-doctor.ps1`""
Write-Host "  3. Apply your jobs:                   pwsh `"$PSScriptRoot/fc-apply-jobs.ps1`" -Path ./jobs"
