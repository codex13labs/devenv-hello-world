Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:DoctorVersion = '0.1.0'
$script:DoctorSchemaVersion = '1.0.0'
$script:DoctorRoot = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$script:DoctorCatalog = Get-Content -Raw (Join-Path $script:DoctorRoot 'scripts/doctor/catalog/checks.json') | ConvertFrom-Json
$script:DoctorResults = New-Object System.Collections.ArrayList

function ConvertTo-SanitizedEvidence {
    param([string]$Value)
    if ($null -eq $Value) { return '' }
    $clean = $Value
    $clean = $clean -replace '(https?://)[^/@\s]+@', '$1<redacted>@'
    $clean = $clean -replace '[\w.%+-]+@[\w.-]+\.[A-Za-z]{2,}', '<redacted-email>'
    $clean = $clean -replace '([A-Za-z]:\\Users\\)[^\\\s]+', '$1<user>'
    $clean = $clean -replace '(/home|/Users)/[^/\s]+', '$1/<user>'
    $clean = $clean -replace '(?i)(token|password|secret|authorization)(\s*[=:]\s*)\S+', '$1$2<redacted>'
    if ($clean.Length -gt 600) { return $clean.Substring(0, 600) }
    return $clean
}

function Add-DoctorResult {
    param(
        [Parameter(Mandatory = $true)][string]$Id,
        [Parameter(Mandatory = $true)][ValidateSet('PASS','FAIL','WARN','SKIP','MANUAL','N/A','ERROR')][string]$Status,
        [Parameter(Mandatory = $true)][string]$Evidence,
        [int]$DurationMs = 0
    )
    $catalogEntry = $script:DoctorCatalog.checks | Where-Object { $_.id -eq $Id } | Select-Object -First 1
    if ($null -eq $catalogEntry) { throw "Unknown diagnostic identifier: $Id" }
    $result = [PSCustomObject]@{
        id = $Id
        status = $Status
        required = [bool]$catalogEntry.required
        evidence = ConvertTo-SanitizedEvidence $Evidence
        remediation = [string]$catalogEntry.remediation
        durationMs = [Math]::Max(0, $DurationMs)
    }
    [void]$script:DoctorResults.Add($result)
    Write-Host ('{0,-8} {1,-7} {2}' -f $Id, $Status, $result.evidence)
}

function Test-CommandAvailable {
    param([string]$Name)
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Invoke-DoctorProcess {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [int]$TimeoutSeconds = 8
    )
    $quotedArguments = @($ArgumentList | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    })
    $startInfo = New-Object Diagnostics.ProcessStartInfo
    $startInfo.FileName = $FilePath
    $startInfo.Arguments = $quotedArguments -join ' '
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $startInfo
    try {
        if (-not $process.Start()) {
            return [PSCustomObject]@{ Started = $false; TimedOut = $false; ExitCode = -1; StdOut = ''; StdErr = 'Process did not start' }
        }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            try { $process.Kill() } catch { }
            return [PSCustomObject]@{ Started = $true; TimedOut = $true; ExitCode = -1; StdOut = ''; StdErr = 'Process timed out' }
        }
        return [PSCustomObject]@{
            Started = $true
            TimedOut = $false
            ExitCode = $process.ExitCode
            StdOut = $stdoutTask.Result
            StdErr = $stderrTask.Result
        }
    } catch {
        return [PSCustomObject]@{ Started = $false; TimedOut = $false; ExitCode = -1; StdOut = ''; StdErr = $_.Exception.Message }
    } finally {
        $process.Dispose()
    }
}

