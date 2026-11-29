[CmdletBinding()]
param(
    [switch]$Strict,
    [switch]$Offline,
    [switch]$Active,
    [switch]$Json,
    [string]$Profile = 'windows-native',
    [string]$Output = 'dist/doctor/host.json',
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$ExtraArguments
)

. (Join-Path $PSScriptRoot 'lib/Common.ps1')

if (@($ExtraArguments).Count -gt 0 -or [IO.Path]::IsPathRooted($Output) -or $Output.Contains('..')) {
    Write-Error 'Bad invocation or unsafe output path.'
    exit 3
}

Add-DoctorResult HOST-001 PASS 'Windows Native host detected'
$arch = $env:PROCESSOR_ARCHITECTURE
if ($arch -in @('AMD64','ARM64')) { Add-DoctorResult HOST-002 PASS "Architecture $arch" } else { Add-DoctorResult HOST-002 FAIL "Unsupported architecture $arch" }
$computer = Get-CimInstance Win32_ComputerSystem
$memoryGiB = [Math]::Floor($computer.TotalPhysicalMemory / 1GB)
if ($memoryGiB -ge 8) { Add-DoctorResult HOST-003 PASS "Approximately $memoryGiB GiB installed RAM; meets the 8 GiB recommendation" }
elseif ($memoryGiB -ge 4) { Add-DoctorResult HOST-003 WARN "Approximately $memoryGiB GiB installed RAM; technical minimum met, 8 GiB recommended" }
else { Add-DoctorResult HOST-003 WARN "Approximately $memoryGiB GiB installed RAM; below the 4 GiB technical minimum" }
$drive = Get-PSDrive -Name ([IO.Path]::GetPathRoot($script:DoctorRoot).Substring(0,1))
$freeGiB = [Math]::Floor($drive.Free / 1GB)
if ($freeGiB -ge 20) { Add-DoctorResult HOST-004 PASS "Approximately $freeGiB GiB free; meets the 20 GiB recommendation" }
elseif ($freeGiB -ge 10) { Add-DoctorResult HOST-004 WARN "Approximately $freeGiB GiB free; technical minimum met, 20 GiB recommended" }
else { Add-DoctorResult HOST-004 WARN "Approximately $freeGiB GiB free; below the 10 GiB technical minimum" }
Add-DoctorResult HOST-005 PASS "Profile $Profile selected"
Add-DoctorResult HOST-006 N/A 'WSL generation does not apply to Windows Native'
Add-DoctorResult HOST-007 N/A 'Windows Native repositories use Windows paths'
Add-DoctorResult HOST-008 PASS 'Windows development uses the current non-elevated account; elevation state is not inferred'
$probe = Join-Path $script:DoctorRoot ('.doctor-write-' + [Guid]::NewGuid().ToString('N'))
try { [IO.File]::WriteAllText($probe, 'ok'); Remove-Item -LiteralPath $probe; Add-DoctorResult HOST-009 PASS 'Workspace write probe succeeded' } catch { Add-DoctorResult HOST-009 FAIL 'Workspace write probe failed' }

if (Test-CommandAvailable code) {
    Add-DoctorResult VSC-001 PASS ((& code --version | Select-Object -First 1))
    $extensions = @(& code --list-extensions 2>$null)
    if ($extensions -contains 'ms-vscode-remote.remote-containers') { Add-DoctorResult VSC-002 PASS 'Dev Containers extension is listed' } else { Add-DoctorResult VSC-002 MANUAL 'Confirm Dev Containers extension placement in VS Code' }
    Add-DoctorResult VSC-003 N/A 'WSL extension is not required for Windows Native'
} else {
    Add-DoctorResult VSC-001 WARN 'code command is unavailable'
    Add-DoctorResult VSC-002 SKIP 'VS Code CLI prerequisite failed'
    Add-DoctorResult VSC-003 N/A 'WSL extension is not required for Windows Native'
}
if (Test-CommandAvailable task) { Add-DoctorResult TASK-001 PASS ((& task --version | Select-Object -First 1)) } else { Add-DoctorResult TASK-001 WARN 'Task is unavailable on the host' }

