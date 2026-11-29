#!/usr/bin/env bash
# real_channel -- merged stages 3, 8, 9: the covert channel on the REAL Hermes config.
#   A) real config (5,8,9,11,16, theta -17), priming + vary_pc + slot-selection   [was stage3]
#   B) same with feature 16 removed (5,8,9,11)                                     [was stage8]
#   C) feature-subset sweep on one trace: which features carry the channel         [was stage9]
# ASLR is ON (realistic). One combined summary.txt.
# Usage: ./run.sh [prime] [runs] [sweep_traces]   (default 16 2 1)
set -u
cd "$(dirname "$0")"; STAGE=$(basename "$(pwd)")
ROOT=$(cd ../../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# Can't trace the channel without PIN -- fail fast with a pointer to fix it.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../../tools && pwd)"
# PRIME = how many priming loads warm the predictor; TRUNS = how many fresh traces the
# feature sweep (part C) runs over. PAT is the 20-bit secret; Z/O the all-0/all-1 refs.
REPEAT=3; PRIME=${1:-16}; RUNS=${2:-2}; TRUNS=${3:-1}; PAT=10110010111001010100
Z=$(printf '0%.0s' $(seq 1 20)); O=$(printf '1%.0s' $(seq 1 20))
RUN=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$RUN"; SUM="$RUN/summary.txt"
echo "[$STAGE] run dir: $RUN  prime=$PRIME runs=$RUNS sweep_traces=$TRUNS (ASLR ON)"
# One compiled-C channel binary, reused by every variant below.
gcc -O0 -no-pie src/main.cpp src/sender.cpp src/receiver.cpp src/channel_common.cpp -o "$RUN/channel"
echo "=== real_channel (merged s3,s8,s9): real Hermes config, priming+vary_pc+slot-selection ===" | tee "$SUM"

# --- small helpers reused by all three parts ---
# ev: decode one observable (pred or latency) from the last idle/active/mixed logs.
ev(){ python3 "$TOOLS/evaluate_slots.py" "$RUN/idle.log" "$RUN/active.log" "$RUN/mixed.log" --repeat $REPEAT --secret-pattern "$PAT" --observable "$1" 2>/dev/null; }
# gen_traces: trace all three patterns (idle/active/mixed) with PRIME priming loads, trim each.
gen_traces(){ for nm in idle active mixed; do case $nm in idle) s=$Z;; active) s=$O;; mixed) s=$PAT;; esac
    rm -f "$RUN/t.raw"; "$PIN" -t "$TRACER" -o "$RUN/t.raw" -t 250000000 -- "$RUN/channel" "$s" "$PRIME" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/t.raw" "$RUN/$nm.gz" >/dev/null; rm -f "$RUN/t.raw"; done; }
