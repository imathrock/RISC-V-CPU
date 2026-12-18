![[ALU.drawio.png]]

Purely combinational RV32IM ALU: two 32-bit operands and a 5-bit operation select in, a 32-bit result and two branch flags out. Source: `ALU.v`. Full instruction tables: [[ALU Instructions]].

- **Inputs:** `in_a_alu` (rs1), `in_b_alu` (rs2 or the immediate, already chosen by the decoder), `alu_op[4:0] = {m, alt, fn3}`.
  - `m` = `inst[25]`, only on R-type: selects the M extension.
  - `alt` = `inst[30]`, only on R-type or SRAI: selects SUB instead of ADD, SRA instead of SRL.
  - `fn3` = `inst[14:12]`, forced to `000` (ADD) for loads, stores and JALR.
- **Units:** add/sub, shifter (`b[4:0]`), logic, multiplier, divider, comparator. All compute in parallel; a `case (alu_op)` mux picks `out_alu`.
- **Multiplier:** one 33 × 33 signed multiply covers all four ops. Each operand gets a 33rd bit: its sign bit if that operand is signed, 0 if not. MUL takes `prod[31:0]`, MULH/MULHSU/MULHU take `prod[63:32]`.
- **Divider:** spec results for divide by zero (DIV/DIVU → all ones, REM/REMU → `a`) and for `0x80000000 ÷ −1` (DIV → `a`, REM → 0).
- **Operand isolation:** `mul_en = m · ¬fn3[2]`, `div_en = m · fn3[2]`. When idle, the multiplier sees 0 × 0 and the divider sees 0 ÷ 1, so they don't switch. Results are unchanged; only power is saved.
- **Flags:** `Z = (a == b)`, `L = a < b`, unsigned when `alu_op[1] = 1` (BLTU/BGEU), signed otherwise. A branch is taken when `(fn3[2] ? L : Z) ^ fn3[0]`.
- Signed results (SRA, signed divide and remainder) use `signed` wires. A `$signed()` inside a ternary next to an unsigned operand silently turns unsigned.

Testbench: `ALU_tb.v`. 21 hand-checked cases (signed vs unsigned, shift by 33, all MULH variants, divide edge cases, unused `alu_op`), then all 7 × 7 corner pairs plus 2000 random vectors per op, against a spec model, checking `Z` and `L` on every vector. Result: 0 errors.

Diagram: `alu_diagram.py` regenerates `ALU.drawio` and the PNG. Layout parameters are at the top of the script.
