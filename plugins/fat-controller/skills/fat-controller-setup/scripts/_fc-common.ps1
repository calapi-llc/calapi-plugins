# Shared helpers for the fc-*.ps1 scripts. Dot-source it:
#   . "$PSScriptRoot/_fc-common.ps1"
#
# Requires PowerShell 7+ (pwsh). Cross-platform.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-FcBaseUrl {
    param([string]$BaseUrl)
    if ($BaseUrl) { return $BaseUrl.TrimEnd('/') }
    if ($env:FATCONTROLLER_BASE_URL) { return $env:FATCONTROLLER_BASE_URL.TrimEnd('/') }
    $fcHost = if ($env:FATCONTROLLER_HOST) { $env:FATCONTROLLER_HOST } else { '127.0.0.1' }
    $port   = if ($env:FATCONTROLLER_PORT) { $env:FATCONTROLLER_PORT } else { '7654' }
    "http://${fcHost}:${port}"
}

function Get-FcDataDir {
    # Windows: %APPDATA%\FatController. macOS/Linux: best-effort guesses.
    if ($env:FATCONTROLLER_DATA_DIR) { return $env:FATCONTROLLER_DATA_DIR }
    if ($IsWindows -or $null -eq $IsWindows) {
        if ($env:APPDATA) { return (Join-Path $env:APPDATA 'FatController') }
    }
    if ($IsMacOS)   { return (Join-Path $HOME 'Library/Application Support/FatController') }
    if ($IsLinux)   { return (Join-Path $HOME '.config/FatController') }
    return (Join-Path $HOME '.fatcontroller')
}

function Get-FcInstallDir {
    if ($env:FATCONTROLLER_INSTALL_DIR) { return $env:FATCONTROLLER_INSTALL_DIR }
    if (($IsWindows -or $null -eq $IsWindows) -and $env:LOCALAPPDATA) {
        return (Join-Path $env:LOCALAPPDATA 'Programs\FatController')
    }
    return (Join-Path $HOME '.local/bin')
}

function Invoke-FcApi {
    <#
      Thin wrapper over Invoke-RestMethod for the daemon API.
      - Follows redirects (needed for POST .../trigger which 307s).
      - Sends a file body verbatim when -InFile is given (the reliable way to POST job JSON).
      - Throws on network failure; returns $null for 204.
    #>
    param(
        [Parameter(Mandatory)][ValidateSet('GET','POST','PATCH','DELETE')] [string]$Method,
        [Parameter(Mandatory)][string]$Path,          # e.g. /api/jobs  or  /api/jobs/<id>/trigger
        [string]$BaseUrl,
        [string]$InFile,                              # path to a JSON file to send as the body
        [object]$Body,                               # alternative: an object, serialized to JSON
        [int]$TimeoutSec = 15
    )
    $uri = (Get-FcBaseUrl -BaseUrl $BaseUrl) + $Path
    $args = @{
        Method                  = $Method
        Uri                     = $uri
        TimeoutSec              = $TimeoutSec
        MaximumRedirection      = 5
        SkipHttpErrorCheck      = $true
        StatusCodeVariable      = 'sc'
        ResponseHeadersVariable = 'rh'
    }
    if ($InFile) {
        $args.ContentType = 'application/json'
        $args.InFile      = $InFile
    } elseif ($null -ne $Body) {
        $args.ContentType = 'application/json'
        $args.Body        = ($Body | ConvertTo-Json -Depth 20)
    }

    $resp = Invoke-RestMethod @args
    [pscustomobject]@{ StatusCode = $sc; Body = $resp }
}

function Test-FcDaemon {
    param([string]$BaseUrl)
    try {
        $r = Invoke-FcApi -Method GET -Path '/api/health' -BaseUrl $BaseUrl -TimeoutSec 4
        return ($r.StatusCode -ge 200 -and $r.StatusCode -lt 300)
    } catch { return $false }
}

function Get-FcJobs {
    param([string]$BaseUrl)
    (Invoke-FcApi -Method GET -Path '/api/jobs' -BaseUrl $BaseUrl).Body
}

function Get-FcRuns {
    param([string]$BaseUrl, [string]$JobId)
    $runs = (Invoke-FcApi -Method GET -Path '/api/runs' -BaseUrl $BaseUrl).Body
    if ($JobId) { $runs = @($runs | Where-Object { $_.job_id -eq $JobId }) }  # daemon may ignore ?job_id=
    $runs
}

function ConvertFrom-FcRunnerJson {
    # Returns @{ email; org_slug; runner_name; runner_id } with nulls where unknown. Never prints tokens.
    $dir = Get-FcDataDir
    $out = [ordered]@{ email = $null; org_slug = $null; runner_name = $null; runner_id = $null }
    $sess = Join-Path $dir 'clerk_session.json'
    if (Test-Path $sess) {
        try { $out.email = (Get-Content $sess -Raw | ConvertFrom-Json).email } catch {}
    }
    $runner = Join-Path $dir 'runner.json'
    if (Test-Path $runner) {
        try {
            $r = Get-Content $runner -Raw | ConvertFrom-Json
            $r0 = if ($r -is [array]) { $r[0] } else { $r }
            $out.org_slug    = $r0.org_slug
            $out.runner_name = $r0.name
            $out.runner_id   = $r0.runner_id
        } catch {}
    }
    [pscustomobject]$out
}

function Get-FileSha256 {
    param([Parameter(Mandatory)][string]$Path)
    (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
}
