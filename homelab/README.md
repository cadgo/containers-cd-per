# homelab

Infraestructura doméstica como código. Un solo proyecto Compose, cada servicio
en su carpeta.

## Reglas del repo

1. **Todo es un archivo.** Nada de `docker run` sueltos ni configuración hecha a mano en una UI.
2. **Configuración vs datos.** `services/*/config/` se versiona; `data/` no.
3. **Secretos fuera de Git.** `.env` y `secrets/` están en `.gitignore`.
4. **Versiones fijas.** Nunca `:latest` en producción.
5. **Reproducibilidad.** `docker compose up -d` desde cero levanta todo.
6. **Exposición mínima.** Solo localhost o LAN; el reverse proxy publicará al exterior cuando llegue.

## Estructura

```
homelab/
├── compose.yaml              orquestador (include: + redes)
├── .gitignore                reglas del homelab (secretos, data, estado)
├── .env                      variables y credenciales (NO en Git)
├── .env.example              plantilla documentada
├── Makefile                  atajos
├── scripts/                  utilidades de host
├── data/                     datos persistentes (NO en Git, SÍ en backup)
│   └── frigate/
│       ├── config/           frigate.db, .jwt_secret, model_cache
│       └── media/            grabaciones
└── services/
    ├── frigate/
    │   ├── compose.yaml
    │   ├── config/           config.yml (versionado) + .gitignore allowlist
    │   └── README.md
    ├── searxng/
    │   ├── compose.yaml
    │   ├── config/           settings.yml (versionado)
    │   └── README.md
    └── <nuevo>/ ...
```

## Arranque

```bash
cp .env.example .env          # y rellenar credenciales
docker compose config         # valida sintaxis e interpolación (sirve en Windows, WSL y Linux)
docker compose up -d
docker compose ps
docker compose logs -f frigate
```

Sin `make` (no está instalado en este host) usa `docker compose` directo.
Con `make`: `make help`, `make up`, `make logs SERVICE=frigate`.

## Inventario

| Servicio | Imagen | Puertos (host) | Datos |
|---|---|---|---|
| frigate | `ghcr.io/blakeblackshear/frigate:0.18.3` | 5000 (127.0.0.1), 8971, 8554, 8555/tcp+udp | `data/frigate/` |
| searxng | `docker.io/searxng/searxng:2026.12.4-e734a72f5` | 8080 (127.0.0.1) | `data/searxng/` |
| searxng-valkey | `docker.io/valkey/valkey:9-alpine` | — (solo red interna) | `data/searxng/valkey` |

## Arranque automático

Tres capas, de la más simple a la más robusta:

1. **Docker Desktop arranca con Windows** — entrada `Docker Desktop` en `HKCU\...\Run` (ya activa).
2. **`restart: unless-stopped`** en cada servicio (ya puesto en Frigate) — al iniciar el engine, Docker relanza los contenedores que estaban corriendo.
3. **Tarea programada (reconciliación)** — cubre lo que la política no puede: contenedor nunca arrancado, `docker compose down` previo, engine que despertó tarde.

```powershell
# una sola vez, sin UAC
.\scripts\register-autostart.ps1
# probar sin reiniciar
Start-ScheduledTask -TaskName 'Homelab Docker Compose'
# ver
Get-Content .\logs\start-homelab.log -Wait
# quitar
.\scripts\register-autostart.ps1 -Remove
```

`scripts/start-homelab.ps1` es idempotente: espera hasta 5 min a que el engine responda y ejecuta `docker compose up -d --remove-orphans`, registrando todo en `logs/start-homelab.log` (ignorado por Git).

## Pendiente

- [ ] Reverse proxy (Traefik/Caddy) para dejar de publicar puertos.
- [ ] Backups con restic/Kopia a destino externo + **prueba de restauración**.
- [ ] Vigilancia de versiones (Diun) en lugar de auto-update.
- [ ] Migrar AdGuard Home a este esquema.