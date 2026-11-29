#!/usr/bin/env bash
# Run THIS stage's POPET config through the committed ASSEMBLY channel
# (../../channel/channel_real.c). No code generation -- builds+traces+decodes the .c whose
# hot loop is one __asm__ volatile block. Needs env PIN. See READMERUN.md at the repo root.
set -u
cd "$(dirname "$0")"
ROOT=$(cd ../../../.. && pwd)
# Delegate to the shared driver with the full real Hermes config (5,8,9,11,16, theta -17).
# The driver does the build/trace/trim/sim/decode and checks that PIN is present.
exec ../../channel/run.sh "channel_real.c" "$ROOT/experiments/pin_stages/journey/2_real_channel/config/ocp_real.ini"
