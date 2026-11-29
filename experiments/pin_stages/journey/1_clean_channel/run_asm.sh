#!/usr/bin/env bash
# Run THIS stage's POPET config through the committed ASSEMBLY channel
# (../../channel/channel_clean.c). No code generation -- builds+traces+decodes the .c whose
# hot loop is one __asm__ volatile block. Needs env PIN. See READMERUN.md at the repo root.
set -u
cd "$(dirname "$0")"
ROOT=$(cd ../../../.. && pwd)
# Hand off to the shared single-run driver with this stage's reduced (5,11) config.
# That script owns the compile/trace/sim pipeline and the PIN-present guard.
exec ../../channel/run.sh "channel_clean.c" "$ROOT/experiments/pin_stages/journey/1_clean_channel/config/ocp.ini"
