#!/usr/bin/env bash
# Shows what matters for this model on this PC. Changes nothing, downloads nothing.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
free="$(free_gib)"
echo "RAM livre : $free GiB (o $NC_NAME precisa de $NC_MIN_FREE_GIB)"
if less_than "$free" "$NC_MIN_FREE_GIB"; then echo "  AVISO: falta RAM. Se o modelo ja estiver ligado, isso e normal."; fi
if command -v dmidecode >/dev/null; then
  echo "Pentes    :"
  sudo dmidecode -t memory | awk -F': ' '/^\tSize: [0-9]/ {s=$2} /^\tConfigured Memory Speed: [0-9]/ {print "  " s " a " $2}'
fi
if systemctl is-active --quiet graphical.target; then
  echo "  AVISO: ha interface grafica ligada, que ocupa RAM e VRAM. Para tirar: sudo systemctl set-default multi-user.target && sudo reboot"
fi
echo "Disco     : $(df -h --output=avail "$HOME" | tail -1 | tr -d ' ') livres em $HOME"
if command -v nvidia-smi >/dev/null; then
  nvidia-smi --query-gpu=name,driver_version,memory.total,memory.used,pcie.link.gen.current,pcie.link.gen.max,pcie.link.width.current --format=csv
  echo "O PCIe cai em repouso: confira de novo com o modelo gerando texto."
else
  echo "  AVISO: nvidia-smi nao encontrado: rode scripts/linux/install.sh"
fi
echo
if [ "$NC_ENGINE" = strata ]; then
  need_strata
  launch --plan --no-tui
  exit
fi
echo "Motor     : $([ -x "$GY_BIN" ] && echo instalado || echo "nao instalado: rode scripts/linux/install.sh")"
echo "Modo      : $NC_NAME, contexto $NC_CONTEXT, draft $NC_DRAFT"
if gyro_pid >/dev/null; then
  if gyro_healthy; then echo "Modelo    : ligado"; else echo "Modelo    : carregando, ocupado ou travado"; fi
else
  echo "Modelo    : desligado"
fi
if [ -f "$GY_LOG" ]; then
  echo "Do log (experts na placa, PCIe, draft e as ultimas respostas; mtp= e quanto do draft foi aceito):"
  grep -E 'H2D probe|Loaded in|MTP draft:|GPU [0-9]+ \(|VRAM experts:|Host RAM' "$GY_LOG" || true
  grep -E 'tg=[0-9]+' "$GY_LOG" | tail -n 5 || true
fi
