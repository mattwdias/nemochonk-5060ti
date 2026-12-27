#!/usr/bin/env bash
# Sets up everything on a fresh Ubuntu Server 24.04: NVIDIA driver, engine, model and start at boot.
# Default: IQ3_S (~40 GB) on the official Strata. With NC_ENGINE=gyro in ~/.config/nemochonk.env:
# Gyro-M (~27 GB) + MTP draft on a Strata fork, compiled here.
# Run it as your normal user. It is safe to run again: finished steps are skipped.
#   ./scripts/linux/install.sh             # API on this PC only
#   ./scripts/linux/install.sh --lan       # API on the home network too, with a key (not with gyro)
#   ./scripts/linux/install.sh --no-boot   # do not start the model when the PC boots
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/common.sh"
DRIVER=620-server-open   # RTX 50 needs the "open" kernel modules; Ubuntu ships these prebuilt and signed

boot=1
for a in "$@"; do
  case "$a" in
    --lan) [ "$NC_ENGINE" = strata ] || die "o servidor do Gyro nao tem chave de API, entao so atende este PC. De outro computador, use o tunel SSH que o start.sh mostra."
           NC_ACCESS=lan; mkdir -p "$(dirname "$NC_ENV")"; touch "$NC_ENV"
           grep -q '^NC_ACCESS=' "$NC_ENV" && sed -i 's/^NC_ACCESS=.*/NC_ACCESS=lan/' "$NC_ENV" || echo 'NC_ACCESS=lan' >> "$NC_ENV" ;;
    --no-boot) boot=0 ;;
    *) die "opcao desconhecida: $a" ;;
  esac
done

[ "$(id -u)" -ne 0 ] || die "rode com o seu usuario, sem sudo (o script pede a senha quando precisa)"
. /etc/os-release
[ "$ID $VERSION_ID" = "ubuntu 24.04" ] || die "este script e para Ubuntu 24.04 (aqui: $ID ${VERSION_ID:-?})"
! grep -qi microsoft /proc/version || die "isto e WSL2: instale o Ubuntu direto no PC"

if [ "$NC_ENGINE" = gyro ]; then need=40; have="$GY_HOME/models/$GY_MODEL"; else need=55; have="$HOME/.local/share/strata"; fi
if [ -n "$NC_DATA_DIR" ]; then mkdir -p "$NC_DATA_DIR"; fi
avail="$(df -BG --output=avail "${NC_DATA_DIR:-$HOME}" | tail -1 | tr -dc 0-9)"
if [ "$avail" -lt "$need" ] && [ ! -e "$have" ]; then
  die "so ha $avail GB livres e sao precisos uns $need. No Ubuntu Server o instalador pode deixar parte do disco sem usar (LVM)."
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

install_gyro() {
  [ -x "$GY_BIN" ] && return 0
  local cuda=/usr/local/cuda-13.0 origin=https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2404/x86_64 src jobs tmp
  if [ ! -x "$cuda/bin/nvcc" ] || [ ! -e "$cuda/include/cublas_v2.h" ]; then
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/key.gpg" "$origin/cuda-archive-keyring.gpg"
    echo "25100d6f2eccaee7d6719a70e3c0c6145064aa9edc2c32148f693ac4c524a376  $tmp/key.gpg" | sha256sum -c --quiet || die "a chave do repositorio da NVIDIA mudou: confira antes de continuar"
    sudo install -m 644 "$tmp/key.gpg" /usr/share/keyrings/cuda-archive-keyring.gpg
    rm -rf "$tmp"
    echo "deb [signed-by=/usr/share/keyrings/cuda-archive-keyring.gpg] $origin/ /" | sudo tee /etc/apt/sources.list.d/cuda-nemochonk.list >/dev/null
    # Low priority: only the compiler comes from here, the driver stays with Ubuntu.
    printf 'Package: *\nPin: origin developer.download.nvidia.com\nPin-Priority: 100\n' | sudo tee /etc/apt/preferences.d/cuda-nemochonk >/dev/null
    sudo apt-get update -qq
    sudo apt-get install -y cuda-nvcc-13-0 cuda-cudart-dev-13-0 libcublas-dev-13-0
  fi
  sudo apt-get install -y -qq build-essential cmake ninja-build
  src="$GY_HOME/src"
  mkdir -p "$src"
  git -C "$src" init -q
  git -C "$src" fetch -q --depth 1 "$GY_REPO" "$GY_COMMIT"
  git -C "$src" checkout -q --detach FETCH_HEAD
  jobs="$(awk -v f="$(free_gib)" -v c="$(nproc)" 'BEGIN {j = int(f / 3); if (j > c) j = c; if (j < 1) j = 1; print j}')"
  echo "Compilando o motor para a RTX 50 (pode demorar)"
  python3 "$src/tools/build_engines.py" "$GY_HOME/engine/new" --arch 120 --cuda "$cuda" --only strata-nemochonk -j "$jobs"
  echo "Testando o motor nesta placa"
  "$src/build-nemochonk/nc_unit_test" >"$GY_HOME/unit-test.log" 2>&1 || {
    tail -n 20 "$GY_HOME/unit-test.log" >&2
    die "o motor compilou, mas falhou no proprio teste nesta placa. Log: $GY_HOME/unit-test.log. Para voltar ao IQ3_S, tire NC_ENGINE=gyro de $NC_ENV"
  }
  mkdir -p "$(dirname "$GY_BIN")"
  mv "$GY_HOME/engine/new/strata-nemochonk" "$GY_BIN"
}

if [ "$NC_ENGINE" = gyro ]; then
  echo "== 3/4 Motor do Gyro (fork do Strata)"
  install_gyro
else
  echo "== 3/4 Strata"
  if ! command -v strata >/dev/null; then
    tmp="$(mktemp -d)"
    curl -fsSL --connect-timeout 15 --max-time 120 -o "$tmp/install.sh" \
      https://github.com/Niko1221/Strata/releases/latest/download/install.sh
    sh "$tmp/install.sh"
    rm -rf "$tmp"
  fi
  need_strata
fi

echo "== 4/4 Modelo $NC_NAME"
"$here/start.sh"

if [ "$boot" = 1 ]; then
  sudo tee /etc/systemd/system/nemochonk.service >/dev/null <<UNIT
[Unit]
Description=NemoChonk Nano 95B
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
