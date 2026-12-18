![[Control.drawio.png]]

Multi-cycle control FSM: decides in which clock cycle each part of an instruction happens. Source: `Control.v`.

- **Moore machine, 6 states:** `FETCH → LOAD_IR → DECODE → EXECUTE → FETCH`, with `MEM_WB` after EXECUTE for loads and `HALT` after DECODE for illegal opcodes. Unused state codes 6 and 7 go to FETCH. Synchronous `rst` returns to FETCH from any state, and is the only way out of HALT.
- **Why these states:** [[Memory]] and the [[Register File]] both have registered reads. FETCH sends the address, LOAD_IR latches the instruction, DECODE waits for `rs1v` / `rs2v`, MEM_WB waits for load data.
- **Decoder flags are intent, not enables:** the [[Decoder]]'s `reg_we`, `mem_we`, `mem_re` come in as `dec_reg_we`, `dec_mem_we`, `dec_mem_re`. Control passes them through only in EXECUTE or MEM_WB, so nothing writes in the other states. FETCH and LOAD_IR ignore the flags entirely, because the Decoder still sees the previous instruction then.
- **`pc_we` once per instruction,** in its last state. `pc` stays the current address for AUIPC, branches, JAL and the PC+4 writeback (see [[Fetcher]]).
- **`mem_size` goes out with the address:** the memory registers the size together with the address, so FETCH sends word and EXECUTE sends `fn3[1:0]`. MEM_WB keeps the same address and size so the bus stays steady.
- `mem_re` is high only in EXECUTE of a load. RAM reads every cycle and ignores it; it exists so an I/O register with a read side effect (UART RX) sees exactly one read per load. `dec_mem_re` also chooses MEM_WB over FETCH. `wb_sel` stays with the Decoder; it is harmless while `reg_we` is low.

| State | Outputs (all others 0, `mem_size` = word) | Next |
|---|---|---|
| FETCH | — (address = `pc`) | LOAD_IR |
| LOAD_IR | `ir_we` | DECODE |
| DECODE | — | HALT if `illegal`, else EXECUTE |
| EXECUTE | `mem_addr_alu`, `mem_size = fn3[1:0]`, `mem_we = dec_mem_we`, `mem_re = dec_mem_re`; if not a load: `reg_we = dec_reg_we`, `pc_we` | MEM_WB if `dec_mem_re`, else FETCH |
| MEM_WB | `mem_addr_alu`, `mem_size = fn3[1:0]`, `reg_we = dec_reg_we`, `pc_we` | FETCH |
| HALT | `halted` | HALT |

| Instruction class | Cycles |
|---|---|
| ALU, LUI, AUIPC, JAL, JALR, branches, stores, FENCE, SYSTEM | 4 |
| Loads | 5 |
| Illegal opcode | halts after DECODE |

Testbench: `Control_tb.v`. All 9 outputs are checked in every cycle against a model of the state table. Decoder flags are random garbage during FETCH and LOAD_IR, as in the real CPU. It covers reset with every flag high, 14 instruction classes (ADD, LUI, JAL, BEQ, BGEU, FENCE, SB/SH/SW, LB/LHU/LW, an unused `fn3`, illegal), HALT staying put under random inputs, reset from HALT and from EXECUTE, then 3000 random instructions (about 5% illegal). Result: 0 errors. Injected bugs caught: MEM_WB never writing rd (710 errors), FETCH sending the `fn3` size (2297), HALT not sticky (152).

Diagram: `control_diagram.py` regenerates `Control.drawio` and the PNG.
