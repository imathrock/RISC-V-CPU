![[Fetcher.drawio.png]]

Holds the program counter and the instruction register, and picks the next PC. Source: `Fetcher.v`.

- **Instruction register:** `instr <= mem_rdata` on a rising edge when `ir_we = 1`. [[Memory]] reads are registered, so the control FSM drives `pc` onto the address one cycle and raises `ir_we` the next. Reset loads `0x00000013` (`addi x0, x0, 0`), so the [[Decoder]] sees a legal no-op before the first fetch.
- **PC register:** `pc <= pc_next` on a rising edge when `pc_we = 1`. Reset loads `RESET_PC` (default `0x0`, which the riscv-tests harness expects).
- **PC must hold during execute:** raise `pc_we` once per instruction, at the end. AUIPC (`alu_a_pc`), JAL, branches and the `WB_PC4` writeback all expect `pc` to still be the current instruction's address.
- **Branch condition:** from `fn3` and the [[ALU]] flags. The Decoder sends `alu_op = {00, fn3}` on branches, so `alu_op[1] = fn3[1]` already makes `L` unsigned for BLTU/BGEU.

| fn3 | Branch | taken |
|---|---|---|
| 000 | BEQ | `Z` |
| 001 | BNE | `~Z` |
| 100 / 110 | BLT / BLTU | `L` |
| 101 / 111 | BGE / BGEU | `~L` |
| 010, 011 | — | 0 |

- **Next PC,** first match wins:

| Condition | pc_next | Source |
|---|---|---|
| `is_jalr` | `{alu_out[31:1], 0}` | ALU computes rs1 + imm; the spec clears bit 0 |
| `is_jal \| (is_branch & taken)` | `pc + imm` | own adder, because the ALU is busy comparing during a branch |
| else | `pc + 4` | own adder, also output as `pc_plus4` for the JAL/JALR writeback |

Testbench: `Fetcher_tb.v`. The real `ALU.v` is wired in, so `Z`, `L` and `alu_out` come from it rather than being driven by hand. It checks reset (with both enables held high), `ir_we` and `pc_we` gating, then 19 hand-worked next-PC cases: sequential, every branch taken and not taken with signed vs unsigned operands (`-1` vs `1`, `1` vs `0xFFFFFFFF`), unused `fn3`, JAL forward and backward, JALR with bit 0 cleared and a negative offset. Then 5000 random vectors (instruction type, `fn3`, operands, signed 13-bit `imm`, `pc_we`) against a spec model. Result: 0 errors. Swapping BGE/BGEU to `L` makes it report 170 errors, so the checks do catch a wrong condition.

Diagram: `fetcher_diagram.py` regenerates `Fetcher.drawio` and the PNG. Layout parameters are at the top of the script.
