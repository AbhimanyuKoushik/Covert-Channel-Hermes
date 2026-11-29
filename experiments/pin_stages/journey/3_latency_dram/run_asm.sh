#!/usr/bin/env bash
# Run THIS stage's POPET config through the committed ASSEMBLY channel
# (../../channel/channel_real.c). No code generation -- builds+traces+decodes the .c whose
# hot loop is one __asm__ volatile block. Needs env PIN. See READMERUN.md at the repo root.
set -u
cd "$(dirname "$0")"
ROOT=$(cd ../../../.. && pwd)
# Delegate to the shared driver with this stage's row-scrub real config (the "backfire" case).
# The driver handles the full pipeline and the PIN-present guard.
exec ../../channel/run.sh "channel_real.c" "$ROOT/experiments/pin_stages/journey/3_latency_dram/config/scrubreal/ocp.ini"
