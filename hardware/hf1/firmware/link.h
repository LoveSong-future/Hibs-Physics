#ifndef HF1_LINK_H
#define HF1_LINK_H
#include <stdint.h>

// MSB-first CRC-8, poly 0x07, init 0, no reflection or final XOR.
static inline uint8_t crc8(uint16_t word) {
    uint8_t c = 0;
    for (int i=0; i<16; i++) {
        uint8_t feedback = (c >> 7) ^ (word >> 15);
        c <<= 1;
        if (feedback) c ^= 7;
        word <<= 1;
    }
    return c;
}
typedef struct { uint32_t bits; uint8_t left; } Receiver;
// Intervals are timer ticks (8 us). An overlong gap is passed as 0.
static inline uint8_t accept(Receiver *s, uint8_t dt, uint16_t *word) {
    if (dt>=82 && dt<=121) {
        s->bits=0;
        s->left=24;
    } else if (s->left) {
        uint8_t b = dt>=40 && dt<=61;
        if (!b && (dt<19 || dt>31)) { s->left=0; return 0; }
        s->bits=(s->bits<<1)|b;
        if (!--s->left && crc8(s->bits>>8)==(uint8_t)s->bits) {
            *word=s->bits>>8;
            return 1;
        }
    }
    return 0;
}
#endif
