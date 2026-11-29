#include "channel_common.h"
#include <sys/mman.h>
volatile unsigned char* g_dummy = 0;

/* 64 one-line load functions -> 64 distinct load PCs (vary_pc), as in Stage 3. */
#define T1(n) __attribute__((noinline)) static void t##n(volatile unsigned char* p){ (void)*p; }
#define T8(h) T1(h##0) T1(h##1) T1(h##2) T1(h##3) T1(h##4) T1(h##5) T1(h##6) T1(h##7)
T8(0) T8(1) T8(2) T8(3) T8(4) T8(5) T8(6) T8(7)
#define R8(h) t##h##0,t##h##1,t##h##2,t##h##3,t##h##4,t##h##5,t##h##6,t##h##7
touchfn TOUCH[64] = { R8(0),R8(1),R8(2),R8(3),R8(4),R8(5),R8(6),R8(7) };

__attribute__((noinline)) void settle(int k){
    __asm__ volatile("1:\n\tsubl $1,%0\n\tjg 1b\n\t" : "+r"(k) : : "cc");
}
uint64_t slot_offset(int slot){ return (0x41ULL * (uint64_t)(slot + 1)) & 0xFFFULL; }

static inline volatile unsigned char* at(uint64_t base, int page, int row){
    return (volatile unsigned char*)(base + (uint64_t)page * 0x1000 + slot_offset(row));
}

static void* mapf(uint64_t b, unsigned long l){
    return mmap((void*)b, l, PROT_READ|PROT_WRITE, MAP_FIXED|MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
}
void channel_map_regions(void){
    unsigned long span = (unsigned long)REGION_PAGES * 0x1000;
    mapf(PROBE_BASE, span); mapf(VICTIM_BASE, span);
    mapf(DUMMY_BASE, 0x1000); mapf(PRIME_BASE, span);
    g_dummy = (volatile unsigned char*)(DUMMY_BASE + DUMMY_OFF);
}

/* PRIME: one cold miss (+1/feature) then `depth` on-chip hits (-1/feature each),
 * driving this row's sum toward its primed floor (below -17 where possible). */
void row_prime(int page, int row, int depth){
    if (depth <= 0) return;
    touchfn T = TOUCH[row % 64];
    volatile unsigned char* p = at(PRIME_BASE, page, row);
    T(p); settle(SETTLE);
    for (int i = 0; i < depth; i++){ T(p); settle(PRIME_SETTLE); }
}
/* SENDER: for bit 1, a fresh off-chip miss on this row (lifts the sum); for bit 0,
 * touch the resident dummy line (no off-chip event). */
void row_send(int page, int row, int bit){
    touchfn T = TOUCH[row % 64];
    if (bit) T(at(VICTIM_BASE, page, row));
    else     T(g_dummy);
    settle(SETTLE);
}
/* RECEIVER: read this row at a fresh page -> POPET prints a [PERC_LOG] line. */
void row_probe(int page, int row){
    touchfn T = TOUCH[row % 64];
    T(at(PROBE_BASE, page, row));
    settle(SETTLE);
}
