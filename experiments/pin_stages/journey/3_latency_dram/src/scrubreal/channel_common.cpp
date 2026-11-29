#include "channel_common.h"
#include <sys/mman.h>
volatile unsigned char* g_dummy = 0;

/* 64 one-line load functions -> 64 DISTINCT load PCs (this is vary_pc). Features
 * 8 & 16 hash the PC, so giving slot s its own PC (TOUCH[s]) separates them per
 * slot, exactly as slot_offset separates the offset-keyed features 5 & 11.
 * T1 defines one function; T8 defines eight; we expand t00..t77 = 64 functions. */
#define T1(n) __attribute__((noinline)) static void t##n(volatile unsigned char* p){ (void)*p; }
#define T8(h) T1(h##0) T1(h##1) T1(h##2) T1(h##3) T1(h##4) T1(h##5) T1(h##6) T1(h##7)
T8(0) T8(1) T8(2) T8(3) T8(4) T8(5) T8(6) T8(7)
#define R8(h) t##h##0,t##h##1,t##h##2,t##h##3,t##h##4,t##h##5,t##h##6,t##h##7
touchfn TOUCH[64] = { R8(0),R8(1),R8(2),R8(3),R8(4),R8(5),R8(6),R8(7) };

/* register-only delay (no memory ops): keeps POPET -- and feature 16's load-PC
 * history -- seeing ONLY the channel's own loads. */
/* DRAM-aware probing for the real config. The 8 scrub loads share ONE PC, so the
 * probe's last-4-load-PC history (feature 16) is the SAME constant before every
 * probe -- the scrub adds no feature-16 VARIANCE. (It nonetheless BACKFIRES: that
 * constant REPLACES the feature-16 variance the few usable slots relied on, so the
 * channel collapses -- see this stage's result. Closing a DRAM row needs a load,
 * and any load before the probe touches feature 16: denoising is self-defeating
 * on Hermes-as-proposed.) */
static uint64_t g_scrub_page=0;
__attribute__((noinline)) void row_scrub(void){
    volatile unsigned char* base=(volatile unsigned char*)(SCRUB_BASE + g_scrub_page*0x1000);
    for(int b=0;b<8;b++){ (void)*(base + (uint64_t)b*0x40); }
    g_scrub_page++;
}
__attribute__((noinline)) void settle(int k){
    __asm__ volatile("1:\n\tsubl $1,%0\n\tjg 1b\n\t" : "+r"(k) : : "cc");
}
uint64_t slot_offset(int slot){ return (0x41ULL * (uint64_t)(slot + 1)) & 0xFFFULL; }

static void* mapf(uint64_t b, unsigned long l){
    return mmap((void*)b, l, PROT_READ|PROT_WRITE, MAP_FIXED|MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
}
void channel_map_regions(void){
    unsigned long span = (unsigned long)REGION_PAGES * 0x1000;
    mapf(PROBE_BASE, span); mapf(VICTIM_BASE, span);
    mapf(DUMMY_BASE, 0x1000); mapf(PRIME_BASE, span); mapf(SCRUB_BASE, (unsigned long)256*0x1000);
    g_dummy = (volatile unsigned char*)(DUMMY_BASE + DUMMY_OFF);
}
