![[SoC.drawio.png]]

The [[CPU]] plus memory-mapped I/O. Source: `soc.v` (wires `cpu` and `io`), `../IO/io.v` (the registers).

- **Address split:** `mem_addr[31] = 1` goes to `io`, everything else to the 4 KB RAM inside the CPU. Base address in a program: `lui t0, 0x80000`.
- **Word access only:** `io_wdata` is `rs2v` unshifted, so use `sw` / `lw`.
- **Read timing:** `io` registers `rdata` every clock, like the RAM, so the value is ready in MEM_WB.
- **Inputs:** SW and KEY go through a 2-flop synchronizer. KEY is 1 when pressed; the board wrapper inverts the DE1-SoC's active-low buttons.
- `io_re` is wired but unused until a register has a read side effect (UART RX).

| Offset | Register | Access | Bits |
|---|---|---|---|
| `0x00` | LEDR | rw | 10 |
| `0x04` | HEX | rw | 24, one hex digit per display |
| `0x08` | SW | r | 10 |
| `0x0C` | KEY | r | 4 |
| `0x10` | CYCLE | r | 32, clocks since reset |

Other offsets read 0 and ignore writes.

Tested by `make mmio` in `sim/` (`tb_soc.sv` running `mmio/mmio.S`): 9 / 9.

Diagram: `soc_diagram.py` regenerates `SoC.drawio` and the PNG.
