#include "sender.h"
#include "channel_common.h"
void sender_setup(void){
    touch(g_dummy);      /* bring the dummy line resident so Secret-0 is an L1 hit */
    settle(SETTLE);
}
void sender_send(int slot, int bit){
    if (bit)
        touch((volatile unsigned char*)(VICTIM_BASE + (uint64_t)slot*0x1000 + slot_offset(slot)));
        /* Secret 1: fresh uncached page at the slot offset -> DRAM miss ->
         * trains this slot's row +1 per feature (sum 0 -> +2). */
    else
        touch(g_dummy);
        /* Secret 0: cached dummy hit -> this slot's row is untouched (stays 0). */
    settle(SETTLE);      /* let the access retire and TRAIN before the probe */
}
