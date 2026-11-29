#!/usr/bin/env bash
# Stage 1 - Clean channel, 2 features (5,11, threshold 1).  ASLR is ON (realistic):
# the PIN trace varies run-to-run, so we run N times and report the distribution.
# Demonstrates the clean 2-class separation (all-0 ~372 vs all-1 ~221) and 0% decode.
# Usage: ./run.sh [runs]   (default 5)
set -eu
cd "$(dirname "$0")"; STAGE=$(basename "$(pwd)")
ROOT=$(cd ../../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# No PIN launcher -> no traces -> nothing to do, so stop with a helpful message.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../../tools && pwd)"
# REPEAT = how many times each bit is sent; PAT = the 20-bit secret pattern we score against.
# Z / O are the all-zeros and all-ones reference patterns (the two "corners" of the channel).
REPEAT=3; RUNS=${1:-5}; PAT=10110010111001010100
Z=$(printf '0%.0s' $(seq 1 20)); O=$(printf '1%.0s' $(seq 1 20))
RUN=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$RUN"
echo "[$STAGE] run dir: $RUN   (ASLR ON, $RUNS runs)"
# Build the compiled-C channel (sender + receiver + shared helpers) into one binary.
gcc -O0 -no-pie src/main.cpp src/sender.cpp src/receiver.cpp src/channel_common.cpp -o "$RUN/channel"
echo "ASLR = ON (realistic). 2 features (5,11), threshold 1. $RUNS runs." | tee "$RUN/summary.txt"
printf "%-5s %-12s %-12s %-18s\n" run pred_BER lat_BER "all0/all1 median" | tee -a "$RUN/summary.txt"
# ASLR is left ON here, so each trace differs slightly -- repeat the whole thing RUNS times
# and report the spread rather than trusting one run.
for r in $(seq 1 $RUNS); do
  # Three transmissions per run: all-0 (idle), all-1 (active), and the mixed secret pattern.
  for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    # Trace the sender under PIN, trim the libc startup loads, leaving just the channel loads.
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 100000000 -- "$RUN/channel" "$s" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"
    # Replay through ChampSim+POPET using the reduced 2-feature config.
    N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 )); "$BIN" --config="$ROOT/config/hermes_base.ini" --config="config/ocp.ini" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" > "$RUN/$nm.log" 2>&1
  done
  # Decode both observables and pull the two error rates + the all0/all1 latency medians.
  E=$(python3 "$TOOLS/evaluate_basic.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" 2>/dev/null)
  P=$(echo "$E"|grep 'Predictor Stream BER'|grep -oE '[0-9.]+%'|head -1)   # bit from predictor decision
  L=$(echo "$E"|grep 'Latency Stream BER'|grep -oE '[0-9.]+%'|head -1)     # bit from the 250-cyc latency split
  M0=$(echo "$E"|grep 'Baseline'|grep -oE 'Median=[0-9.]+'|grep -oE '[0-9.]+')  # all-0 median latency (~372, slow)
  M1=$(echo "$E"|grep 'Active'|grep -oE 'Median=[0-9.]+'|grep -oE '[0-9.]+')    # all-1 median latency (~221, fast)
  printf "%-5s %-12s %-12s %-18s\n" "$r" "$P" "$L" "$M0 / $M1" | tee -a "$RUN/summary.txt"
done
# Drop the bulky intermediates but keep the exact config used, for reproducibility.
rm -f "$RUN"/*.gz "$RUN"/*.log
cp config/ocp.ini "$RUN/ocp.ini"
printf "stage=%s  features=5,11 threshold=1  secret=%s  repeat=%s  ASLR=on  runs=%s\n" "$STAGE" "$PAT" "$REPEAT" "$RUNS" > "$RUN/params.txt"
echo "[done] $RUN"
