#!/usr/bin/env bash
# Start the model and wait until it answers. The first run downloads the engine and the model.
#   --restart   apply changed settings to a model that is already running
#   --force     start even with too little free RAM
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
need_strata
force=0; extra=()
for a in "$@"; do
  case "$a" in
    --force) force=1 ;;
    --restart) extra+=(--restart) ;;
    *) die "opcao desconhecida: $a" ;;
  esac
done

if [ "$force" = 0 ] && ! ss -Hltn "sport = :$NC_PORT" | grep -q .; then
  free="$(free_gib)"
  if less_than "$free" "$NC_MIN_FREE_GIB"; then
    die "so ha $free GiB de RAM livres e o $NC_BUILD precisa de $NC_MIN_FREE_GIB. Feche programas, use um build menor em $NC_ENV ou --force."
  fi
fi

launch ${extra[@]+"${extra[@]}"} --yes --no-tui
echo "API: http://127.0.0.1:$NC_PORT/v1"
if [ "$NC_ACCESS" = lan ]; then
  echo "Na rede: http://$(hostname -I | awk '{print $1}'):$NC_PORT/v1   (chave: strata launch --show-key)"
fi
