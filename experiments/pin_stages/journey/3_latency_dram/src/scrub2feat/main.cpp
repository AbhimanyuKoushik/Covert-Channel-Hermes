#include "channel_common.h"
#include "sender.h"
#include "receiver.h"
#include <string.h>
/* One process, one executed interleaving: per slot the SENDER acts, then the
 * RECEIVER probes. That program order IS the time-sliced interleaving -- there is
 * no scheduler and no second thread.  argv[1] = secret as a 0/1 string. */
static const char* DEFAULT_SECRET = "10110010111001010100";
int main(int argc, char** argv){
    const char* secret = (argc > 1) ? argv[1] : DEFAULT_SECRET;
    int nbits = (int)strlen(secret);
    channel_map_regions();
    sender_setup();
    int slot = 0;
    for (int b = 0; b < nbits; b++){
        int bit = (secret[b] == '1');
        for (int k = 0; k < REPEAT; k++){     /* each bit over REPEAT slots */
            sender_send(slot, bit);           /* sender.cpp   */
            receiver_probe(slot);             /* receiver.cpp */
            slot++;
        }
    }
    return 0;
}
