$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../lib/Common.ps1')

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Message)
    if ($Actual -ne $Expected) { throw "$Message. Expected '$Expected', got '$Actual'." }
}

$identities = ConvertTo-SshAgentProbe -ExitCode 0 -StdOut "256 SHA256:sign signing (ED25519)`n256 SHA256:auth auth (ED25519)"
Assert-Equal $identities.State 'identities' 'Identity output should establish client-agent communication'
Assert-Equal $identities.Identities.Count 2 'Both identities should be retained'

$empty = ConvertTo-SshAgentProbe -ExitCode 1 -StdErr 'The agent has no identities.'
Assert-Equal $empty.State 'empty' 'An empty reachable agent must not be reported as unavailable or ready'

$unavailable = ConvertTo-SshAgentProbe -ExitCode 2 -StdErr 'Error connecting to agent: No such file or directory'
Assert-Equal $unavailable.State 'unavailable' 'A failed client-agent connection must be unavailable'

$timeout = ConvertTo-SshAgentProbe -ExitCode -1 -TimedOut
Assert-Equal $timeout.State 'timeout' 'A timeout must remain distinguishable from an empty agent'

if ((Get-Content -Raw (Join-Path $PSScriptRoot '../host.ps1')) -match 'SSH_AUTH_SOCK') {
    throw 'Windows agent detection must not require SSH_AUTH_SOCK.'
}

Write-Host 'Windows SSH agent classification tests passed.'
