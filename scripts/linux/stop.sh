#!/usr/bin/env bash
# Stop the model and free the GPU and the RAM.
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"
need_strata
strata launch --stop
