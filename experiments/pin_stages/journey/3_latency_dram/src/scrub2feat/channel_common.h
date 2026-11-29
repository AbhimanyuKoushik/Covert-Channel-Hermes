#ifndef CHANNEL_COMMON_H
#define CHANNEL_COMMON_H
#include <stdint.h>
/* ---------------------------------------------------------------------------
 * Shared layout + primitives for the 2-feature time-sliced covert channel.
 * POPET config for this stage: features 5 (PC_Offset) and 11 (PC_CLOffset),
 * activation_threshold = 1.  A fresh perceptron row sums to 0 (< 1 -> silent =
 * Secret 0); one off-chip miss trains it to +2 (>= 1 -> fires DDRP = Secret 1).
 * No priming and no vary_pc are needed in this regime.
 * ------------------------------------------------------------------------- */

/* Fixed virtual regions (mmap MAP_FIXED). The low 12 address bits -- which POPET
 * hashes as voffset/v_cl_offset -- are therefore under our control, while the
 * page number (which POPET ignores) differs between sender and receiver. */
#define PROBE_BASE   0x10000000ULL   /* receiver probes  (logs key on leading 0x1) */
#define VICTIM_BASE  0x80000000ULL   /* sender Secret-1 pages                       */
#define DUMMY_BASE   0x70000000ULL   /* resident Secret-0 line                      */
#define DUMMY_OFF    0xA00
#define SCRUB_BASE   0x30000000ULL   /* row-conflict scrub region (DRAM-aware probing) */           /* voffset=40: off every slot's row            */
#define REGION_PAGES 64              /* <= 62 usable slots (6-bit offset fields)     */

#ifndef REPEAT
#define REPEAT 3                     /* slots per bit (majority-voted by the evaluator) */
#endif
#ifndef SETTLE
#define SETTLE 600                   /* delay so a miss retires+trains, ROB drains   */
#endif

/* touch() has ONE definition (channel_common.cpp), so the sender's load and the
 * receiver's load execute the SAME instruction -> share one PC -> alias the same
 * perceptron row for features 5/11. */
void touch(volatile unsigned char* p);
void settle(int k);
uint64_t slot_offset(int slot);
void channel_map_regions(void);
void row_scrub(void);   /* close every DRAM bank's row before a probe */
extern volatile unsigned char* g_dummy;
#endif
