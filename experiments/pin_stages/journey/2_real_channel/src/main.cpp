#include "channel_common.h"
#include "sender.h"
#include "receiver.h"
#include <string.h>
#include <stdlib.h>
/* Per slot: the attacker PRIMES the row down, the SENDER modulates the bit, the
 * attacker PROBES. argv[1] = secret (0/1 string), argv[2] = prime_count (def 16). */
static const char* DEFAULT_SECRET = "10110010111001010100";
int main(int argc, char** argv){
    const char* secret = (argc > 1) ? argv[1] : DEFAULT_SECRET;
    int nbits = (int)strlen(secret);
    int prime_count = (argc > 2) ? atoi(argv[2]) : 16;
    channel_map_regions();
    sender_setup();
    int slot = 0;
    for (int b = 0; b < nbits; b++){
        int bit = (secret[b] == '1');
        for (int k = 0; k < REPEAT; k++){
            receiver_prime(slot, prime_count);   /* receiver.cpp */
            sender_send(slot, bit);              /* sender.cpp   */
            receiver_probe(slot);                /* receiver.cpp */
            slot++;
        }
    }
    return 0;
}
