#ifndef CHANNEL_COMMON_H
#define CHANNEL_COMMON_H
#include <stdint.h>
/* ---------------------------------------------------------------------------
 * Shared layout + primitives for the REAL Hermes config (Stages 3/4/6).
 * POPET features 5,8,9,11,16 with activation_threshold = -17: a fresh row (sum 0)
 * already fires (0 >= -17), so the predictor is "fire-by-default" and must be
 * trained to SUPPRESS. Two consequences versus the 2-feature config:
 *   - PRIMING: drive the slot's row DOWN below -17 before the sender acts.
 *   - vary_pc: features 8 (PC_FirstAccess) and 16 (LastNLoadPCs) are PC-keyed, so
 *     each slot needs its OWN load PC -- we provide 64 distinct load functions.
 * ------------------------------------------------------------------------- */
#define PROBE_BASE   0x10000000ULL   /* receiver probes                 */
#define VICTIM_BASE  0x80000000ULL   /* sender Secret-1 pages           */
#define DUMMY_BASE   0x70000000ULL   /* resident Secret-0 line          */
#define PRIME_BASE   0x20000000ULL   /* attacker priming pages          */
#define SCRUB_BASE   0x30000000ULL   /* row-conflict scrub (DRAM-aware probing) */
#define DUMMY_OFF    0xA00
#define REGION_PAGES 64
#ifndef REPEAT
#define REPEAT 3
#endif
#ifndef SETTLE
#define SETTLE 600
#endif
#ifndef PRIME_SETTLE
#define PRIME_SETTLE 150
#endif

typedef void(*touchfn)(volatile unsigned char*);
extern touchfn TOUCH[64];            /* 64 distinct load PCs: slot s uses TOUCH[s] */
void settle(int k);
uint64_t slot_offset(int slot);
void channel_map_regions(void);
void row_scrub(void);
extern volatile unsigned char* g_dummy;
#endif
