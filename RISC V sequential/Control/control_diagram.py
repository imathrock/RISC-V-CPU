"""Generate Control.drawio and Control.drawio.png. Run from the repo root:
    uv run --no-project --with pillow python "RISC V/Control/control_diagram.py"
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

C, D = KIND["ctrl"][1], KIND["dec"][1]


def page():
    p = Page("Control FSM", 1400, 930)
    p.title("Control — multi-cycle FSM", "Moore machine · 6 states · every output defaults to 0 (mem_size to word) · "
                                         "Decoder flags only say what an instruction wants, the state decides when")
    p.solid(150, 90, 1180, 650, "Control")

    p.blk(200, 130, 240, 90, "FETCH (0)", "mem address = pc<br>mem_size = word", "ctrl")
    p.blk(200, 290, 240, 90, "LOAD_IR (1)", "ir_we<br>instr ← mem_rdata", "ctrl")
    p.blk(200, 450, 240, 90, "DECODE (2)", "no outputs<br>wait for the registered regfile read", "ctrl")
    p.blk(200, 620, 240, 80, "HALT (5)", "halted", "dec")
    p.blk(580, 420, 320, 140, "EXECUTE (3)", "mem_addr_alu · mem_size = fn3[1:0]<br>mem_we = dec_mem_we · mem_re = dec_mem_re<br><br>"
          "not a load: reg_we = dec_reg_we, pc_we", "ctrl")
    p.blk(1010, 420, 280, 140, "MEM_WB (4)", "mem_addr_alu · mem_size = fn3[1:0]<br>reg_we = dec_reg_we<br>pc_we",
          "ctrl")

    p.wire([(40, 175), (200, 175)], "rst (from any state)", C, lp=-0.1)
    p.wire([(320, 220), (320, 290)])
    p.wire([(320, 380), (320, 450)])
    p.wire([(440, 495), (580, 495)], "!illegal", C)
    p.wire([(320, 540), (320, 620)], "illegal", D, dy=0, lp=0)
    p.wire([(440, 650), (480, 650), (480, 680), (440, 680)], "", D)
    p.text(488, 655, 200, 20, "stays until rst", 10, D)
    p.wire([(900, 490), (1010, 490)], "dec_mem_re", C)
    p.wire([(740, 420), (740, 190), (440, 190)], "!dec_mem_re", C, lp=0.45)
    p.wire([(1150, 420), (1150, 150), (440, 150)], "load done", C, lp=0.6)

    p.blk(580, 600, 710, 110, "Cycles per instruction", "ALU, LUI, AUIPC, JAL, JALR, branches, stores, FENCE, SYSTEM: 4 "
          "(FETCH → LOAD_IR → DECODE → EXECUTE)<br>loads: 5 (… → EXECUTE → MEM_WB)<br>"
          "illegal opcode: HALT after DECODE (the first state where instr is valid)", "dec", 11)

    p.key(30, 760, ("ctrl", "dec"))
    p.notes(30, 790, 1340, 135, [
        ("Why these states", "memory and the register file both have registered reads: FETCH sends the address, LOAD_IR "
                             "latches the instruction, DECODE waits for rs1v / rs2v, MEM_WB waits for load data"),
        ("pc_we", "once per instruction, in its last state, so pc stays the current address for AUIPC, branches, JAL and "
                  "the PC+4 writeback"),
        ("mem_size", "the memory registers the size with the address, so FETCH sends word and EXECUTE sends fn3[1:0] "
                     "in the cycle the address goes out"),
        ("Gating", "reg_we, mem_we and mem_re come from the Decoder as intent; Control only passes them through in EXECUTE / "
                   "MEM_WB, so nothing writes in the other states. mem_re pulses once per load (EXECUTE only) for I/O read side effects"),
        ("Unused codes", "6 and 7 fall to default and go to FETCH"),
        ("Tested", "all 9 outputs checked every cycle against the state table: 14 instruction classes, HALT stickiness, "
                   "reset mid-instruction, 3000 random instructions with garbage flags before LOAD_IR: 0 errors"),
        ("Source", "Control.v · testbench Control_tb.v")])
    return p


if __name__ == "__main__":
    out = os.path.join(HERE, "Control.drawio")
    save([page()], out, stem=out)
