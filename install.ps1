<#
.SYNOPSIS
  Install the Living Seasons Tree Antigravity theme plugin on Windows and enable live 15-minute clock sync.

.PARAMETER NoSchedule
  Install the plugin and run an initial sync without registering the background Windows Scheduled Task.
#>
param(
  [switch]$NoSchedule
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$TargetDir = Join-Path $env:USERPROFILE ".gemini\config\plugins\living-seasons-tree"
$TaskName  = "AntigravityLivingSeasonsThemeSync"
$SourceDir = $PSScriptRoot

# Support both local clone execution and piped execution (irm ... | iex)
$tempClone = $null
if (-not $SourceDir -or -not (Test-Path (Join-Path $SourceDir "plugin.json"))) {
  $tempClone = Join-Path $env:TEMP ("living-seasons-tree-" + [guid]::NewGuid().ToString("N"))
  Write-Host "Downloading Living Seasons Tree from GitHub..." -ForegroundColor Cyan
  if (Get-Command git -ErrorAction SilentlyContinue) {
    git clone --depth 1 "https://github.com/MhmoudGit/antigravity-living-seasons-tree.git" $tempClone | Out-Null
    $SourceDir = $tempClone
  } else {
    $zipPath = "$tempClone.zip"
    Invoke-WebRequest -Uri "https://github.com/MhmoudGit/antigravity-living-seasons-tree/archive/refs/heads/main.zip" -OutFile $zipPath
    Expand-Archive -Path $zipPath -DestinationPath $tempClone -Force
    Remove-Item $zipPath -Force
    $SourceDir = Join-Path $tempClone "antigravity-living-seasons-tree-main"
  }
}

try {
  Write-Host "Installing plugin to $TargetDir ..." -ForegroundColor Cyan
  New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null

  foreach ($item in @("plugin.json", "README.md", "LICENSE", "themes", "assets", "scripts")) {
    $srcItem = Join-Path $SourceDir $item
    if (Test-Path $srcItem) {
      Copy-Item -Path $srcItem -Destination $TargetDir -Recurse -Force
    }
  }

  $syncScript = Join-Path $TargetDir "scripts\sync-living-tree.ps1"
  Write-Host "Syncing theme to your local clock..." -ForegroundColor Cyan
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $syncScript

  if (-not $NoSchedule) {
    $vbsPath = Join-Path $TargetDir "scripts\run-silent.vbs"
    $action = New-ScheduledTaskAction -Execute "wscript.exe" -Argument "`"$vbsPath`""
    $triggerRepeat = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
    $triggerLogon  = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $settings = New-ScheduledTaskSettingsSet `
      -AllowStartIfOnBatteries `
      -DontStopIfGoingOnBatteries `
      -StartWhenAvailable `
      -MultipleInstances IgnoreNew `
      -ExecutionTimeLimit (New-TimeSpan -Minutes 1) `
      -Hidden

    Register-ScheduledTask `
      -TaskName $TaskName `
      -Description "Continuously updates the Antigravity Living Seasons Tree theme every 15 minutes based on local laptop time." `
      -Action $action `
      -Trigger @($triggerRepeat, $triggerLogon) `
      -Settings $settings `
      -Force | Out-Null

    Write-Host "Registered silent Windows Scheduled Task '$TaskName' (every 15 min + at logon)." -ForegroundColor Green
  }

  Write-Host ""
  Write-Host "Done! Open Antigravity -> Settings -> Appearance -> Preset and select 'Living Seasons (Live)'." -ForegroundColor Green
} finally {
  if ($tempClone -and (Test-Path $tempClone)) {
    Remove-Item $tempClone -Recurse -Force -ErrorAction SilentlyContinue
  }
}
