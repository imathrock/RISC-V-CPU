---
title: Learning the RISC V ISA
date: 2026-09-28
tags: risc-v, isa
summary: Trying to read the manual and understand how the ISA works
---
## What's RISC V
RISC V is an open source family of ISAs that are free to use for people in academia and industry. It's defined to avoid implementation details and restrictions as much as possible, as the goal is to encourage research into different kinds of implementations and to avoid constraining what these implementations can do. 

RISC stands for Reduced Instruction Set Computer. There is a counterpart to this which is CISC Complex instruction set computer. All of your modern CPUs and GPUs use these complex ISAs where there exist a large range of instructions that attempt at doing in 1 instruction what a RISC computer might take many. An example of a CISC is x86, the architecture created by intel, licenced to amd, of which then amd created a 64 bit version (x86-64) and licenced to intel. A simple comparision between RISC V and x86 is to look at the number of instructions supported. The most complex RV64G set has 160 instructions, meanwhile x86 has over 1000 instructions!

Interesting thoughts aside, the one I plan on implementing is the RV32I ISA. There are 4 base ISAs and they are not compatible with each other but they can be made so from what I understand. The incompatibility exists so that implementing one should be enough and it need not satisfy the other ISA's requirements. Each one of these ISAs have their own optional extensions that one can use to expand and add features.

The memory address space of RISC V is circular, as in the address 0x00000000 is ahead of address 0xffffffff. I described the address using 4 bytes which is the addressable space of our specific ISA. 

## The RV32I Base Integer instruction set ver 2.1
There are a total of 40 instructions in the ISA. It does not support floating point operations, only integers. This set is designed to have 32 total registers. Unlike y86 which is the toy version of x86 we have registers such as stack pointer and base pointer register, there are none of those here. The register x0 is hardwired to be all zeros. There is one program counter register too. There are some control and status registers aswell. Each of these registers have a word size of 4 bytes, or 32 bits, hence the name RV*32I*. 

According to standard calling conventions:
- Register x1 holds return address for a call.
- Register x2 is the stack pointer
- Register x5 is the alternate link register. 

This design can also support 16 total registers but creating a 16 bit instruction would have been difficult because it's not possible to encode the complete ISA in 16 bits with 3 address format. There does however exist RV32E, which is a subset and supports 16 registers instead. Every instruction is 32 bits and every instruction must be aligned with a 4 byte memory boundary. Some architectures such as x86 and y86 support instructions of various sizes and they do not all have to be aligned to memory boundaries but that is a bit out of scope here and also not part of RV32I specifications.

The first 7 bits are always used for opcode, bits 0 to 6. The destination register **rd** is always defined from bits 7 to 11.

## Architecture

Lets look at an example instruction:

```assembly
mylable:    add  x5, x7, x6
```

This line adds contents of x7 and x6 into x5. mylabel is a label that is identified using ":". opcode is "add" and the registers are operands. 

These registers can also be referred using a completely alternate naming convention like:
```assembly
- x0: zero
- x1: ra # return address
- x2: sp # stack pointer
- x3: gp # global pointer
- x4: tp # thread pointer
- x5: t0 # temporaries
```
and a lot more. We would use them interchangably. 

Looking at some registers in more detail:
- x0, zero. hardwired to always contain zero, done so because it's useful.
- ra, x1. The *call* instruction does not push the return address to the stack it just stores it in ra. The *ret* instruction simply jumps to the address in ra. It's beneficial because we do not waste time fetching from memory the return address, but like only beneficial in leaf calls. If it's nested then better store it on the stack. 
- sp, In some computers the stack pointer is a dedicated register but in risc V you can use any general purpose register. By convention its x2. 
- a0 - a7 are all argument registers, by convention functions return in a0. These are to be not changed during a function call unless it's a nested call. 
- t0 - t6 are scratch registers as in they are to be worked on by the function, these are caller saved, a called function might tamper with them
- s0 - s11 are similar to temp registers. These are callee saved, like if they're used then they must save the old values and then bring them back after being used.
- gp is the global pointer, it's a pointer where global or static variables are kept to make addressing easier.
- tp is a thread pointer, thread specific variables are kept there. 

