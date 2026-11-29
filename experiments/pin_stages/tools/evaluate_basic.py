#!/usr/bin/env python3
"""
evaluate_basic.py -- the quick sanity check for the channel.

Hand it three ChampSim logs: an all-0s run, an all-1s run, and a mixed run.
From those it figures out three things, in plain terms:
  1. How far apart the 0-latencies and 1-latencies actually sit, and where a good
     threshold between them would go.
  2. How well we can tell 0s from 1s -- both from the predictor's own fire bit and
     from the raw load latency.
  3. On the mixed run (where we know what was sent) how many bits came back wrong
     -- the bit error rate -- plus a round-by-round look at what got decoded.
"""

import argparse
import json
import re
import statistics
import sys
from typing import Dict, List, Optional


def parse_log(filepath: str) -> List[Dict]:
    """Parse [PERC_LOG] entries for probe loads (address pattern 0x1...)."""
    probe_events = []
    # One regex pulls the whole predictor state out of each probe line: the pc and
    # probe addr, the perceptron sum and its activation threshold, the predictor's
    # own fire/no-fire bit (pred), and the measured load latency.
    perc_re = re.compile(
        r"\[PERC_LOG\].*?pc=(0x[0-9a-fA-F]+)\s+addr=(0x1[0-9a-fA-F]+)\s+sum=(-?[\d\.]+)\s+thresh=(-?[\d\.]+).*?pred=(\d+).*?latency=(\d+)"
    )

    # Scan line by line, keeping one dict per matched probe in trace order.
    with open(filepath, "r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            match = perc_re.search(line)
            if match:
                probe_events.append(
                    {
                        "pc": match.group(1),
                        "addr": match.group(2),
                        "sum": float(match.group(3)),
                        "thresh": float(match.group(4)),
                        "pred": int(match.group(5)),
                        "lat": float(match.group(6)),
                    }
                )

    return probe_events


def fold_repeats(events: List[Dict], repeat: int) -> List[Dict]:
    """Collapse groups of `repeat` consecutive probe events into one event per bit.

    With --repeat N the generator emits N probes per bit (distinct fresh pages, same
    perceptron row). Each probe sees independent DRAM row-buffer noise, so we majority-
    vote the predictor bit and take the MEDIAN latency across the group. This averages
    out the per-page DRAM jitter, which for a single sample can exceed the ~50-cycle
    DDRP saving.
    """
    if repeat <= 1:
        return events
    folded = []
    for i in range(0, len(events) - repeat + 1, repeat):
        group = events[i : i + repeat]
        preds = [e["pred"] for e in group]
        lats = sorted(e["lat"] for e in group)
        folded.append(
            {
                "pc": group[0]["pc"],
                "addr": group[0]["addr"],
                "sum": statistics.median(e["sum"] for e in group),
                "thresh": group[0]["thresh"],
                "pred": 1 if sum(preds) * 2 > repeat else 0,  # majority vote
                "lat": statistics.median(lats),  # robust central latency
            }
        )
    return folded


def compute_stats(latencies: List[float]) -> Dict[str, float]:
    """Calculate summary statistics for a list of latency values."""
    if not latencies:
        return {"min": 0.0, "median": 0.0, "mean": 0.0, "max": 0.0, "stdev": 0.0}
    return {
        "min": min(latencies),
        "median": statistics.median(latencies),
        "mean": statistics.mean(latencies),
        "max": max(latencies),
        "stdev": statistics.stdev(latencies) if len(latencies) > 1 else 0.0,
    }


def evaluate_two_class(
    baseline_events: List[Dict],
    active_events: List[Dict],
    custom_threshold: Optional[float] = None,
) -> Dict:
    """Evaluate baseline (all 0s) vs active (all 1s) metrics."""
    n_base = len(baseline_events)
    n_act = len(active_events)

    if n_base == 0 or n_act == 0:
        raise ValueError(f"Insufficient probe events! Baseline: {n_base}, Active: {n_act}")

    base_lats = [e["lat"] for e in baseline_events]
    act_lats = [e["lat"] for e in active_events]

    base_stats = compute_stats(base_lats)
    act_stats = compute_stats(act_lats)

    # Which way does the channel point? With DDRP the active (bit-1) run should be
    # FASTER, but we detect the polarity from the data rather than assume it.
    active_is_faster = act_stats["mean"] < base_stats["mean"]

    if custom_threshold is not None:
        threshold = custom_threshold
    else:
        # Error-minimizing threshold calibrated on the known 0s/1s traces, rather
        # than the mean midpoint. The baseline/active latency distributions are
        # bimodal (DRAM row-buffer state), so the midpoint can sit badly; scanning
        # every candidate boundary and keeping the one with the fewest calibration
        # misclassifications is what a real attacker would pick.
        candidates = sorted(set(base_lats + act_lats))
        mids = [(candidates[i] + candidates[i + 1]) / 2.0 for i in range(len(candidates) - 1)]
        mids = mids or [candidates[0]]

        def errors_at(t: float) -> int:
            if active_is_faster:
                return sum(1 for x in act_lats if x > t) + sum(1 for x in base_lats if x <= t)
            return sum(1 for x in act_lats if x < t) + sum(1 for x in base_lats if x >= t)

        threshold = min(mids, key=errors_at)

    # Latency -> bit using whichever side of the threshold means "fast" for this run.
    def classify_lat(lat: float) -> int:
        return 1 if (lat <= threshold if active_is_faster else lat >= threshold) else 0

    # Predictor-side BER: count baseline rows that wrongly fired (false positives)
    # and active rows that wrongly stayed off (false negatives), over all probes.
    base_fp = sum(1 for e in baseline_events if e["pred"] == 1)
    act_fn = sum(1 for e in active_events if e["pred"] == 0)
    pred_ber = ((base_fp + act_fn) / (n_base + n_act)) * 100.0

    # Latency-side BER: the same accounting, but using the thresholded latency bit
    # (this is the error rate a real attacker with only timing would actually get).
    lat_fp = sum(1 for lat in base_lats if classify_lat(lat) == 1)
    lat_fn = sum(1 for lat in act_lats if classify_lat(lat) == 0)
    lat_ber = ((lat_fp + lat_fn) / (n_base + n_act)) * 100.0

    return {
        "threshold": threshold,
        "active_is_faster": active_is_faster,
        "pred_ber": pred_ber,
        "lat_ber": lat_ber,
        "base_stats": base_stats,
        "act_stats": act_stats,
        "n_base": n_base,
        "n_act": n_act,
    }


def evaluate_mixed_stream(
    mixed_events: List[Dict],
    secret_pattern: List[int],
    threshold: float,
    active_is_faster: bool,
) -> Dict:
    """Evaluate mixed stream bit reconstruction against ground truth."""
    # Tile the known secret pattern out to one ground-truth bit per probe/round.
    n_mixed = len(mixed_events)
    secret_bits = (secret_pattern * ((n_mixed // len(secret_pattern)) + 1))[:n_mixed]

    pred_reconstructed = []
    lat_reconstructed = []

    pred_errors = 0
    lat_errors = 0

    # Walk the mixed run round by round, decoding both the predictor bit and the
    # latency bit and tallying each against the expected secret bit.
    for idx, event in enumerate(mixed_events):
        expected_bit = secret_bits[idx]
        p_bit = event["pred"]

        # Static-threshold latency decoding. With multi-index aliasing every round
        # (or slot, after --repeat majority folding) is independent, so the per-bit
        # latency is a clean, stationary quantity and a single calibrated threshold
        # separates it. (The old differential/delta heuristic was a band-aid for the
        # pre-fix single-shared-row case and is no longer needed.)
        lat = event["lat"]
        l_bit = 1 if (lat <= threshold if active_is_faster else lat >= threshold) else 0

        pred_reconstructed.append(p_bit)
        lat_reconstructed.append(l_bit)

        if p_bit != expected_bit:
            pred_errors += 1
        if l_bit != expected_bit:
            lat_errors += 1

    pred_ber = (pred_errors / n_mixed) * 100.0 if n_mixed > 0 else 0.0
    lat_ber = (lat_errors / n_mixed) * 100.0 if n_mixed > 0 else 0.0

    return {
        "n_rounds": n_mixed,
        "expected": "".join(map(str, secret_bits)),
        "pred_stream": "".join(map(str, pred_reconstructed)),
        "lat_stream": "".join(map(str, lat_reconstructed)),
        "pred_ber": pred_ber,
        "lat_ber": lat_ber,
        "pred_errors": pred_errors,
        "lat_errors": lat_errors,
    }


def print_report(two_class_res: Dict, mixed_res: Dict):
    """Print formatted evaluation report formatted up to 4 decimal places."""
    print("=" * 72)
    print("         POPET Side-Channel Triple-Log Evaluation Results")
    print("=" * 72)
    print(f"Calibrated Threshold   : {two_class_res['threshold']:.4f} cycles")
    print(
        f"Baseline vs Active BER : Predictor={two_class_res['pred_ber']:.4f}%, "
        f"Latency={two_class_res['lat_ber']:.4f}%"
    )
    print("-" * 72)
    print("1. MIXED BITSTREAM RECONSTRUCTION")
    print(f"   Rounds Evaluated    : {mixed_res['n_rounds']}")
    print(f"   Expected Secret     : {mixed_res['expected']}")
    print(f"   Predictor Decoded   : {mixed_res['pred_stream']}")
    print(f"   Latency Decoded     : {mixed_res['lat_stream']}")
    print("-" * 72)
    print("2. ACCURACY & ERROR RATES")
    print(
        f"   Predictor Stream BER: {mixed_res['pred_ber']:.4f}% "
        f"({mixed_res['pred_errors']} / {mixed_res['n_rounds']} errors)"
    )
    print(
        f"   Latency Stream BER  : {mixed_res['lat_ber']:.4f}% "
        f"({mixed_res['lat_errors']} / {mixed_res['n_rounds']} errors)"
    )
    print("-" * 72)
    print("3. LATENCY DISTRIBUTIONS")
    b = two_class_res["base_stats"]
    a = two_class_res["act_stats"]
    print(
        f"   Baseline (All 0s)   : Median={b['median']:<7.4f} Mean={b['mean']:<8.4f} StDev={b['stdev']:<7.4f}"
    )
    print(
        f"   Active   (All 1s)   : Median={a['median']:<7.4f} Mean={a['mean']:<8.4f} StDev={a['stdev']:<7.4f}"
    )
    print("=" * 72)


def main():
    parser = argparse.ArgumentParser(
        description="Evaluate POPET timing side-channel leakage across Baseline, Active, and Mixed logs."
    )
    parser.add_argument("baseline_log", help="Path to baseline log (Secret = All 0s)")
    parser.add_argument("active_log", help="Path to active log (Secret = All 1s)")
    parser.add_argument("mixed_log", help="Path to mixed log (Secret = Pattern)")
    parser.add_argument(
        "--secret-pattern",
        type=str,
        default="10110010111001010100",
        help="Ground truth secret pattern string for mixed log",
    )
    parser.add_argument(
        "--threshold",
        type=float,
        default=None,
        help="Custom latency threshold in cycles (default: auto midway from baseline/active)",
    )
    parser.add_argument("--json", action="store_true", help="Output results in JSON format")
    parser.add_argument(
        "--repeat",
        type=int,
        default=1,
        help="Probes per bit to majority-vote (must match threaded_scheduler's repeat arg; default: 1)",
    )
    args = parser.parse_args()

    # Parse all three logs, collapsing each bit's --repeat copies down to one event.
    base_events = fold_repeats(parse_log(args.baseline_log), args.repeat)
    act_events = fold_repeats(parse_log(args.active_log), args.repeat)
    mixed_events = fold_repeats(parse_log(args.mixed_log), args.repeat)

    secret_pattern = [int(b) for b in args.secret_pattern if b in ("0", "1")]

    # First learn the threshold/polarity from the known 0s/1s runs, then use that
    # same decision rule to reconstruct the unknown mixed stream.
    two_class_res = evaluate_two_class(base_events, act_events, custom_threshold=args.threshold)
    mixed_res = evaluate_mixed_stream(
        mixed_events,
        secret_pattern=secret_pattern,
        threshold=two_class_res["threshold"],
        active_is_faster=two_class_res["active_is_faster"],
    )

    if args.json:
        print(json.dumps({"two_class": two_class_res, "mixed": mixed_res}, indent=4))
    else:
        print_report(two_class_res, mixed_res)


if __name__ == "__main__":
    main()
