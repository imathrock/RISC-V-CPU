"""Generate CPU.drawio and CPU.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/CPU/cpu_diagram.py"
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


def dot(p, x, y, color=INK):
    p.box(x - 3.5, y - 3.5, 7, 7, "", f"shape=ellipse;fillColor={color};strokeColor={color};")


def page():
    p = Page("CPU top level", 1860, 975)
    p.title("EdgeVisor RISC-V — multi-cycle RV32IM CPU (cpu)",
            "4 KB RAM for program and data, I/O bus above 0x8000_0000 · 6-state control FSM · 4 cycles per instruction, 5 for loads · "
            "48 / 48 riscv-tests · MMIO test 9 / 9 · CPI 4.04")
    p.solid(40, 80, 1640, 750, "cpu (CPU.v)")

    p.blk(560, 110, 600, 90, "Control (Control.v)", "6-state Moore FSM: FETCH → LOAD_IR → DECODE → EXECUTE → (MEM_WB) → "
          "FETCH<br>turns Decoder intent into enables in the right state · HALT on an illegal opcode", "ctrl")

    p.frame(70, 250, 380, 470, "Fetcher (Fetcher.v)", "mem", dashed=False)
    p.blk(100, 290, 150, 70, "IR", "instr ← mem_rdata<br>en = ir_we", "mem")
    p.blk(100, 420, 320, 110, "Next-PC logic", "pc + 4 · pc + imm · {alu_out[31:1], 0}<br>taken from fn3, Z, L<br>"
          "select: jalr · jal or taken · +4", "math")
    p.blk(270, 560, 150, 70, "PC", "en = pc_we · rst → 0", "mem")
    p.wire([(380, 530), (380, 560)], "pc_next", dy=0, lp=0)
    p.wire([(300, 560), (300, 530)], "pc", dy=0, lp=0)

    p.blk(510, 260, 190, 330, "Decoder (Decoder.v)", "fields: rs1 · rs2 · rd · fn3<br>immediate: I / S / B / U / J<br><br>"
          "alu_op · alu_a_pc · alu_b_imm<br>wb_sel<br>is_branch · is_jal · is_jalr<br><br>reg_we · mem_we · mem_re<br>"
          "(intent, to Control)<br><br>illegal", "route")
    p.wire([(250, 325), (510, 325)], "instr[31:0]")
    p.wire([(510, 470), (420, 470)], "imm, fn3, is_*", lp=0)

    p.blk(770, 260, 170, 150, "Register file (regfile.v)", "32 × 32 b, x0 = 0<br>2 registered reads<br>"
          "write rd ← wb_val<br>en = reg_we", "mem")
    p.wire([(700, 300), (770, 300)], "rs1, rs2, rd", lp=0)

    p.mux(990, 270, 36, 80, "A", out="right")
    p.mux(990, 375, 36, 90, "B", out="right")
    p.text(960, 352, 90, 16, "alu_a_pc", 9, C, "center")
    p.text(960, 467, 90, 16, "alu_b_imm", 9, C, "center")
    p.wire([(940, 295), (990, 295)], "rs1v", lp=0)
    p.wire([(940, 395), (990, 395)], "rs2v", lp=0)
    p.wire([(700, 440), (990, 440)], "imm", lp=0.6)

    p.blk(1070, 270, 170, 190, "ALU (ALU.v)", "add / sub · shift · logic<br>slt / sltu<br>mul 33 × 33 · div / rem<br><br>"
          "flags Z, L for branches", "math")
    p.wire([(1026, 310), (1070, 310)], "", )
    p.wire([(1026, 420), (1070, 420)], "")
    p.wire([(700, 520), (1155, 520), (1155, 460)], "alu_op[4:0]", lp=-0.3)

    p.mux(1300, 280, 36, 90, "addr", out="right")
    p.text(1270, 372, 96, 16, "mem_addr_alu", 9, C, "center")
    p.blk(1380, 260, 200, 200, "Memory (memory.v)", "2<sup>10</sup> × 32 b, byte lanes<br>registered read<br>"
          "program and data, 0x0 – 0xFFF<br>tohost at 0xFFC<br><br>sel_bhw = mem_size<br>rw_en = mem_we &amp; ~is_io", "mem")
    p.wire([(1336, 325), (1380, 325)], "")
    p.wire([(1240, 350), (1300, 350)], "alu_out", lp=-0.2)
    dot(p, 1260, 350)

    dot(p, 955, 395)
    p.wire([(955, 395), (955, 240), (1460, 240), (1460, 260)], "rs2v → store data", lp=0.55)

    p.blk(1380, 560, 200, 70, "Load extend", "rd = is_io_q ? io_rdata : mem_out<br>LB / LH: sign-extend by fn3", "route")
    p.wire([(1480, 460), (1480, 560)], "mem_out", dy=0, lp=0)
    p.mux(1000, 560, 40, 120, "wb", out="left")
    p.text(960, 682, 120, 16, "wb_sel", 9, C, "center")
    p.wire([(1260, 350), (1260, 580), (1040, 580)], "", )
    p.wire([(1380, 605), (1040, 605)], "load_val", lp=0.3)
    p.wire([(420, 610), (470, 610), (470, 700), (1060, 700), (1060, 630), (1040, 630)], "pc_plus4", lp=-0.2)
    p.wire([(600, 590), (600, 715), (1075, 715), (1075, 655), (1040, 655)], "imm", lp=0.1)
    p.wire([(1000, 620), (855, 620), (855, 410)], "wb_val", lp=-0.4)

    p.wire([(420, 580), (490, 580), (490, 680), (965, 680), (965, 330), (990, 330)], "pc", lp=-0.1)
    dot(p, 965, 680)
    p.wire([(965, 680), (1285, 680), (1285, 300), (1300, 300)])

    p.wire([(1260, 580), (1260, 740), (150, 740), (150, 530)], "alu_out, Z, L (branch / JALR)", lp=0)
    dot(p, 1260, 580)
    p.wire([(1580, 330), (1620, 330), (1620, 790), (80, 790), (80, 325), (100, 325)], "mem_rdata (instruction fetch)",
           lp=0)

    p.wire([(580, 200), (580, 230), (260, 230), (260, 250)], "ir_we, pc_we", C, lp=0.2)
    p.wire([(640, 260), (640, 200)], "fn3, illegal, intent", C, dy=0, lp=0)
    p.wire([(850, 200), (850, 260)], "reg_we", C, dy=0, lp=0)
    p.wire([(1140, 200), (1140, 220), (1318, 220), (1318, 288)], "", C)
    p.wire([(1160, 155), (1530, 155), (1530, 260)], "mem_we, mem_re, mem_size", C, lp=-0.3)

    p.blk(1380, 655, 200, 75, "I/O decode", "is_io = mem_addr[31] · is_io_q ← is_io<br>"
          "io_we = mem_we &amp; is_io<br>io_re = mem_re &amp; is_io", "route")
    p.wire([(1580, 675), (1820, 675)], "io_addr, io_wdata[31:0]", lp=0.55)
    p.wire([(1580, 695), (1820, 695)], "io_we, io_re", C, lp=0.55)
    p.wire([(1820, 718), (1580, 718)], "io_rdata[31:0]", lp=-0.55)
    p.wire([(1480, 655), (1480, 630)], "is_io_q", C, dy=0, lp=0)
    dot(p, 1358, 325)
    p.wire([(1358, 325), (1358, 692), (1380, 692)], "mem_addr", lp=0.3, dy=0)
    p.wire([(1160, 125), (1820, 125)], "halted", C, lp=0.6)

    p.key(40, 850, ("ctrl", "route", "mem", "math"))
    p.notes(40, 880, 1780, 90, [
        ("Memory map", "mem_addr[31] = 0: RAM (4 KB, upper bits ignored) · 1: I/O bus, word access only, io_wdata = rs2v. "
                       "Instructions always come from RAM"),
        ("Cycles", "FETCH (memory reads pc) → LOAD_IR (IR ← instruction) → DECODE (regfile reads rs1 / rs2) → EXECUTE "
                   "(ALU; stores write; pc and rd update) → MEM_WB for loads (rd ← load_val). 4 cycles, 5 for loads"),
        ("Muxes", "ALU A: rs1v or pc (AUIPC) · ALU B: rs2v or imm · memory address: pc (fetch) or alu_out (load / store) · "
                  "write-back by wb_sel: 00 alu_out · 01 load_val · 10 pc_plus4 · 11 imm"),
        ("Intent vs enable", "the Decoder's reg_we / mem_we / mem_re are named dec_* in CPU.v and only go to Control; "
                             "Control's reg_we / mem_we are the real enables"),
        ("Measured", "48 / 48 riscv-tests (40 rv32ui + 8 rv32um): 54 608 cycles, 13 524 instructions, 3.4 % loads, CPI 4.04 "
                     "(ld_st 4.21). Bug injection: no LB sign-extend → lb fails, ALU A without pc → auipc fails, "
                     "link = pc → jal / jalr fail. MMIO (sim/tb_soc.sv): 9 / 9, ungated RAM write → RAM words 0 / 1 "
                     "overwritten"),
        ("Source", "CPU/CPU.v · harness sim/tb_cpu.sv (make test) · module notes: Fetcher, Decoder, Control, Register File, "
                   "ALU, Memory")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "CPU.drawio")
    save([page()], out, stem=out)