A detail to remember about the ISA is that destination *registers* come first in an instruction, as we saw they are represented by bits 7 to 11. But the store instructions have the *destination address* last.

## Arithmatic and logic instructions
These are how the logic instructions function
```assembly
add     rd, rs1, rs2    # rd = rs1 + rs2, register to register
addi    rd, rs1, imm12  # rd = rs1 + imm12, add immediate, number is signed, range is limited to +/- 2k.
# same for subtract
```
The difference between normal add and add immediate is in the opcode, one single bit is different, differentiating them. 

Here is the list of all Arithmatic and Logic instructions:
```assembly
add     rd,rs1,rs2  # rd = rs1 + rs2
sub     rd,rs1,rs2  # rd = rs1 - rs2
and     rd,rs1,rs2  # rd = rs1 & rs2
or      rd,rs1,rs2  # rd = rs1 | rs2
xor     rd,rs1,rs2  # rd = rs1 ^ rs2
sll     rd,rs1,rs2  # rd = rs1 << rs2
srl     rd,rs1,rs2  # rd = rs1 >> rs2
sra     rd,rs1,rs2  # rd = rs1 >>> rs2
slt     rd,rs1,rs2  # rd = (rs1 < rs2) ? 1 : 0
sltu    rd,rs1,rs2  # rd = (rs1 <u rs2) ? 1 : 0
```
- sll is shift left logical, srl is shift right logical, put zeros in the vacated bits. 
- sra is shift right arithmatic, where signed bit is extended instead of zeros. 
- slt is *set less than*, sets rd to be 1 or zero if rs1 less than rs2. sltu is same but for unsigned. 

It's the same for AL immediate. The second operand is replaced by the imm12 value and the name gets an i at the end, the only difference is that the sub instruction is not available, if you want to subtract just negate the immediate value.

## Load and store instructions
The following are the load instructions:
```assembly
lb  rd,imm(rs1)     # rd = mem[rs1+imm12], loads byte       , sign extended
lh  rd,imm(rs1)     # rd = mem[rs1+imm12], loads halfword   , sign extended
lw  rd,imm(rs1)     # rd = mem[rs1+imm12], loads word (4 bytes in our case)
lbu rd,imm(rs1)     # rd = mem[rs1+imm12], loads byte       , unsigned
lhu rd,imm(rs1)     # rd = mem[rs1+imm12], loads halfword   , unsigned
sb  rs2, imm12(rs1) # mem(rs1+imm12) = rs2
sh  rs2, imm12(rs1) # mem(rs1+imm12) = rs2
sw  rs2, imm12(rs1) # mem(rs1+imm12) = rs2
```
## Memory alignment
Memory in RISC V is aligned according to either the byte, halfword, word or doubleword. halfword is divisible by 2, word is by 4 and doubleword is by 8.

All instructions must be halfword aligned, since compressed instructions and full instructions can be intertwined so they must be halfword aligned. 

For load store of halfword and word, the alignment of the memory is implementation dependent. If they are not aligned then an exception can occur, causing a trap handler to run and terminate and report or align it, handle it and return. Or just let undefined behaviour happen, not advisable. 


