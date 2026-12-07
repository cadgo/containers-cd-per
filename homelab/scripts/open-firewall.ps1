# Abre en el firewall de Windows los puertos de Frigate, limitados a la subred local.
# Ejecutar como administrador.

$rules = @(
    @{ Name = "Frigate HTTPS UI (8971)";  Protocol = "TCP"; Port = 8971 },
    @{ Name = "Frigate RTSP (8554)";      Protocol = "TCP"; Port = 8554 },
    @{ Name = "Frigate WebRTC TCP (8555)"; Protocol = "TCP"; Port = 8555 },
    @{ Name = "Frigate WebRTC UDP (8555)"; Protocol = "UDP"; Port = 8555 }
)

foreach ($r in $rules) {
    Remove-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue
    New-NetFirewallRule -DisplayName $r.Name `
        -Direction Inbound -Action Allow `
        -Protocol $r.Protocol -LocalPort $r.Port `
        -RemoteAddress LocalSubnet `
        -Profile Any -Enabled True | Out-Null
    Write-Host "OK: $($r.Name)"
}

Get-NetFirewallRule -DisplayName "Frigate*" | Select-Object DisplayName, Enabled, Profile | Format-Table -AutoSize
Read-Host "Pulsa Enter para cerrar"
