# READMERUN -- Running the Hermes / POPET covert-channel experiments

This guide explains how to **run** the covert-channel work in this repo: the working
channel (the 128-bit leak), the causal DDRP control, the memory-footprint
measurement, the multi-core behaviour, and the documented "journey" stages.

> This is the *how-to-run* companion. For the ChampSim/Hermes simulator itself see
> the original [`README.md`](README.md). The narrative write-up of the attack (the
> paper and the HTML explainer) is maintained separately, outside this folder.

---

## 0. What is here

**POPET** is Hermes's perceptron that predicts whether a load will miss all caches
and, if so, fires a **DDRP** prefetch straight to DRAM. A **DDRP-accelerated** probe
returns in **~221 cyc**; an un-accelerated one in **~272-372 cyc**. That latency gap
is a covert channel: a sender that controls whether POPET *fires* on a shared
perceptron row changes the latency a receiver sees on that row.

The headline deliverable is a **working channel on the genuine upstream Hermes
config** (`config/ocp_hermes.ini`: features `5,8,9,11,16`, activation threshold
`-17`), written as **committed assembly** and leaking a 128-bit secret end-to-end.

Everything lives under **`experiments/pin_stages/`**:

```
experiments/pin_stages/
+-- channel/        THE working deliverable (committed assembly) + decode/control scripts
|   +-- sample_traces/   two generated custom traces, kept for submission (see Sec. 8)
+-- journey/        the documented exploration (1,2,3,5,9 -- see Sec. 5)
+-- tools/          shared Python decoders / evaluators
```

---

## 1. Prerequisites (do this first)

1. **Intel PIN** (3.28 used here). Download it, then point the scripts at its
   launcher:
   ```bash
   export PIN=/path/to/pin-3.28-.../pin
   ```
   Every run script honours `$PIN` and will stop with a clear error if it is unset
   or wrong.

2. **gcc** and **python3** on `PATH` (no extra Python packages needed).

3. **ChampSim POPET binaries** in [`bin/`](bin/). They are prebuilt here:
   | binary | used by |
   |---|---|
   | `glc-perceptron-no-no-no-no-lru-1core-1ch` | the channel + all 1-core experiments |
   | `glc-perceptron-no-no-no-no-lru-2core-1ch` | the multi-core experiment (Sec. 4) |

   If a binary is missing, build it from the repo root:
   ```bash
   ./build_champsim.sh glc no no no lru 1 1 0      # 1-core
   ./build_champsim.sh glc no no no lru 2 1 0      # 2-core (for multi-core)
   ```

4. The **PIN tracer** `tracer/obj-intel64/champsim_tracer.so` (already built here).

**Pipeline used by every experiment:**
```
C/asm source --gcc--> binary --Intel PIN--> raw trace -->trim+gzip--> .champsim.gz
             --ChampSim(POPET)--> [PERC_LOG] log -->decode.py / tools--> bit-error rate
```
Each script writes into a fresh `results/run_<timestamp>/`; those dirs are
regenerated every run and are safe to delete.

---

## 2. Quickstart -- the headline 128-bit leak

```bash
export PIN=/path/to/pin
cd experiments/pin_stages/channel
./leak.sh
```
Expected output (real config, ASLR off, assembly channel, repeat=5 interleaved):
```
SENT     : HermesLeak2026!!
RECOVERED: HermesLeak2026!!
bits=128/128 correct, latency BER 0.0%
```
It compiles the 11 committed frame programs (`leak128/frame_*.c`), PIN-traces each,
runs ChampSim on the **genuine upstream config** `config/ocp_hermes.ini`, and decodes
the probe latencies (`decode.py`). Raw single-slot latency BER on random data is ~5%;
`repeat=5` majority vote drives it to ~0%.

---

## 3. The channel scripts (in `experiments/pin_stages/channel/`)

| command | what it does |
|---|---|
| `./leak.sh` | the 128-bit leak on the real config (headline) |
| `./ddrp_control.sh` | **causal control**: replay the SAME trace with DDRP on vs off. On -> bit1~221 / bit0~315; off -> both merge to 272/372 and the channel dies (~50%). Proves the leak is DDRP/POPET-mediated, not a DRAM artifact. |
| `./show_latencies.sh` | live trace -> histogram of probe latencies (see the 221=DDRP/bit1 vs >250=DRAM/bit0 signal) |
| `./run.sh <src.c> <ocp.ini> [bits]` | build + trace + decode ONE committed source against a config |

