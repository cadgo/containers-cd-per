# =============================================================================
# register-autostart.ps1 — registra (o quita) la tarea de arranque del homelab.
#
#   .\register-autostart.ps1            # crea la tarea "Homelab Docker Compose"
#   .\register-autostart.ps1 -Remove    # la elimina
#
# Se ejecuta al INICIAR SESIÓN el usuario actual, sin ventana y sin pedir UAC.
# No requiere administrador (tarea de usuario).
# =============================================================================

param(
    [switch]$Remove
)

$ErrorActionPreference = "Stop"
$TaskName = "Homelab Docker Compose"
$Script   = Join-Path $PSScriptRoot "start-homelab.ps1"

if ($Remove) {
    if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        Write-Host "Tarea '$TaskName' eliminada."
    } else {
        Write-Host "La tarea '$TaskName' no existía."
    }
    exit 0
}

if (-not (Test-Path $Script)) { throw "No existe $Script" }

$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Script`"" `
    -WorkingDirectory (Split-Path $PSScriptRoot -Parent)

$trigger  = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$trigger.Delay = "PT30S"     # 30 s de margen para que Windows termine de cargar

$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -MultipleInstances IgnoreNew `
    -ExecutionTimeLimit ([TimeSpan]::FromMinutes(15))

$principal = New-ScheduledTaskPrincipal `
    -UserId "$env:USERDOMAIN\$env:USERNAME" `
    -LogonType Interactive `
    -RunLevel Limited

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Principal $principal `
    -Description "Levanta el proyecto Compose del homelab al iniciar sesión (idempotente)." `
    -Force | Out-Null

Write-Host "Tarea '$TaskName' registrada."
Write-Host "  Script : $Script"
Write-Host "  Trigger: al iniciar sesión ($env:USERNAME) + 30 s"
Write-Host ""
Write-Host "Probar ahora :  Start-ScheduledTask -TaskName '$TaskName'"
Write-Host "Ver log      :  Get-Content '$(Split-Path $PSScriptRoot -Parent)\logs\start-homelab.log' -Wait"
Write-Host "Quitar       :  .\register-autostart.ps1 -Remove"