/* quiet.c -- a near-idle neighbor for core 1 (the baseline case).
 *
 * The counterpart to noisy.c. Instead of hammering DRAM it spins entirely in
 * registers, so core 1 adds essentially no memory traffic. Running the channel
 * against this quiet neighbor vs. the noisy one isolates exactly what cross-core
 * DRAM contention -- and nothing else -- does to the channel's bit-error rate.
 *
 * Build: gcc -O0 -no-pie quiet.c -o quiet
 */

/* Enough iterations to keep core 1 busy for a comparable stretch of time, without
 * ever reaching out to memory. */
#define ITERS (200ULL * 1000 * 1000)

int main(void) {
    /* k lives in a register (one stack slot under -O0); the arithmetic below is
     * pure ALU work -- a cheap hash mixed back into itself -- so no loads/stores
     * past this single variable ever hit the memory system. 'volatile' just stops
     * the compiler from folding the whole loop into a constant. */
    volatile unsigned long long k = 0;
    for (unsigned long long i = 0; i < ITERS; i++)
        k += (i * 2654435761ULL) ^ (k >> 3);

    /* Return something derived from k so the loop can't be discarded. */
    return (int)(k & 1);
}
