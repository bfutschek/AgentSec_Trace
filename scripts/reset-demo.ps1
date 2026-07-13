$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

Write-Host "Stopping and removing the Aspire container..." -ForegroundColor Cyan
docker compose down --remove-orphans | Out-Host
Write-Host "Done. The dashboard state is fully discarded."
