#ifndef RECEIVER_H
#define RECEIVER_H
/* The RECEIVER (attacker): the cooperating party that READS the bit by timing a
 * probe load whose latency reveals whether POPET fired DDRP for this slot. */
void receiver_probe(int slot);
#endif
