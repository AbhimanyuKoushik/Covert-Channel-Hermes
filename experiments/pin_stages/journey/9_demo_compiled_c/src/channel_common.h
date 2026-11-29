#ifndef CHANNEL_COMMON_H
#define CHANNEL_COMMON_H
#include <stdint.h>
/* ---------------------------------------------------------------------------
 * Stage 11 - two new coding ideas on the REAL Hermes config (5,8,9,11,16, -17).
 *
 * Both exploit a fact we established earlier: the POPET feature index hashes the
 * load PC and the in-page OFFSET, but NOT the page number. So two loads at
 * DIFFERENT pages but the SAME (PC, offset) map to the SAME perceptron row. That
 * lets us place several DISTINCT probe addresses (so the log shows each one, and
 * each is a fresh off-chip line) that all read/train ONE shared row.
 *
 * A "row" here = (PC = TOUCH[row], offset = slot_offset(row)). A "page" index
 * just picks a distinct address on that row. Each primitive takes both.
 * ------------------------------------------------------------------------- */
#define PROBE_BASE   0x10000000ULL
#define VICTIM_BASE  0x80000000ULL
#define DUMMY_BASE   0x70000000ULL
#define PRIME_BASE   0x20000000ULL
#define DUMMY_OFF    0xA00
#ifndef REGION_PAGES
#define REGION_PAGES 2048          /* room for 60 rows x 3 x K up to ~11 */
#endif
#ifndef SETTLE
#define SETTLE 600
#endif
#ifndef PRIME_SETTLE
#define PRIME_SETTLE 150
#endif

typedef void(*touchfn)(volatile unsigned char*);
extern touchfn TOUCH[64];
void settle(int k);
uint64_t slot_offset(int slot);
void channel_map_regions(void);
extern volatile unsigned char* g_dummy;

/* row-addressed primitives (page selects the distinct address; row selects the
 * shared perceptron row = PC TOUCH[row] + offset slot_offset(row)). */
void row_prime(int page, int row, int depth);  /* drive row's sum below -17      */
void row_send (int page, int row, int bit);    /* sender: off-chip miss (1)/dummy(0) */
void row_probe(int page, int row);             /* receiver read -> [PERC_LOG]     */
#endif
