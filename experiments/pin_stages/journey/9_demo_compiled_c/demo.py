#!/usr/bin/env python3
"""
Stage 20 - end-to-end demo: try to leak a 128-bit secret through the Hermes/POPET
timing covert channel on the REAL Hermes config (features 5,8,9,11,16, theta=-17),
ASLR OFF.  This is the paper's BEST real-config operating point:

  * LATENCY ONLY.  Load latency is the only observable a real attacker has; the
    internal predictor bit is never used to decode here (it is only printed as a
    cross-check).  Every BER reported is a LATENCY bit-error rate.
  * In-band per-row calibration.  Each perceptron row carries, inside ONE
    deterministic trace, K probes after a sent 0, K after a sent 1, and K after
    the payload bit, so every row is decoded against its OWN 0/1 references
    measured in the same context.
  * Median-of-K denoising (K fresh pages per group averages out the 221/272/372
    DRAM row-buffer swing) + min-sep usable-row selection.
  * ASLR OFF (setarch -R): byte-identical trace, fully reproducible.

WHAT THIS DEMO ACTUALLY SHOWS (and why)
---------------------------------------
On the real config POPET is "fire-by-default": at theta=-17 a fresh row (sum 0)
already predicts off-chip, and priming (a cold miss + `depth` on-chip hits) CANNOT
drive a row below -17 because training saturates once the predictor is confident
on-chip (sum ~ -10 >> -17).  Consequently almost every probe fires (DDRP, ~221
cyc) regardless of the bit the sender sent.  The in-band decoder therefore reads
~1 on every usable row no matter what was transmitted.

To make that unmissable, the demo transmits four 60-bit CONTROL payloads through
the identical pipeline:  all-ones, all-zeros, a balanced pattern, and that
pattern's complement.  A genuine channel would give a low BER on all four; a
constant-1 decoder gives BER ~ (fraction of 0-bits in the payload).  The result
is the latter: all-ones -> ~0%, all-zeros -> ~100%.  The payload has essentially
no effect on the decoded bits -- so the "~28%" latency BER sometimes quoted for
this config is NOT a channel bit-error rate, it is just the 0-density of whichever
test pattern was chosen.  The real 128-bit secret therefore does NOT come back:
its 1-bits survive, its 0-bits are flipped to 1 (bit-0 false positives), and the
recovered ASCII is garbage.  This is the paper's training-saturation floor, and it
is the sense in which Hermes-as-proposed RESISTS the covert channel.

Pipeline per frame:
  main_inband_avg.cpp (gcc) -> PIN(setarch -R) -> trim_trace -> ChampSim(real cfg)
  -> parse [PERC_LOG] latency -> in-band median decode (= tools/evaluate_inband_avg.py)
"""
import os, re, subprocess, statistics
from concurrent.futures import ProcessPoolExecutor

# --- Paths and tunables -------------------------------------------------------
# Locate the repo, the PIN binary, the champsim_tracer, and the built ChampSim
# binary. Most knobs are env-overridable so the demo can be swept without edits.
HERE = os.path.dirname(os.path.abspath(__file__))
# repo root is four levels up (journey/<stage> sits two deep under pin_stages)
ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
PIN  = os.environ.get("PIN", "/home/abhimanyukoushik/pin-3.28-98749-g6643ecee5-gcc-linux/pin")
TRACER = f"{ROOT}/tracer/obj-intel64/champsim_tracer.so"
BIN  = f"{ROOT}/bin/glc-perceptron-no-no-no-no-lru-1core-1ch"
TOOLS = os.path.abspath(os.path.join(HERE, "../../tools"))
ARCH = os.uname().machine
SECRET = "HermesLeak2026!!"                 # 16 bytes = 128 bits
K      = int(os.environ.get("K", "3"))      # probes per (0/1/payload) group
DEPTH  = int(os.environ.get("DEPTH", "16")) # prime depth
SEP    = float(os.environ.get("MIN_SEP", "30"))  # min 0/1 latency separation (cyc) to call a row usable
ROWS   = 60                                 # perceptron rows (= bits) carried per frame
SETTLE = int(os.environ.get("SETTLE", "600"))        # > DRAM latency so a sent miss resolves before the probe
PRIME_SETTLE = int(os.environ.get("PRIME_SETTLE", "150"))
WORKERS = int(os.environ.get("WORKERS", "4"))
RUNDIR = os.path.join(HERE, "results", "run_" + subprocess.check_output(["date","+%Y%m%d-%H%M%S"]).decode().strip())
os.makedirs(RUNDIR, exist_ok=True)
IB = os.path.join(RUNDIR, "ib")
# probe records only (addr in the 0x1xxxxxxx PROBE_BASE region); we decode LATENCY.
PROBE_RE = re.compile(r"\[PERC_LOG\].*?addr=(0x1[0-9a-fA-F]+)\s+sum=(-?[\d.]+).*?pred=(\d+).*?latency=(\d+)")

