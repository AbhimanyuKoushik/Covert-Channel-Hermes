#!/usr/bin/env bash
# Run THIS stage's POPET config through the committed ASSEMBLY channel
# (../../channel/channel_real.c). No code generation -- builds+traces+decodes the .c whose
# hot loop is one __asm__ volatile block. Needs env PIN. See READMERUN.md at the repo root.
set -u
cd "$(dirname "$0")"
ROOT=$(cd ../../../.. && pwd)
# End-to-end reproducer: hand off to the shared driver with this stage's config.
# The driver runs the compile/trace/trim/sim/decode pipeline and guards on PIN being present.
exec ../../channel/run.sh "channel_real.c" "$ROOT/experiments/pin_stages/journey/9_demo_compiled_c/config/ocp.ini"
