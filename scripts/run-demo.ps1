$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

function Test-DockerReady {
    docker info --format '{{.ServerVersion}}' 2>$null | Out-Null
    return ($LASTEXITCODE -eq 0)
}

function Wait-Port {
    param(
        [int]$Port,
        [int]$TimeoutSeconds = 45
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-NetConnection -ComputerName localhost -Port $Port -InformationLevel Quiet) {
            return $true
        }
        Start-Sleep -Seconds 1
    }
    return $false
}

Write-Host "== AgentSec Trace demo (TRACES ONLY) ==" -ForegroundColor Cyan
Write-Host "This demo shows Aspire Traces only: agent span -> chat span -> tool span -> one trace_id."
Write-Host "It does not show logs, metrics, Sentinel, or Defender." -ForegroundColor Yellow

if (-not (Test-DockerReady)) {
    Write-Host "`nDocker Desktop is not running. Starting it now..." -ForegroundColor Yellow
    $dockerDesktop = "C:\Program Files\Docker\Docker\Docker Desktop.exe"
    if (-not (Test-Path $dockerDesktop)) {
        throw "Docker Desktop was not found at $dockerDesktop. Use the fallback screenshots."
    }

    Start-Process -FilePath $dockerDesktop
    $deadline = (Get-Date).AddSeconds(120)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 3
        if (Test-DockerReady) { break }
    }

    if (-not (Test-DockerReady)) {
        throw "Docker Desktop did not become ready within 120 seconds. Use the fallback screenshots."
    }
}

Write-Host "`nDocker is ready." -ForegroundColor Green
Write-Host "Starting the local Aspire dashboard container..."
docker compose up -d aspire-dashboard | Out-Host

Write-Host "`nWaiting for Aspire dashboard UI on http://localhost:18888 ..."
if (-not (Wait-Port -Port 18888 -TimeoutSeconds 45)) {
    docker compose ps | Out-Host
    throw "Aspire dashboard UI did not open on port 18888. Use the fallback screenshots."
}

Write-Host "Waiting for OTLP/gRPC endpoint on localhost:4317 ..."
if (-not (Wait-Port -Port 4317 -TimeoutSeconds 45)) {
    docker compose ps | Out-Host
    throw "OTLP endpoint did not open on port 4317. Use the fallback screenshots."
}

Write-Host "Aspire is ready." -ForegroundColor Green

Write-Host "`nPreparing the local Python environment..."
$venvDir = Join-Path $repoRoot ".venv"
if (-not (Test-Path $venvDir)) {
    python -m venv $venvDir
}

$python = Join-Path $venvDir "Scripts\python.exe"
& $python -m pip install --disable-pip-version-check --quiet -r demo\requirements.txt

Write-Host "`nEmitting one deterministic GenAI trace..."
& $python demo\emit_trace.py --scenario tool
if ($LASTEXITCODE -ne 0) {
    throw "Trace emitter failed. Use the fallback screenshots."
}

Write-Host "`nOpen this exact page:" -ForegroundColor Cyan
Write-Host "http://localhost:18888/traces" -ForegroundColor Cyan
Write-Host "`nIn Aspire, click Traces only. Ignore Structured logs and Metrics for this demo." -ForegroundColor Yellow
Write-Host "Open the trace named: agentsec-demo-agent: agent invoke_agent"
Write-Host "Show: agent span -> chat span -> tool span -> shared trace_id."
