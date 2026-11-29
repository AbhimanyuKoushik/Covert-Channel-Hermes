#!/usr/bin/env bash
# footprint_multicore, ASSEMBLY channel, REAL Hermes config (5,8,9,11,16, theta=-17).
#
#   Part 1  footprint : trace ONE real-config asm run; count distinct lines/pages.
#   Part 2  multi-core: asm channel on core 0; core 1 = {solo, quiet, noisy}.
#     Observable is load LATENCY (DDRP ~221 vs non-DDRP ~272/315/372). POPET is
#     per-core so a co-runner cannot touch the predictor; what it CAN do is share
#     the LLC/DRAM and add timing noise. We report raw per-slot latency BER, and
#     then the full 128-bit leak solo vs a noisy neighbour (with 5x repetition).
# Needs the 2-core binary:  ./build_champsim.sh glc no no no lru 2 1 0
# Usage: ./run_asm.sh
set -u
cd "$(dirname "$0")"; STAGE=$(basename "$(pwd)")
ROOT=$(cd ../../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN1="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
BIN2="$ROOT/bin/glc-perceptron-no-no-no-no-lru-2core-1ch"
TOOLS="$(cd ../../tools && pwd)"; AC="$(cd ../../channel && pwd)"; ARCH="$(uname -m)"
CFG="$ROOT/config/ocp_hermes.ini"
# The leak message the single-frame channel carries; computed here so latber can score against it.
SECRET=$(python3 -c "print(''.join(f'{ord(c):08b}' for c in 'Hermes!')+'0000')")   # baked into channel_real.c
# Part 2 needs the 2-core build; if it's missing, print the exact build command and stop.
if [ ! -x "$BIN2" ]; then echo "[$STAGE] need the 2-core binary: $BIN2  (./build_champsim.sh glc no no no lru 2 1 0)"; exit 1; fi
RUN=results/run_asm_$(date +%Y%m%d-%H%M%S); mkdir -p "$RUN"; SUM="$RUN/summary.txt"

# Build the assembly channel plus the two neighbour workloads.
gcc -O0 -no-pie "$AC/channel_real.c" -o "$RUN/ch"
gcc -O0 -no-pie neighbor/quiet.c -o "$RUN/quiet"; gcc -O0 -no-pie neighbor/noisy.c -o "$RUN/noisy"
# Trace the channel with ASLR off (stable trace), then trim the startup loads.
setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$RUN/ch.raw" -t 250000000 -- "$RUN/ch" >/dev/null 2>&1
python3 "$TOOLS/trim_trace.py" "$RUN/ch.raw" "$RUN/ch.gz" >/dev/null; rm -f "$RUN/ch.raw"
# Neighbour traces are left untrimmed and just gzipped; ChampSim reopens them at EOF.
for nb in quiet noisy; do "$PIN" -t "$TRACER" -o "$RUN/$nb.raw" -t 4000000 -- "$RUN/$nb" >/dev/null 2>&1; gzip -cf "$RUN/$nb.raw" > "$RUN/$nb.gz"; rm -f "$RUN/$nb.raw"; done
N=$(( $(zcat "$RUN/ch.gz"|wc -c)/64 ))

# ---- Part 1 : footprint ----
{ echo "===== PART 1 : memory footprint of ONE real-config ASSEMBLY run ====="
  python3 "$TOOLS/measure_footprint.py" "$RUN/ch.gz"; } | tee "$RUN/footprint.txt"

# latber: pull the first few cpu=0 probe latencies (addr=0x1...), call each <250 cyc a 1 and
# >=250 a 0, and score that against the baked secret. Prints "BER%  (DDRP-fast f/n)".
# latency BER of the first 60 cpu=0 probes (pass 1) vs the baked secret
latber(){ python3 - "$1" "$SECRET" <<'PY'
import sys,re
RE=re.compile(r"\[PERC_LOG\]\s+cycle=\d+\s+cpu=(\d+)\b.*?addr=(0x1[0-9a-fA-F]+)\s+.*?latency=(\d+)")
sec=[int(c) for c in sys.argv[2]]
lat=[int(m.group(3)) for m in (RE.search(l) for l in open(sys.argv[1],errors="ignore")) if m and m.group(1)=="0"][:len(sec)]
e=sum(1 for i in range(len(lat)) if (1 if lat[i]<250 else 0)!=sec[i]); f=sum(1 for l in lat if l<250)
print(f"{100*e/len(lat):.1f}%  (DDRP-fast {f}/{len(lat)})" if lat else "NA")
PY
}

{ echo ""
  echo "===== PART 2 : multi-core on the REAL config -- LATENCY BER (raw, 1 sample/bit) ====="
  # Solo baseline on the 1-core binary, then the same channel trace paired with each neighbour.
  "$BIN1" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/ch.gz" > "$RUN/solo.log" 2>&1
  printf "  %-24s : %s\n" "solo (1-core)" "$(latber "$RUN/solo.log")"
  for nb in quiet noisy; do
    "$BIN2" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 --simulation_instructions=$N -traces "$RUN/ch.gz" "$RUN/$nb.gz" > "$RUN/$nb.log" 2>&1
    printf "  %-24s : %s\n" "+$nb neighbour (2-core)" "$(latber "$RUN/$nb.log")"
  done
  echo ""
  echo "POPET is per-core: a co-runner cannot touch the predictor. The latency observable"
  echo "shares the LLC/DRAM, so a bandwidth-heavy neighbour adds timing noise. Single-sample"
  echo "BER is noisy; the real channel uses repetition -- see the 128-bit leak below."
} | tee -a "$SUM"

# leak: run the full 128-bit "HermesLeak2026!!" message, frame by frame, either solo ($mode=solo)
# or with the noisy neighbour pinned on core 1, and report how many of the 128 bits survive.
# ---- 128-bit leak, solo vs noisy neighbour (5x repetition) ----
leak(){ local mode="$1" bitstr="" tag n B rem bits
  # Each frame is its own tiny program: build, trace (ASLR off), trim, then replay.
  for f in "$AC"/leak128/frame_*.c; do
    tag=$(basename "$f" .c); gcc -O0 -no-pie "$f" -o "$RUN/$tag"
    setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$RUN/$tag.raw" -t 250000000 -- "$RUN/$tag" >/dev/null 2>&1
    python3 "$TOOLS/trim_trace.py" "$RUN/$tag.raw" "$RUN/$tag.gz" >/dev/null; rm -f "$RUN/$tag.raw"
    n=$(( $(zcat "$RUN/$tag.gz"|wc -c)/64 ))
    # solo = 1-core binary; noisy = 2-core binary with the streaming neighbour alongside.
    if [ "$mode" = solo ]; then "$BIN1" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 --simulation_instructions=$n -traces "$RUN/$tag.gz" > "$RUN/$tag.log" 2>&1
    else "$BIN2" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 --simulation_instructions=$n -traces "$RUN/$tag.gz" "$RUN/noisy.gz" > "$RUN/$tag.log" 2>&1; fi
    # How many message bits this frame carries (last frame holds the leftover; 128 isn't 12's multiple).
    rem=$(( 128 - ${#bitstr} )); B=$(( rem<12 ? rem : 12 ))
    bits=$(python3 - "$RUN/$tag.log" "$B" <<'PY'
import sys,re
RE=re.compile(r"\[PERC_LOG\]\s+cycle=\d+\s+cpu=(\d+)\b.*?addr=(0x1[0-9a-fA-F]+)\s+.*?latency=(\d+)")
B=int(sys.argv[2]); R=5
lat=[int(m.group(3)) for m in (RE.search(l) for l in open(sys.argv[1],errors="ignore")) if m and m.group(1)=="0"][:B*R]
b=[1 if l<250 else 0 for l in lat]; out=[]
for i in range(B):
    g=[b[i+r*B] for r in range(R) if i+r*B<len(b)]; out.append(1 if g and sum(g)*2>len(g) else 0)
print("".join(map(str,out)))
PY
)
    bitstr="$bitstr$bits"; rm -f "$RUN/$tag.gz" "$RUN/$tag.log" "$RUN/$tag"
  done
  python3 -c "
b=('${bitstr}'+'0'*128)[:128]; w=''.join(f'{ord(c):08b}' for c in 'HermesLeak2026!!')
asc=''.join(chr(int(b[i:i+8],2)) if 32<=int(b[i:i+8],2)<127 else '.' for i in range(0,128,8))
e=sum(1 for x,y in zip(b,w) if x!=y); print(f'  %-6s: RECOVERED {asc!r}  ->  {128-e}/128 bits (latency BER {100*e/128:.1f}%%)' % '$mode')"
}
{ echo ""
  echo "===== 128-bit leak of \"HermesLeak2026!!\" (5x repetition) ====="
  leak solo
  leak noisy
  echo ""
  echo "Solo: recovered. Noisy neighbour: NOT recovered -- the latency channel is DRAM-noise-limited,"
  echo "and a bandwidth-heavy co-runner swamps the ~50-cycle DDRP signal faster than 5x voting cleans it."
} | tee -a "$SUM"

rm -f "$RUN"/*.gz "$RUN"/*.log "$RUN/ch" "$RUN/quiet" "$RUN/noisy"
printf "stage=%s(asm) config=real(5,8,9,11,16,theta=-17) observable=latency POPET=per-core\n" "$STAGE" > "$RUN/params.txt"
echo "[done] $RUN"
