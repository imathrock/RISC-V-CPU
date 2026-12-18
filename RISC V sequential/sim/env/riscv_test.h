// Minimal riscv-tests environment: no CSRs, no traps, no ecall.
// Pass: store 1 to TOHOST. Fail: store (TESTNUM << 1) | 1. Then spin.
#ifndef _ENV_MINIMAL_H
#define _ENV_MINIMAL_H

#define TOHOST 0xFFC

#define RVTEST_RV32U .macro init; .endm
#define RVTEST_RV64U RVTEST_RV32U
#define RVTEST_RV32M RVTEST_RV32U
#define RVTEST_RV64M RVTEST_RV32U

#define TESTNUM gp

#define RVTEST_CODE_BEGIN       \
        .section .text.init;    \
        .globl _start;          \
_start:                         \
        li TESTNUM, 0;

#define RVTEST_CODE_END         \
1:      j 1b;

#define RVTEST_PASS             \
        li t5, TOHOST;          \
        li t6, 1;               \
        sw t6, 0(t5);           \
1:      j 1b;

#define RVTEST_FAIL             \
        li t5, TOHOST;          \
        slli t6, TESTNUM, 1;    \
        ori t6, t6, 1;          \
        sw t6, 0(t5);           \
1:      j 1b;

#define RVTEST_DATA_BEGIN .data; .align 4;
#define RVTEST_DATA_END

#endif
