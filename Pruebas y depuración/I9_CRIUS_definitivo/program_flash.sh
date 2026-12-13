#!/usr/bin/env bash
# Explicit physical programming only. Never invoked by build.sh.
set -euo pipefail
cd -- "$(dirname -- "$0")/build"
test -f BUILD_OK
sha256sum -c bitstreams.sha256
openFPGALoader -c ft232RL --pins=5:4:7:6 --freq 3000000 -f --verify top_i9.bit 2>&1 | tee programacion_flash_i9.log
