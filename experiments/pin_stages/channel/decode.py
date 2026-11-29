#!/usr/bin/env python3
"""
decode.py -- read a ChampSim [PERC_LOG] log and turn the probe latencies back into
bits. This is analysis only: it never generates any assembly, it just reads what the
committed channel (.c/.s in this folder) already produced.

The idea is simple. Every probe is a load into the PROBE region (its address starts
0x1...), and its latency tells us whether DDRP fired: under 250 cycles means the
prefetch fired (bit 1), anything slower means it did not (bit 0).

Two ways to call it:
  decode.py LOG --secret BITS                   -> latency BER vs BITS (one slot per bit)
  decode.py LOG --majority B R [--interleave]   -> B message bits, each a majority of R copies
"""
import argparse, re, sys

# Pull (probe address, latency) out of each [PERC_LOG] line whose address is in the
# PROBE region (0x1...). Those are the only loads we actually time.
PROBE_RE = re.compile(r"\[PERC_LOG\].*?addr=(0x1[0-9a-fA-F]+)\s+.*?latency=(\d+)")

def latencies(path):
    # Walk every line of the log, keep the ones that match a probe load, and pull
    # out just the latency number (group 2). Non-probe lines simply don't match.
    return [int(m.group(2)) for m in (PROBE_RE.search(l) for l in open(path, errors="ignore")) if m]

def main():
    # Command-line surface: the log to read, plus one of two decode modes
    # (--secret for BER scoring, --majority for repeat-coded message recovery).
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--secret")
    ap.add_argument("--majority", nargs=2, type=int, metavar=("B", "R"))
    ap.add_argument("--interleave", action="store_true")
    a = ap.parse_args()

    # The one decision in the whole decoder: fast probe -> 1, slow probe -> 0.
    lat = latencies(a.log)
    bits = [1 if l < 250 else 0 for l in lat]

    # --majority: each message bit was sent R times, so gather its copies and vote.
    # Interleaved means a bit's copies are spread out (slots i, i+B, i+2B, ...), which
    # keeps a burst of noise from wiping out any single bit.
    if a.majority:
        B, R = a.majority
        out = []
        for i in range(B):
            idx = [i + r*B for r in range(R)] if a.interleave else [i*R + r for r in range(R)]
            g = [bits[j] for j in idx if j < len(bits)]
            out.append(1 if g and sum(g)*2 > len(g) else 0)
        print("".join(map(str, out)))
        return

    # --secret: we know what was sent, so just count how often we got it wrong.
    if a.secret:
        sec = [int(c) for c in a.secret if c in "01"]
        n = min(len(bits), len(sec))
        e = sum(1 for i in range(n) if bits[i] != sec[i])
        print(f"probes={len(bits)} bits={len(sec)} latency_BER={100*e/n:.1f}% ({e}/{n})")
        return

    # No flags: just dump the raw decoded bitstring.
    print("".join(map(str, bits)))

if __name__ == "__main__":
    main()
