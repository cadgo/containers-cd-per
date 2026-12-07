# SearXNG

Metabuscador autoalojado. Agrega resultados de decenas de motores (Google, Bing,
DuckDuckGo, Brave, Wikipedia…) sin perfilarte y sin anuncios.

- Imagen: `docker.io/searxng/searxng:2026.12.4-e734a72f5` (pineada)
- Docs: https://docs.searxng.org
- Basado en el compose oficial `container/docker-compose.yml` de SearXNG,
  adaptado a las reglas del homelab.

## Servicios

| Servicio | Imagen | Rol |
|---|---|---|
| `searxng` | `searxng/searxng:2026.12.4-e734a72f5` | el buscador (Granian en :8080) |
| `valkey` | `valkey/valkey:9-alpine` | caché / contador del limiter (sin egress) |

## Volúmenes

| Destino | Origen | Contenido |
|---|---|---|
| `/etc/searxng` | `./config` | `settings.yml` **versionado** |
| `/var/cache/searxng` | `../../data/searxng/cache` | favicons, thumbnails |
| `/data` (valkey) | `../../data/searxng/valkey` | snapshots de valkey |

## Variables (en el `.env` del homelab)

| Variable | Uso |
|---|---|
| `SEARXNG_SECRET` | clave de sesión; sobreescribe `server.secret_key` |
| `SEARXNG_VALKEY_URL` | fijada en el compose: `valkey://valkey:6379/0` |
| `TZ` | zona horaria del contenedor |

Generar secreto nuevo: `openssl rand -hex 32`

## Acceso

**Solo localhost, por decisión de despliegue**: `http://127.0.0.1:8080`

Este servicio es de uso interno para Hermes en esta misma PC; **no se abre a la
LAN**. Verificado: escucha únicamente en `127.0.0.1:8080` y desde la IP de red del
host la conexión se rechaza.

> Si algún día se necesita desde otro equipo, hay que cambiar el mapeo a
> `"8080:8080"`, abrir firewall a `LocalSubnet` y activar `server.limiter: true`
> + `server.public_instance: true` + `base_url`. No se hace hoy.

## Consumo desde Hermes (API JSON)

```http
GET http://127.0.0.1:8080/search?q=<consulta>&format=json&language=es&categories=general&pageno=1
```

Parámetros útiles: `q`, `format=json`, `language`, `categories` (`general`,
`it`, `news`, `science`…), `pageno`, `time_range` (`day|week|month|year`),
`safesearch` (0/1/2), `engines` (lista separada por comas para forzar motores).

Respuesta (claves de primer nivel):

| Clave | Contenido |
|---|---|
| `results[]` | `url`, `title`, `content`, `engine`/`engines`, `score`, `category`, `publishedDate` |
| `answers[]` | respuestas directas (calculadora, conversiones) |
| `infoboxes[]` | fichas (p. ej. entidades de Wikipedia) |
| `suggestions[]`, `corrections[]` | autocorrección y sugerencias |
| `unresponsive_engines[]` | `[[motor, motivo], …]` |

Ejemplo medido en este despliegue: `q=proxmox backup` → 20 resultados en ~1 s
vía `google cse`. Forzando motores funcionan también `brave` (`!br`) y `github`
(`!gh`). `duckduckgo` devuelve `CAPTCHA` de forma intermitente — es normal y no
rompe la búsqueda.

Ejemplo mínimo en Python:

```python
import json, urllib.parse, urllib.request
q = urllib.parse.urlencode({"q": "frigate nvr", "format": "json", "language": "es"})
data = json.load(urllib.request.urlopen(f"http://127.0.0.1:8080/search?{q}", timeout=20))
for r in data["results"][:5]:
    print(r["title"], r["url"])
```

## Limiter (protección anti-abuso)

Está **desactivado** porque el servicio no sale de la LAN y el limiter puede
devolver `429` a tu propio navegador. Si algún día se expone:

1. `server.limiter: true` en `config/settings.yml`
2. `server.public_instance: true`
3. `server.base_url` con el dominio real
4. Ya hay valkey levantado: no hace falta nada más.

## Logs esperados (inofensivos)

En cada arranque vas a ver 4 líneas. Ninguna es un fallo de nuestro despliegue:

```
ERROR: ahmia: can't register engine      # requiere red Tor
ERROR: torch: can't register engine      # requiere el paquete pytorch
WARNING: missing config file: /etc/searxng/limiter.toml   # limiter desactivado
ERROR: X-Forwarded-For nor X-Real-IP header is set!       # sin reverse proxy delante (1 vez, no por request)
```

Desaparecen solas cuando: entra el reverse proxy (la última), se activa el
limiter (la tercera) o se instalan los extras de esos dos motores.

## Notas de diseño

- **Valkey en red `internal`**: sin salida a Internet. SearXNG está en `proxy`
  (necesita egress para consultar motores) y en `internal` (para hablar con valkey).
- **Bind mounts en `data/`** en vez de volúmenes nombrados del compose oficial:
  así entran en el backup como cualquier otra carpeta del homelab.
- **`formats: [html, json]`** habilita la API JSON en `/search?q=...&format=json`.
- El contenedor viejo suelto `unruffled_haslett` (searxng `:latest`, sin puertos)
  es un resto de pruebas: `docker rm unruffled_haslett` cuando quieras limpiar.
