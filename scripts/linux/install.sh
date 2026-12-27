#!/usr/bin/env bash
# Sets up everything on a fresh Ubuntu Server 24.04: NVIDIA driver, Strata, the model (~40 GB) and start at boot.
# Run it as your normal user. It is safe to run again: finished steps are skipped.
#   ./scripts/linux/install.sh             # API on this PC only
#   ./scripts/linux/install.sh --lan       # API on the home network too, with a key (harness on another computer)
#   ./scripts/linux/install.sh --no-boot   # do not start the model when the PC boots
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/common.sh"
DRIVER=620-server-open   # RTX 50 needs the "open" kernel modules; Ubuntu ships these prebuilt and signed

boot=1
for a in "$@"; do
  case "$a" in
    --lan) NC_ACCESS=lan; mkdir -p "$(dirname "$NC_ENV")"; touch "$NC_ENV"
           grep -q '^NC_ACCESS=' "$NC_ENV" && sed -i 's/^NC_ACCESS=.*/NC_ACCESS=lan/' "$NC_ENV" || echo 'NC_ACCESS=lan' >> "$NC_ENV" ;;
    --no-boot) boot=0 ;;
    *) die "opcao desconhecida: $a" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "rode com o seu usuario, sem sudo (o script pede a senha quando precisa)"
. /etc/os-release
[ "$ID $VERSION_ID" = "ubuntu 24.04" ] || die "este script e para Ubuntu 24.04 (aqui: $ID ${VERSION_ID:-?})"
! grep -qi microsoft /proc/version || die "isto e WSL2: instale o Ubuntu direto no PC"

avail="$(df -BG --output=avail "${NC_DATA_DIR:-$HOME}" | tail -1 | tr -dc 0-9)"
if [ "$avail" -lt 55 ] && [ ! -d "$HOME/.local/share/strata" ]; then
  die "so ha $avail GB livres e sao precisos uns 55. No Ubuntu Server o instalador pode deixar parte do disco sem usar (LVM)."
fi

echo "== 1/4 Pacotes basicos"
sudo apt-get update -qq
sudo apt-get install -y -qq ca-certificates curl git python3 pciutils dmidecode

echo "== 2/4 Driver da NVIDIA"
driver_version() { nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1; }
v="$(driver_version || true)"
if [ -z "$v" ] || ! [ "${v%%.*}" -ge 580 ] 2>/dev/null; then
  lspci | grep -qi nvidia || die "nenhuma placa NVIDIA encontrada"
  case "$(uname -r)" in
    6.8.*-generic) modules="linux-modules-nvidia-$DRIVER-generic" ;;
    *-generic) modules="linux-modules-nvidia-$DRIVER-generic-hwe-24.04" ;;
    *) die "kernel $(uname -r) nao previsto: use o generic do Ubuntu" ;;
  esac
  sudo apt-get install -y "$modules" "nvidia-headless-no-dkms-$DRIVER" "nvidia-utils-${DRIVER%-open}"
  sudo modprobe nvidia 2>/dev/null || true
  v="$(driver_version || true)"
  if [ -z "$v" ]; then
    echo
    echo "Driver instalado. Reinicie com 'sudo reboot' e rode este script de novo para continuar."
    exit 0
  fi
fi
case "$v" in
  615.*) if [ "$(printf '%s\n' "$v" 615.71.09 | sort -V | head -1)" != 615.71.09 ]; then
           die "o driver $v faz modelos repetirem respostas sem parar: atualize para 615.71.09 ou mais novo"; fi ;;
esac
echo "driver $v"

echo "== 3/4 Strata"
if ! command -v strata >/dev/null; then
  tmp="$(mktemp -d)"
  curl -fsSL --connect-timeout 15 --max-time 120 -o "$tmp/install.sh" \
    https://github.com/Niko1221/Strata/releases/latest/download/install.sh
  sh "$tmp/install.sh"
  rm -rf "$tmp"
fi
need_strata

echo "== 4/4 Modelo $NC_BUILD"
"$here/start.sh"

if [ "$boot" = 1 ]; then
  sudo tee /etc/systemd/system/nemochonk.service >/dev/null <<UNIT
[Unit]
Description=NemoChonk Nano 95B (Strata)
Wants=network-online.target
After=network-online.target nvidia-persistenced.service

[Service]
Type=oneshot
RemainAfterExit=yes
User=$USER
LimitMEMLOCK=infinity
TimeoutStartSec=infinity
ExecStart="$here/start.sh"
ExecStop="$here/stop.sh"

[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable nemochonk.service
  echo "O modelo vai ligar junto com o PC. Para desativar: sudo systemctl disable nemochonk"
fi
echo "Pronto."
