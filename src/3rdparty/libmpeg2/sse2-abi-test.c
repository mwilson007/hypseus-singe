#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* On Windows these are the native calling convention; explicit for the
 * host-side ABI emulation check as well. */
extern __attribute__((ms_abi)) void mpeg2_idct_copy_sse2(int16_t*, uint8_t*, int);
extern __attribute__((ms_abi)) void mpeg2_idct_add_sse2(int, int16_t*, uint8_t*, int);
#define EACH_XMM(F) F(6,0) F(7,16) F(8,32) F(9,48) F(10,64) F(11,80) F(12,96) F(13,112) F(14,128) F(15,144)
#define SET_XMM(r,o) "movdqu " #o "(%0), %%xmm" #r "\n\t"
#define GET_XMM(r,o) "movdqu %%xmm" #r ", " #o "(%0)\n\t"

/* Compile this probe without compiler-generated vector register use. */
static __attribute__((sysv_abi,noinline,noipa,target("general-regs-only")))
int probe(int add, const uint8_t *seed, uint8_t *got, int16_t *block, uint8_t *dest)
{
    int i;
    __asm__ volatile(EACH_XMM(SET_XMM) : : "r"(seed) : "memory");
    if (add)
        mpeg2_idct_add_sse2(0, block, dest, 8);
    else
        mpeg2_idct_copy_sse2(block, dest, 8);
    __asm__ volatile(EACH_XMM(GET_XMM) : : "r"(got) : "memory");
    __asm__ volatile("emms");
    for (i = 0; i < 160; ++i)
        if (seed[i] != got[i])
            return 1;
    return 0;
}
int main(void)
{
    uint8_t seed[160], got[160], dest[64];
    int16_t block[64] __attribute__((aligned(16)));
    int i, mode;
    for (i=0; i<160; ++i) seed[i]=(uint8_t)(3*i+7);
    for (mode=0; mode<2; ++mode) {
        memset(block,0,sizeof block);
        memset(dest,64,sizeof dest);
        block[0]=1024;
        block[1]=128;
        if (probe(mode,seed,got,block,dest)) {
            fprintf(stderr,"SSE2 %s violated XMM6-XMM15 preservation\n",mode?"add":"copy");
            return 1;
        }
        for (i=0; i<64; ++i) if (block[i]) return 2;
    }
    puts("PASS: SSE2 copy and add preserve XMM6-XMM15");
    return 0;
}
