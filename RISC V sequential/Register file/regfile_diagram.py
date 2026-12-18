"""Generate register_file.drawio and register_file.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/Register file/regfile_diagram.py"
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

C, M = KIND["ctrl"][1], KIND["route"][1]


def page():
    p = Page("Register file", 1400, 790)
    p.title("Register File (regfile)", "32 × 32 b · x0 hard-wired to 0 · 2 registered read ports · 1 write port · "
                                       "duplicated banks for single-read-port block RAM")
    p.solid(250, 90, 920, 520, "regfile")

    p.blk(290, 130, 200, 110, "Write port", "we = inEn · (inrsel ≠ 0)<br>writes to x0 are dropped<br>rising edge of clk",
          "ctrl")
    p.wire([(30, 160), (290, 160)], "inEn", C)
    p.wire([(30, 190), (290, 190)], "inrsel[4:0]")
    p.wire([(30, 220), (290, 220)], "inval[31:0]")

    for k, (y, n) in enumerate([(120, "1"), (380, "2")]):
        bank = "AB"[k]
        p.blk(610, y, 220, 170, f"Bank {bank} (regs{n})",
              f"32 × 32 b<br>W: write port<br>R: orsel{n} → regs{n}[orsel{n}]<br>both banks take every write", "mem")
        p.mux(910, y + 30, 40, 120, "2:1", out="right")
        p.wire([(830, y + 60), (910, y + 60)], f"regs{n}[orsel{n}]", dy=-10)
        p.text(830, y + 110, 40, 20, "0", 12, align="right", bold=True)
        p.wire([(875, y + 120), (910, y + 120)])
        p.blk(1000, y + 40, 150, 100, f"rs{n}v_out register", "32 b<br>loads every clk edge", "mem")
        p.wire([(950, y + 90), (1000, y + 90)])
        p.wire([(1150, y + 90), (1380, y + 90)], f"rs{n}v_out[31:0]", lp=0.3)
        rd = y + 140 if k == 0 else y + 150
        p.wire([(30, rd), (610, rd)], f"orsel{n}[4:0]", lp=-0.6)
        sel_y = y - 15 if k else 105
        p.wire([(575, rd), (575, sel_y), (930, sel_y), (930, y + 38)], f"orsel{n} == 0", M, lp=0.55, dy=-9)

    p.wire([(490, 190), (610, 190)], "we · waddr · wdata", lp=0, dy=-9)
    p.wire([(540, 190), (540, 460), (610, 460)])
    p.text(262, 580, 600, 20, "<i>clk drives the write port, both banks and both read registers</i>", 11, KIND["io"][1])

    p.key(30, 630, ("ctrl", "route", "mem"))
    p.notes(30, 660, 1340, 110, [
        ("Read timing", "registered: rs1v_out / rs2v_out show the register one clk after orsel1 / orsel2 change. "
                        "A read of the register being written in the same cycle returns the old value"),
        ("Two banks", "an M10K block RAM has one read port, so each read port gets its own full copy; "
                      "the write port writes both copies"),
        ("x0", "writes with inrsel = 0 are dropped, and reads of x0 are forced to 0 by the 2:1 mux"),
        ("Reset", "none; an initial block zeros both banks"),
        ("Source", "regfile.v · testbench regfile_tb.v")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "register_file.drawio")
    save([page()], out, stem=out)