if (Test-CommandAvailable git) {
    Add-DoctorResult GIT-001 PASS (& git --version)
    Add-DoctorResult GIT-002 PASS (& git --version)
    if (& git config --get user.name) { Add-DoctorResult GIT-003 PASS 'Author name is configured' } else { Add-DoctorResult GIT-003 FAIL 'Author name is missing' }
    if (& git config --get user.email) { Add-DoctorResult GIT-004 PASS 'Author email is configured (correctness not inferred)' } else { Add-DoctorResult GIT-004 FAIL 'Author email is missing' }
    $commitSign = & git config --bool --get commit.gpgsign
    $tagSign = & git config --bool --get tag.gpgSign
    if ($commitSign -eq 'true' -and $tagSign -eq 'true') { Add-DoctorResult GIT-005 PASS 'Commit and tag signing are enabled' } else { Add-DoctorResult GIT-005 FAIL 'Commit and tag signing are not both enabled' }
    if ((& git config --get gpg.format) -eq 'ssh') { Add-DoctorResult GIT-006 PASS 'SSH signature format is configured' } else { Add-DoctorResult GIT-006 FAIL 'gpg.format is not ssh' }
    if (& git config --get user.signingkey) { Add-DoctorResult GIT-007 PASS 'Public signing identity is configured' } else { Add-DoctorResult GIT-007 FAIL 'Signing identity is missing' }
} else { foreach ($id in @('GIT-001','GIT-002','GIT-003','GIT-004','GIT-005','GIT-006','GIT-007')) { Add-DoctorResult $id FAIL 'Git is unavailable' } }

$sshCommand = Get-Command ssh -ErrorAction SilentlyContinue
if ($null -ne $sshCommand) {
    $sshVersion = Invoke-DoctorProcess -FilePath $sshCommand.Source -ArgumentList @('-V') -TimeoutSeconds 5
    if ($sshVersion.Started -and -not $sshVersion.TimedOut -and $sshVersion.ExitCode -eq 0) {
        Add-DoctorResult SSH-001 PASS ('OpenSSH client is executable: ' + ($sshVersion.StdErr + $sshVersion.StdOut).Trim())
    } else { Add-DoctorResult SSH-001 FAIL 'OpenSSH client was found but did not execute successfully' }
} else { Add-DoctorResult SSH-001 FAIL 'OpenSSH client is unavailable' }

