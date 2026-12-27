#!/usr/bin/env bash
# Serve the EXL3 2.18 bpw pack in the foreground (Ctrl+C stops it). Linux or WSL2, Docker with the NVIDIA toolkit.
#   NC_CTX=131072 basalt/run.sh
set -euo pipefail
NC_HOME="${NC_HOME:-$HOME/llm-nemochonk}"
FILE=nemochonk-nano-gsq-rco-exl3-2.18bpw.basalt
[ -f "$NC_HOME/models/$FILE" ] || { echo "missing $NC_HOME/models/$FILE: run basalt/download.sh" >&2; exit 1; }
mkdir -p "$NC_HOME/data"
exec docker run --rm --name nemochonk --gpus all --network host --ipc host --ulimit memlock=-1 \
  --user "$(id -u):$(id -g)" -v "$NC_HOME/models:/models:ro" -v "$NC_HOME/data:/data" \
  "${NC_IMAGE:-basalt-abliter8:0.10.0}" serve "/models/$FILE" \
  --vision off --kv fp8 --spec 6 --max-context "${NC_CTX:-262144}" --host 127.0.0.1 --port "${NC_PORT:-18080}"
