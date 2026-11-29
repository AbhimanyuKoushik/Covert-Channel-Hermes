#!/usr/bin/env bash
# latency_dram -- merged stages 5, 6, 7: denoising the LATENCY channel, and isolating
# the DRAM-noise component of the latency error.
#   A) row scrub, 2 features (5,11)  -> works, removes row-buffer noise   [was stage5]  src/scrub2feat
#   B) row scrub, real config         -> BACKFIRES (feature-16 pollution) [was stage6]  src/scrubreal
#   C) DRAM row-miss knob on one fixed trace -> isolates DRAM noise        [was stage7]  src/dramknob
# One combined summary.txt.  Usage: ./run.sh [prime] [runs]   (default 16 1)
set -u
cd "$(dirname "$0")"; STAGE=$(basename "$(pwd)")
ROOT=$(cd ../../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# No PIN means no traces for any of the three sub-studies, so stop here.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../../tools && pwd)"
# PRIME = predictor priming loads; PAT = the 20-bit secret; Z/O are all-0/all-1 references.
REPEAT=3; PRIME=${1:-16}; RUNS=${2:-1}; PAT=10110010111001010100
Z=$(printf '0%.0s' $(seq 1 20)); O=$(printf '1%.0s' $(seq 1 20))
RUN=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$RUN"; SUM="$RUN/summary.txt"
echo "[$STAGE] run dir: $RUN  prime=$PRIME runs=$RUNS"
echo "=== latency_dram (merged s5,s6,s7): latency denoising + DRAM-noise isolation ===" | tee "$SUM"

# ---------- A) row scrub, 2 features (was stage5) ----------
echo "" | tee -a "$SUM"; echo "--- A) row scrub, 2 features (5,11): A/B scrub vs no-scrub, LATENCY BER ---" | tee -a "$SUM"
# Two builds of the same source: one with the row-scrub active, one with -DNO_SCRUB to turn
# it off -- an A/B so we can see what the scrub buys on the latency channel.
gcc -O0 -no-pie            src/scrub2feat/main.cpp src/scrub2feat/sender.cpp src/scrub2feat/receiver.cpp src/scrub2feat/channel_common.cpp -o "$RUN/s5_scrub"
gcc -O0 -no-pie -DNO_SCRUB src/scrub2feat/main.cpp src/scrub2feat/sender.cpp src/scrub2feat/receiver.cpp src/scrub2feat/channel_common.cpp -o "$RUN/s5_noscrub"
# latA: trace+sim the binary in $1 across all three patterns, return just the latency BER.
latA(){ for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 100000000 -- "$1" "$s" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"
    N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 )); "$BIN" --config="$ROOT/config/hermes_base.ini" --config="config/scrub2feat/ocp.ini" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" > "$RUN/$nm.log" 2>&1; done
  python3 "$TOOLS/evaluate_basic.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" 2>/dev/null | grep 'Latency Stream BER' | grep -oE '[0-9.]+%' | head -1; }
printf "%-6s %-12s %-12s\n" run no-scrub scrub | tee -a "$SUM"
for r in $(seq 1 $RUNS); do L0=$(latA "$RUN/s5_noscrub"); L1=$(latA "$RUN/s5_scrub"); printf "%-6s %-12s %-12s\n" "$r" "$L0" "$L1" | tee -a "$SUM"; done

# ---------- B) row scrub, real config -- the backfire (was stage6) ----------
echo "" | tee -a "$SUM"; echo "--- B) row scrub, REAL config (5,8,9,11,16): A/B -- scrub BACKFIRES ---" | tee -a "$SUM"
# Same scrub vs no-scrub A/B, but now against the full real config -- where the scrub
# actually BACKFIRES because feature 16 reacts to the scrub traffic.
gcc -O0 -no-pie            src/scrubreal/main.cpp src/scrubreal/sender.cpp src/scrubreal/receiver.cpp src/scrubreal/channel_common.cpp -o "$RUN/s6_scrub"
gcc -O0 -no-pie -DNO_SCRUB src/scrubreal/main.cpp src/scrubreal/sender.cpp src/scrubreal/receiver.cpp src/scrubreal/channel_common.cpp -o "$RUN/s6_noscrub"
# evB: trace+sim the binary in $1, return "pred_BER lat_BER" (both observables this time).
evB(){ for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 250000000 -- "$1" "$s" "$PRIME" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"
    N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 )); "$BIN" --config="$ROOT/config/hermes_base.ini" --config="config/scrubreal/ocp.ini" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" > "$RUN/$nm.log" 2>&1; done
  p=$(python3 "$TOOLS/evaluate_slots.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" --observable pred 2>/dev/null|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  l=$(python3 "$TOOLS/evaluate_slots.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" --observable latency 2>/dev/null|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  echo "$p $l"; }
printf "%-5s | %-22s | %-22s\n" run "no-scrub (pred/lat)" "scrub (pred/lat)" | tee -a "$SUM"
for r in $(seq 1 $RUNS); do read p0 l0 <<< "$(evB "$RUN/s6_noscrub")"; read p1 l1 <<< "$(evB "$RUN/s6_scrub")"
  printf "%-5s | %-22s | %-22s\n" "$r" "$p0% / $l0%" "$p1% / $l1%" | tee -a "$SUM"; done

# ---------- C) DRAM row-miss knob (was stage7) ----------
echo "" | tee -a "$SUM"; echo "--- C) DRAM row-miss knob OFF vs ON on one fixed trace: isolates DRAM noise ---" | tee -a "$SUM"
# One channel binary; we vary the DRAM model, not the code, to isolate DRAM-only noise.
gcc -O0 -no-pie src/dramknob/main.cpp src/dramknob/sender.cpp src/dramknob/receiver.cpp src/dramknob/channel_common.cpp -o "$RUN/s7_channel"
# simC: replay the already-traced idle/active/mixed trio; $1 optionally layers on an extra
# config (force_rowmiss.ini) that forces DRAM row misses. Returns "pred_BER lat_BER".
simC(){ EXTRA=""; [ -n "$1" ] && EXTRA="--config=config/dramknob/$1"
  for nm in idle active mixed; do N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 )); "$BIN" --config="$ROOT/config/hermes_base.ini" --config="config/dramknob/ocp.ini" $EXTRA --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" > "$RUN/$nm.log" 2>&1; done
  p=$(python3 "$TOOLS/evaluate_slots.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" --observable pred 2>/dev/null|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  l=$(python3 "$TOOLS/evaluate_slots.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" --observable latency 2>/dev/null|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  echo "$p $l"; }
printf "%-5s | %-26s | %-26s\n" run "knob OFF (pred/lat)" "knob ON (pred/lat)" | tee -a "$SUM"
for r in $(seq 1 $RUNS); do
  # Trace once, then replay that identical trace both ways -- so any BER difference is
  # purely the DRAM knob, not a new trace.
  for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 250000000 -- "$RUN/s7_channel" "$s" "$PRIME" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"; done
  read p0 l0 <<< "$(simC '')"; read p1 l1 <<< "$(simC force_rowmiss.ini)"   # knob OFF vs ON
  printf "%-5s | %-26s | %-26s\n" "$r" "$p0% / $l0%" "$p1% / $l1%" | tee -a "$SUM"; done

rm -f "$RUN"/*.gz "$RUN"/*.log
printf "merged=latency_dram(s5,s6,s7)  prime=%s runs=%s  ASLR=on\n" "$PRIME" "$RUNS" > "$RUN/params.txt"
echo "[done] $RUN"
