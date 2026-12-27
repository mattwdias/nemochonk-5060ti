#!/usr/bin/env bash
# Stop the model and free the GPU and the RAM.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
gyro_stop
if [ "$NC_ENGINE" = strata ]; then need_strata; strata launch --stop; fi
echo "Desligado."