## Conditional instructions
These are the instructions that affect the program counter register. 
for example:
```assembly
beq     rs1,rs2,imm12   # if rs1 ==  rs2, goto PC+imm12
```
These branch instructions are PC relative, as in it always goes to PC+imm12
Here are all the branch instructions:
```assembly
beq     rs1,rs2,imm12   # if rs1 ==  rs2, goto PC+imm12
bne     rs1,rs2,imm12   # if rs1 !=  rs2, goto PC+imm12
# signed comparisions
blt     rs1,rs2,imm12   # if rs1 <  rs2, goto PC+imm12. 
ble     rs1,rs2,imm12   # if rs1 <= rs2, goto PC+imm12. 
bgt     rs1,rs2,imm12   # if rs1 >  rs2, goto PC+imm12. 
bge     rs1,rs2,imm12   # if rs1 >= rs2, goto PC+imm12. 
# unsigned comparisions
bltu     rs1,rs2,imm12   # if rs1 <  rs2, goto PC+imm12. 
bleu     rs1,rs2,imm12   # if rs1 <= rs2, goto PC+imm12. 
bgtu     rs1,rs2,imm12   # if rs1 >  rs2, goto PC+imm12. 
bgeu     rs1,rs2,imm12   # if rs1 >= rs2, goto PC+imm12. 
```

### Misc instructions
```assembly
j       address     # jump to address
call    address     # ra = return address
ret                 # goto addr in ra
```
call jumps to the address and saves the return address in the ra register, when ret is called it jumps back to the address in ra. 
If ra is ever stored elsewhere then one can keep track of it, and restore it in ra as epilogue before ret is called. 

These are kind of psuedo-instructions as these can be replaced with a combination of other instructions. 

some more instructions:
```assembly
li      rd, imm     #load immediate : rd = value
la      rd, label   #load address:    rd = address
```
These are effectively the same instruction, they are probably different to make it easier for the assembler to run. 

### Syscall
```assembly
ecall
```
ecall is used to perform system calls. one must follow the calling conventions to setup arguments for the syscall functions. ecall reads the number in a7 and uses that number to invoke that particular syscall, it has no operand. 

```assembly
jal     rd,imm20
```
The jump and link instruction does the following: 
rd = return address
PC = PC + imm20 

```assembly
jalr    rd,imm12(rs1)
```
jump and link register
rd = return address
PC = PC + imm12

In cases where the jump is long, we change the PC in a different manner, we break it into the upper 20 bits and lower 20 bits. 
jump to a register with imm20 <<12 and then jump again with the remaining imm12. 

To simplify this there is another instruction:
```assembly
auipc   rd,imm20    # rd = PC+imm20
```
We can make long jumps PC relative. Benefit of PC relative instruction jumping is that it's address agnostic, you can copy and paste this code anywhere and it will still work. It's relocatable. 

Examples:
Long Jump, (PC-relative)
```assembly
auipc   t0, upper20
jalr    zero,lower12(t0)
```

Long call, (PC-relative)
```assembly
auipc   t0, upper20
jalr    ra,lower12(t0)
```
Difference is that we use the return address register. 


### Psuedo instructions
Psuedo instructions are instructions that are translated into lower level instructions. These are higher level assembly abstractions but underneath they simply repeat the base instructions. The following are all the psuedo instructions:

```assembly
ret                 # jalr zero,0(ra)
neg     rd,rs1      # sub   rd,zero,rs1
mov     rd,rs1      # addi  rd,rs1,0
not     rd,rs1      # xori  rd,rs1,-1
jr      reg         # jalr  zero,0(reg)
```

Some branch instructions are also psuedo, as shown:
```assembly
bgt     rs1,rs2,addr    # blt   rs2,rs1,addr
ble     rs1,rs2,addr    # bge   rs2,rs1,addr
bgtu    rs1,rs2,addr    # bltu   rs2,rs1,addr   unsigned
bleu    rs1,rs2,addr    # bgeu   rs2,rs1,addr   unsigned

# Assembler also provides these many zero comparision instructions
beqz    rs1,addr    # beq   rs1,zero,addr
bnez    rs1,addr    # bne   rs1,zero,addr
bltz    rs1,addr    # blt   rs1,zero,addr
blez    rs1,addr    # bge   zero,rs1,addr
bgtz    rs1,addr    # blt   zero,rs1,addr
bgez    rs1,addr    # bge   rs1,zero,addr
```
The li and la instructions are also psuedo instructions. They are emulated using the following:
```assembly
addi    rs1,zero,imm12    # if imm is 12 bits

lui     rs1,upper(imm20)
addi    rd,rd,imm12         # if 32 bits (>12 technically), splits into 2 instructions
```
The la, call and j are all psuedo instructions. 

