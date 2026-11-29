#include "sender.h"
#include "channel_common.h"
void sender_setup(void){ TOUCH[0](g_dummy); settle(SETTLE); }   /* warm the dummy line */
void sender_send(int slot, int bit){
    touchfn T = TOUCH[slot % REGION_PAGES];                     /* this slot's PC (vary_pc) */
    if (bit)
        T((volatile unsigned char*)(VICTIM_BASE + (uint64_t)slot*0x1000 + slot_offset(slot)));
    else
        T(g_dummy);
    settle(SETTLE);
}
