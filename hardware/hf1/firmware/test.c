#include "link.h"
#include "lattice.h"
#include <assert.h>
#include <stdio.h>
static void frame(uint16_t w, int flip, int drift) {
    Receiver s={0};
    uint16_t got=0;
    uint32_t bits=((uint32_t)w<<8)|crc8(w);
    if (flip>=0) bits ^= 1UL<<flip;
    assert(!accept(&s,100+drift,&got));
    for(int i=23;i>=0;i--) {
        int t=((bits>>i)&1)?50:25;
        assert(accept(&s,t+t*drift/100,&got)==(i==0 && flip<0));
    }
    if(flip<0) assert(got==w);
}
int main(void) {
    unsigned queries=0;
    for(int l=0;l<256;l++) {
        int ids[4],mask=0;
        for(int t=0;t<4;t++) { ids[t]=(l>>(2*t))&3; mask|=1<<ids[t]; }
        if(mask!=15) continue;
        for(int c=-8;c<8;c++) for(int a=0;a<4;a++)
        for(int len=0;len<4;len++) for(int v=0;v<4;v++) {
            uint8_t angles[4]={12,35,209,(uint8_t)queries};
            Result r=evaluate(l,a,len,v,c,angles);
            int q=0,e=0;
            for(int t=0;t<4;t++) {
                int f=c+((t-a+4)%4<len);
                e+=f*f; q+=f*((ids[t]==v)-(ids[(t+1)%4]==v));
            }
            assert(r.q==q && r.energy==e && r.loop==(uint8_t)queries);
            assert(encode(r,1,1)==(0x4000|e));
            assert(encode(r,1,0)==(((uint8_t)q<<8)|(uint8_t)queries));
            queries++;
        }
    }
    assert(queries==24576);
    puts("PASS 24576 firmware lattice queries");
    assert(crc8(0x3132)==0x72);
    for (unsigned w=0;w<65536;w++)
        for(int d=-15;d<=15;d+=15) frame(w,-1,d);
    for(int bit=0;bit<24;bit++) frame(0xff20,bit,0);
    Receiver s={0};
    uint16_t got=0;
    assert(!accept(&s,100,&got) && s.left==24);
    assert(!accept(&s,0,&got) && !s.left);
    assert(!accept(&s,100,&got) && s.left==24);
    assert(!accept(&s,35,&got) && !s.left);
    puts("PASS 196608 frames, 24 single-bit corruptions, timeout and invalid interval");
}