## Assembler directives
```assembly
.byte   #integerExpr
.hword  #integerExpr
.half   #integerExpr
.word   #integerExpr
.dword  #integerExpr
.ascii  #"hello..", A string
.asciz  #"hello../0" A string with null terminator
.string # same as .asciz
.skip   #integerExpr, skips those many bytecounts
```
These are generally preceded by a label. 

The process is that a C file gets converted to assembly, the assembly file then gets converted to an executable. My LC3 project should show how assemblers work. 

One of the object files must have:
```assembly
.globl  _start
_start:  ...
```
## Memory alignment
Memory in RISC V is aligned according to either the byte, halfword, word or doubleword. halfword is divisible by 2, word is by 4 and doubleword is by 8.

All instructions must be halfword aligned, since compressed instructions and full instructions can be intertwined so they must be halfword aligned. 

For load store of halfword and word, the alignment of the memory is implementation dependent. If they are not aligned then an exception can occur, causing a trap handler to run and terminate and report or align it, handle it and return. Or just let undefined behaviour happen, not advisable. 


## Conditional instructions
These are the instructions that affect the program counter register. 
for example:
```assembly
beq     rs1,rs2,imm12   # if rs1 ==  rs2, goto PC+imm12
```
These branch instructions are PC relative, as in it always goes to PC+imm12
Here are all the branch instructions:
```assembly
beq     rs1,rs2,imm12   # if rs1 ==  rs2, goto PC+imm12
bne     rs1,rs2,imm12   # if rs1 !=  rs2, goto PC+imm12
# signed comparisions
blt     rs1,rs2,imm12   # if rs1 <  rs2, goto PC+imm12. 
ble     rs1,rs2,imm12   # if rs1 <= rs2, goto PC+imm12. 
bgt     rs1,rs2,imm12   # if rs1 >  rs2, goto PC+imm12. 
bge     rs1,rs2,imm12   # if rs1 >= rs2, goto PC+imm12. 
# unsigned comparisions
bltu     rs1,rs2,imm12   # if rs1 <  rs2, goto PC+imm12. 
bleu     rs1,rs2,imm12   # if rs1 <= rs2, goto PC+imm12. 
bgtu     rs1,rs2,imm12   # if rs1 >  rs2, goto PC+imm12. 
bgeu     rs1,rs2,imm12   # if rs1 >= rs2, goto PC+imm12. 
```

### Misc instructions
```assembly
j       address     # jump to address
call    address     # ra = return address
ret                 # goto addr in ra
```
call jumps to the address and saves the return address in the ra register, when ret is called it jumps back to the address in ra. 
If ra is ever stored elsewhere then one can keep track of it, and restore it in ra as epilogue before ret is called. 

These are kind of psuedo-instructions as these can be replaced with a combination of other instructions. 

some more instructions:
```assembly
li      rd, imm     #load immediate : rd = value
la      rd, label   #load address:    rd = address
```
These are effectively the same instruction, they are probably different to make it easier for the assembler to run. 

### Syscall
```assembly
ecall
```
ecall is used to perform system calls. one must follow the calling conventions to setup arguments for the syscall functions. ecall reads the number in a7 and uses that number to invoke that particular syscall, it has no operand. 

```assembly
jal     rd,imm20
```
The jump and link instruction does the following: 
rd = return address
PC = PC + imm20 

```assembly
jalr    rd,imm12(rs1)
```
jump and link register
rd = return address
PC = rs1 + imm12

In cases where the jump is long, we change the PC in a different manner, we break it into the upper 20 bits and lower 20 bits. 
jump to a register with imm20 <<12 and then jump again with the remaining imm12. 