# sim_all: replay those three trimmed traces through POPET using the config passed in $1.
sim_all(){ for nm in idle active mixed; do N=$(( $(zcat "$RUN/$nm.gz"|wc -c)/64 ))
    "$BIN" --config="$ROOT/config/hermes_base.ini" --config="$1" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/$nm.gz" > "$RUN/$nm.log" 2>&1; done; }
# row: decode both observables and print one table row of usable-slots/BER for pred and latency.
row(){ OP=$(ev pred); OL=$(ev latency)
  pu=$(echo "$OP"|grep -oE ': [0-9]+/60'|grep -oE '[0-9]+'|head -1); pb=$(echo "$OP"|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  lu=$(echo "$OL"|grep -oE ': [0-9]+/60'|grep -oE '[0-9]+'|head -1); lb=$(echo "$OL"|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
  printf "%-5s | %-22s | %-22s\n" "$1" "${pu:-0}/60  BER=${pb:-NA}%" "${lu:-0}/60  BER=${lb:-NA}%"; }

# ---- A) real config (was stage3) + B) no-feature16 (was stage8) ----
for variant in "A:real:config/ocp_real.ini:features 5,8,9,11,16" "B:nofeat16:config/ocp_nofeat16.ini:features 5,8,9,11 (NO feat16)"; do
  IFS=: read -r tag name cfg desc <<< "$variant"
  echo "" | tee -a "$SUM"; echo "--- $tag) $name : $desc (theta -17, prime=$PRIME) ---" | tee -a "$SUM"
  printf "%-5s | %-22s | %-22s\n" run "pred usable/BER" "latency usable/BER" | tee -a "$SUM"
  for r in $(seq 1 $RUNS); do gen_traces; sim_all "$cfg"; row "$r" | tee -a "$SUM"; done
done

# ---- C) feature-subset sweep (was stage9): hold the trace fixed, vary which perceptron
#         features are active, and see which subset still carries the secret. ----
echo "" | tee -a "$SUM"; echo "--- C) feature-subset sweep: which features carry the channel (same trace per block) ---" | tee -a "$SUM"
SUBSETS=("5,11" "5,8,9,11" "5,9,11" "5,8,11" "5,11,16" "8,9,16" "5,8,9,11,16")
# feature 9 uses a smaller 128-entry weight table; everything else gets 1024.
size_of(){ case $1 in 9) echo 128;; *) echo 1024;; esac; }
# mk_ocp: write a throwaway ocp.ini activating exactly the feature subset in $1 (theta -17).
mk_ocp(){ local feats=$1 sizes="" hashes=""; IFS=',' read -ra F <<< "$feats"; for f in "${F[@]}"; do sizes+="$(size_of $f),"; hashes+="2,"; done; sizes=${sizes%,}; hashes=${hashes%,}
  cat > "$RUN/ocp_tmp.ini" <<O
offchip_pred_type = perc
offchip_pred_mark_merged_load = false
ocp_perc_activated_features = $feats
ocp_perc_weight_array_sizes = $sizes
ocp_perc_feature_hash_types = $hashes
ocp_perc_activation_threshold = -17
ocp_perc_max_weight = 15
ocp_perc_min_weight = -16
ocp_perc_pos_weight_delta = 1
ocp_perc_neg_weight_delta = 1
ocp_perc_pos_train_thresh = 40
ocp_perc_neg_train_thresh = -35
ocp_perc_page_buf_sets = 64
ocp_perc_page_buf_assoc = 16
ocp_perc_last_n_load_pcs = 4
ocp_perc_last_n_pcs = 4
O
}
# Fresh trace per outer iteration; inner loop replays that SAME trace through each subset.
for tr in $(seq 1 $TRUNS); do
  echo "  ---- trace $tr ----" | tee -a "$SUM"; gen_traces
  printf "  %-14s | %-18s | %-18s\n" features "pred usable/BER" "lat usable/BER" | tee -a "$SUM"
  for subset in "${SUBSETS[@]}"; do mk_ocp "$subset"; sim_all "$RUN/ocp_tmp.ini"
    OP=$(ev pred); OL=$(ev latency)
    pu=$(echo "$OP"|grep -oE ': [0-9]+/60'|grep -oE '[0-9]+'|head -1); pb=$(echo "$OP"|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
    lu=$(echo "$OL"|grep -oE ': [0-9]+/60'|grep -oE '[0-9]+'|head -1); lb=$(echo "$OL"|grep -oE 'BER over decoded bits    : [0-9.]+'|grep -oE '[0-9.]+$')
    printf "  %-14s | %-18s | %-18s\n" "$subset" "${pu:-0}/60 BER=${pb:-NA}%" "${lu:-0}/60 BER=${lb:-NA}%" | tee -a "$SUM"
  done
done
rm -f "$RUN"/*.gz "$RUN"/*.log "$RUN/ocp_tmp.ini"
printf "merged=real_channel(s3,s8,s9)  prime=%s runs=%s sweep_traces=%s  ASLR=on\n" "$PRIME" "$RUNS" "$TRUNS" > "$RUN/params.txt"
echo "[done] $RUN"
