#!/usr/bin/env bash
# Leak the 128-bit secret "HermesLeak2026!!" straight out of Hermes's POPET
# predictor, using nothing but the committed assembly channel. Run it and it prints
# the secret back. This is the real upstream Hermes config (features 5,8,9,11,16,
# threshold -17), so it is the headline result.
set -u
cd "$(dirname "$0")"

# We need Intel PIN to turn each little C program into a ChampSim trace.
ROOT=$(cd ../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# Nothing downstream works without the PIN launcher, so fail loud and early here
# rather than dying with a confusing error halfway through the first frame.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
# The rest of the toolchain: the PIN tracer tool, the ChampSim binary with POPET,
# the shared Python decode tools, and the config files.
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../tools && pwd)"
CFG="$ROOT/config/ocp_hermes.ini"          # the genuine upstream Hermes config
ARCH="$(uname -m)"

# The 128 secret bits do not go out in one shot. We send them as a handful of
# "frames": each frame carries BPF message bits, and every bit is repeated R times
# (interleaved) so one noisy copy gets out-voted. 11 frames cover all 128 bits.
R=5; BPF=12
D=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$D"

bitstr=""
for f in leak128/frame_*.c; do
  tag=$(basename "$f" .c)
  # Build this frame, then record exactly which loads it issues. setarch -R turns
  # ASLR off so the trace is byte-identical every run; trim_trace drops the libc
  # startup loads so only the channel's own loads remain.
  gcc -O0 -no-pie "$f" -o "$D/$tag"
  setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$D/$tag.raw" -t 250000000 -- "$D/$tag" >/dev/null 2>&1
  python3 "$TOOLS/trim_trace.py" "$D/$tag.raw" "$D/$tag.gz" >/dev/null; rm -f "$D/$tag.raw"

  # Replay it through the POPET model. Every probe load's latency lands in the log.
  n=$(( $(zcat "$D/$tag.gz"|wc -c)/64 ))
  "$BIN" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 \
         --simulation_instructions=$n -traces "$D/$tag.gz" > "$D/$tag.log" 2>&1

  # Decode this frame: a fast probe (<250 cyc, DDRP fired) is a 1, a slow one is a 0,
  # majority-voted over the R interleaved copies. The final frame carries the leftover
  # bits (128 is not a clean multiple of 12).
  rem=$(( 128 - ${#bitstr} )); B=$(( rem<BPF ? rem : BPF ))
  bits=$(python3 decode.py "$D/$tag.log" --majority "$B" "$R" --interleave)
  bitstr="$bitstr$bits"
  rm -f "$D/$tag.gz" "$D/$tag.log" "$D/$tag"
done

# Stitch the frames back into 128 bits, render them as text, and score against the
# secret we actually sent.
bitstr=${bitstr:0:128}
ascii=$(python3 -c "b='$bitstr';print(''.join(chr(int(b[i:i+8],2)) if 32<=int(b[i:i+8],2)<127 else '.' for i in range(0,128,8)))")
want="HermesLeak2026!!"; wbits=$(python3 -c "print(''.join(f'{ord(c):08b}' for c in '$want'))")
err=$(python3 -c "a='$bitstr';b='$wbits';print(sum(1 for x,y in zip(a,b) if x!=y))")
{ echo "config=ocp_hermes (5,8,9,11,16, theta=-17) | ASLR off | assembly channel | repeat=$R interleaved"
  echo "SENT     : $want"
  echo "RECOVERED: $ascii"
  echo "bits=$((128-err))/128 correct, latency BER $(python3 -c "print(f'{100*$err/128:.1f}')")%"; } | tee "$D/summary.txt"
