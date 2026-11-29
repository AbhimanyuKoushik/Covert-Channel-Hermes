#!/usr/bin/env python3
"""
POPET Covert Channel — Slot-Selection Evaluator (for the REAL Hermes config)
============================================================================
On the real Hermes perceptron config (features 5,8,9,11,16, activation
threshold = -17) the fixed threshold only exposes the secret on a FRACTION of
slots: feature 16 (LastNLoadPCs) + weight clamping make each slot's baseline sum
wander by more than the per-bit signal, so on many slots BOTH secret values land
on the same side of -17 and don't leak.

A real covert-channel attacker handles this exactly the way a noisy medium is
handled: CALIBRATE on known traffic, then transmit only on the reliable
sub-carriers. This script:

  1. Calibration: from the all-0s (idle) and all-1s (active) runs, for each slot
     learn whether its observable reliably DIFFERS between secret 0 and 1, and in
     which direction (the per-slot decision boundary).
  2. Selection: keep only the "usable" slots.
  3. Transmit/decode: on the mixed run, decode each usable slot with its own
     boundary; reconstruct each bit by majority vote over that bit's usable slots.
  4. Report BER over decoded bits + effective CAPACITY (usable slots / total,
     i.e. reliable bits per slot).

Run it twice — once on DDRP-on logs, once on DDRP-off logs — to show the channel
is DDRP/Hermes-mediated (the usable-slot decode collapses when DDRP is disabled).

Usage:
  evaluate_slot_selection.py IDLE ACTIVE MIXED --repeat R --secret-pattern BITS
                             [--observable pred|latency] [--min-sep CYCLES]
"""
import argparse
import re
import statistics
from typing import Dict, List

PROBE_RE = re.compile(
    r"\[PERC_LOG\].*?addr=(0x1[0-9a-fA-F]+)\s+sum=(-?[\d.]+).*?pred=(\d+).*?latency=(\d+)"
)


def parse(path: str) -> List[Dict]:
    """Return one record per distinct probe address, in first-seen (slot) order.

    Each slot's probe address is globally unique (slot_offset + vary_pc), so a
    probe appears once per slot in a clean 1-core run. In MULTI-CORE runs ChampSim
    loops core 0's trace after it finishes (to keep feeding the shared memory
    system for the other core), which re-probes every address many times — but
    those re-probes hit a now-cached line (latency ~7) and keep training the row
    down, so only the FIRST occurrence is the genuine probe. Dedupe on address,
    keep the first; this is a no-op for 1-core logs and corrects multi-core ones.
    """
    out, seen = [], set()
    with open(path, encoding="utf-8", errors="ignore") as f:
        for line in f:
            m = PROBE_RE.search(line)
            if m:
                addr = m.group(1)
                if addr in seen:
                    continue
                seen.add(addr)
                out.append(
                    {"addr": addr, "sum": float(m.group(2)),
                     "pred": int(m.group(3)), "lat": int(m.group(4))}
                )
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("idle"); ap.add_argument("active"); ap.add_argument("mixed")
    ap.add_argument("--repeat", type=int, default=3)
    ap.add_argument("--secret-pattern", default="10110010111001010100")
    ap.add_argument("--observable", choices=["pred", "latency"], default="latency")
    ap.add_argument("--min-sep", type=float, default=30.0,
                    help="min latency gap (cycles) for a slot to count as usable (latency mode)")
    args = ap.parse_args()

    idle, active, mixed = parse(args.idle), parse(args.active), parse(args.mixed)
    n = min(len(idle), len(active), len(mixed))
    repeat = args.repeat
    secret = [int(b) for b in args.secret_pattern if b in "01"]
    key = "pred" if args.observable == "pred" else "lat"

    # ── 1+2. Calibrate + select usable slots ────────────────────────────────
    usable = {}  # slot -> (boundary, active_is_high)  decision rule
    for s in range(n):
        v0, v1 = idle[s][key], active[s][key]
        if args.observable == "pred":
            if v0 != v1:                       # one fires, the other doesn't
                usable[s] = (0.5, v1 > v0)     # boundary between 0 and 1
        else:  # latency
            if abs(v1 - v0) >= args.min_sep:
                usable[s] = ((v0 + v1) / 2.0, v1 > v0)

    # ── 3. Decode the mixed stream on usable slots, majority-vote per bit ────
    nbits = (n + repeat - 1) // repeat
    decoded, truth = [], []
    erasures = 0
    for b in range(nbits):
        slots = [s for s in range(b * repeat, min((b + 1) * repeat, n)) if s in usable]
        if not slots:
            erasures += 1
            continue
        votes = []
        for s in slots:
            boundary, active_high = usable[s]
            val = mixed[s][key]
            bit = 1 if (val >= boundary) == active_high else 0
            votes.append(bit)
        decoded.append(1 if sum(votes) * 2 > len(votes) else 0)
        truth.append(secret[b % len(secret)])

    errors = sum(1 for a, b in zip(decoded, truth) if a != b)
    ndec = len(decoded)
    ber = (errors / ndec * 100.0) if ndec else float("nan")

    # ── 4. Report ───────────────────────────────────────────────────────────
    print("=" * 68)
    print(f"  SLOT-SELECTION COVERT CHANNEL  (observable = {args.observable})")
    print("=" * 68)
    print(f"Total slots              : {n}   (repeat={repeat}, bits={nbits})")
    print(f"Usable slots (reliable)  : {len(usable)}/{n} "
          f"({len(usable)/n*100:.0f}%)  -> capacity ~{len(usable)/n:.2f} bit/slot")
    print(f"Bits with >=1 usable slot: {ndec}/{nbits}   (erasures: {erasures})")
    print("-" * 68)
    print(f"Expected (decoded bits)  : {''.join(str(secret[b % len(secret)]) for b in range(nbits) if any(s in usable for s in range(b*repeat, min((b+1)*repeat, n))))}")
    print(f"Decoded                  : {''.join(map(str, decoded))}")
    print("-" * 68)
    print(f"BER over decoded bits    : {ber:.4f}%  ({errors}/{ndec} errors)")
    print("=" * 68)


if __name__ == "__main__":
    main()
