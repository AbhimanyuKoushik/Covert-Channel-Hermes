#!/usr/bin/env bash
# Watch the physical signal directly. This runs one channel frame live and prints a
# histogram of the probe-load latencies, so you can literally see the two classes the
# channel rides on:
#   ~221 cyc   -> DDRP fired, secret bit 1
#   >250 cyc   -> no DDRP, plain DRAM, secret bit 0
#                 (the exact slow value -- 272 row-buffer hit, 315 mid, 372 miss -- just
#                  depends on DRAM state)
# Same pipeline as run.sh, except it keeps sim.log and histograms it instead of decoding.
# Usage: ./show_latencies.sh [source.c] [ocp.ini]   (default: channel_real.c vs the real config)
set -u
cd "$(dirname "$0")"
SRC="${1:-channel_real.c}"
ROOT=$(cd ../../.. && pwd)
CFG="${2:-$ROOT/config/ocp_hermes.ini}"
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# Can't trace without PIN -- stop early and tell the user how to point us at it.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../tools && pwd)"
ARCH="$(uname -m)"
D=results/latencies_$(date +%Y%m%d-%H%M%S); mkdir -p "$D"
b=$(basename "$SRC" .c)

echo "source=$SRC  config=$(basename "$CFG")"
echo "[1/4] compiling (gcc -O0 -no-pie) ..."
gcc -O0 -no-pie "$SRC" -o "$D/$b"
echo "[2/4] PIN tracing (ASLR off) ..."
setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$D/t.raw" -t 250000000 -- "$D/$b" >/dev/null 2>&1
echo "[3/4] trimming startup loads ..."
python3 "$TOOLS/trim_trace.py" "$D/t.raw" "$D/t.gz" >/dev/null; rm -f "$D/t.raw"
n=$(( $(zcat "$D/t.gz"|wc -c)/64 ))
echo "[4/4] simulating $n instrs on ChampSim ..."
"$BIN" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 \
       --simulation_instructions=$n -traces "$D/t.gz" > "$D/sim.log" 2>&1
rm -f "$D/t.gz"

python3 - "$D/sim.log" <<'PY'
import re, sys, collections
PROBE = re.compile(r"\[PERC_LOG\].*?addr=(0x[0-9a-fA-F]+)\s+.*?latency=(\d+)")
hist = collections.Counter()
for line in open(sys.argv[1]):
    m = PROBE.search(line)
    if m and m.group(1).startswith("0x1"):          # probe region only (addr=0x1xxxxxxx)
        hist[int(m.group(2))] += 1
tags = {221:'DDRP fired           -> bit 1',
        272:'DRAM row-buffer HIT  -> bit 0',
        315:'DRAM, no DDRP        -> bit 0',
        372:'DRAM row-buffer MISS -> bit 0'}
print("\n=== PROBE-load latency histogram (live trace) ===")
for lat, c in sorted(hist.items()):
    label = tags.get(lat, 'DDRP fired           -> bit 1' if lat < 250 else 'no DDRP, DRAM        -> bit 0')
    print(f"  latency={lat:>4}  x{c:<4} {'#'*min(c,40):<40} {label}")
total = sum(hist.values())
fast  = sum(c for l, c in hist.items() if l < 250)
slow  = total - fast
print(f"\n  probe loads: {total}   fast(<250, DDRP/bit1): {fast}   slow(>=250, no-DDRP/bit0): {slow}")
print("  -> clean split across the 250-cycle threshold = the covert channel.")
PY
echo ""
echo "kept: $D/sim.log   (raw [PERC_LOG] records; delete the results/ dir anytime)"
