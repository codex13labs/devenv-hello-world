# SPDX-License-Identifier: MIT
[CmdletBinding()]
param(
  [string]$Output = 'dist/acceptance/evidence/windows-host-versions.txt'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$outputPath = if ([IO.Path]::IsPathRooted($Output)) {
  $Output
} else {
  Join-Path $repositoryRoot $Output
}
New-Item -ItemType Directory -Force -Path (Split-Path $outputPath) | Out-Null

$lines = [Collections.Generic.List[string]]::new()
$lines.Add('Codex 13 E1.2 acceptance metadata')
$lines.Add("captured_utc: $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))")

function Add-Version {
  param([string]$Label, [scriptblock]$Command)
  try {
    $value = (& $Command 2>&1 | Out-String).Trim() -replace "`r?`n", '; '
    if ([string]::IsNullOrWhiteSpace($value)) { $value = 'NOT AVAILABLE' }
  } catch {
    $value = 'NOT AVAILABLE'
  }
  $lines.Add("${Label}: $value")
}

Add-Version 'repository_revision' { git -C $repositoryRoot rev-parse HEAD }
Add-Version 'powershell' { $PSVersionTable.PSVersion.ToString() }
Add-Version 'windows' {
  $os = Get-CimInstance Win32_OperatingSystem
  "$($os.Caption) $($os.Version) build $($os.BuildNumber)"
}
Add-Version 'git' { git --version }
Add-Version 'ssh' { ssh -V }
Add-Version 'task' { task --version }
Add-Version 'docker_client' { docker version --format '{{.Client.Version}}' }
Add-Version 'docker_server' { docker version --format '{{.Server.Version}}' }
Add-Version 'docker_compose' { docker compose version --short }
Add-Version 'wsl' { (wsl --version | Select-Object -First 6) -join '; ' }
Add-Version 'vscode' { (code --version | Select-Object -First 3) -join '; ' }

[IO.File]::WriteAllLines($outputPath, $lines, [Text.UTF8Encoding]::new($false))
Write-Host "Sanitized acceptance metadata: $outputPath"