To simplify this there is another instruction:
```assembly
auipc   rd,imm20    # rd = PC+imm20
```
We can make long jumps PC relative. Benefit of PC relative instruction jumping is that it's address agnostic, you can copy and paste this code anywhere and it will still work. It's relocatable. 

Examples:
Long Jump, (PC-relative)
```assembly
auipc   t0, upper20
jalr    zero,lower12(t0)
```

Long call, (PC-relative)
```assembly
auipc   t0, upper20
jalr    ra,lower12(t0)
```
Difference is that we use the return address register. 


### Psuedo instructions
Psuedo instructions are instructions that are translated into lower level instructions. These are higher level assembly abstractions but underneath they simply repeat the base instructions. The following are all the psuedo instructions:

```assembly
ret                 # jalr zero,0(ra)
neg     rd,rs1      # sub   rd,zero,rs1
mov     rd,rs1      # addi  rd,rs1,0
not     rd,rs1      # xori  rd,rs1,-1
jr      reg         # jalr  zero,0(reg)
```

Some branch instructions are also psuedo, as shown:
```assembly
bgt     rs1,rs2,addr    # blt   rs2,rs1,addr
ble     rs1,rs2,addr    # bge   rs2,rs1,addr
bgtu    rs1,rs2,addr    # bltu   rs2,rs1,addr   unsigned
bleu    rs1,rs2,addr    # bgeu   rs2,rs1,addr   unsigned

# Assembler also provides these many zero comparision instructions
beqz    rs1,addr    # beq   rs1,zero,addr
bnez    rs1,addr    # bne   rs1,zero,addr
bltz    rs1,addr    # blt   rs1,zero,addr
blez    rs1,addr    # bge   zero,rs1,addr
bgtz    rs1,addr    # blt   zero,rs1,addr
bgez    rs1,addr    # bge   rs1,zero,addr
```
The li and la instructions are also psuedo instructions. They are emulated using the following:
```assembly
addi    rs1,zero,imm12    # if imm is 12 bits

lui     rs1,upper(imm20)
addi    rd,rd,imm12         # if 32 bits (>12 technically), splits into 2 instructions
```
The la, call and j are all psuedo instructions. 

## Assembler directives
```assembly
.byte   #integerExpr
.hword  #integerExpr
.half   #integerExpr
.word   #integerExpr
.dword  #integerExpr
.ascii  #"hello..", A string
.asciz  #"hello../0" A string with null terminator
.string # same as .asciz
.skip   #integerExpr, skips those many bytecounts
```
These are generally preceded by a label. 

The process is that a C file gets converted to assembly, the assembly file then gets converted to an executable. My LC3 project should show how assemblers work. 

One of the object files must have:
```assembly
.globl  _start
_start:  ...
```
``` _start``` is a privilaged name, it is the entry point for all executables. It's the first instruction ran that then calls main() in our C code. 

Some more assembler directives:
```assembly
.equ    symbol, value   # set's symbol to value which can be a variable or an address.
.set    symbol, value   # set's symbol to value which can be a variable or an address.

.align  integer # forces the data to align to memory boundaries, probably has syscalls.

.text       # code 
.data       # r/w data
.bss        # zero data, something like a calloc that is called when required.
.rodata     # not allowed, read only data segment. 
```


With this we complete the ISA. There are a bunch more directives and ISA extensions that I need to cover but i'll cover them in due time. **" is a privilaged name, it is the entry point for all executables. It's the first instruction ran that then calls main() in our C code. 

Some more assembler directives:
```assembly
.equ    symbol, value   # set's symbol to value which can be a variable or an address.
.set    symbol, value   # set's symbol to value which can be a variable or an address.

.align  integer # forces the data to align to memory boundaries, probably has syscalls.

.text       # code 
.data       # r/w data
.bss        # zero data, something like a calloc that is called when required.
.rodata     # not allowed, read only data segment. 
```


With this we complete the ISA. There are a bunch more directives and ISA extensions that I need to cover but i'll cover them in due time. 