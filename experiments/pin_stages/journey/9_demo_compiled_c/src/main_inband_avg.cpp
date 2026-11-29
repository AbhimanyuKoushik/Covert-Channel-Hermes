#include "channel_common.h"
#include <string.h>
#include <stdlib.h>
/* LATENCY-optimized in-band channel (Stage 12).
 * ---------------------------------------------------------------------------
 * A real attacker observes LOAD LATENCY, not the internal predictor bit. Latency
 * is noisy because a non-DDRP probe's DRAM access is ~272 (row-buffer hit) or
 * ~372 (row-buffer miss) at random, while a DDRP (predicted) probe is ~221. Two
 * denoisers, stacked:
 *
 *   (1) in-band differential calibration: for each bit, measure this row's
 *       latency-for-0 and latency-for-1 in the SAME run (same DRAM/ASLR context)
 *       and decode the payload RELATIVE to them -- not against an absolute
 *       threshold learned on a different run.
 *   (2) median-of-K: measure each of {0, 1, payload} as K independent probes on K
 *       FRESH pages of the row. Fresh pages map to different DRAM rows/banks, so
 *       their row-buffer states vary independently; the per-group MEDIAN latency
 *       averages out the 272/372 noise.
 *
 * Record order per bit: [K probes @ send 0][K @ send 1][K @ payload].
 * argv[1]=secret, argv[2]=K (default 3), argv[3]=prime depth (default 16).
 */
static const char* DEFAULT_SECRET =
    "101100101110010101001011001011100101010010110010111001010100";   /* 60 bits */
int main(int argc, char** argv){
    const char* secret = (argc > 1) ? argv[1] : DEFAULT_SECRET;
    int nbits = (int)strlen(secret);
    int K     = (argc > 2) ? atoi(argv[2]) : 3;
    int depth = (argc > 3) ? atoi(argv[3]) : 16;
    channel_map_regions();
    row_send(0, 0, 0);                        /* warm the dummy line */
    int page = 0;
    for (int b = 0; b < nbits; b++){
        int row = b, payload = (secret[b] == '1');
        for (int e = 0; e < 3; e++){          /* 0=send0  1=send1  2=payload */
            int sbit = (e == 0) ? 0 : (e == 1) ? 1 : payload;
            for (int j = 0; j < K; j++){
                row_prime(page, row, depth);
                row_send (page, row, sbit);
                row_probe(page, row);
                page++;                        /* fresh page => independent DRAM row */
            }
        }
    }
    return 0;
}