# Thin wrapper to run a shell command quietly and blow up on failure.
def sh(cmd, cwd=None): subprocess.run(cmd, shell=True, check=True, cwd=cwd,
                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

# Compile the sender/receiver C++ (-O0 -no-pie so the fixed-region layout holds);
# SETTLE/PRIME_SETTLE are baked in as macros so timing is deterministic.
def build():
    sh(f'gcc -O0 -no-pie -DSETTLE={SETTLE} -DPRIME_SETTLE={PRIME_SETTLE} '
       f'"{HERE}/src/main_inband_avg.cpp" "{HERE}/src/channel_common.cpp" -o "{IB}"')

def decode_latency(lat):
    """In-band median-of-K LATENCY decode -> per-row (usable, bit). Identical to
    tools/evaluate_inband_avg.py: each row = [K send-0][K send-1][K payload]."""
    # Each row is 3*K probes; decode it entirely against its own in-row references,
    # exactly like tools/evaluate_inband_avg.py does.
    per = 3 * K; nrows = len(lat) // per; out = {}
    for r in range(nrows):
        b = r * per
        m0 = statistics.median(lat[b:b+K])          # this row's "sent 0" reference
        m1 = statistics.median(lat[b+K:b+2*K])      # this row's "sent 1" reference
        mp = statistics.median(lat[b+2*K:b+3*K])     # the payload probe
        usable = abs(m1 - m0) >= SEP                 # row responds to 0 vs 1 at calibration time
        boundary, hi = (m0 + m1) / 2.0, (m1 > m0)
        out[r] = (usable, 1 if (mp >= boundary) == hi else 0)
    return out

def run_frame(secret60, tag):
    """One self-calibrated frame (ASLR off, deterministic). Returns {row:(usable,bit)}
    decoded from LATENCY."""
    raw, gz, log = f"{RUNDIR}/_{tag}.raw", f"{RUNDIR}/_{tag}.gz", f"{RUNDIR}/_{tag}.log"
    for f in (raw, gz, log):
        if os.path.exists(f): os.remove(f)
    # The actual pipeline: trace the sender under PIN (ASLR off via setarch -R for a
    # byte-identical trace), trim+gzip it, then measure how many records survive.
    sh(f'setarch {ARCH} -R "{PIN}" -t "{TRACER}" -o "{raw}" -t 250000000 -- "{IB}" "{secret60}" {K} {DEPTH}')
    sh(f'python3 "{TOOLS}/trim_trace.py" "{raw}" "{gz}"')
    n = int(subprocess.check_output(f'zcat "{gz}" | wc -c', shell=True)) // 64
    rel = os.path.relpath(gz, HERE)   # relative+space-free: ChampSim opens the trace via gzip and
                                      # tokenizes the path (needs >=3 "/.-"-separated fields; the
                                      # results/run_<ts>/ path provides them -- a bare name segfaults)
    # Replay the trace through ChampSim with the real Hermes config + DDRP on, then
    # harvest just the probe latencies from the [PERC_LOG] lines it prints.
    sh(f'"{BIN}" --config="{ROOT}/config/hermes_base.ini" --config="config/ocp.ini" '
       f'--warmup_instructions=0 --simulation_instructions={n} -traces "{rel}" > "{log}" 2>&1', cwd=HERE)
    lat = [int(m.group(4)) for m in (PROBE_RE.search(l) for l in open(log, errors="ignore")) if m]
    for f in (raw, gz, log):
        if os.path.exists(f): os.remove(f)
    return decode_latency(lat)

# ProcessPoolExecutor entry point: one frame per worker so frames run in parallel.
def _worker(arg):
    kind, idx, secret60 = arg
    return kind, idx, run_frame(secret60, f"{kind}{idx}")

def latency_ber(dmap, sent):
    """LATENCY BER over the usable (decoded) rows of one frame, + per-symbol tally."""
    # Compare each decoded usable row against the bit we actually sent; sym also
    # splits the hit count by symbol so we can see bit-0 vs bit-1 recovery rates.
    dec = err = 0; sym = {"0": [0, 0], "1": [0, 0]}
    for i, ch in enumerate(sent):
        usable, bit = dmap.get(i, (False, 0))
        if not usable: continue
        dec += 1; err += (str(bit) != ch)
        sym[ch][0] += (str(bit) == ch); sym[ch][1] += 1
    return dec, err, sym

def main():
    import time; t0 = time.time()
    # Turn the ASCII secret into a 128-bit string, then build the sender once.
    msg = "".join(f"{ord(c):08b}" for c in SECRET)       # 128 bits
    assert len(msg) == 128
    build()

    # Chop the 128 payload bits into ROWS-sized frames, plus four control payloads
    # whose job is to prove the decoder ignores the payload (see module docstring).
    frames = [(msg[i:i+ROWS] + "0"*ROWS)[:ROWS] for i in range(0, 128, ROWS)]  # 60,60,8(+pad)
    pat = "101100101110010101001011001011100101010010110010111001010100"       # balanced control
    controls = {"all-ones": "1"*ROWS, "all-zeros": "0"*ROWS,
                "pattern": pat, "complement": pat.translate(str.maketrans("01", "10"))}

    print(f"[demo] REAL Hermes config (5,8,9,11,16, theta=-17) | LATENCY BER only | ASLR OFF")
    print(f"[demo] K={K} depth={DEPTH} min_sep={SEP:.0f} settle={SETTLE} | in-band median-of-{K}")
    print(f"[demo] goal: leak the 128-bit secret {SECRET!r} over {len(frames)} frames of {ROWS} rows\n")

    # Queue every payload frame and every control, run them across the worker pool,
    # and collect each one's {row -> (usable, bit)} decode map keyed by (kind, idx).
    jobs  = [("f", i, s) for i, s in enumerate(frames)]
    jobs += [("c", name, s) for name, s in controls.items()]
    res = {}
    with ProcessPoolExecutor(max_workers=WORKERS) as ex:
        for kind, idx, dmap in ex.map(_worker, jobs):
            res[(kind, idx)] = dmap

    # ---- payload = the real secret, one bit per row ----
    dec_t = err_t = 0; sym_t = {"0": [0, 0], "1": [0, 0]}
    rbits = []
    for i, chunk in enumerate(frames):
        dmap = res[("f", i)]
        got = []
        for j, ch in enumerate(chunk):
            usable, bit = dmap.get(j, (False, 0))
            got.append(str(bit) if usable else ".")
            rbits.append(str(bit) if usable else "?")
        d, e, s = latency_ber(dmap, chunk)
        dec_t += d; err_t += e
        for k in "01":
            sym_t[k][0] += s[k][0]; sym_t[k][1] += s[k][1]
        print(f"  frame {i}: sent {chunk}")
        print(f"           got  {''.join(got)}   ({d-e}/{d} usable-row bits correct, {len(chunk)-d} erased)")

    # Reassemble the recovered bitstream into ASCII (erased/garbage bytes -> '.').
    rstr = "".join(rbits)[:128]
    def byte_ascii(bs):
        if "?" in bs: return "."
        c = int(bs, 2); return chr(c) if 32 <= c < 127 else "."
    rascii = "".join(byte_ascii(rstr[i:i+8]) for i in range(0, 128, 8))
    ber = (err_t/dec_t*100.0) if dec_t else float("nan")

    print("\n" + "=" * 70)
    print(f"SENT      : {SECRET}")
    print(f"RECOVERED : {rascii}   (erased/incomplete bytes shown as .)")
    print("-" * 70)
    print(f"Decoded (usable) bits        : {dec_t}/128   erased: {128-dec_t}")
    print(f"LATENCY BER over decoded bits : {ber:.1f}%   ({err_t}/{dec_t} wrong)")
    b1 = sym_t["1"]; b0 = sym_t["0"]
    print(f"  per-symbol:  bit-1 recovered {b1[0]}/{b1[1]} ({100*b1[0]/b1[1] if b1[1] else 0:.0f}%)"
          f"   bit-0 recovered {b0[0]}/{b0[1]} ({100*b0[0]/b0[1] if b0[1] else 0:.0f}%)")
    print("-" * 70)
    print("PAYLOAD CONTROLS (same pipeline, only the transmitted bits change):")
    print(f"  {'payload':<12} {'0-density':>9} {'latency BER':>12}   expect if channel real: BER~0 for all")
    for name, s in controls.items():
        d, e, _ = latency_ber(res[("c", name)], s)
        zden = 100*s.count("0")/len(s)
        print(f"  {name:<12} {zden:>8.0f}% {('%.1f%%'%(100*e/d if d else float('nan'))):>12}   ({e}/{d} wrong)")
    print("-" * 70)
    print("VERDICT: latency BER tracks the payload's 0-density (all-ones~0%, all-zeros~100%),")
    print("  so the decoder emits ~1 regardless of the bit sent. The real secret's 1-bits")
    print("  survive and its 0-bits flip to 1 (bit-0 false positives). The channel does NOT")
    print("  transmit arbitrary data on Hermes-as-proposed: priming cannot push a row below")
    print("  theta=-17 (training saturation), so every probe fires. This IS the floor.")
    print(f"wall time : {time.time()-t0:.0f} s")
    print("=" * 70)

    # Persist the headline numbers (secret, recovered ASCII, BER, control BERs) so
    # the run is reproducible after the raw/gz/log scratch files have been deleted.
    with open(os.path.join(RUNDIR, "summary.txt"), "w") as f:
        f.write(f"real config (5,8,9,11,16, theta=-17) | LATENCY | ASLR off | K={K} depth={DEPTH} min_sep={SEP:.0f}\n")
        f.write(f"secret={SECRET!r}\nrecovered_ascii={rascii}\n")
        f.write(f"decoded={dec_t}/128 latency_BER={ber:.1f}% bit1={b1[0]}/{b1[1]} bit0={b0[0]}/{b0[1]}\n")
        for name, s in controls.items():
            d, e, _ = latency_ber(res[("c", name)], s)
            f.write(f"control {name}: 0-density={100*s.count('0')/len(s):.0f}% latency_BER={100*e/d if d else float('nan'):.1f}% ({e}/{d})\n")
    print(f"[demo] summary -> {os.path.join(RUNDIR, 'summary.txt')}")

if __name__ == "__main__":
    main()
