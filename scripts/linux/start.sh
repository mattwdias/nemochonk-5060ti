#!/usr/bin/env bash
# Start the model and wait until it answers. The first run downloads the model.
#   --restart   apply changed settings to a model that is already running
#   --force     start even with too little free RAM
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
force=0; restart=0
for a in "$@"; do
  case "$a" in
    --force) force=1 ;;
    --restart) restart=1 ;;
    *) die "opcao desconhecida: $a" ;;
  esac
done
busy() { ss -Hltn "sport = :$NC_PORT" | grep -q .; }

if [ "$NC_ENGINE" = gyro ]; then
  if [ "$restart" = 1 ]; then gyro_stop; fi
  if gyro_pid >/dev/null; then
    gyro_healthy || die "o modelo esta carregando, ocupado ou travado: veja $GY_LOG"
    echo "Ja esta ligado. API: http://127.0.0.1:$NC_PORT/v1"; exit 0
  fi
  if busy; then die "a porta $NC_PORT esta em uso por outro programa. Se for o Strata oficial: strata launch --stop"; fi
elif gyro_pid >/dev/null; then
  gyro_stop   # switching from Gyro to the official Strata: both do not fit
fi

if [ "$force" = 0 ] && ! busy; then
  free="$(free_gib)"
  if less_than "$free" "$NC_MIN_FREE_GIB"; then
    die "so ha $free GiB de RAM livres e o $NC_NAME precisa de $NC_MIN_FREE_GIB. Feche programas ou use --force."
  fi
fi

if [ "$NC_ENGINE" = gyro ]; then
  gyro_start
  echo "API: http://127.0.0.1:$NC_PORT/v1"
  echo "De outro computador, abra o tunel nele: ssh -N -L $NC_PORT:127.0.0.1:$NC_PORT $USER@$(hostname -I | awk '{print $1}')"
else
  need_strata
  if [ "$restart" = 1 ]; then launch --restart --yes --no-tui; else launch --yes --no-tui; fi
  echo "API: http://127.0.0.1:$NC_PORT/v1"
  if [ "$NC_ACCESS" = lan ]; then
    echo "Na rede: http://$(hostname -I | awk '{print $1}'):$NC_PORT/v1   (chave: strata launch --show-key)"
  fi
fi
