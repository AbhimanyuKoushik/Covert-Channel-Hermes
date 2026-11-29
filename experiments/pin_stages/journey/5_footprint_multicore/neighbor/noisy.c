/* noisy.c -- a DRAM-heavy "noisy neighbor" for core 1.
 *
 * Running this on core 1 models an unrelated, bandwidth-hungry co-tenant. Its
 * whole job is to hammer DRAM so we can ask: does cross-core memory contention
 * hurt the covert channel running on core 0? (Compare against quiet.c.)
 *
 * Build: gcc -O0 -no-pie noisy.c -o noisy
 */

/* 64 MiB working set -- deliberately much larger than the ~6 MiB shared LLC, so
 * nothing stays cached and every sweep is forced out to DRAM. */
#define N (64ULL * 1024 * 1024)
#define STRIDE 64                     /* step one whole cache line at a time: one miss per line */
#define PASSES 4                      /* sweep the array several times to keep the pressure up */

/* A static (BSS) global: under -no-pie it lands at a low address (~0x4-0x6xxxxx),
 * NEVER in the channel's 0x1xxxxxxx probe region. That matters because the slot
 * evaluator only looks at addr=0x1..., so core 1's traffic here can never be
 * mistaken for a core-0 probe. 'volatile' keeps the compiler from optimizing the
 * reads away. */
static volatile unsigned char buf[N];

int main(void) {
    /* acc just soaks up the loaded bytes so the loads have a visible effect and
     * cannot be dead-code-eliminated; the value itself is meaningless. */
    unsigned long long acc = 0;

    /* The actual noise generator: walk the whole 64 MiB array one cache line at a
     * time, PASSES times over. Sequential across pages and banks, so it also keeps
     * churning the DRAM row buffers, not just the cache. */
    for (int p = 0; p < PASSES; p++)
        for (unsigned long long i = 0; i < N; i += STRIDE)
            acc += buf[i];

    /* Return a value derived from acc so the whole loop stays live. */
    return (int)(acc & 1);
}
