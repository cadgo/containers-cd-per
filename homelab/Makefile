# =============================================================================
# homelab — atajos. Requiere `make` (Linux/macOS: nativo; Windows: choco install make)
# Si no tienes make, usa los comandos equivalentes del README.
# =============================================================================
COMPOSE ?= docker compose
SERVICE ?=

.PHONY: help validate up down pull logs ps restart backup config-frigate

help:  ## Muestra esta ayuda
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

validate:  ## Valida sintaxis e interpolación sin levantar nada
	$(COMPOSE) config --quiet && echo "OK: compose válido"

up:  ## Levanta todo (o un servicio: make up SERVICE=frigate)
	$(COMPOSE) up -d $(SERVICE)

down:  ## Baja todo (conserva volúmenes y datos)
	$(COMPOSE) down

pull:  ## Descarga imágenes según los tags pineados
	$(COMPOSE) pull

logs:  ## Logs en vivo (make logs SERVICE=frigate)
	$(COMPOSE) logs -f --tail=100 $(SERVICE)

ps:  ## Estado de los contenedores
	$(COMPOSE) ps

restart:  ## Reinicia un servicio: make restart SERVICE=frigate
	$(COMPOSE) restart $(SERVICE)

config-frigate:  ## Compara el config.yml del repo con el que ve el contenedor
	@diff -u services/frigate/config/config.yml data/frigate/config/config.yml || true

backup:  ## Backup lógico de las bases del homelab (ver scripts/)
	@echo "TODO: implementar restic/borg — ver scripts/backup.sh"