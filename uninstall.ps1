<#
.SYNOPSIS
  Uninstall the Living Seasons Tree Antigravity plugin and remove its Windows Scheduled Task.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$TargetDir = Join-Path $env:USERPROFILE ".gemini\config\plugins\living-seasons-tree"
$TaskName  = "AntigravityLivingSeasonsThemeSync"

if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
  Write-Host "Removed scheduled task '$TaskName'." -ForegroundColor Yellow
}

if (Test-Path $TargetDir) {
  Remove-Item -LiteralPath $TargetDir -Recurse -Force
  Write-Host "Removed plugin directory '$TargetDir'." -ForegroundColor Yellow
}

Write-Host "Living Seasons Tree has been uninstalled." -ForegroundColor Green
