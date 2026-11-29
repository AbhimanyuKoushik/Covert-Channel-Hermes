#!/usr/bin/env bash
# Stage 10 - Memory footprint of the attack, and its behaviour with other cores.
# ---------------------------------------------------------------------------
# PART 1 (footprint): trace ONE real-config attack run and measure exactly how
#   many cache lines / pages the sender+receiver actually touch. A covert channel
#   is stealthy only if this active working set is tiny.
# PART 2 (multi-core): the Hermes/POPET predictor is instantiated PER CORE
#   (ooo_cpu[cpu].offchip_pred), so the predictor channel is intra-core: sender
#   and receiver must time-share ONE core (which is exactly what the channel
#   does). We therefore test the realistic multi-core question -- a NOISY
#   NEIGHBER on another core -- by running the channel on core 0 while core 1 runs
#   (a) a near-idle "quiet" workload, then (b) a DRAM-streaming "noisy" workload.
#   POPET being per-core, the predictor bit should be immune to the neighbor; the
#   latency bit shares DRAM, so it should degrade under the noisy neighbor.
#
# 2-core logs are pre-filtered to cpu=0 (the channel core) before evaluation, so
# core-1 traffic can never be mistaken for a core-0 probe.
# Usage: ./run.sh [prime_count] [runs]   (default 16, 3)
set -eu
cd "$(dirname "$0")"; STAGE=$(basename "$(pwd)")
ROOT=$(cd ../../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# PIN is required to trace both the channel and the neighbour workloads -- stop if absent.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
# BIN1 = single-core (solo) ChampSim; BIN2 = the 2-core build used for the neighbour runs.
BIN1="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
BIN2="$ROOT/bin/glc-perceptron-no-no-no-no-lru-2core-1ch"
TOOLS="$(cd ../../tools && pwd)"
REPEAT=3; PRIME=${1:-16}; RUNS=${2:-3}; PAT=10110010111001010100
Z=$(printf '0%.0s' $(seq 1 20)); O=$(printf '1%.0s' $(seq 1 20))
RUN=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$RUN"
echo "[$STAGE] run dir: $RUN  prime=$PRIME  (ASLR on, $RUNS runs)"

# Part 2 can't run without the 2-core ChampSim build; tell the user exactly how to make it.
if ! [ -x "$BIN2" ]; then
  echo "[$STAGE] need the 2-core binary: $BIN2"
  echo "         build it from the repo root with:  ./build_champsim.sh glc no no no lru 2 1 0"
  exit 1
fi

# ---- build channel + the two neighbour workloads ----
gcc -O0 -no-pie src/main.cpp src/sender.cpp src/receiver.cpp src/channel_common.cpp -o "$RUN/channel"
gcc -O0 -no-pie neighbor/quiet.c -o "$RUN/quiet"
gcc -O0 -no-pie neighbor/noisy.c -o "$RUN/noisy"

# ---- neighbour traces (ChampSim reopens a trace at EOF, so short is fine) ----
for nb in quiet noisy; do
  rm -f "$RUN/$nb.raw"; "$PIN" -t "$TRACER" -o "$RUN/$nb.raw" -t 4000000 -- "$RUN/$nb" >/dev/null 2>&1
  gzip -c "$RUN/$nb.raw" > "$RUN/$nb.gz"; rm -f "$RUN/$nb.raw"
done

# ============ PART 1 : memory footprint ============
rm -f "$RUN/fp.raw"; "$PIN" -t "$TRACER" -o "$RUN/fp.raw" -t 250000000 -- "$RUN/channel" "$O" "$PRIME" >/dev/null 2>&1
python3 "$TOOLS/trim_trace.py" "$RUN/fp.raw" "$RUN/fp.gz" >/dev/null; rm -f "$RUN/fp.raw"
{ echo "===== PART 1 : memory footprint of ONE attack run (active pattern) ====="
  python3 "$TOOLS/measure_footprint.py" "$RUN/fp.gz"; } | tee "$RUN/footprint.txt"

# ============ PART 2 : multi-core behaviour ============
: > "$RUN/summary.txt"
echo "ASLR on. Real config (5,8,9,11,16, theta -17). prime=$PRIME. $RUNS runs." | tee -a "$RUN/summary.txt"
echo "Channel on core 0; core 1 = {none, quiet, noisy}. POPET is per-core." | tee -a "$RUN/summary.txt"
printf "%-5s | %-20s | %-20s | %-20s\n" run "1-core (pred/lat)" "+quiet nb (pred/lat)" "+noisy nb (pred/lat)" | tee -a "$RUN/summary.txt"

# ber: decode one observable from a pre-filtered idle/active/mixed log trio -> BER (or NA).
ber(){  # idle active mixed observable  -> BER string (or NA)
  v=$(python3 "$TOOLS/evaluate_slots.py" "$1" "$2" "$3" --repeat $REPEAT --secret-pattern "$PAT" --observable "$4" 2>/dev/null \
      | grep -oE 'BER over decoded bits    : [0-9.]+' | grep -oE '[0-9.]+$'); echo "${v:-NA}"
}

for r in $(seq 1 $RUNS); do
  # one channel realization (idle / active / mixed) on core 0 -- reused across all three
  # neighbour conditions so the only thing changing is who is running on core 1.
  for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 250000000 -- "$RUN/channel" "$s" "$PRIME" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"
  done
  # three neighbour conditions; solo uses the 1-core binary, quiet/noisy pair the channel
  # trace with the neighbour trace on the 2-core binary. Keep only cpu=0 (channel) lines.
  for cond in solo quiet noisy; do
    for nm in idle active mixed; do
      N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 ))
      if [ "$cond" = solo ]; then
        "$BIN1" --config="$ROOT/config/hermes_base.ini" --config=config/ocp.ini --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" 2>&1
      else
        "$BIN2" --config="$ROOT/config/hermes_base.ini" --config=config/ocp.ini --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" "$RUN/$cond.gz" 2>&1
      fi | grep 'cpu=0' > "$RUN/${cond}_$nm.log" || true
    done
  done
  # pred/lat BER for each neighbour condition. Expect pred to stay flat (POPET is per-core)
  # and lat to worsen under the noisy neighbour (shared DRAM).
  ps=$(ber "$RUN/solo_idle.log"  "$RUN/solo_active.log"  "$RUN/solo_mixed.log"  pred)
  ls=$(ber "$RUN/solo_idle.log"  "$RUN/solo_active.log"  "$RUN/solo_mixed.log"  latency)
  pq=$(ber "$RUN/quiet_idle.log" "$RUN/quiet_active.log" "$RUN/quiet_mixed.log" pred)
  lq=$(ber "$RUN/quiet_idle.log" "$RUN/quiet_active.log" "$RUN/quiet_mixed.log" latency)
  pn=$(ber "$RUN/noisy_idle.log" "$RUN/noisy_active.log" "$RUN/noisy_mixed.log" pred)
  ln=$(ber "$RUN/noisy_idle.log" "$RUN/noisy_active.log" "$RUN/noisy_mixed.log" latency)
  printf "%-5s | %-20s | %-20s | %-20s\n" "$r" "$ps% / $ls%" "$pq% / $lq%" "$pn% / $ln%" | tee -a "$RUN/summary.txt"
done

rm -f "$RUN"/*.gz "$RUN"/*.log "$RUN/quiet" "$RUN/noisy"
cp config/ocp.ini "$RUN/ocp.ini"
printf "stage=%s features=5,8,9,11,16 theta=-17 prime=%s ASLR=on runs=%s neighbor=quiet,noisy POPET=per-core\n" "$STAGE" "$PRIME" "$RUNS" > "$RUN/params.txt"
echo "[done] $RUN  (footprint.txt + summary.txt)"