One real-config frame vs one reduced-config frame:
```bash
cd experiments/pin_stages/channel
./run.sh channel_real.c  "$(cd ../../.. && pwd)/config/ocp_hermes.ini"       # real config (5,8,9,11,16, theta=-17)
./run.sh channel_clean.c ../journey/1_clean_channel/config/ocp.ini           # reduced config (5,11, theta=1)
```

> **Why the channel is assembly:** feature 16 (`LastNLoadPCs`) keys the perceptron on
> the last four **load** PCs, so the instruction stream must be attacker-controlled.
> Each `.c` hot loop is a single `__asm__ volatile` block; the `.s` files are its
> literal assembly. The only decoding (fixed latency threshold + interleaved majority
> vote) is in Python (`decode.py`).

---

## 4. Memory footprint and multi-core

Both are produced by one stage (`journey/5_footprint_multicore/`):

```bash
export PIN=/path/to/pin
cd experiments/pin_stages/journey/5_footprint_multicore
./run.sh 16 3            # prime_count=16, runs=3
```

- **PART 1 -- memory footprint.** Traces one real-config attack run and counts
  exactly how many cache lines / pages the sender+receiver touch (the active working
  set). Written to `results/run_*/footprint.txt`. The attack's data working set is
  tiny (~215 lines ~ 13 KiB) -- smaller than a typical cache-attack eviction set.

- **PART 2 -- multi-core.** POPET is instantiated **per core**
  (`ooo_cpu[cpu].offchip_pred`), so the predictor channel is intra-core. This runs
  the channel on core 0 while core 1 runs a near-idle *quiet* workload and then a
  DRAM-streaming *noisy* workload. **Needs the 2-core binary** (see Sec. 1). Expected:
  the **predictor bit is immune** (0%, per-core POPET) while the **latency bit
  degrades** under DRAM contention. Summary in `results/run_*/summary.txt`.

If the 2-core binary is missing the script tells you the exact build command and
stops; PART 1 (footprint) can be read from the same run once it is built.

---

## 5. The journey stages (documented contrast)

Each stage has its own `./run.sh` and writes a `summary.txt`. ASLR is **on** by
default for these compiled-C stages (realistic; the PIN trace varies run-to-run, so
raise the run count for tighter statistics).

```bash
cd experiments/pin_stages/journey/1_clean_channel     && ./run.sh 1
cd experiments/pin_stages/journey/2_real_channel      && ./run.sh 16 1 1   # prime, runs, sweep_traces
cd experiments/pin_stages/journey/3_latency_dram      && ./run.sh 16 1     # prime, runs
cd experiments/pin_stages/journey/9_demo_compiled_c   && python3 demo.py   # 128-bit compiled-C demo + payload controls
```

| stage | what it shows | result |
|---|---|---|
| `1_clean_channel` | clean 2-feature (5,11, theta=1) separation + bitstream decode | pred/lat **0%**; all0/all1 = 372 / 221 cyc |
| `2_real_channel` | real config: priming + vary-PC + feature-subset sweep | feature **9** enables it; `5,11` dead, `5,9,11` cleanest |
| `3_latency_dram` | row-scrub (works on reduced, **backfires** on real) + DRAM row-miss knob | scrub pollutes feature 16 on the real config |
| `5_footprint_multicore` | working-set size; noisy/quiet neighbour (Sec. 4) | predictor bit **immune** (per-core POPET); latency DRAM-limited |
| `9_demo_compiled_c` | 128-bit compiled-C demo + payload controls | random **~50%** (bit-1 ~96% / bit-0 ~2%): the "~28%" was zero-density, not a BER |

Run the **assembly** channel against any stage's own config:
```bash
cd experiments/pin_stages/journey/<stage> && ./run_asm.sh
```

### Running the floor demo (`9_demo_compiled_c`)

This is the one stage that is a Python driver rather than a `run.sh`, and it is worth
running on its own: it is the self-contained proof that the **compiled-C** channel
does NOT work on the real config (the result the paper calls "the floor").

```bash
export PIN=/path/to/pin                                 # if not already set (Sec. 1)
cd experiments/pin_stages/journey/9_demo_compiled_c
python3 demo.py                                         # ~1 minute
```

