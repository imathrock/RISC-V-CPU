All RV32I + RV32M instructions that use the ALU. `a` = rs1, `b` = rs2 (R-type) or sext(imm12) (I-type).

### R-type, RV32I (opcode `0110011`)

| Instr | fn7 | fn3 | Operation |
|---|---|---|---|
| ADD | 0000000 | 000 | a + b |
| SUB | 0100000 | 000 | a − b |
| SLL | 0000000 | 001 | a << b[4:0] |
| SLT | 0000000 | 010 | signed a < b ? 1 : 0 |
| SLTU | 0000000 | 011 | unsigned a < b ? 1 : 0 |
| XOR | 0000000 | 100 | a ^ b |
| SRL | 0000000 | 101 | a >> b[4:0] (logical) |
| SRA | 0100000 | 101 | a >>> b[4:0] (arithmetic) |
| OR | 0000000 | 110 | a \| b |
| AND | 0000000 | 111 | a & b |

### I-type, RV32I (opcode `0010011`, b = sext(imm12))

| Instr | fn3 | Operation |
|---|---|---|
| ADDI | 000 | a + imm |
| SLTI | 010 | signed a < imm ? 1 : 0 |
| SLTIU | 011 | unsigned a < imm ? 1 : 0 (imm is still sign-extended first) |
| XORI | 100 | a ^ imm |
| ORI | 110 | a \| imm |
| ANDI | 111 | a & imm |
| SLLI | 001 | a << imm[4:0], imm[11:5] = 0000000 |
| SRLI | 101 | a >> imm[4:0], imm[11:5] = 0000000 |
| SRAI | 101 | a >>> imm[4:0], imm[11:5] = 0100000 |

No SUBI: use ADDI with a negative immediate. The shift-immediates carry fn7 in the top of the immediate, so SRAI needs `fn7[5]`. Every other I-type instruction must ignore `fn7[5]`, otherwise ADDI with a negative immediate turns into SUB.

### R-type, RV32M (opcode `0110011`, fn7 `0000001`)

| Instr | fn3 | Operation |
|---|---|---|
| MUL | 000 | (a × b)[31:0] |
| MULH | 001 | (signed a × signed b)[63:32] |
| MULHSU | 010 | (signed a × unsigned b)[63:32] |
| MULHU | 011 | (unsigned a × unsigned b)[63:32] |
| DIV | 100 | signed a ÷ b |
| DIVU | 101 | unsigned a ÷ b |
| REM | 110 | signed a mod b (sign follows a) |
| REMU | 111 | unsigned a mod b |

RV32M has no immediate forms.

Division edge cases (defined by the spec; Verilog `/` and `%` give X here):

| Case | DIV | DIVU | REM | REMU |
|---|---|---|---|---|
| b = 0 | −1 (`32'hFFFFFFFF`) | `32'hFFFFFFFF` | a | a |
| a = `32'h80000000`, b = −1 | `32'h80000000` | — | 0 | — |

### Other instructions that use the ALU

| Instr | Opcode | ALU does |
|---|---|---|
| LB/LH/LW/LBU/LHU | 0000011 | address = rs1 + sext(imm) |
| SB/SH/SW | 0100011 | address = rs1 + sext(imm), S-type imm split across two fields |
| BEQ/BNE/BLT/BGE/BLTU/BGEU | 1100011 | compare rs1 vs rs2 (eq / lt / ltu) |
| JALR | 1100111 | target = (rs1 + sext(imm)) & ~1 |
| LUI / AUIPC | 0110111 / 0010111 | `imm20 << 12` (+ PC for AUIPC), usually outside the ALU or as an add with a = 0 / PC |

Loads, stores and JALR always do ADD, whatever fn3 says.

### Branch conditions

| fn3 | Branch | Taken when |
|---|---|---|
| 000 | BEQ | `a == b` |
| 001 | BNE | `a != b` |
| 100 | BLT | `$signed(a) < $signed(b)` |
| 101 | BGE | `!($signed(a) < $signed(b))` |
| 110 | BLTU | `a < b` |
| 111 | BGEU | `!(a < b)` |

### alu_op encoding

`alu_op[4:0] = {m, alt, fn3}`. Each bit comes from a fixed instruction bit; the decoder only gates it.

| alu_op bit | From | Instruction bit | Passed through when |
|---|---|---|---|
| `alu_op[4]` (m) | `fn7[0]` | `inst[25]` | R-type only (`opcode == 0110011`) |
| `alu_op[3]` (alt) | `fn7[5]` | `inst[30]` | R-type, or I-type with `fn3 == 101` (SRAI) |
| `alu_op[2]` | `fn3[2]` | `inst[14]` | R-type, I-type ALU, branch |
| `alu_op[1]` | `fn3[1]` | `inst[13]` | R-type, I-type ALU, branch |
| `alu_op[0]` | `fn3[0]` | `inst[12]` | R-type, I-type ALU, branch |

Loads, stores and JALR force `alu_op = 5'b00000` (ADD).

```
inst[25] ──[AND is_rtype]─────────────────────────────► alu_op[4]
inst[30] ──[AND (is_rtype | (is_itype & fn3==101))]───► alu_op[3]
inst[14] ─┐
inst[13] ─┼─[AND ~is_addr_op]─────────────────────────► alu_op[2:0]
inst[12] ─┘                     (is_addr_op = load | store | JALR)
```

### alu_op vs operation

| alu_op | Op | | alu_op | Op |
|---|---|---|---|---|
| `5'b00000` | ADD | | `5'b10000` | MUL |
| `5'b01000` | SUB | | `5'b10001` | MULH |
| `5'b00001` | SLL | | `5'b10010` | MULHSU |
| `5'b00010` | SLT | | `5'b10011` | MULHU |
| `5'b00011` | SLTU | | `5'b10100` | DIV |
| `5'b00100` | XOR | | `5'b10101` | DIVU |
| `5'b00101` | SRL | | `5'b10110` | REM |
| `5'b01101` | SRA | | `5'b10111` | REMU |
| `5'b00110` | OR | | | |
| `5'b00111` | AND | | | |

Any other value goes to `default`. Flags sit outside the case: `Z = (a == b)`, `L = alu_op[1] ? (a < b) : ($signed(a) < $signed(b))`.
