# Board demo: LEDR follows SW, HEX shows CYCLE >> 20, or SW while KEY1 is held.
    .section .text.init
    .globl _start
_start:
    lui   t0, 0x80000
loop:
    lw    t1, 8(t0)
    sw    t1, 0(t0)
    lw    t2, 12(t0)
    andi  t2, t2, 2
    bnez  t2, show_sw
    lw    t3, 16(t0)
    srli  t3, t3, 20
    sw    t3, 4(t0)
    j     loop
show_sw:
    sw    t1, 4(t0)
    j     loop
