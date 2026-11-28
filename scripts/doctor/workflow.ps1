[CmdletBinding()]
param(
    [switch]$Strict,
    [switch]$Offline,
    [switch]$Active,
    [switch]$Json,
    [string]$Output = 'dist/doctor/workflow-windows.json',
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$ExtraArguments
)

. (Join-Path $PSScriptRoot 'lib/Common.ps1')

if (@($ExtraArguments).Count -gt 0 -or [IO.Path]::IsPathRooted($Output) -or $Output.Contains('..')) {
    Write-Error 'Bad invocation or unsafe output path.'
    exit 3
}

$probeRoot = Join-Path ([IO.Path]::GetTempPath()) ('devenv-workflow-' + [Guid]::NewGuid().ToString('N'))
try {
    & git -C $script:DoctorRoot rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-001 PASS 'Current project is a valid Git worktree' } else { Add-DoctorResult WF-001 FAIL 'Current project is not a valid Git worktree' }
    $remotes = @(& git -C $script:DoctorRoot remote)
    if ($remotes.Count -gt 0) { Add-DoctorResult WF-002 PASS ($remotes.Count.ToString() + ' remote name(s) configured') } else { Add-DoctorResult WF-002 FAIL 'No Git remote is configured' }
    if ($Offline) {
        Add-DoctorResult WF-003 SKIP 'Offline mode suppresses remote read access'
    } else {
        & git -C $script:DoctorRoot ls-remote origin *> $null
        if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-003 PASS 'Origin remote is readable' } else { Add-DoctorResult WF-003 FAIL 'Origin remote read access failed' }
    }

    New-Item -ItemType Directory -Path $probeRoot | Out-Null
    & git -C $probeRoot init --quiet --initial-branch=main
    & git -C $probeRoot config user.name (& git config --get user.name)
    & git -C $probeRoot config user.email (& git config --get user.email)
    & git -C $probeRoot switch --quiet --create doctor-probe
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-004 PASS 'Disposable branch was created outside the live repository' } else { Add-DoctorResult WF-004 ERROR 'Disposable branch creation failed' }
    & git -C $probeRoot commit --allow-empty --quiet -m 'test: create disposable workflow commit'
    if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-005 PASS 'Disposable commit was created' } else { Add-DoctorResult WF-005 ERROR 'Disposable commit creation failed' }

    $signingKey = (& git config --get user.signingkey)
    $principal = (& git config --get user.email)
    $format = (& git config --get gpg.format)
    if ($format -eq 'ssh' -and $signingKey -and $principal) {
        $publicKey = $signingKey -replace '^key::', ''
        $allowedSigners = Join-Path $probeRoot 'allowed_signers'
        [IO.File]::WriteAllText($allowedSigners, "$principal $publicKey`n", (New-Object Text.UTF8Encoding($false)))
        & git -C $probeRoot config gpg.format ssh
        & git -C $probeRoot config user.signingkey $signingKey
        & git -C $probeRoot config gpg.ssh.allowedSignersFile $allowedSigners
        & git -C $probeRoot commit -S --allow-empty --quiet -m 'test: sign disposable workflow commit'
        if ($LASTEXITCODE -eq 0) {
            Add-DoctorResult WF-006 PASS 'Disposable signed commit was created'
            & git -C $probeRoot verify-commit HEAD *> $null
            if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-007 PASS 'Disposable signature verified cryptographically' } else { Add-DoctorResult WF-007 FAIL 'Disposable signature verification failed' }
        } else {
            Add-DoctorResult WF-006 FAIL 'Disposable signing failed'
            Add-DoctorResult WF-007 SKIP 'Signed commit prerequisite failed'
        }
    } else {
        Add-DoctorResult WF-006 FAIL 'SSH signing configuration is incomplete'
        Add-DoctorResult WF-007 SKIP 'SSH signing configuration prerequisite failed'
    }

    if (-not $Active) {
        Add-DoctorResult WF-008 SKIP 'Push dry run requires explicit -Active'
    } elseif ($Offline) {
        Add-DoctorResult WF-008 SKIP 'Offline mode suppresses push dry run'
    } else {
        $originUrl = (& git -C $script:DoctorRoot remote get-url origin)
        & git -C $probeRoot remote add origin $originUrl
        $dryRef = 'refs/heads/doctor-dry-run-' + [Guid]::NewGuid().ToString('N')
        & git -C $probeRoot push --dry-run origin "HEAD:$dryRef" *> $null
        if ($LASTEXITCODE -eq 0) { Add-DoctorResult WF-008 PASS 'Push dry run was accepted; no ref was published' } else { Add-DoctorResult WF-008 WARN 'Push dry run was rejected; no ref was published' }
    }
    Add-DoctorResult WF-009 MANUAL 'A maintainer must separately perform an authorized push and inspect GitHub Verified status'
} finally {
    if (Test-Path -LiteralPath $probeRoot) { Remove-Item -LiteralPath $probeRoot -Recurse -Force }
}

$exitCode = Complete-DoctorReport -Context workflow -Profile workflow -Output $Output -StrictResult:$Strict -PrintJson:$Json
exit $exitCode
