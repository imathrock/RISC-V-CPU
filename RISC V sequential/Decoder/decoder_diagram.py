"""Generate Decoder.drawio and Decoder.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/Decoder/decoder_diagram.py"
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
from drawio_arch import INK, MUTED, KIND, Page, save  # noqa: E402

C, R = KIND["ctrl"][1], KIND["route"][1]
BAR_X, BAR_Y, BIT, BAR_H = 300, 120, 22, 40
FIELDS = [("fn7", 31, 25), ("rs2", 24, 20), ("rs1", 19, 15), ("fn3", 14, 12), ("rd", 11, 7), ("opcode", 6, 0)]
FORMATS = [("I", "sext instr[31:20]"), ("S", "sext {instr[31:25], instr[11:7]}"),
           ("B", "sext {[31], [7], [30:25], [11:8], 0}"), ("U", "{instr[31:12], 12'b0}"),
           ("J", "sext {[31], [19:12], [20], [30:21], 0}")]
OUTS = ["alu_op[4:0]", "alu_a_pc", "alu_b_imm", "reg_we", "wb_sel[1:0]", "mem_we", "mem_re",
        "is_branch", "is_jal", "is_jalr", "illegal"]
TABLE = ("OP_REG: alu_op = {fn7[0], fn7[5], fn3}, reg_we<br>"
         "OP_IMM: imm I, b_imm, reg_we, alu_op = {0, fn3==101 · fn7[5], fn3}<br>"
         "LOAD: imm I, b_imm, reg_we, wb MEM, mem_re<br>"
         "STORE: imm S, b_imm, mem_we<br>"
         "BRANCH: imm B, alu_op = {00, fn3}, is_branch<br>"
         "JAL: imm J, reg_we, wb PC+4, is_jal<br>"
         "JALR: imm I, b_imm, reg_we, wb PC+4, is_jalr<br>"
         "LUI: imm U, reg_we, wb IMM<br>"
         "AUIPC: imm U, a_pc, b_imm, reg_we<br>"
         "FENCE, SYSTEM: no-op<br>"
         "other: illegal<br><br>"
         "<i>loads, stores, JALR: alu_op = ADD</i>")


def bx(b):
    return BAR_X + (31 - b) * BIT


def dot(p, x, y, color=INK):
    p.box(x - 3.5, y - 3.5, 7, 7, "", f"shape=ellipse;fillColor={color};strokeColor={color};")


def page():
    p = Page("Decoder", 1400, 1020)
    p.title("Decoder", "RV32IM · purely combinational · instruction fields, immediate and every datapath control signal")
    p.solid(250, 90, 860, 745, "")

    mid = BAR_Y + BAR_H / 2
    cx = {}
    for name, hi, lo in FIELDS:
        x0, x1 = bx(hi), bx(lo) + BIT
        p.box(x0, BAR_Y, x1 - x0, BAR_H, f"<b>{name}</b>",
              f"rounded=0;fillColor={KIND['io'][0]};strokeColor={KIND['io'][1]};strokeWidth=1.6;fontSize=12;")
        p.text(x0 + 2, BAR_Y - 16, 24, 14, str(hi), 9, MUTED)
        p.text(x1 - 26, BAR_Y - 16, 24, 14, str(lo), 9, MUTED, "right")
        cx[name] = (x0 + x1) / 2
    p.wire([(30, mid), (BAR_X, mid)], "instr[31:0]", lp=-0.6)

    bot = BAR_Y + BAR_H
    for k, name in enumerate(["rd", "fn3", "rs1", "rs2"]):
        y = 205 + k * 25
        w = "2:0" if name == "fn3" else "4:0"
        p.wire([(cx[name], bot), (cx[name], y), (1380, y)], f"{name}[{w}]", lp=0.85)

    p.frame(280, 330, 230, 370, "Immediate generator", "route", dashed=False)
    dot(p, 270, mid)
    p.wire([(270, mid), (270, 662)], arrow=False)
    for k, (fmt, bits) in enumerate(FORMATS):
        y = 365 + k * 65
        p.blk(295, y, 200, 55, f"{fmt}-type", bits, "route", 9)
        if k < 4:
            dot(p, 270, y + 27)
        p.wire([(270, y + 27), (295, y + 27)], w=1.3)
        p.wire([(495, y + 27), (530, y + 27)], w=1.3)
    p.mux(530, 360, 45, 320, "imm<br>mux", out="right")
    p.wire([(575, 520), (600, 520), (600, 800), (1380, 800)], "imm[31:0]", lp=0.75)

    p.blk(650, 340, 410, 430, "Control decode", "case (opcode)", "ctrl", 10)
    p.text(662, 385, 390, 300, TABLE, 10, INK, "left", valign="top")
    p.wire([(650, 352), (552, 352), (552, 368)], "format", C, lp=-0.3, dy=-9)
    p.wire([(cx["opcode"], bot), (cx["opcode"], 340)], "opcode", R, lp=0.75, dy=0)
    dot(p, cx["fn3"], 230)
    p.wire([(cx["fn3"], 230), (cx["fn3"], 340)], color=R)
    p.wire([(cx["fn7"], bot), (cx["fn7"], 310), (680, 310), (680, 340)], "fn7", R, lp=-0.2)

    for k, name in enumerate(OUTS):
        y = 360 + k * 37
        p.wire([(1060, y), (1380, y)], name, C, lp=0.6)
    p.text(262, 808, 300, 20, "<i>no clock</i>", 11, KIND["io"][1])

    p.key(30, 855, ("io", "route", "ctrl"))
    p.notes(30, 885, 1340, 125, [
        ("Fields", "rd, fn3, rs1, rs2 are plain wires: the fields sit at the same bits in every format"),
        ("wb_sel", "00 ALU · 01 memory · 10 PC+4 · 11 imm. LUI writes the immediate directly, so the ALU A input needs no zero"),
        ("Next PC", "branch and JAL targets come from the Fetcher's pc + imm adder (the ALU is comparing); JALR's target is "
                    "rs1 + imm from the ALU"),
        ("illegal", "only unknown opcodes; bad fn7 / fn3 inside a known opcode are not checked yet"),
        ("Tested", "17 hand-encoded instructions over every opcode, then 2000 random instructions per opcode against a spec "
                   "model on every output: 0 errors"),
        ("Source", "Decoder.v · testbench Decoder_tb.v · alu_op encoding in ALU Instructions.md")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "Decoder.drawio")
    save([page()], out, stem=out)
