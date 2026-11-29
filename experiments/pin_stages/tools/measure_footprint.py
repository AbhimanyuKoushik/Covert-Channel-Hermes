#!/usr/bin/env python3
"""
measure_footprint.py  --  how much memory does the attack actually touch?
=========================================================================
A covert channel is only stealthy if its *active working set* is tiny: the fewer
distinct pages and cache lines the attacker's sender+receiver code touches, the
less it stands out to a monitor (RSS, page-fault counters, cache-occupancy
sampling). This tool measures that footprint directly from the trimmed ChampSim
trace of ONE attack run -- i.e. from exactly the memory references the simulated
hardware sees, not from a coarse `/usr/bin/time` RSS number.

It reads the 64-byte ChampSim records (same format as trim_trace.py):

    <QBB2B4B2Q4Q>  =  ip | is_branch | branch_taken
                      | dst_reg[2] | src_reg[4] | dst_mem[2] | src_mem[4]

For every memory operand (load src_mem[0..3] = fields 11..14, store dst_mem[0..1]
= fields 9..10) it records the byte address, and reports, overall and per named
channel region:

  * total memory accesses
  * distinct 64-byte cache lines touched      -> working set in lines (x64 B)
  * distinct 4 KiB pages touched              -> resident footprint (x4 KiB)
  * distinct code pages (instruction-fetch IPs)

Usage:
    measure_footprint.py  TRACE.gz  [TRACE2.gz ...]
"""
import gzip
import struct
import sys

# One ChampSim record is a fixed 64-byte struct; LINE/PAGE are the shift
# granularities we bucket addresses into (64 B cache line, 4 KiB page).
INSTR_FMT = "<QBB2B4B2Q4Q"
INSTR_SIZE = struct.calcsize(INSTR_FMT)          # 64
LINE = 64
PAGE = 4096

# Named regions the channel uses (mmap MAP_FIXED). Covers both layouts: the
# compiled-C channel_common.h (VICTIM 0x8...) and the committed assembly channel
# channel/channel_*.c (VICTIM 0x5...). The others coincide.
REGIONS = [
    ("PROBE  (receiver)", 0x10000000, 0x10800000),
    ("PRIME  (priming) ", 0x20000000, 0x20800000),
    ("VICTIM (Secret-1, asm)", 0x50000000, 0x50800000),
    ("DUMMY  (Secret-0)", 0x70000000, 0x70002000),
    ("VICTIM (Secret-1, C)",  0x80000000, 0x80800000),
]


# Classify one byte address into the named channel region it falls in, or the
# catch-all bucket for everything else (code, stack, libc scratch).
def region_of(addr):
    for name, lo, hi in REGIONS:
        if lo <= addr < hi:
            return name
    return "other (code/stack/libc)"


def analyse(path):
    # Slurp the whole gzipped trace and figure out how many 64-byte records it holds.
    data = gzip.open(path, "rb").read()
    n = len(data) // INSTR_SIZE

    # Per-region sets of touched lines/pages (dedupe is the whole point: a set only
    # keeps distinct keys). code_pages tracks instruction-fetch pages separately.
    data_lines, data_pages = {}, {}          # region -> set
    code_pages = set()
    total_mem = 0
    for name, _, _ in REGIONS:
        data_lines[name] = set(); data_pages[name] = set()
    data_lines["other (code/stack/libc)"] = set()
    data_pages["other (code/stack/libc)"] = set()

    # Walk every record: count the code page from the IP, then bucket each non-zero
    # memory operand (loads = src_mem fields 11..14, stores = dst_mem fields 9..10)
    # into its region's line set and page set.
    for i in range(n):
        rec = struct.unpack(INSTR_FMT, data[i * INSTR_SIZE:(i + 1) * INSTR_SIZE])
        code_pages.add(rec[0] // PAGE)                    # ip
        mem_ops = [rec[9], rec[10], rec[11], rec[12], rec[13], rec[14]]
        for a in mem_ops:
            if a == 0:                                    # empty operand slot -- skip
                continue
            total_mem += 1
            r = region_of(a)
            data_lines[r].add(a // LINE)                  # address >> 6  == cache line
            data_pages[r].add(a // PAGE)                  # address >> 12 == page

    # Working-set totals are just the distinct-key counts summed over all regions.
    all_lines = sum(len(s) for s in data_lines.values())
    all_pages = sum(len(s) for s in data_pages.values())

    # Human-readable summary: totals first, then a per-region breakdown of the
    # data footprint so you can see how much lands in each channel region.
    print(f"\n==== {path} ====")
    print(f"instructions (records)      : {n:,}")
    print(f"memory accesses             : {total_mem:,}")
    print(f"distinct DATA cache lines   : {all_lines:,}   (= {all_lines*LINE/1024:.1f} KiB)")
    print(f"distinct DATA pages         : {all_pages:,}   (= {all_pages*PAGE/1024:.1f} KiB resident)")
    print(f"distinct CODE pages         : {len(code_pages):,}   (= {len(code_pages)*PAGE/1024:.1f} KiB)")
    print(f"total active footprint      : {(all_pages+len(code_pages))*PAGE/1024:.1f} KiB "
          f"({all_pages+len(code_pages)} pages)")
    print("  per region (data):")
    for name in list(data_lines):
        ln, pg = len(data_lines[name]), len(data_pages[name])
        if ln:
            print(f"    {name:26s} lines={ln:6d} ({ln*LINE/1024:7.1f} KiB)  pages={pg:4d}")
    return {"records": n, "mem": total_mem, "lines": all_lines,
            "pages": all_pages, "code_pages": len(code_pages)}


def main():
    # Accept one or more trace paths and report each one independently.
    if len(sys.argv) < 2:
        sys.exit("usage: measure_footprint.py TRACE.gz [...]")
    for p in sys.argv[1:]:
        analyse(p)


if __name__ == "__main__":
    main()
