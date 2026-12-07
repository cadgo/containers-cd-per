# Frigate NVR

Detector de objetos y grabador de las cámaras de la casa.

- Imagen: `ghcr.io/blakeblackshear/frigate:0.18.3` (pineada)
- Docs: https://docs.frigate.video
- Config: `config/config.yml` — **versionado**. No tiene secretos: usa los
  placeholders `{FRIGATE_*}` que Frigate sustituye desde el entorno del contenedor.

## Cámaras configuradas

| Cámara | IP | Rol |
|---|---|---|
| ezviz_h8 | 10.20.2.192:554/1 | record + detect + audio (2304x1296 @5fps) |
| tapo_patio | 10.20.2.105:554 stream2/stream1 | detect (640x360) + audio / record |
| tapo_cochera | 10.20.2.102:554 stream2/stream1 | detect (640x360) + audio / record |

## Volúmenes

| Destino contenedor | Origen host | Contenido |
|---|---|---|
| `/config` | `../../data/frigate/config` | estado vivo: `frigate.db`, `.jwt_secret`, `model_cache/` |
| `/config/config.yml` | `./config/config.yml` | configuración, fuente de verdad = repo |
| `/media/frigate` | `../../data/frigate/media` | grabaciones (pesado) |

Editar `config/config.yml` en el repo y reiniciar el contenedor:

```bash
docker compose restart frigate
```

> Si editas la configuración desde la UI de Frigate, el archivo del repo **no**
> se entera. Edita en Git y reinicia; es el flujo correcto.

## Puertos

| Puerto | Qué es | Exposición |
|---|---|---|
| 5000 | UI sin autenticación (API) | solo `127.0.0.1` |
| 8971 | UI autenticada HTTPS | LAN (firewall limitado a subred local) |
| 8554 | RTSP restream | LAN |
| 8555 tcp/udp | WebRTC | LAN |

`scripts/open-firewall.ps1` crea las reglas de Windows limitadas a `LocalSubnet`.
Ejecutar como administrador.

## Retención (config.yml)

- Grabación continua: 30 días
- Grabación por movimiento: 7 días
- Snapshots: 7 días
- MQTT deshabilitado (no hay broker). Las notificaciones por correo se hacen
  vía API con `frigate-notify`, fuera de este repo.

## Migración desde el proyecto viejo

Ver `scripts/migrate-frigate-data.ps1` (draft, no se ejecuta solo):

1. `docker stop frigate` (contenedor viejo en `C:\frigate`)
2. Ejecutar el script en PowerShell → copia estado de `/config`, mueve `media/`
3. `docker compose up -d frigate`
4. Validar en http://127.0.0.1:5000 que las cámaras y la DB aparecen

El proyecto viejo (`C:\frigate`) **no se toca** mientras no se confirme.