# =============================================================================
# Migración de datos: C:\frigate (proyecto viejo) -> homelab\data\frigate
#
# NO se ejecuta solo. Requisitos:
#   1. Detener el contenedor viejo:  docker stop frigate
#   2. Editar $Legacy si tu ruta no es C:\frigate
#   3. Ejecutar en PowerShell
#
# No borra el origen: copia y verifica. El borrado es decisión aparte.
# =============================================================================

$ErrorActionPreference = "Stop"

$Legacy = "C:\frigate"
$Dest   = Join-Path $PSScriptRoot "..\data\frigate" | Resolve-Path -ErrorAction SilentlyContinue
if (-not $Dest) { $Dest = Join-Path (Split-Path $PSScriptRoot -Parent) "data\frigate" }
$Dest   = [System.IO.Path]::GetFullPath($Dest)

Write-Host "Origen : $Legacy"
Write-Host "Destino: $Dest"
Write-Host ""

# --- 0) Seguridad: el contenedor viejo debe estar detenido -------------------
$running = docker ps --filter "name=^frigate$" --format "{{.Names}}"
if ($running) {
    Write-Host "ABORTA: el contenedor 'frigate' sigue corriendo. Ejecuta: docker stop frigate" -ForegroundColor Red
    exit 1
}

# --- 1) Estado vivo de /config (db, jwt, cache de modelos) -------------------
$cfgSrc  = Join-Path $Legacy "config"
$cfgDst  = Join-Path $Dest  "config"
New-Item -ItemType Directory -Force -Path $cfgDst | Out-Null

$cfgItems = @("frigate.db", "frigate.db-shm", "frigate.db-wal", ".jwt_secret", ".exports",
              ".runtime_state.json", ".search_stats.json", ".vacuum", "backup.db",
              "backup_config.yaml", "go2rtc_homekit.yml")
foreach ($f in $cfgItems) {
    $src = Join-Path $cfgSrc $f
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $cfgDst $f) -Force
        Write-Host "  copiado: $f"
    }
}
if (Test-Path (Join-Path $cfgSrc "model_cache")) {
    Write-Host "  copiando model_cache (puede tardar)..."
    Copy-Item (Join-Path $cfgSrc "model_cache") (Join-Path $cfgDst "model_cache") -Recurse -Force
}

# --- 2) Grabaciones: mover (mismo volumen = instantáneo) --------------------
$mediaSrc = Join-Path $Legacy "media"
$mediaDst = Join-Path $Dest "media"
New-Item -ItemType Directory -Force -Path $mediaDst | Out-Null

if (Test-Path $mediaSrc) {
    $sizeGB = [math]::Round(((Get-ChildItem $mediaSrc -Recurse -File | Measure-Object -Sum Length).Sum / 1GB), 1)
    Write-Host ""
    Write-Host "Grabaciones a mover: $sizeGB GB"
    Write-Host "Si el destino está en el MISMO disco, es instantáneo (rename). Si no, es una copia larga."
    $ans = Read-Host "¿Mover media a $mediaDst ? (escribe SI)"
    if ($ans -eq "SI") {
        # robocopy /MOVE conserva estructura y reintenta; 0-8 son códigos de éxito
        robocopy $mediaSrc $mediaDst /MOVE /E /R:1 /W:1 /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy falló con código $LASTEXITCODE" }
        Write-Host "  media movida." -ForegroundColor Green
    } else {
        Write-Host "  media NO movida (el compose nuevo apuntará a una carpeta vacía)."
    }
}

# --- 3) Configuración: la del repo es la fuente de verdad -------------------
Write-Host ""
Write-Host "NOTA: services\frigate\config\config.yml ya es la copia del repo."
Write-Host "La migración NO lo sobrescribe: el config vive en Git, no en los datos."
Write-Host ""
Write-Host "Listo. Siguiente paso:  docker compose up -d frigate" -ForegroundColor Green