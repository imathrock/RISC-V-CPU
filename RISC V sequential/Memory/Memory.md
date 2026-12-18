![[memory.drawio.png]]

Byte-addressed, little-endian data memory: 2^`ADDR_WIDTH` words × 32 bits (1024 words = 4 KB by default). Source: `memory.v`.

- **Address:** `addr[ADDR_WIDTH+1:2]` selects the word, `addr[1:0]` selects the byte lane. Upper address bits are ignored, so addresses wrap around.
- **Size:** `sel_bhw` = `funct3[1:0]`: `00` byte, `01` half-word, `10` word.
- **Write** (`rw_en = 1`, rising edge): a byte enable (`0001 << lane`, `0011 << lane` or `1111`) picks which bytes change. `in_value` is copied into every lane (`{4{byte}}`, `{2{half}}`), so the enabled lane gets the right bits.
- **Read** (every cycle): the word, lane and size are registered. The output is shifted right by `lane × 8` and zero-extended to the size. The value appears one clock after the address. Reading the address being written returns the old value.
- Loads are unsigned only for now. `LB` and `LH` will need a sign input (`funct3[2]`).
- No initial contents. The program will be loaded later (bootloader / `$readmemh` boot image).

Testbench: `memory_tb.v`. It covers every word, every lane of `SB`, `SH`, byte and half reads, `rw_en = 0`, read during write, and address wrap. Result: 48 PASS.

Diagram: `memory_diagram.py` regenerates `memory.drawio` and the PNG.
