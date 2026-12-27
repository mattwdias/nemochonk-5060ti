#!/usr/bin/env bash
# Download the EXL3 2.18 bpw pack (30.4 GiB) at a pinned revision and check its SHA-256.
set -euo pipefail
NC_HOME="${NC_HOME:-$HOME/llm-nemochonk}"
FILE=nemochonk-nano-gsq-rco-exl3-2.18bpw.basalt
REV=798bb0f6067579c8998b2c7bef3659060ff33135
SHA=505e31cb360585e20dacdd3f087046aee4d8fea56a297b3360ef6f0a19065246
mkdir -p "$NC_HOME/models"
# -C - resumes a download that was cut; a complete file makes curl exit 22/33, so skip it when it is already there
if [ ! -f "$NC_HOME/models/$FILE" ]; then
  curl -fL -C - --retry 5 -o "$NC_HOME/models/$FILE.part" \
    "https://huggingface.co/abliter8-ai/NemoChonk-Nano-95B-A7B-GSQ-RCO-EXL3-Basalt/resolve/$REV/$FILE"
  mv "$NC_HOME/models/$FILE.part" "$NC_HOME/models/$FILE"
fi
echo "$SHA  $NC_HOME/models/$FILE" | sha256sum -c -
