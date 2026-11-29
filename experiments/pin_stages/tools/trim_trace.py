#!/usr/bin/env python3
"""
trim_trace.py  --  turn a raw PIN trace into a ChampSim-ready .gz
=================================================================
Intel PIN records EVERY instruction the program executes, including ~147k
libc/loader instructions that run *before* main() reaches the covert-channel
loop. Those startup loads would pre-train the (tiny, 1024-row) POPET tables and
drown the channel, so we drop them: we scan for the first instruction that
touches one of the channel's fixed memory regions and keep the trace from there.

The ChampSim trace format is a flat stream of 64-byte records:

    <QBB2B4B2Q4Q>  =  ip | is_branch | branch_taken
                      | dst_reg[2] | src_reg[4]
                      | dst_mem[2] | src_mem[4]

A load carries its address in src_mem[0] (field index 11); a store in
dst_mem[0] (index 9). The PIN tracer writes these raw (uncompressed); ChampSim
reads gzip, so we gzip the trimmed result.

Usage:
    trim_trace.py  RAW_IN  GZ_OUT
"""
import gzip
import struct
import sys

INSTR_FMT = "<QBB2B4B2Q4Q"          # one ChampSim instruction record
INSTR_SIZE = struct.calcsize(INSTR_FMT)   # == 64

# The fixed virtual regions the channel uses (mmap MAP_FIXED). The first access
# to ANY of these marks where the channel loop begins; everything before is libc.
REGIONS = [
    (0x10000000, 0x10040000),   # PROBE  (receiver)
    (0x20000000, 0x20040000),   # PRIME  (attacker priming, stages 3/4/6)
    (0x30000000, 0x30100000),   # SCRUB  (row-conflict scrub, stages 5/6)
    (0x70000000, 0x70002000),   # DUMMY  (Secret-0 line)
    (0x80000000, 0x80040000),   # VICTIM (sender Secret-1 pages)
]


# True if a byte address lands in any of the channel's fixed regions -- used to
# spot where the real channel loop starts and the libc startup ends.
def in_channel(addr):
    for lo, hi in REGIONS:
        if lo <= addr < hi:
            return True
    return False


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: trim_trace.py RAW_IN GZ_OUT")
    raw_in, gz_out = sys.argv[1], sys.argv[2]

    # Stream in record-sized chunks
    # (total record count is derived from the file size, since records are fixed-width) so we never hold the whole (multi-100MB) raw
    # trace in RAM. Pass 1: find the first record that touches a channel region.
    import os
    total = os.path.getsize(raw_in) // INSTR_SIZE
    start = 0
    with open(raw_in, "rb") as fin:
        i = 0
        while True:
            rec = fin.read(INSTR_SIZE)
            if len(rec) < INSTR_SIZE:
                break
            u = struct.unpack(INSTR_FMT, rec)
            # First record that touches a channel region is where we start keeping.
            if in_channel(u[9]) or in_channel(u[11]):   # store addr / load addr
                start = i
                break
            i += 1

    # Pass 2: stream-copy from `start` to the end into the gzip output.
    kept = 0
    with open(raw_in, "rb") as fin, gzip.open(gz_out, "wb") as fout:
        fin.seek(start * INSTR_SIZE)
        while True:
            buf = fin.read(1 << 20)                     # 1 MiB chunks
            if not buf:
                break
            fout.write(buf)
            kept += len(buf)
    kept //= INSTR_SIZE

    print(f"[trim] {raw_in}: {total} records -> kept {kept} "
          f"(dropped {start} startup records) -> {gz_out}")


if __name__ == "__main__":
    main()
