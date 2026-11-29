/* channel_real.c
 *
 * The working covert channel on the real upstream Hermes config (ocp_hermes.ini:
 * features 5,8,9,11,16, threshold -17). It leaks bits through POPET by controlling
 * whether the predictor fires a DDRP prefetch on a shared perceptron row: a probe
 * that gets the prefetch comes back fast (bit 1), one that does not comes back slow
 * (bit 0).
 *
 * The whole reason this file exists as assembly is CONTROL over the instruction
 * stream -- the interesting part is one big __asm__ volatile block further down, and
 * the comments explain each piece where it shows up. The short version of "why not
 * plain C": feature 16 keys the perceptron on the last four load PCs, and ordinary
 * compiled C sprays uncontrolled stack/return loads into that window, which wrecks
 * the channel (~50% on random data). Assembly lets us keep that window clean.
 *
 * Build:  gcc -O0 -no-pie channel_real.c -o channel_real
 * Trace:  setarch $(uname -m) -R $PIN -t champsim_tracer.so -o t.raw -- ./channel_real
 * Decode: probe load (addr 0x1...) latency <250 => bit 1, else bit 0   (see decode.py)
 */
#include <sys/mman.h>
#include <stdint.h>
#define SPAN (4096UL*4096UL)
// M() just mmaps a region at a fixed address so we control the low address bits
// (those bits are what POPET hashes into a perceptron row).
static inline void* M(uint64_t b,uint64_t n){return mmap((void*)b,n,PROT_READ|PROT_WRITE,MAP_FIXED|MAP_PRIVATE|MAP_ANONYMOUS,-1,0);}
int main(void){
  // Four regions, each at a known base: VICTIM (0x20000000, off-chip misses = bit 1),
  // PROBE (0x10000000, the receiver's loads we time), the big DDRP target
  // (0x50000000), and a small DUMMY page (0x70000000, resident hits = bit 0).
  M(536870912UL,SPAN); M(268435456UL,SPAN); M(1342177280UL,SPAN); M(1879048192UL,4096UL);
  volatile unsigned char t; (void)t;
  // Priming pass: touch each slot's own row a couple of times so its perceptron sum
  // sits just below -17. From there a single victim miss is enough to tip it over and
  // make DDRP fire -- which is exactly how a 1 becomes visible.
  t=*(volatile unsigned char*)(1879048192UL+2560UL);
  t=*(volatile unsigned char*)(536870912UL+0*4096UL+65UL);
  t=*(volatile unsigned char*)(536870912UL+1*4096UL+130UL);
  t=*(volatile unsigned char*)(536870912UL+2*4096UL+195UL);
  t=*(volatile unsigned char*)(536870912UL+3*4096UL+260UL);
  t=*(volatile unsigned char*)(536870912UL+4*4096UL+325UL);
  t=*(volatile unsigned char*)(536870912UL+5*4096UL+390UL);
  t=*(volatile unsigned char*)(536870912UL+6*4096UL+455UL);
  t=*(volatile unsigned char*)(536870912UL+7*4096UL+520UL);
  t=*(volatile unsigned char*)(536870912UL+8*4096UL+585UL);
  t=*(volatile unsigned char*)(536870912UL+9*4096UL+650UL);
  t=*(volatile unsigned char*)(536870912UL+10*4096UL+715UL);
  t=*(volatile unsigned char*)(536870912UL+11*4096UL+780UL);
  t=*(volatile unsigned char*)(536870912UL+12*4096UL+845UL);
  t=*(volatile unsigned char*)(536870912UL+13*4096UL+910UL);
  t=*(volatile unsigned char*)(536870912UL+14*4096UL+975UL);
  t=*(volatile unsigned char*)(536870912UL+15*4096UL+1040UL);
  t=*(volatile unsigned char*)(536870912UL+16*4096UL+1105UL);
  t=*(volatile unsigned char*)(536870912UL+17*4096UL+1170UL);
  t=*(volatile unsigned char*)(536870912UL+18*4096UL+1235UL);
  t=*(volatile unsigned char*)(536870912UL+19*4096UL+1300UL);
  t=*(volatile unsigned char*)(536870912UL+20*4096UL+1365UL);
  t=*(volatile unsigned char*)(536870912UL+21*4096UL+1430UL);
  t=*(volatile unsigned char*)(536870912UL+22*4096UL+1495UL);
  t=*(volatile unsigned char*)(536870912UL+23*4096UL+1560UL);
  t=*(volatile unsigned char*)(536870912UL+24*4096UL+1625UL);
  t=*(volatile unsigned char*)(536870912UL+25*4096UL+1690UL);
  t=*(volatile unsigned char*)(536870912UL+26*4096UL+1755UL);
  t=*(volatile unsigned char*)(536870912UL+27*4096UL+1820UL);
  t=*(volatile unsigned char*)(536870912UL+28*4096UL+1885UL);
  t=*(volatile unsigned char*)(536870912UL+29*4096UL+1950UL);
  t=*(volatile unsigned char*)(536870912UL+30*4096UL+2015UL);
  t=*(volatile unsigned char*)(536870912UL+31*4096UL+2080UL);
  t=*(volatile unsigned char*)(536870912UL+32*4096UL+2145UL);
  t=*(volatile unsigned char*)(536870912UL+33*4096UL+2210UL);
  t=*(volatile unsigned char*)(536870912UL+34*4096UL+2275UL);
  t=*(volatile unsigned char*)(536870912UL+35*4096UL+2340UL);
  t=*(volatile unsigned char*)(536870912UL+36*4096UL+2405UL);
  t=*(volatile unsigned char*)(536870912UL+37*4096UL+2470UL);
  t=*(volatile unsigned char*)(536870912UL+38*4096UL+2535UL);
  t=*(volatile unsigned char*)(536870912UL+39*4096UL+2600UL);
  t=*(volatile unsigned char*)(536870912UL+40*4096UL+2665UL);
  t=*(volatile unsigned char*)(536870912UL+41*4096UL+2730UL);
  t=*(volatile unsigned char*)(536870912UL+42*4096UL+2795UL);
  t=*(volatile unsigned char*)(536870912UL+43*4096UL+2860UL);
  t=*(volatile unsigned char*)(536870912UL+44*4096UL+2925UL);
  t=*(volatile unsigned char*)(536870912UL+45*4096UL+2990UL);
  t=*(volatile unsigned char*)(536870912UL+46*4096UL+3055UL);
  t=*(volatile unsigned char*)(536870912UL+47*4096UL+3120UL);
  t=*(volatile unsigned char*)(536870912UL+48*4096UL+3185UL);
  t=*(volatile unsigned char*)(536870912UL+49*4096UL+3250UL);
  t=*(volatile unsigned char*)(536870912UL+50*4096UL+3315UL);
  t=*(volatile unsigned char*)(536870912UL+51*4096UL+3380UL);
  t=*(volatile unsigned char*)(536870912UL+52*4096UL+3445UL);
  t=*(volatile unsigned char*)(536870912UL+53*4096UL+3510UL);
  t=*(volatile unsigned char*)(536870912UL+54*4096UL+3575UL);
  t=*(volatile unsigned char*)(536870912UL+55*4096UL+3640UL);
  t=*(volatile unsigned char*)(536870912UL+56*4096UL+3705UL);
  t=*(volatile unsigned char*)(536870912UL+57*4096UL+3770UL);
  t=*(volatile unsigned char*)(536870912UL+58*4096UL+3835UL);
  t=*(volatile unsigned char*)(536870912UL+59*4096UL+3900UL);
  // ===========================================================================
  // THE HOT LOOP. One "slot" per POPET perceptron row; each slot plants one
  // secret bit on its own row and then reads it back. POPET picks a row from
  // (load PC, in-page offset) and IGNORES the page number -- that is the whole
  // trick: prime, send and probe can live on three different pages yet land on
  // the SAME row as long as they share a PC and an in-page offset.
  //
  // Every slot is the identical four-pass dance (PRIME, PRIME, SEND, PROBE);
  // only the addresses change, and with them the row and the bit. On this real
  // config (threshold -17) a fresh row already fires, so we must first prime it
  // DOWN with two resident hits; then one send-miss lifts a bit-1 row back
  // across the threshold while a bit-0 send (a hit) leaves it below. Walking a
  // SINGLE load instruction through the four addresses with cmove is what keeps
  // feature 16's "last four load PCs" window frozen -- the one thing plain
  // compiled C could never hold still. Each slot banner below names its bit.
  // ===========================================================================
  __asm__ volatile(
    // ---- slot 0: bit 0  (SEND -> resident DUMMY hit) ----
    // Three addresses, all sharing in-page offset 0x41 so they alias ONE row:
    "movabs $536870977, %%r8\n"      // r8  = 0x20000041  PRIME: resident -> HIT, drags the row sum DOWN
    "movabs $1879050752, %%r10\n"    // r10 = 0x70000A00  SEND : DUMMY page, a HIT -> row stays low => bit 0
    "movabs $268435521, %%r11\n"     // r11 = 0x10000041  PROBE: fresh page -> MISS; this is the load we time
    "mov $4, %%ecx\n"                // four passes, counted down: PRIME, PRIME, SEND, PROBE
    ".Lslot0:\n"
    "  mov (%%r8), %%bl\n"           // the ONE shared-PC load (same PC every pass); %bl is a scratch byte
    "mov $600, %%edx\n .Ls1: dec %%edx\n jnz .Ls1\n"   // register-only settle: let the miss + any DDRP finish. Touches NO memory, so feature 16 PC history stays clean.
    "  dec %%ecx\n"                  // mark this pass done
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"   // after the 2nd prime pass, swing r8 to the SEND address
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"   // after the send pass, swing r8 to the PROBE address
    "  test %%ecx, %%ecx\n  jnz .Lslot0\n"     // repeat until all four passes are spent
    // ---- slot 1: bit 1  (SEND -> fresh page miss) ----
    "movabs $536875138, %%r8\n"
    "movabs $1342181506, %%r10\n"
    "movabs $268439682, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot1:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls2: dec %%edx\n jnz .Ls2\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot1\n"
    // ---- slot 2: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536879299, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268443843, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot2:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls3: dec %%edx\n jnz .Ls3\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot2\n"
    // ---- slot 3: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536883460, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268448004, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot3:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls4: dec %%edx\n jnz .Ls4\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot3\n"
    // ---- slot 4: bit 1  (SEND -> fresh page miss) ----
    "movabs $536887621, %%r8\n"
    "movabs $1342193989, %%r10\n"
    "movabs $268452165, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot4:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls5: dec %%edx\n jnz .Ls5\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot4\n"
    // ---- slot 5: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536891782, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268456326, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot5:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls6: dec %%edx\n jnz .Ls6\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot5\n"
    // ---- slot 6: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536895943, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268460487, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot6:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls7: dec %%edx\n jnz .Ls7\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot6\n"
    // ---- slot 7: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536900104, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268464648, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot7:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls8: dec %%edx\n jnz .Ls8\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot7\n"
    // ---- slot 8: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536904265, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268468809, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot8:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls9: dec %%edx\n jnz .Ls9\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot8\n"
    // ---- slot 9: bit 1  (SEND -> fresh page miss) ----
    "movabs $536908426, %%r8\n"
    "movabs $1342214794, %%r10\n"
    "movabs $268472970, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot9:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls10: dec %%edx\n jnz .Ls10\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot9\n"
    // ---- slot 10: bit 1  (SEND -> fresh page miss) ----
    "movabs $536912587, %%r8\n"
    "movabs $1342218955, %%r10\n"
    "movabs $268477131, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot10:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls11: dec %%edx\n jnz .Ls11\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot10\n"
    // ---- slot 11: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536916748, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268481292, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot11:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls12: dec %%edx\n jnz .Ls12\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot11\n"
    // ---- slot 12: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536920909, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268485453, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot12:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls13: dec %%edx\n jnz .Ls13\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot12\n"
    // ---- slot 13: bit 1  (SEND -> fresh page miss) ----
    "movabs $536925070, %%r8\n"
    "movabs $1342231438, %%r10\n"
    "movabs $268489614, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot13:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls14: dec %%edx\n jnz .Ls14\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot13\n"
    // ---- slot 14: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536929231, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268493775, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot14:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls15: dec %%edx\n jnz .Ls15\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot14\n"
    // ---- slot 15: bit 1  (SEND -> fresh page miss) ----
    "movabs $536933392, %%r8\n"
    "movabs $1342239760, %%r10\n"
    "movabs $268497936, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot15:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls16: dec %%edx\n jnz .Ls16\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot15\n"
    // ---- slot 16: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536937553, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268502097, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot16:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls17: dec %%edx\n jnz .Ls17\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot16\n"
    // ---- slot 17: bit 1  (SEND -> fresh page miss) ----
    "movabs $536941714, %%r8\n"
    "movabs $1342248082, %%r10\n"
    "movabs $268506258, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot17:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls18: dec %%edx\n jnz .Ls18\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot17\n"
    // ---- slot 18: bit 1  (SEND -> fresh page miss) ----
    "movabs $536945875, %%r8\n"
    "movabs $1342252243, %%r10\n"
    "movabs $268510419, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot18:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls19: dec %%edx\n jnz .Ls19\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot18\n"
    // ---- slot 19: bit 1  (SEND -> fresh page miss) ----
    "movabs $536950036, %%r8\n"
    "movabs $1342256404, %%r10\n"
    "movabs $268514580, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot19:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls20: dec %%edx\n jnz .Ls20\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot19\n"
    // ---- slot 20: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536954197, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268518741, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot20:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls21: dec %%edx\n jnz .Ls21\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot20\n"
    // ---- slot 21: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536958358, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268522902, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot21:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls22: dec %%edx\n jnz .Ls22\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot21\n"
    // ---- slot 22: bit 1  (SEND -> fresh page miss) ----
    "movabs $536962519, %%r8\n"
    "movabs $1342268887, %%r10\n"
    "movabs $268527063, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot22:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls23: dec %%edx\n jnz .Ls23\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot22\n"
    // ---- slot 23: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536966680, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268531224, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot23:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls24: dec %%edx\n jnz .Ls24\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot23\n"
    // ---- slot 24: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536970841, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268535385, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot24:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls25: dec %%edx\n jnz .Ls25\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot24\n"
    // ---- slot 25: bit 1  (SEND -> fresh page miss) ----
    "movabs $536975002, %%r8\n"
    "movabs $1342281370, %%r10\n"
    "movabs $268539546, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot25:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls26: dec %%edx\n jnz .Ls26\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot25\n"
    // ---- slot 26: bit 1  (SEND -> fresh page miss) ----
    "movabs $536979163, %%r8\n"
    "movabs $1342285531, %%r10\n"
    "movabs $268543707, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot26:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls27: dec %%edx\n jnz .Ls27\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot26\n"
    // ---- slot 27: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536983324, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268547868, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot27:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls28: dec %%edx\n jnz .Ls28\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot27\n"
    // ---- slot 28: bit 1  (SEND -> fresh page miss) ----
    "movabs $536987485, %%r8\n"
    "movabs $1342293853, %%r10\n"
    "movabs $268552029, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot28:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls29: dec %%edx\n jnz .Ls29\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot28\n"
    // ---- slot 29: bit 1  (SEND -> fresh page miss) ----
    "movabs $536991646, %%r8\n"
    "movabs $1342298014, %%r10\n"
    "movabs $268556190, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot29:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls30: dec %%edx\n jnz .Ls30\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot29\n"
    // ---- slot 30: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $536995807, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268560351, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot30:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls31: dec %%edx\n jnz .Ls31\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot30\n"
    // ---- slot 31: bit 1  (SEND -> fresh page miss) ----
    "movabs $536999968, %%r8\n"
    "movabs $1342306336, %%r10\n"
    "movabs $268564512, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot31:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls32: dec %%edx\n jnz .Ls32\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot31\n"
    // ---- slot 32: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537004129, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268568673, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot32:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls33: dec %%edx\n jnz .Ls33\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot32\n"
    // ---- slot 33: bit 1  (SEND -> fresh page miss) ----
    "movabs $537008290, %%r8\n"
    "movabs $1342314658, %%r10\n"
    "movabs $268572834, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot33:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls34: dec %%edx\n jnz .Ls34\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot33\n"
    // ---- slot 34: bit 1  (SEND -> fresh page miss) ----
    "movabs $537012451, %%r8\n"
    "movabs $1342318819, %%r10\n"
    "movabs $268576995, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot34:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls35: dec %%edx\n jnz .Ls35\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot34\n"
    // ---- slot 35: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537016612, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268581156, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot35:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls36: dec %%edx\n jnz .Ls36\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot35\n"
    // ---- slot 36: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537020773, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268585317, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot36:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls37: dec %%edx\n jnz .Ls37\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot36\n"
    // ---- slot 37: bit 1  (SEND -> fresh page miss) ----
    "movabs $537024934, %%r8\n"
    "movabs $1342331302, %%r10\n"
    "movabs $268589478, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot37:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls38: dec %%edx\n jnz .Ls38\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot37\n"
    // ---- slot 38: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537029095, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268593639, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot38:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls39: dec %%edx\n jnz .Ls39\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot38\n"
    // ---- slot 39: bit 1  (SEND -> fresh page miss) ----
    "movabs $537033256, %%r8\n"
    "movabs $1342339624, %%r10\n"
    "movabs $268597800, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot39:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls40: dec %%edx\n jnz .Ls40\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot39\n"
    // ---- slot 40: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537037417, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268601961, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot40:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls41: dec %%edx\n jnz .Ls41\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot40\n"
    // ---- slot 41: bit 1  (SEND -> fresh page miss) ----
    "movabs $537041578, %%r8\n"
    "movabs $1342347946, %%r10\n"
    "movabs $268606122, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot41:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls42: dec %%edx\n jnz .Ls42\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot41\n"
    // ---- slot 42: bit 1  (SEND -> fresh page miss) ----
    "movabs $537045739, %%r8\n"
    "movabs $1342352107, %%r10\n"
    "movabs $268610283, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot42:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls43: dec %%edx\n jnz .Ls43\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot42\n"
    // ---- slot 43: bit 1  (SEND -> fresh page miss) ----
    "movabs $537049900, %%r8\n"
    "movabs $1342356268, %%r10\n"
    "movabs $268614444, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot43:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls44: dec %%edx\n jnz .Ls44\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot43\n"
    // ---- slot 44: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537054061, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268618605, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot44:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls45: dec %%edx\n jnz .Ls45\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot44\n"
    // ---- slot 45: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537058222, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268622766, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot45:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls46: dec %%edx\n jnz .Ls46\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot45\n"
    // ---- slot 46: bit 1  (SEND -> fresh page miss) ----
    "movabs $537062383, %%r8\n"
    "movabs $1342368751, %%r10\n"
    "movabs $268626927, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot46:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls47: dec %%edx\n jnz .Ls47\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot46\n"
    // ---- slot 47: bit 1  (SEND -> fresh page miss) ----
    "movabs $537066544, %%r8\n"
    "movabs $1342372912, %%r10\n"
    "movabs $268631088, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot47:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls48: dec %%edx\n jnz .Ls48\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot47\n"
    // ---- slot 48: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537070705, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268635249, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot48:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls49: dec %%edx\n jnz .Ls49\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot48\n"
    // ---- slot 49: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537074866, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268639410, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot49:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls50: dec %%edx\n jnz .Ls50\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot49\n"
    // ---- slot 50: bit 1  (SEND -> fresh page miss) ----
    "movabs $537079027, %%r8\n"
    "movabs $1342385395, %%r10\n"
    "movabs $268643571, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot50:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls51: dec %%edx\n jnz .Ls51\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot50\n"
    // ---- slot 51: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537083188, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268647732, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot51:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls52: dec %%edx\n jnz .Ls52\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot51\n"
    // ---- slot 52: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537087349, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268651893, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot52:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls53: dec %%edx\n jnz .Ls53\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot52\n"
    // ---- slot 53: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537091510, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268656054, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot53:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls54: dec %%edx\n jnz .Ls54\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot53\n"
    // ---- slot 54: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537095671, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268660215, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot54:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls55: dec %%edx\n jnz .Ls55\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot54\n"
    // ---- slot 55: bit 1  (SEND -> fresh page miss) ----
    "movabs $537099832, %%r8\n"
    "movabs $1342406200, %%r10\n"
    "movabs $268664376, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot55:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls56: dec %%edx\n jnz .Ls56\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot55\n"
    // ---- slot 56: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537103993, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268668537, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot56:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls57: dec %%edx\n jnz .Ls57\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot56\n"
    // ---- slot 57: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537108154, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268672698, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot57:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls58: dec %%edx\n jnz .Ls58\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot57\n"
    // ---- slot 58: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537112315, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268676859, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot58:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls59: dec %%edx\n jnz .Ls59\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot58\n"
    // ---- slot 59: bit 0  (SEND -> resident DUMMY hit) ----
    "movabs $537116476, %%r8\n"
    "movabs $1879050752, %%r10\n"
    "movabs $268681020, %%r11\n"
    "mov $4, %%ecx\n"
    ".Lslot59:\n"
    "  mov (%%r8), %%bl\n"
    "mov $600, %%edx\n .Ls60: dec %%edx\n jnz .Ls60\n"
    "  dec %%ecx\n"
    "  cmp $2, %%ecx\n  cmove %%r10, %%r8\n"
    "  cmp $1, %%ecx\n  cmove %%r11, %%r8\n"
    "  test %%ecx, %%ecx\n  jnz .Lslot59\n"
    ::: "r8","r10","r11","rbx","rcx","rdx","cc","memory");
  return 0;
}