It tries to leak the 128-bit secret and also pushes four control payloads (all-ones,
all-zeros, a pattern, and its complement) through the identical pipeline. What you
should see: the secret does **not** come back, and the latency BER tracks each
payload's zero-density (all-ones ~0%, all-zeros ~100%) -- i.e. the decoder emits a
near-constant `1`. That is the whole point: it shows the "~28%" sometimes quoted for
this config was just zero-density, not a real bit-error rate. The channel that *does*
work is the assembly one in `channel/` (Sec. 2-3).

> **Pruned:** the compiled-C *read-out / coding* stages (ECC, in-band self-cal,
> median-of-K, feature-16 alignment, the ASLR floor, repetition) were removed -- on
> random data they all sat at **~50%** and none moved the floor. `9_demo_compiled_c`
> is the surviving reproducer of that failure. The story: these techniques were
> tried on the **compiled-C** channel and did not work; the fix was to **shift to
> assembly** and control the instruction stream. See paper Sec. V.

---

## 6. Key configs

| file | meaning |
|---|---|
| `config/hermes_base.ini` | base Hermes/ChampSim config (always passed first) |
| `config/ocp_hermes.ini` | **genuine upstream Hermes** POPET: features `5,8,9,11,16`, theta=`-17` |
| `journey/1_clean_channel/config/ocp.ini` | reduced config: features `5,11`, theta=`+1` |

A ChampSim run always stacks both: `--config=config/hermes_base.ini --config=<ocp.ini>`.

---

## 7. Troubleshooting

- **`ERROR: Intel PIN not found`** -> `export PIN=/path/to/pin` (the `pin` launcher,
  not the directory).
- **Multi-core stage exits asking for the 2-core binary** -> build it:
  `./build_champsim.sh glc no no no lru 2 1 0`.
- **A journey run shows ~50% / noisy numbers** -> that is expected for the compiled-C
  real-config stages (that is the point). The clean 0% result is the **assembly**
  channel in `channel/`.
- **`results/` is filling up** -> safe to delete; every run regenerates it.

---

## 8. Submission contents and traces used

What is in this submission, mapped to the usual checklist:

- **Simulator source code** -- the whole ChampSim + Hermes/POPET tree (`src/`,
  `prefetcher/`, `inc/`, `config/`, `tracer/`, `build_champsim.sh`, ...), plus our
  covert-channel code under `experiments/pin_stages/`.
- **Our custom application source** -- the channel programs themselves:
  `experiments/pin_stages/channel/channel_real.c` / `channel_real.s` (real Hermes
  config) and `channel_clean.c` / `channel_clean.s` (reduced config), the 11 leak
  frames in `channel/leak128/frame_*.c`, and the multi-core neighbors in
  `journey/5_footprint_multicore/neighbor/{noisy,quiet}.c`.
- **Custom application traces (generated)** -- these are produced on the fly by the
  scripts (gcc -> Intel PIN -> trim+gzip) and normally deleted after decoding. Two
  representative ones are kept for the submission in
  `experiments/pin_stages/channel/sample_traces/` (`channel_real.champsim.gz`,
  `channel_clean.champsim.gz`); see that folder's `README.txt` for how they were
  made and how to replay them. Regenerate the full set any time with `channel/leak.sh`.
- **Simulation output / result files** -- `results/` (headline summaries),
  `logs/` (multi-core + sweep logs), and the per-run `summary.txt` each script drops
  into its own `results/run_*/` folder.
- **Results spreadsheet** -- `experiments/MICRO22_AE.xlsx`.

### Traces used for evaluation

- **The covert-channel evaluation uses only our custom traces** (above). It does
  **not** depend on any standard benchmark trace -- each channel program generates its
  own trace, so nothing external needs to be downloaded to reproduce the leak.
- The underlying Hermes/POPET artifact ships with the standard benchmark suite used
  in the original MICRO'22 evaluation: **110 traces** (SPEC CPU2006 + CPU2017, Ligra,
  PARSEC, and the `secret_compute*` set). The full list is in
  `experiments/MICRO22_AE.tlist`. Per the submission instructions, these standard
  benchmark traces are **not bundled** in the ZIP -- they are only listed here and in
  that file.
