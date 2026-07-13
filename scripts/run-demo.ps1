$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

Write-Host "== AgentSec Trace demo ==" -ForegroundColor Cyan
Write-Host "Starting the local Aspire dashboard container..."
docker compose up -d aspire-dashboard | Out-Host

Write-Host "`nWaiting for the OTLP endpoint on port 4317..."
$deadline = (Get-Date).AddSeconds(30)
while ((Get-Date) -lt $deadline) {
    $test = Test-NetConnection -ComputerName localhost -Port 4317 -InformationLevel Quiet
    if ($test) { break }
    Start-Sleep -Seconds 1
}

Write-Host "`nCreating an isolated Python environment..."
$venvDir = Join-Path $repoRoot ".venv"
if (-not (Test-Path $venvDir)) {
    python -m venv $venvDir
}

$python = Join-Path $venvDir "Scripts\python.exe"
& $python -m pip install --disable-pip-version-check --quiet -r demo\requirements.txt

Write-Host "`nEmitting the deterministic demo trace..."
& $python demo\emit_trace.py --scenario tool

Write-Host "`nOpen the Aspire dashboard: http://localhost:18888" -ForegroundColor Cyan
Write-Host "Use Structured -> Traces to inspect the spans, attributes, and trace_id."
