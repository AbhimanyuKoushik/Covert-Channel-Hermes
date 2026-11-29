#include "receiver.h"
#include "channel_common.h"
/* PRIMING (theta = -17). The row fires by default, so before the sender acts the
 * attacker drives THIS slot's row down: one cold miss (+1/feature, brings the line
 * resident) then prime_count on-chip HITS (-1/feature each). Net, the row sits
 * below -17, so only a Secret-1 off-chip miss can lift the sum back across. */
void receiver_prime(int slot, int prime_count){
    if (prime_count <= 0) return;
    touchfn T = TOUCH[slot % REGION_PAGES];
    volatile unsigned char* p =
        (volatile unsigned char*)(PRIME_BASE + (uint64_t)slot*0x1000 + slot_offset(slot));
    T(p); settle(SETTLE);                              /* cold miss */
    for (int i = 0; i < prime_count; i++){ T(p); settle(PRIME_SETTLE); }  /* hits */
}
void receiver_probe(int slot){
#ifndef NO_SCRUB
    row_scrub();   /* DRAM-aware probing -- but it pollutes feature 16 (backfires) */
#endif
    touchfn T = TOUCH[slot % REGION_PAGES];
    T((volatile unsigned char*)(PROBE_BASE + (uint64_t)slot*0x1000 + slot_offset(slot)));
    settle(SETTLE);
}
