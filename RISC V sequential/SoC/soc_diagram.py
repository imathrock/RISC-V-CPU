"""Generate SoC.drawio and SoC.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/SoC/soc_diagram.py"
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", ".claude", "skills", "rtl-arch-drawio", "scripts"))
from drawio_arch import INK, KIND, Page, save  # noqa: E402

C = KIND["ctrl"][1]


def dot(p, x, y, color=INK):
    p.box(x - 3.5, y - 3.5, 7, 7, "", f"shape=ellipse;fillColor={color};strokeColor={color};")


def page():
    p = Page("SoC", 1720, 930)
    p.title("EdgeVisor RISC-V — SoC (cpu + memory-mapped I/O)",
            "addresses with bit 31 set go to io · word access only · registered read, same timing as RAM")
    p.solid(40, 80, 1640, 620, "soc (soc.v)")

    p.blk(80, 140, 300, 420, "cpu (CPU.v)", "multi-cycle RV32IM<br>4 KB RAM inside, preloaded from INIT_FILE<br><br>"
          "mem_addr[31] = 0 → RAM<br>mem_addr[31] = 1 → I/O bus<br><br>see the CPU diagram", "math")

    p.frame(480, 120, 1000, 540, "io (io.v)", "route", dashed=False)
    p.blk(520, 160, 180, 90, "Register select", "reg_sel = addr[7:2]<br>write: we and reg_sel", "route")
    p.blk(800, 165, 180, 70, "LEDR", "10 b · rw · 0x00<br>rst → 0", "mem")
    p.blk(800, 260, 180, 70, "HEX", "24 b · rw · 0x04<br>one digit per display", "mem")
    p.blk(800, 360, 180, 70, "CYCLE", "32 b · r · 0x10<br>+1 every clock, rst → 0", "math")
    p.blk(800, 450, 180, 90, "Synchronizer", "2 flops per bit<br>sw_s[9:0] · r · 0x08<br>key_s[3:0] · r · 0x0C",
          "mem")
    p.mux(1100, 200, 50, 330, "rd", out="right")
    p.blk(1220, 320, 160, 80, "rdata", "registered every clock<br>unmapped → 0", "mem")

    p.wire([(380, 195), (520, 195)], "io_addr[31:0], io_we", C, lp=0)
    p.wire([(380, 240), (780, 240)], "io_wdata[31:0]", lp=-0.6)
    dot(p, 780, 240)
    p.wire([(780, 240), (780, 215), (800, 215)])
    p.wire([(780, 240), (780, 310), (800, 310)])
    p.wire([(700, 180), (800, 180)], "sel 0", C, lp=0)
    dot(p, 740, 180, C)
    p.wire([(740, 180), (740, 280), (800, 280)], "sel 1", C, lp=0.6)
    p.wire([(380, 330), (480, 330)], "io_re (unused)", C, dashed=True, lp=0)

    p.wire([(980, 215), (1100, 215)], "ledr")
    p.wire([(980, 300), (1100, 300)], "hex")
    p.wire([(980, 395), (1100, 395)], "cycle")
    p.wire([(980, 495), (1100, 495)], "sw_s, key_s")
    p.wire([(610, 250), (610, 580), (1125, 580), (1125, 517)], "reg_sel", C, lp=0)
    p.wire([(1150, 360), (1220, 360)])
    p.wire([(1380, 360), (1420, 360), (1420, 620), (230, 620), (230, 560)], "io_rdata[31:0]", lp=0)

    p.wire([(980, 175), (1700, 175)], "ledr[9:0] → board", lp=0.7)
    dot(p, 1040, 300)
    p.wire([(1040, 300), (1040, 150), (1700, 150)], "hex[23:0] → board (7-seg in the wrapper)", lp=0.6)
    p.wire([(870, 760), (870, 540)], "sw[9:0], key[3:0] (board)", lp=-0.6, dy=0)
    p.wire([(150, 560), (150, 760)], "halted → board", C, lp=0.6, dy=0)

    p.key(40, 790, ("math", "route", "mem", "ctrl"))
    p.notes(40, 820, 1640, 105, [
        ("Register map", "0x8000_0000 + 0x00 LEDR (rw) · 0x04 HEX (rw) · 0x08 SW (r) · 0x0C KEY (r, 1 = pressed) · "
                         "0x10 CYCLE (r) · other offsets read 0, writes ignored"),
        ("Timing", "the CPU sends the address in EXECUTE; rdata is registered on that edge, so io_rdata is ready in MEM_WB "
                   "together with RAM data. Two lw of CYCLE in a row differ by 5 (cycles per load)"),
        ("Program", "lui t0, 0x80000 → base address; sw / lw at 0(t0) … 16(t0)"),
        ("Tested", "sim/tb_soc.sv runs sim/mmio/mmio.S (make mmio): LEDR / HEX writes, SW / KEY / CYCLE reads, lb sign "
                   "extension on an I/O read, I/O stores leave RAM alone: 9 / 9"),
        ("Source", "SoC/soc.v · IO/io.v · CPU/CPU.v")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "SoC.drawio")
    save([page()], out, stem=out)
