# =============================================================================
# start-homelab.ps1 — reconcilia el homelab cuando arranca la sesión.
#
# Idempotente: si ya está todo arriba, `docker compose up -d` no hace nada.
# Espera a que el engine responda (Docker Desktop arranca con retraso) y
# reintenta antes de rendirse.
#
# Lo llama la tarea programada creada por register-autostart.ps1
# =============================================================================

$ErrorActionPreference = "Stop"

$ProjectDir = Split-Path $PSScriptRoot -Parent          # ...\homelab
$LogDir     = Join-Path $ProjectDir "logs"
$LogFile    = Join-Path $LogDir "start-homelab.log"
$MaxWaitSec = 300                                       # 5 min para el engine

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Write-Log($msg) {
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg"
    Write-Host $line
    Add-Content -Path $LogFile -Value $line
}

Write-Log "=== start-homelab: inicio ==="

# --- 1) Esperar al engine --------------------------------------------------
$deadline = (Get-Date).AddSeconds($MaxWaitSec)
$ready = $false
while ((Get-Date) -lt $deadline) {
    try {
        docker info --format "{{.ServerVersion}}" 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { $ready = $true; break }
    } catch { }
    Start-Sleep -Seconds 5
}

if (-not $ready) {
    Write-Log "ERROR: el engine de Docker no respondió en $MaxWaitSec s. Se aborta."
    exit 1
}
Write-Log "engine listo"

# --- 2) Levantar el proyecto ----------------------------------------------
Set-Location $ProjectDir
Write-Log "docker compose up -d --remove-orphans"
$out = & docker compose up -d --remove-orphans 2>&1
$out | ForEach-Object { Write-Log "  $_" }

if ($LASTEXITCODE -ne 0) {
    Write-Log "ERROR: docker compose up falló (exit $LASTEXITCODE)"
    exit $LASTEXITCODE
}

# --- 3) Reporte de estado --------------------------------------------------
Start-Sleep -Seconds 3
$ps = & docker compose ps --format "{{.Name}} | {{.Image}} | {{.Status}}" 2>&1
$ps | ForEach-Object { Write-Log "  $_" }
Write-Log "=== start-homelab: fin ==="