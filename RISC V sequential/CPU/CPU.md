![[CPU.drawio.png]]

Top level of the multi-cycle RV32IM core: wires the six modules together and adds the operand, address and write-back muxes. Source: `CPU.v` (module `cpu`: `clk`, `rst`, the I/O bus and `halted`).

- **One memory for program and data:** the [[Memory]] instance is named `mem`, so the test harness can load the program into `dut.mem.mem`. Its address is `pc` during FETCH and `alu_out` in EXECUTE / MEM_WB (`mem_addr_alu` from [[Control]]).
- **Intent vs enable:** the [[Decoder]]'s `reg_we`, `mem_we`, `mem_re` are wired as `dec_reg_we`, `dec_mem_we`, `dec_mem_re` and only go to Control. Control's `reg_we` / `mem_we` are what reach the [[Register File]] and memory, so nothing writes outside EXECUTE / MEM_WB.
- **Store data** is `rs2v` straight into `in_value`; the memory copies it to the right byte lanes itself.
- **Loads:** the memory shifts and zero-extends. `CPU.v` adds the sign for LB / LH from `fn3` (`fn3[2] = 0` means signed), so `memory.v` stays unchanged. `instr`, and therefore `fn3`, is stable through MEM_WB.
- `` `default_nettype none `` at the top turns a misspelled connection into a compile error instead of a new 1-bit wire.

| Instance | Module | Notes |
|---|---|---|
| `fetch` | [[Fetcher]] | PC, IR, next-PC; gets `alu_out`, `Z`, `L` back from the ALU |
| `dec` | [[Decoder]] | reads `fetch.instr` |
| `ctl` | [[Control]] | `halted` goes out as a port; `mem_re` gates `io_re` |
| `rf` | [[Register File]] | `orsel1 / orsel2 / inrsel` = `rs1 / rs2 / rd`, `inval` = `wb_val` |
| `alu` | [[ALU]] | `alu_op` straight from the Decoder |
| `mem` | [[Memory]] | `sel_bhw` = `mem_size`, `rw_en` = `mem_we` |

| Mux | Select | Inputs |
|---|---|---|
| ALU A | `alu_a_pc` | `rs1v` / `pc` (AUIPC) |
| ALU B | `alu_b_imm` | `rs2v` / `imm` |
| Memory address | `mem_addr_alu` | `pc` (fetch) / `alu_out` (load, store) |
| Load value | `fn3` | `000` LB sign-extend 8 · `001` LH sign-extend 16 · else as read |
| Write-back | `wb_sel` | `00` `alu_out` · `01` load value · `10` `pc_plus4` · `11` `imm` |

**Cycles:** 4 per instruction (FETCH → LOAD_IR → DECODE → EXECUTE), 5 for loads (+ MEM_WB).

Tested with the riscv-tests harness in `sim/` (`make test`): **48 / 48 pass** (40 rv32ui + 8 rv32um). Over all 48 tests: 54 608 cycles, 13 524 instructions, 3.4 % loads, **CPI 4.04**; the most load-heavy test, `ld_st`, runs at CPI 4.21. This is the baseline for the pipelined version. Bug injection on copies of `CPU.v`: no LB sign extension → `lb` fails at test 2 (`lbu` still passes); ALU A never taking `pc` → `auipc` fails; JAL / JALR linking `pc` instead of `pc + 4` → `jal` and `jalr` fail.

Diagram: `cpu_diagram.py` regenerates `CPU.drawio` and the PNG.

## Memory-mapped I/O

`mem_addr[31]` picks the target: `0x0000_0000` up is RAM (4 KB, wraps), `0x8000_0000` up is I/O.

- **Writes:** RAM's `rw_en` is `mem_we & ~is_io`, `io_we` is `mem_we & is_io`. Without the gate an I/O store also lands in RAM, because the memory ignores the upper address bits (`0x8000_0000` aliases word 0).
- **Reads:** the I/O block registers `rdata` like the RAM, so both arrive in MEM_WB. `is_io_q` (registered `is_io`) picks `io_rdata` or `mem_out` before the LB/LH sign extension.
- **Bus:** `io_addr` = `mem_addr`, `io_wdata` = `rs2v` unshifted, so I/O registers are word access only. `io_re` = `mem_re & is_io`, one pulse per load, for read side effects.
- Instructions are always fetched from RAM.

Registers (`IO/io.v`, offsets from `0x8000_0000`): `0x00` LEDR, `0x04` HEX (24 bits, one digit per display), `0x08` SW, `0x0C` KEY (1 = pressed), `0x10` CYCLE. SW and KEY go through a 2-flop synchronizer. `SoC/soc.v` wires `cpu` and `io` together and passes `INIT_FILE` down to the memory.

Tested by `make mmio` in `sim/`: 9 / 9 checks. Bug injection: ungated RAM write → RAM words 0 and 1 overwritten; no `io_rdata` mux → 5 checks fail. Using unregistered `is_io` for the read select still passes, because the address holds through MEM_WB; it stays registered so the pipelined core gets the right timing.
