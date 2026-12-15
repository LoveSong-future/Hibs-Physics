#ifndef HF1_LATTICE_H
#define HF1_LATTICE_H
#include <stdint.h>
typedef struct { int8_t q; uint16_t energy; uint8_t loop; } Result;
// Positions in the cycle are ranks, never board addresses. Caller supplies a
// permutation of 0..3 and a circulation in [-8,7].
static inline Result evaluate(uint8_t labels, uint8_t start, uint8_t len,
                              uint8_t probe, int8_t c, const uint8_t edge[4]) {
    const uint8_t src=(labels>>(2*start))&3;
    const uint8_t dst=(labels>>(2*((start+len)&3)))&3;
    Result r={(probe==src)-(probe==dst),4*c*c+len*(2*c+1),
              edge[0]+edge[1]+edge[2]+edge[3]};
    return r;
}
static inline uint16_t encode(Result r, uint8_t half, uint8_t energy) {
    if (energy) return 0x4000 | r.energy;
    uint8_t ph=half ? r.loop : (uint8_t)(r.loop<<1);
    return ((uint16_t)(uint8_t)r.q<<8)|ph;
}
#endif
