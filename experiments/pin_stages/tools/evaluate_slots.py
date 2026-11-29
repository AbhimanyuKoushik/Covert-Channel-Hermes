#!/usr/bin/env python3
"""
evaluate_slots.py -- pick the reliable slots on the REAL Hermes config.

This one is for the hard config (features 5,8,9,11,16, threshold = -17). The
catch: with a single fixed threshold, only SOME slots actually leak. Feature 16
(the last-load-PCs hash) plus the weight clamping make each slot's baseline sum
drift around by more than the one-bit signal we are trying to read, so on plenty
of slots BOTH a 0 and a 1 land on the same side of -17 and you get nothing.

So we do what you would do with any noisy radio: listen to known traffic first,
figure out which channels are clean, and only use those. Concretely:

  1. Calibrate: from the all-0s (idle) and all-1s (active) runs, learn for each
     slot whether its reading reliably differs between a 0 and a 1 -- and which
     way round (that slot's own decision line).
  2. Select: throw away the slots that don't separate, keep the "usable" ones.
  3. Decode: on the mixed run, read each usable slot against its own line, and
     recover each bit by majority vote over the usable slots carrying it.
  4. Report the bit error rate over what we decoded, plus how many slots were
     usable out of all of them (basically, reliable bits per slot).

Run it twice -- once on DDRP-on logs, once on DDRP-off logs -- and you can see the
channel is really Hermes/DDRP-mediated: with DDRP off, the usable-slot decode
falls apart.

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
    system for the other core), which re-probes every address many times -- but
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

    # Three aligned logs: idle (all-0 calibration), active (all-1 calibration), and
    # the mixed run we actually want to decode. Align them on the shortest length.
    idle, active, mixed = parse(args.idle), parse(args.active), parse(args.mixed)
    n = min(len(idle), len(active), len(mixed))
    repeat = args.repeat
    secret = [int(b) for b in args.secret_pattern if b in "01"]
    key = "pred" if args.observable == "pred" else "lat"

    # -- 1+2. Calibrate + select usable slots --------------------------------
    usable = {}  # slot -> (boundary, active_is_high)  decision rule
    # For each slot, compare its idle value against its active value. A slot is only
    # kept if the two reliably differ; we store the midpoint boundary and which
    # direction "active" (bit 1) sits, so the mixed run decodes per slot.
    for s in range(n):
        v0, v1 = idle[s][key], active[s][key]
        if args.observable == "pred":
            if v0 != v1:                       # one fires, the other doesn't
                usable[s] = (0.5, v1 > v0)     # boundary between 0 and 1
        else:  # latency
            if abs(v1 - v0) >= args.min_sep:   # need a real timing gap to trust it
                usable[s] = ((v0 + v1) / 2.0, v1 > v0)

    # -- 3. Decode the mixed stream on usable slots, majority-vote per bit ----
    nbits = (n + repeat - 1) // repeat
    decoded, truth = [], []
    erasures = 0
    for b in range(nbits):
        # This bit's `repeat` slots, keeping only the ones calibration deemed usable.
        slots = [s for s in range(b * repeat, min((b + 1) * repeat, n)) if s in usable]
        if not slots:                      # no reliable carrier for this bit -> erasure
            erasures += 1
            continue
        # Decode each usable slot with its own boundary/direction, then majority-vote.
        votes = []
        for s in slots:
            boundary, active_high = usable[s]
            val = mixed[s][key]
            bit = 1 if (val >= boundary) == active_high else 0
            votes.append(bit)
        decoded.append(1 if sum(votes) * 2 > len(votes) else 0)
        truth.append(secret[b % len(secret)])

    # BER over decoded bits only; "capacity" below is the usable-slot fraction,
    # i.e. how many reliable sub-carriers the real config actually leaves open.
    errors = sum(1 for a, b in zip(decoded, truth) if a != b)
    ndec = len(decoded)
    ber = (errors / ndec * 100.0) if ndec else float("nan")

    # -- 4. Report -----------------------------------------------------------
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
