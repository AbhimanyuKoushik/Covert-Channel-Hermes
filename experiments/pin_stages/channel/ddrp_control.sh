#!/usr/bin/env bash
# The causal control. We trace the channel once, then replay that SAME trace twice:
# once with DDRP on and once with it off. If the leak really rides on DDRP, turning
# DDRP off should make the two symbols collapse together and the channel should die.
#
#   DDRP on : bit 1 ~221 cyc (prefetch fired), bit 0 ~315 cyc (no prefetch)  -> leak works
#   DDRP off: both fall back to plain DRAM (272/372)                         -> ~chance
#
# Same bits, same trace, only the predictor's effect toggled -- that pins the leak on
# POPET and rules out a bare DRAM row-buffer artifact. Usage: ./ddrp_control.sh
set -u
cd "$(dirname "$0")"
ROOT=$(cd ../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# No PIN means no trace to replay, so stop here with a clear hint.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
# Tracer, POPET binary, tools, the real Hermes config, and the baked "Hermes!" secret bits.
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../tools && pwd)"; ARCH="$(uname -m)"
CFG="$ROOT/config/ocp_hermes.ini"; SEC="010010000110010101110010011011010110010101110011001000010000"
D=results/run_ddrp_$(date +%Y%m%d-%H%M%S); mkdir -p "$D"

# Build and trace the real channel exactly once (ASLR off, startup loads trimmed).
gcc -O0 -no-pie channel_real.c -o "$D/ch"
setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$D/t.raw" -t 250000000 -- "$D/ch" >/dev/null 2>&1
python3 "$TOOLS/trim_trace.py" "$D/t.raw" "$D/t.gz" >/dev/null; rm -f "$D/t.raw"
n=$(( $(zcat "$D/t.gz"|wc -c)/64 ))

# A one-line override that switches the prefetch off. We layer it on for the "off" pass only.
printf 'enable_ddrp = false\n' > "$D/off.ini"

# Replay the identical trace both ways and decode each.
for mode in on off; do
  extra=""; [ "$mode" = off ] && extra="--config=$D/off.ini"
  "$BIN" --config="$ROOT/config/hermes_base.ini" --config="$CFG" $extra --warmup_instructions=0 \
         --simulation_instructions=$n -traces "$D/t.gz" > "$D/$mode.log" 2>&1
  printf "DDRP %-3s : " "$mode"; python3 decode.py "$D/$mode.log" --secret "$SEC"
done
rm -f "$D/t.gz" "$D"/*.log "$D/ch"
