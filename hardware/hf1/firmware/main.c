#define F_CPU 8000000UL
#include <avr/io.h>
#include <avr/power.h>
#include <util/delay.h>
#include "link.h"
#include "lattice.h"
#define P _BV(PB0)
#define N _BV(PB1)
#define CLK _BV(PB2)
#define ROLE _BV(PB3)
#define DATA _BV(PB4)

// Test equipment samples DATA on each rising CLK. No clock between words.
static void monitor(uint16_t w) {
    for(uint8_t i=0;i<16;i++) {
        if (w&0x8000) PORTB|=DATA; else PORTB&=~DATA;
        _delay_us(5);
        PORTB|=CLK;
        _delay_us(5);
        PORTB&=~CLK;
        w<<=1;
    }
}
static void pulse(void) {
    PORTB=ROLE|P;
    _delay_us(60);
    PORTB=ROLE|N;
}
static void transmit(void) {
    PORTB=ROLE|N;
    DDRB=P|N|CLK|DATA;
    uint8_t seq=0;
    for (;;) {
        // Read each configuration twice: (charge,phase) and lattice energy.
        uint8_t k=seq>>1, mode=(k>>3)&3;
        uint8_t start=mode==0 ? 3 : 0;
        uint8_t len=(mode&1) ? 0 : 1;
        int8_t c=(mode==1) ? 1 : (mode==3 ? -1 : 0);
        uint8_t twist=(uint8_t)(k*37);
        uint8_t edges[4]={twist,13,(uint8_t)(-twist-13),(uint8_t)((k+1)*16)};
        Result r=evaluate(0xe4,start,len,0,c,edges);
        uint16_t w=encode(r,mode&1,seq++&1);
        uint32_t packet=((uint32_t)w<<8)|crc8(w);
        monitor(w);
        _delay_ms(5);
        pulse();
        _delay_us(740);
        pulse();
        for (uint8_t i=0;i<24;i++) {
            if (packet&0x800000UL) _delay_us(340); else _delay_us(140);
            pulse();
            packet<<=1;
        }
    }
}
static void receive(void) {
    DIDR0=_BV(AIN0D)|_BV(AIN1D);
    ACSR=_BV(ACI)|_BV(ACIS1)|_BV(ACIS0); // AIN0 versus AIN1, clear pending comparator edge
    TCCR0B=_BV(CS01)|_BV(CS00);
    Receiver s={0};
    for (;;) {
        // Use the latched rising-edge flag, not software pulse width.
        if (ACSR&_BV(ACI)) {
            uint8_t dt=TCNT0;
            TCNT0=0;
            if (TIFR&_BV(TOV0)) dt=0;
            TIFR=_BV(TOV0);
            ACSR=_BV(ACI)|_BV(ACIS1)|_BV(ACIS0);
            uint16_t w;
            if (accept(&s,dt,&w)) monitor(w);
        }
    }
}
int main(void) {
    clock_prescale_set(clock_div_1);
    PORTB=ROLE;
    DDRB=CLK|DATA;
    _delay_ms(10);
    if (PINB&ROLE) receive(); else transmit();
}
