"""Generate ALU.drawio and ALU.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/ALU/alu_diagram.py"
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
from drawio_arch import INK, KIND, Page, save  # noqa: E402

C, R = KIND["ctrl"][1], KIND["route"][1]
A_X, B_X = 440, 470
UNITS = [("Add / Sub", "ADD a + b · SUB a − b (alt)", "sum"),
         ("Shifter", "SLL · SRL · SRA (alt)<br>shamt = b[4:0]", "shift"),
         ("Logic", "AND · OR · XOR", "logic"),
         ("Multiplier", "33 × 33 signed → prod[65:0]<br>MUL prod[31:0] · MULH* prod[63:32]", "prod"),
         ("Divider", "DIV · DIVU · REM · REMU<br>÷0 → all ones / a · overflow → a / 0", "quot / rem"),
         ("Comparator", "SLT · SLTU<br>Z = (a == b) · L = a &lt; b<br>unsigned when alu_op[1]", "slt")]


def dot(p, x, y):
    p.box(x - 3.5, y - 3.5, 7, 7, "", f"shape=ellipse;fillColor={INK};strokeColor={INK};")


def page():
    p = Page("ALU", 1400, 960)
    p.title("ALU", "RV32IM · purely combinational · alu_op = {m, alt, fn3} · operand isolation on the multiplier and divider")
    p.solid(250, 90, 760, 690, "ALU")

    p.wire([(30, 128), (A_X, 128), (A_X, 617)], "in_a_alu[31:0]", lp=-0.75, arrow=False)
    p.wire([(30, 155), (B_X, 155), (B_X, 643)], "in_b_alu[31:0]", lp=-0.72, arrow=False)

    for k, (name, body, out) in enumerate(UNITS):
        y = 120 + k * 95
        kind = "dec" if name == "Comparator" else "math"
        p.blk(520, y, 250, 75, name, body, kind)
        ya, yb = y + 22, y + 48
        if name in ("Multiplier", "Divider"):
            ya, yb = y + 18, y + 38
        for x, yy in ((A_X, ya), (B_X, yb)):
            dot(p, x, yy)
            p.wire([(x, yy), (520, yy)], w=1.3)
        if name != "Comparator":
            p.wire([(770, y + 37), (850, y + 37)], out, lp=0, dy=-9)

    cy = 120 + 5 * 95
    p.wire([(770, cy + 15), (850, cy + 15)], "slt", lp=0, dy=-9)
    p.wire([(770, cy + 50), (1060, cy + 50), (1060, 600), (1380, 600)], "Z", INK, lp=0.6)
    p.wire([(770, cy + 66), (1080, cy + 66), (1080, 640), (1380, 640)], "L", INK, lp=0.6)

    p.mux(850, 110, 70, 525, "case<br>(alu_op)", out="right")
    p.wire([(920, 382), (1380, 382)], "out_alu[31:0]", lp=0.3)

    p.blk(270, 430, 150, 100, "Operand isolation", "mul_en = m · ¬fn3[2]<br>div_en = m · fn3[2]<br>idle: 0 × 0, 0 ÷ 1",
          "ctrl")
    p.wire([(420, 470), (520, 470)], "mul_en", C, lp=0.45, dy=-9)
    p.wire([(420, 505), (500, 505), (500, 565), (520, 565)], "div_en", C, lp=-0.55, dy=-9)

    p.wire([(30, 740), (885, 740), (885, 635)], "alu_op[4:0]", C, lp=-0.85)
    dot(p, 345, 740)
    p.wire([(345, 740), (345, 530)], color=C)
    dot(p, 645, 740)
    p.wire([(645, 740), (645, 670)], "alu_op[1]", C, dy=0, lp=0)
    p.text(262, 752, 500, 20, "<i>no clock: every unit computes in parallel, the mux picks one</i>", 11, KIND["io"][1])

    p.key(30, 800, ("ctrl", "math", "route", "dec"))
    p.notes(30, 830, 1340, 120, [
        ("alu_op", "{m, alt, fn3}: m = inst[25] on R-type selects RV32M · alt = inst[30] on R-type or SRAI selects SUB / SRA · "
                   "fn3 = inst[14:12], forced to ADD for loads, stores and JALR"),
        ("Branches", "the Fetcher takes a branch on (fn3[2] ? L : Z) ^ fn3[0]; the Decoder sends alu_op = {00, fn3} so alu_op[1] "
                     "picks unsigned compare for BLTU / BGEU"),
        ("Multiplier", "each operand gets a 33rd bit: its sign if that operand is signed, else 0; one 33 × 33 multiply covers "
                       "MUL, MULH, MULHSU, MULHU"),
        ("Tested", "21 hand-checked cases, all 7 × 7 corner pairs and 2000 random vectors per op against a spec model, "
                   "Z and L checked on every vector: 0 errors"),
        ("Source", "ALU.v · testbench ALU_tb.v · full tables in ALU Instructions.md")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "ALU.drawio")
    save([page()], out, stem=out)
