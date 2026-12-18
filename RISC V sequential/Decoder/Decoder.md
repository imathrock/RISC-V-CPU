![[Decoder.drawio.png]]

Purely combinational RV32IM instruction decoder: one 32-bit instruction in, register fields, the immediate and every datapath control signal out. Source: `Decoder.v`.

- **Fields:** `rs1 = instr[19:15]`, `rs2 = instr[24:20]`, `rd = instr[11:7]`, `fn3 = instr[14:12]`. These are plain wires, because the fields sit at the same bits in every format. An unused field is harmless; for example, a store's `rd` bits are never written because `reg_we = 0`.
- **Immediates:** five formats are built in parallel, then the opcode picks one. Bit 31 is always the sign bit.

| Format | Used by | Bits |
|---|---|---|
| I | OP_IMM, LOAD, JALR | sext `instr[31:20]` |
| S | STORE | sext `{instr[31:25], instr[11:7]}` |
| B | BRANCH | sext `{instr[31], instr[7], instr[30:25], instr[11:8], 0}` |
| U | LUI, AUIPC | `{instr[31:12], 12'b0}` |
| J | JAL | sext `{instr[31], instr[19:12], instr[20], instr[30:21], 0}` |

- **`alu_op = {m, alt, fn3}`:** see [[ALU Instructions]].
  - R-type passes `{fn7[0], fn7[5], fn3}`.
  - I-type passes `alt` only for SRAI (`fn3 == 101`). Otherwise ADDI with a negative immediate would become SUB.
  - Branches pass `{00, fn3}`.
  - Loads, stores and JALR force ADD.
- **Control signals per opcode:**

| Opcode | imm | alu_a_pc | alu_b_imm | reg_we | wb_sel | mem_we / mem_re | Next PC |
|---|---|---|---|---|---|---|---|
| OP_REG | — | 0 | 0 | 1 | ALU | 0 / 0 | +4 |
| OP_IMM | I | 0 | 1 | 1 | ALU | 0 / 0 | +4 |
| LOAD | I | 0 | 1 | 1 | MEM | 0 / 1 | +4 |
| STORE | S | 0 | 1 | 0 | — | 1 / 0 | +4 |
| BRANCH | B | 0 | 0 | 0 | — | 0 / 0 | `is_branch` |
| JAL | J | 0 | 0 | 1 | PC+4 | 0 / 0 | `is_jal` |
| JALR | I | 0 | 1 | 1 | PC+4 | 0 / 0 | `is_jalr` |
| LUI | U | 0 | 0 | 1 | IMM | 0 / 0 | +4 |
| AUIPC | U | 1 | 1 | 1 | ALU | 0 / 0 | +4 |
| FENCE, SYSTEM | — | 0 | 0 | 0 | — | 0 / 0 | +4 (no-op) |
| other | — | 0 | 0 | 0 | — | 0 / 0 | `illegal = 1` |

`wb_sel`: `00` ALU, `01` memory, `10` PC+4, `11` imm. LUI writes the immediate directly, so the ALU's A input needs no "zero" option. JAL and branch targets come from a separate PC + imm adder, because the ALU is busy comparing during a branch. JALR's target is rs1 + imm, which the ALU computes.

- `illegal` only flags unknown opcodes. Bad `fn7` or `fn3` values within a known opcode are not checked yet.

Testbench: `Decoder_tb.v`. 17 hand-encoded instructions cover every opcode, including ADDI −1024 (not SUB), SRAI, backward branch and jump, LUI with the top bit set, FENCE, ECALL and an illegal opcode. Then 2000 random instructions per opcode are checked against a spec model, on every output. Result: 0 errors.

Diagram: `decoder_diagram.py` regenerates `Decoder.drawio` and the PNG. Layout parameters are at the top of the script.