function ConvertTo-SshAgentProbe {
    param(
        [int]$ExitCode,
        [string]$StdOut = '',
        [string]$StdErr = '',
        [switch]$TimedOut,
        [switch]$NotStarted
    )
    $combined = ($StdOut + "`n" + $StdErr).Trim()
    if ($TimedOut) { return [PSCustomObject]@{ State = 'timeout'; Evidence = 'ssh-add timed out'; Identities = @() } }
    if ($NotStarted) { return [PSCustomObject]@{ State = 'unavailable'; Evidence = 'ssh-add could not start'; Identities = @() } }
    if ($ExitCode -eq 0) {
        $identities = @($StdOut -split "`r?`n" | Where-Object { $_.Trim() })
        return [PSCustomObject]@{ State = 'identities'; Evidence = ($identities.Count.ToString() + ' agent identity/identities reachable'); Identities = $identities }
    }
    if ($combined -match '(?i)agent has no identities') {
        return [PSCustomObject]@{ State = 'empty'; Evidence = 'SSH agent is reachable but has no identities'; Identities = @() }
    }
    if ($combined -match '(?i)(could not open a connection|error connecting to agent|no such file or directory)') {
        return [PSCustomObject]@{ State = 'unavailable'; Evidence = 'SSH client could not communicate with an agent'; Identities = @() }
    }
    return [PSCustomObject]@{ State = 'error'; Evidence = ('ssh-add failed with exit ' + $ExitCode); Identities = @() }
}

function Get-SshAgentProbe {
    param([string]$SshAddPath = 'ssh-add', [int]$TimeoutSeconds = 8)
    $result = Invoke-DoctorProcess -FilePath $SshAddPath -ArgumentList @('-l') -TimeoutSeconds $TimeoutSeconds
    return ConvertTo-SshAgentProbe -ExitCode $result.ExitCode -StdOut $result.StdOut -StdErr $result.StdErr -TimedOut:$result.TimedOut -NotStarted:(-not $result.Started)
}

function Complete-DoctorReport {
    param(
        [Parameter(Mandatory = $true)][string]$Context,
        [Parameter(Mandatory = $true)][string]$Profile,
        [Parameter(Mandatory = $true)][string]$Output,
        [switch]$StrictResult,
        [switch]$PrintJson,
        [string]$Engine = ''
    )
    $incomplete = @($script:DoctorResults | Where-Object { $_.required -and $_.status -in @('ERROR','SKIP','MANUAL') }).Count
    $failed = @($script:DoctorResults | Where-Object { $_.required -and $_.status -eq 'FAIL' }).Count
    $warned = @($script:DoctorResults | Where-Object { $_.status -eq 'WARN' }).Count
    $exitCode = 0
    if ($incomplete -gt 0) { $exitCode = 2 }
    elseif ($failed -gt 0) { $exitCode = 1 }
    elseif ($StrictResult -and $warned -gt 0) { $exitCode = 1 }

    $revision = $null
    try { $revision = (& git -C $script:DoctorRoot rev-parse HEAD 2>$null).Trim() } catch { $revision = $null }
    $summary = [ordered]@{ total = $script:DoctorResults.Count }
    foreach ($status in @('PASS','FAIL','WARN','SKIP','MANUAL','N/A','ERROR')) {
        $summary[$status] = @($script:DoctorResults | Where-Object { $_.status -eq $status }).Count
    }
    $engineValue = $null
    if ($Engine) { $engineValue = $Engine }
    $report = [ordered]@{
        schemaVersion = $script:DoctorSchemaVersion
        toolVersion = $script:DoctorVersion
        runId = ([Guid]::NewGuid().ToString())
        timestamp = ([DateTime]::UtcNow.ToString('o'))
        repoRevision = $revision
        context = $Context
        profile = $Profile
        engine = $engineValue
        checks = @($script:DoctorResults)
        summary = $summary
        exitCode = $exitCode
    }
    $target = Join-Path $script:DoctorRoot $Output
    $parent = Split-Path -Parent $target
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $serialized = $report | ConvertTo-Json -Depth 8
    [IO.File]::WriteAllText($target, $serialized + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
    Write-Host "Report: $Output (exit $exitCode)"
    if ($PrintJson) { Write-Output $serialized }
    return $exitCode
}
