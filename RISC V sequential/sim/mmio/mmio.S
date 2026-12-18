    .section .text.init
    .globl _start
_start:
    lui   t0, 0x80000
    li    t1, 0x2A5
    sw    t1, 0(t0)
    lw    t2, 8(t0)
    sw    t2, 4(t0)
    lw    t3, 16(t0)
    lw    t4, 16(t0)
    sub   t5, t4, t3
    sw    t5, 0x100(zero)
    lw    t6, 0(t0)
    sw    t6, 0x104(zero)
    lw    a0, 12(t0)
    sw    a0, 0x108(zero)
    lb    a1, 8(t0)
    sw    a1, 0x10C(zero)
    li    a2, 0xFFC
    li    a3, 1
    sw    a3, 0(a2)
1:  j     1b
