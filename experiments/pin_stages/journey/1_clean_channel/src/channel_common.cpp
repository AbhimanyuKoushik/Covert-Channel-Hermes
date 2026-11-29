#include "channel_common.h"
#include <sys/mman.h>

volatile unsigned char* g_dummy = 0;

/* THE shared load instruction. noinline + volatile + -O0 => really emitted and
 * never inlined, so sender and receiver share exactly one load PC. */
__attribute__((noinline)) void touch(volatile unsigned char* p){ (void)*p; }

/* Register-only delay (no memory ops), so POPET sees ONLY the channel's loads. */
__attribute__((noinline)) void settle(int k){
    __asm__ volatile("1:\n\tsubl $1,%0\n\tjg 1b\n\t" : "+r"(k) : : "cc");
}

/* Per-slot offset. 0x41 = 0b0100_0001 sets bit 0 (-> v_cl_offset, feature 11)
 * and bit 6 (-> voffset, feature 5), so multiplying by (slot+1) advances BOTH
 * feature fields together: consecutive slots own distinct rows in both. */
uint64_t slot_offset(int slot){ return (0x41ULL * (uint64_t)(slot + 1)) & 0xFFFULL; }

static void* mapf(uint64_t base, unsigned long len){
    return mmap((void*)base, len, PROT_READ|PROT_WRITE,
                MAP_FIXED|MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
}
void channel_map_regions(void){
    unsigned long span = (unsigned long)REGION_PAGES * 0x1000;
    mapf(PROBE_BASE, span);
    mapf(VICTIM_BASE, span);
    mapf(DUMMY_BASE, 0x1000);
    g_dummy = (volatile unsigned char*)(DUMMY_BASE + DUMMY_OFF);
}
