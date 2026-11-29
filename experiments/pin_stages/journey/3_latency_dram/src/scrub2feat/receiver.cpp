#include "receiver.h"
#include "channel_common.h"
void receiver_probe(int slot){
#ifndef NO_SCRUB
    row_scrub();   /* DRAM-aware probing: force the probe onto the slow row-miss path */
#endif
    /* Fresh page at the SAME slot offset as the sender -> aliases the sender's
     * perceptron row, but is a guaranteed cold DRAM miss, so its latency reflects
     * whether DDRP was fired (fast ~221) or not (slow ~372). */
    touch((volatile unsigned char*)(PROBE_BASE + (uint64_t)slot*0x1000 + slot_offset(slot)));
    settle(SETTLE);
}