$agentProbe = $null
if (Test-CommandAvailable ssh-add) { $agentProbe = Get-SshAgentProbe -SshAddPath (Get-Command ssh-add).Source }
if ($null -ne $agentProbe -and $agentProbe.State -eq 'identities') {
    Add-DoctorResult SSH-002 PASS $agentProbe.Evidence
    $signingKey = ''
    if (Test-CommandAvailable git) { $signingKey = (& git config --get user.signingkey 2>$null) }
    $fingerprint = ''
    $fingerprintProbe = $null
    if ($signingKey -and (Test-CommandAvailable ssh-keygen)) {
        $keyPath = $signingKey
        $temporaryKey = $null
        try {
            if ($signingKey -match '^key::') {
                $temporaryKey = Join-Path ([IO.Path]::GetTempPath()) ('devenv-signing-public-' + [Guid]::NewGuid().ToString('N'))
                [IO.File]::WriteAllText($temporaryKey, ($signingKey -replace '^key::', '') + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
                $keyPath = $temporaryKey
            }
            $fingerprintProbe = Invoke-DoctorProcess -FilePath (Get-Command ssh-keygen).Source -ArgumentList @('-lf', $keyPath, '-E', 'sha256') -TimeoutSeconds 5
            if ($fingerprintProbe.ExitCode -eq 0 -and $fingerprintProbe.StdOut -match 'SHA256:[A-Za-z0-9+/=]+') { $fingerprint = $Matches[0] }
        } finally { if ($temporaryKey -and (Test-Path -LiteralPath $temporaryKey)) { Remove-Item -LiteralPath $temporaryKey -Force } }
    }
    $matching = @($agentProbe.Identities | Where-Object { $fingerprint -and $_ -match [Regex]::Escape($fingerprint) })
    if ($matching.Count -eq 0) { Add-DoctorResult SSH-003 FAIL 'Configured signing identity is not among the identities returned by ssh-add' }
    elseif ($agentProbe.Identities.Count -gt 1) { Add-DoctorResult SSH-003 PASS 'Configured signing identity is loaded and another agent identity is available' }
    else { Add-DoctorResult SSH-003 WARN 'Configured signing identity is loaded; a distinct authentication identity was not established' }
} elseif ($null -eq $agentProbe) {
    Add-DoctorResult SSH-002 FAIL 'ssh-add is unavailable; client-agent communication was not tested'
    Add-DoctorResult SSH-003 SKIP 'Agent prerequisite failed'
} else {
    Add-DoctorResult SSH-002 FAIL $agentProbe.Evidence
    Add-DoctorResult SSH-003 SKIP 'Agent prerequisite failed'
}

if ($Offline) { Add-DoctorResult SSH-004 SKIP 'Offline mode suppresses GitHub authentication' }
elseif ($null -eq $sshCommand -or $null -eq $agentProbe -or $agentProbe.State -ne 'identities') { Add-DoctorResult SSH-004 SKIP 'OpenSSH client and reachable agent identities are prerequisites' }
else {
    $authProbe = Invoke-DoctorProcess -FilePath $sshCommand.Source -ArgumentList @('-T','-o','BatchMode=yes','-o','StrictHostKeyChecking=yes','-o','ConnectTimeout=5','git@github.com') -TimeoutSeconds 8
    $authEvidence = ($authProbe.StdOut + "`n" + $authProbe.StdErr)
    if (-not $authProbe.TimedOut -and $authEvidence -match 'successfully authenticated') { Add-DoctorResult SSH-004 PASS 'GitHub returned the expected authenticated SSH banner' }
    elseif ($authProbe.TimedOut) { Add-DoctorResult SSH-004 ERROR 'GitHub SSH authentication probe timed out' }
    else { Add-DoctorResult SSH-004 FAIL ('GitHub SSH authentication was not established (exit ' + $authProbe.ExitCode + ')') }
}

$engine = ''
if (Test-CommandAvailable docker) {
    Add-DoctorResult DKR-001 PASS (& docker --version)
    & docker info *> $null
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult DKR-002 PASS 'Docker Desktop Linux server is reachable'; Add-DoctorResult DKR-003 PASS 'Docker access succeeded without sudo'; $engine = (& docker version --format '{{.Server.Version}}') } else { Add-DoctorResult DKR-002 FAIL 'Docker server is unavailable'; Add-DoctorResult DKR-003 SKIP 'Server prerequisite failed' }
    Add-DoctorResult DKR-004 PASS ('Docker context ' + (& docker context show))
    & docker compose version *> $null
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult DKR-005 PASS (& docker compose version) } else { Add-DoctorResult DKR-005 FAIL 'Compose v2 is unavailable' }
    & docker buildx version *> $null
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult DKR-006 PASS 'Buildx is available' } else { Add-DoctorResult DKR-006 WARN 'Buildx is unavailable' }
    & docker compose --file (Join-Path $script:DoctorRoot 'compose.yml') config --quiet *> $null
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult DKR-007 PASS 'Compose model is valid' } else { Add-DoctorResult DKR-007 FAIL 'Compose model is invalid' }
} else { foreach ($id in @('DKR-001','DKR-002','DKR-003','DKR-004','DKR-005','DKR-006','DKR-007')) { Add-DoctorResult $id FAIL 'Docker CLI is unavailable' } }

foreach ($id in @('DKR-008','DKR-009','DKR-010','DKR-011')) {
    if ($Active) { Add-DoctorResult $id MANUAL 'Run active Docker probes from a disposable test session; this PowerShell profile does not infer their result' } else { Add-DoctorResult $id SKIP 'Active probes require explicit -Active' }
}

$exitCode = Complete-DoctorReport -Context host -Profile $Profile -Output $Output -StrictResult:$Strict -PrintJson:$Json -Engine $engine
exit $exitCode
