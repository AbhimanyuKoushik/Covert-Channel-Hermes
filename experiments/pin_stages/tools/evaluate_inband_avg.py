#!/usr/bin/env python3
"""
evaluate_inband_avg.py -- decode the in-band, latency-averaged channel.

The trick here: instead of sending a bit once, each bit gets its own little
"calibration + payload" burst, all inside ONE trace. A bit takes 3*K probes in a row:

    [K probes @ send 0][K probes @ send 1][K probes @ payload]

For each group of K we take the MEDIAN latency (or the median pred) -- that washes
out the 272/372 DRAM row-buffer jitter by spreading it over K fresh pages of the
same row. Then we decode the payload against THIS row's own 0 and 1 medians, from
the same run, so the DRAM/ASLR state matches. A row only counts as "usable" if its
0 and 1 medians are at least --min-sep cycles apart.

Usage:
  evaluate_inband_avg.py LOG --secret-pattern BITS --K K
                         [--observable latency|pred] [--min-sep CYCLES]
"""
import argparse
import re
import statistics

PROBE_RE = re.compile(
    r"\[PERC_LOG\].*?addr=(0x1[0-9a-fA-F]+)\s+sum=(-?[\d.]+).*?pred=(\d+).*?latency=(\d+)"
)


# Pull (pred bit, latency) for every probe load in the log, in trace order.
def parse(path):
    out = []
    with open(path, encoding="utf-8", errors="ignore") as f:
        for line in f:
            m = PROBE_RE.search(line)
            if m:
                out.append({"pred": int(m.group(3)), "lat": int(m.group(4))})
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--secret-pattern", default="10110010111001010100")
    ap.add_argument("--K", type=int, default=3)
    ap.add_argument("--observable", choices=["latency", "pred"], default="latency")
    ap.add_argument("--min-sep", type=float, default=30.0)
    ap.add_argument("--repeat", type=int, default=1,
                    help="copies per message bit; majority-vote the usable ones")
    ap.add_argument("--interleave", action="store_true",
                    help="a bit's R copies are spread across the row range (stride = #bits), "
                         "not consecutive -- decorrelates the burst errors")
    ap.add_argument("--require-polarity", action="store_true",
                    help="latency only: a usable row must have bit-1 FASTER than bit-0 "
                         "(median1 < median0 - min_sep), rejecting physically-inverted rows")
    args = ap.parse_args()

    recs = parse(args.log)
    secret = [int(b) for b in args.secret_pattern if b in "01"]
    # Pick which observable we decode (latency or the raw predictor bit). Each row
    # occupies 3*K consecutive probes: K after a sent-0, K after a sent-1, K payload.
    key = "lat" if args.observable == "latency" else "pred"
    K = args.K
    per_bit = 3 * K
    nrows = len(recs) // per_bit

    # Median across a K-group -- this is the denoising step that averages out the
    # per-page DRAM row-buffer jitter.
    def med(group):
        return statistics.median(r[key] for r in group)

    # decode each ROW to (usable, bit)
    rowbits = []
    seps = []
    for b in range(nrows):
        base = b * per_bit
        m0 = med(recs[base: base + K])               # this row's sent-0 reference
        m1 = med(recs[base + K: base + 2*K])         # this row's sent-1 reference
        mp = med(recs[base + 2*K: base + 3*K])        # the payload probe we decode
        # A row only counts if its own 0 and 1 references are far enough apart; if
        # they aren't, this row can't carry a bit and we mark it unusable (None).
        if args.observable == "latency":
            if args.require_polarity:
                usable = (m0 - m1) >= args.min_sep     # bit 1 strictly FASTER (DDRP)
            else:
                usable = abs(m1 - m0) >= args.min_sep
        else:
            usable = (m0 != m1)
        if not usable:
            rowbits.append(None)
            continue
        # Decode the payload relative to THIS row's own 0/1 midpoint, respecting the
        # direction (hi) the row happened to point -- no global threshold involved.
        seps.append(abs(m1 - m0))
        boundary, hi = (m0 + m1) / 2.0, (m1 > m0)
        rowbits.append(1 if (mp >= boundary) == hi else 0)

    # group `repeat` rows -> one message bit by majority of usable rows.
    # block:       bit g uses rows g*R .. g*R+R-1  (consecutive; correlated errors)
    # interleaved: bit g uses rows g, g+nbits, g+2*nbits, ...  (spread; decorrelated)
    R = args.repeat
    nbits = nrows // R
    decoded, truth, erasures = [], [], 0
    # For each message bit, gather its R row-copies, drop the unusable ones, and
    # majority-vote the rest. A bit whose copies are all unusable becomes an erasure.
    for g in range(nbits):
        if args.interleave:
            idx = [g + j * nbits for j in range(R)]
            tbit = secret[g % len(secret)]           # bit g sits at row g
        else:
            idx = [g * R + j for j in range(R)]
            tbit = secret[(g * R) % len(secret)]     # first of R consecutive copies
        votes = [rowbits[i] for i in idx if i < nrows and rowbits[i] is not None]
        if not votes:
            erasures += 1
            continue
        decoded.append(1 if sum(votes) * 2 > len(votes) else 0)
        truth.append(tbit)

    # Final BER is computed only over bits we actually decoded (erasures excluded).
    errors = sum(1 for a, c in zip(decoded, truth) if a != c)
    ndec = len(decoded)
    ber = (errors / ndec * 100.0) if ndec else float("nan")
    nusable = sum(1 for x in rowbits if x is not None)
    print("=" * 66)
    print(f"  IN-BAND + MEDIAN-of-{K} CHANNEL  (observable={args.observable}, repeat={R})")
    print("=" * 66)
    print(f"Rows                     : {nrows}   usable rows: {nusable}/{nrows}")
    print(f"Message bits             : {nbits}   decoded: {ndec}   (erasures: {erasures})")
    if seps:
        print(f"Median 0/1 separation    : {statistics.median(seps):.0f} cyc (usable rows)")
    print(f"BER over decoded bits    : {ber:.4f}%  ({errors}/{ndec} errors)")
    print("=" * 66)


if __name__ == "__main__":
    main()
