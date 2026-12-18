![[register_file.drawio.png]]

32 × 32-bit registers (`x0`–`x31`), two read ports and one write port. Source: `regfile.v`.

- **Read:** `orsel1` / `orsel2` pick `rs1` / `rs2`. The values appear on `rs1v_out` / `rs2v_out` one clock after the select (registered read).
- **Write:** on the rising edge, if `inEn` is high, `inval` goes into register `inrsel`.
- **`x0` is always 0:** writes to it are ignored, and reads of it return 0.
- **Two copies of the array** (`regs1`, `regs2`), both written together. Each copy feeds one read port, so each maps to its own single-read-port block RAM.
- All registers start at 0 (`initial` block).

Testbench: `regfile_tb.v`.

Diagram: `regfile_diagram.py` regenerates `register_file.drawio` and the PNG.
