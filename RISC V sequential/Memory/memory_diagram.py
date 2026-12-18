"""Generate memory.drawio and memory.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/Memory/memory_diagram.py"
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# drawio_arch library: the repo-local skill, the user's skill, or the copy committed with the IPU diagrams
for _d in (os.path.join(HERE, "..", "..", ".claude", "skills", "rtl-arch-drawio", "scripts"),
           os.path.join(os.path.expanduser("~"), ".claude", "skills", "rtl-arch-drawio", "scripts"),
           os.path.join(HERE, "..", "..", "RTL", "IPU", "architecture", "blocks")):
    if os.path.exists(os.path.join(_d, "drawio_arch.py")):
        sys.path.insert(0, _d)
        break
from drawio_arch import KIND, Page, save  # noqa: E402

C = KIND["ctrl"][1]


def page():
    p = Page("Memory", 1400, 710)
    p.title("Data Memory (memory)", "byte-addressed · little-endian · 2<sup>10</sup> × 32 b = 4 KB · "
                                    "byte / half / word access · registered read")
    p.solid(250, 90, 810, 430, "memory")

    p.blk(290, 130, 170, 90, "Address split", "word = addr[11:2]<br>lane = addr[1:0]<br>upper bits ignored (wrap)",
          "route")
    p.blk(290, 250, 170, 90, "Byte enables", "B: 0001 ≪ lane<br>H: 0011 ≪ lane<br>W: 1111", "ctrl")
    p.blk(290, 370, 170, 90, "Lane replicate", "B: {4{in[7:0]}}<br>H: {2{in[15:0]}}<br>W: in_value", "route")
    p.wire([(30, 175), (290, 175)], "addr[31:0]")
    p.wire([(30, 285), (290, 285)], "sel_bhw[1:0]", C)
    p.wire([(265, 285), (265, 440), (290, 440)], color=C)
    p.wire([(30, 405), (290, 405)], "in_value[31:0]")
    p.wire([(375, 220), (375, 250)], "lane[1:0]", dy=0, lp=0)

    p.blk(560, 130, 220, 330, "Data RAM (mem)", "2<sup>10</sup> × 32 b, 4 byte lanes<br><br>write: rising edge when rw_en,<br>"
          "only lanes with be[i] = 1<br><br>read: every clk edge<br>rdata ← mem[word]", "mem")
    p.wire([(460, 175), (560, 175)], "word[9:0]")
    p.wire([(460, 295), (560, 295)], "be[3:0]", C)
    p.wire([(460, 415), (560, 415)], "wdata[31:0]")
    p.wire([(30, 490), (670, 490), (670, 460)], "rw_en", C, lp=-0.7)

    p.blk(860, 130, 170, 120, "Read registers", "rdata: 32 b<br>lane_r: 2 b<br>sel_q: 2 b<br>load every clk edge", "mem")
    p.wire([(780, 190), (860, 190)], "mem[word]")
    p.wire([(460, 265), (510, 265), (510, 110), (945, 110), (945, 130)], "addr[1:0], sel_bhw", C, lp=0.3)

    p.blk(860, 320, 170, 140, "Read align", "shifted = rdata ≫ (lane_r · 8)<br>B: zero-ext shifted[7:0]<br>"
          "H: zero-ext shifted[15:0]<br>W: rdata", "route")
    p.wire([(945, 250), (945, 320)], "rdata, lane_r, sel_q", dy=0, lp=0)
    p.wire([(1030, 390), (1380, 390)], "out_value[31:0]", lp=0.3)

    p.key(30, 545, ("ctrl", "route", "mem"))
    p.notes(30, 575, 1340, 125, [
        ("Read timing", "out_value shows the addressed data one clk after addr; the lane and size are registered with it, "
                        "so the controller must drive sel_bhw in the same cycle as the address"),
        ("Read during write", "the read returns the old contents of the word"),
        ("Loads", "zero-extended only; LB / LH need a sign input (funct3[2]) before the CPU passes lb / lh"),
        ("Address", "upper address bits are ignored, so addresses wrap every 4 KB"),
        ("Contents", "no init file; the CPU test harness loads the program with $readmemh"),
        ("Tested", "every word, every lane of SB and SH, byte and half reads, rw_en = 0, read during write, "
                   "address wrap: 48 PASS"),
        ("Source", "memory.v · testbench memory_tb.v")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "memory.drawio")
    save([page()], out, stem=out)
