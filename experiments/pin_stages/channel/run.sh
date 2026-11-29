#!/usr/bin/env bash
# Run ONE committed channel program end to end and decode it. Handy for poking at a
# single frame instead of the full 128-bit leak. You hand it the source and the POPET
# config to use; nothing is generated here, the .c is already written.
#
#   ./run.sh channel_real.c  "$(cd ../../.. && pwd)/config/ocp_hermes.ini"   # real config
#   ./run.sh channel_clean.c ../journey/1_clean_channel/config/ocp.ini       # reduced config
set -u
cd "$(dirname "$0")"

# Which source, which config, and (optionally) the secret bits to score against.
# channel_real.c / channel_clean.c both carry the baked secret "Hermes!" (56 bits + pad).
SRC="${1:-channel_real.c}"; CFG="${2:?usage: run.sh <source.c> <ocp.ini> [secret-bits]}"
SEC="${3:-010010000110010101110010011011010110010101110011001000010000}"   # "Hermes!" + pad

ROOT=$(cd ../../.. && pwd)
PIN=${PIN:-/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin}
# Bail now if PIN is missing -- we cannot produce a trace without it.
[ -x "$PIN" ] || { echo "ERROR: Intel PIN not found at '$PIN'. Run: export PIN=/path/to/pin  (the pin launcher)." >&2; exit 1; }
# Tracer tool, POPET ChampSim binary, decode tools, and a fresh timestamped out dir.
TRACER="$ROOT/tracer/obj-intel64/champsim_tracer.so"
BIN="$ROOT/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS="$(cd ../tools && pwd)"; ARCH="$(uname -m)"
D=results/run_$(date +%Y%m%d-%H%M%S); mkdir -p "$D"; b=$(basename "$SRC" .c)

# Compile, capture the exact load stream with PIN (ASLR off for a stable trace),
# drop the startup noise, then replay through POPET.
gcc -O0 -no-pie "$SRC" -o "$D/$b"
setarch "$ARCH" -R "$PIN" -t "$TRACER" -o "$D/t.raw" -t 250000000 -- "$D/$b" >/dev/null 2>&1
python3 "$TOOLS/trim_trace.py" "$D/t.raw" "$D/t.gz" >/dev/null; rm -f "$D/t.raw"
n=$(( $(zcat "$D/t.gz"|wc -c)/64 ))
"$BIN" --config="$ROOT/config/hermes_base.ini" --config="$CFG" --warmup_instructions=0 \
       --simulation_instructions=$n -traces "$D/t.gz" > "$D/sim.log" 2>&1

# Score the decoded bits against the baked secret, then show what the first 7 bytes
# spell ("Hermes!" if it came through clean).
echo "source=$SRC config=$(basename "$CFG")"
python3 decode.py "$D/sim.log" --secret "$SEC"
python3 decode.py "$D/sim.log" | head -c 56 | python3 -c "import sys;b=sys.stdin.read();print('ascii:', ''.join(chr(int(b[i:i+8],2)) if len(b[i:i+8])==8 and 32<=int(b[i:i+8],2)<127 else '.' for i in range(0,56,8)))"
rm -f "$D/t.gz" "$D/sim.log" "$D/$b"
