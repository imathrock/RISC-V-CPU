"""Generate Fetcher.drawio and Fetcher.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/Fetcher/fetcher_diagram.py"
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

C = KIND["ctrl"][1]


def dot(p, x, y, color=INK):
    p.box(x - 3.5, y - 3.5, 7, 7, "", f"shape=ellipse;fillColor={color};strokeColor={color};")


def page():
    p = Page("Fetcher", 1400, 1010)
    p.title("Fetcher", "program counter, instruction register and next-PC selection · PC updates once per instruction, "
                       "at its last state")
    p.solid(190, 90, 930, 770, "Fetcher")

    p.blk(560, 120, 150, 95, "Instruction register", "32 b · en = ir_we<br>rst → 0x00000013 (nop)", "mem")
    p.wire([(30, 150), (560, 150)], "mem_rdata[31:0]", lp=-0.7)
    p.wire([(30, 190), (560, 190)], "ir_we", C, lp=-0.7)
    p.wire([(710, 150), (1380, 150)], "instr[31:0]", lp=0.75)

    p.blk(560, 270, 120, 60, "+4 adder", "pc + 4", "math")
    p.blk(560, 380, 120, 70, "Target adder", "pc + imm<br>branch, JAL", "math")
    p.blk(540, 500, 160, 60, "JALR target", "{alu_out[31:1], 0}", "route")
    p.wire([(30, 430), (560, 430)], "imm[31:0]", lp=-0.7)
    p.wire([(30, 530), (540, 530)], "alu_out[31:0]", lp=-0.7)

    p.mux(770, 270, 50, 300, "3:1", out="right")
    p.wire([(680, 300), (770, 300)])
    p.wire([(680, 415), (770, 415)], "pc + imm", lp=0.2)
    p.wire([(700, 530), (770, 530)], "jalr", lp=0.2)

    p.blk(890, 370, 140, 100, "PC register", "32 b · en = pc_we<br>rst → RESET_PC", "mem")
    p.wire([(820, 420), (890, 420)], "pc_next", lp=0)
    p.wire([(1030, 420), (1380, 420)], "pc[31:0]", lp=0.6)
    dot(p, 1060, 420)
    p.wire([(1060, 420), (1060, 245), (510, 245), (510, 400), (560, 400)], "pc", lp=-0.1)
    dot(p, 510, 290)
    p.wire([(510, 290), (560, 290)])

    dot(p, 725, 300)
    p.wire([(725, 300), (725, 265), (1380, 265)], "pc_plus4[31:0]", lp=0.75)

    p.wire([(30, 600), (960, 600), (960, 470)], "pc_we", C, lp=-0.85)

    p.blk(260, 630, 200, 120, "Branch condition", "case (fn3)<br>000 beq: Z · 001 bne: ¬Z<br>100 / 110 blt(u): L<br>"
          "101 / 111 bge(u): ¬L · other: 0", "ctrl", 10)
    p.wire([(30, 660), (260, 660)], "fn3[2:0]", C, lp=-0.3)
    p.wire([(30, 690), (260, 690)], "Z", C, lp=-0.3)
    p.wire([(30, 720), (260, 720)], "L", C, lp=-0.3)

    p.blk(560, 630, 300, 195, "Next-PC select", "first match wins<br><br>is_jalr → jalr target<br>"
          "is_jal | is_branch · taken → pc + imm<br>else → pc + 4", "ctrl", 10)
    p.wire([(460, 690), (560, 690)], "taken", C, lp=0)
    for k, name in enumerate(["is_branch", "is_jal", "is_jalr"]):
        p.wire([(30, 770 + k * 22), (560, 770 + k * 22)], name, C, lp=-0.75)
    p.wire([(860, 660), (890, 660), (890, 615), (795, 615), (795, 552)], "sel", C, lp=-0.5)

    p.text(202, 832, 500, 20, "<i>clk drives the instruction register and the PC register</i>", 11, KIND["io"][1])

    p.key(30, 880, ("ctrl", "route", "mem", "math"))
    p.notes(30, 910, 1340, 130, [
        ("Timing", "the FSM drives pc to memory in FETCH and raises ir_we in LOAD_IR (memory reads are registered); "
                   "pc_we rises once, in the instruction's last state, so pc stays the current address for AUIPC, "
                   "branches, JAL and the PC+4 writeback"),
        ("Branches", "the Decoder sends alu_op = {00, fn3}, so the ALU's L is already unsigned for BLTU / BGEU"),
        ("Why its own adder", "during a branch the ALU is busy comparing rs1 with rs2, so pc + imm needs a second adder"),
        ("Tested", "real ALU in the loop · reset with enables high, ir_we / pc_we gating, 19 hand-worked next-PC cases, "
                   "5000 random vectors against a spec model: 0 errors (BGE/BGEU bug injected: 170 errors)"),
        ("Source", "Fetcher.v · testbench Fetcher_tb.v")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "Fetcher.drawio")
    save([page()], out, stem=out)
