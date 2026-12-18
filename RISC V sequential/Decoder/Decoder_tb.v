`timescale 1ns/1ps

module Decoder_tb;

    localparam WORD_SIZE = 32;
    localparam REG_ADDR = 5;
    localparam ALU_OP_W = 5;

    logic [31:0] instr;
    logic [REG_ADDR-1:0] rs1, rs2, rd;
    logic [2:0] fn3;
    logic [WORD_SIZE-1:0] imm;
    logic [ALU_OP_W-1:0] alu_op;
    logic alu_a_pc, alu_b_imm, reg_we, mem_we, mem_re, is_branch, is_jal, is_jalr, illegal;
    logic [1:0] wb_sel;

    integer errors = 0;

    Decoder #(.WORD_SIZE(WORD_SIZE), .REG_ADDR(REG_ADDR), .ALU_OP_W(ALU_OP_W)) dut(
        .instr(instr),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .fn3(fn3),
        .imm(imm),
        .alu_op(alu_op),
        .alu_a_pc(alu_a_pc),
        .alu_b_imm(alu_b_imm),
        .reg_we(reg_we),
        .wb_sel(wb_sel),
        .mem_we(mem_we),
        .mem_re(mem_re),
        .is_branch(is_branch),
        .is_jal(is_jal),
        .is_jalr(is_jalr),
        .illegal(illegal));

    // Control bundle: {alu_a_pc, alu_b_imm, reg_we, wb_sel, mem_we, mem_re, is_branch, is_jal, is_jalr, illegal}
    wire [10:0] ctl = {alu_a_pc, alu_b_imm, reg_we, wb_sel, mem_we, mem_re, is_branch, is_jal, is_jalr, illegal};

    // Expected outputs straight from the RISC-V spec: {imm, alu_op, ctl}
    function automatic [47:0] model(input [31:0] i);
        logic [31:0] ii, is, ib, iu, ij;
        logic [2:0] f3;
        ii = {{20{i[31]}}, i[31:20]};
        is = {{20{i[31]}}, i[31:25], i[11:7]};
        ib = {{19{i[31]}}, i[31], i[7], i[30:25], i[11:8], 1'b0};
        iu = {i[31:12], 12'b0};
        ij = {{11{i[31]}}, i[31], i[19:12], i[20], i[30:21], 1'b0};
        f3 = i[14:12];
        case (i[6:0])
            7'b0110011: model = {32'b0, i[25], i[30], f3,                         11'b001_00_00000_0};
            7'b0010011: model = {ii,    1'b0, (f3 == 3'b101) & i[30], f3,         11'b011_00_00000_0};
            7'b0000011: model = {ii,    5'b00000,                                 11'b011_01_01000_0};
            7'b0100011: model = {is,    5'b00000,                                 11'b010_00_10000_0};
            7'b1100011: model = {ib,    2'b00, f3,                                11'b000_00_00100_0};
            7'b1101111: model = {ij,    5'b00000,                                 11'b001_10_00010_0};
            7'b1100111: model = {ii,    5'b00000,                                 11'b011_10_00001_0};
            7'b0110111: model = {iu,    5'b00000,                                 11'b001_11_00000_0};
            7'b0010111: model = {iu,    5'b00000,                                 11'b111_00_00000_0};
            7'b0001111, 7'b1110011: model = 48'b0;
            default:    model = {32'b0, 5'b00000,                                 11'b000_00_00000_1};
        endcase
    endfunction

    // One hand-encoded instruction: expected fields, imm and alu_op worked out by hand, control from the model
    task automatic check(input string name, input [31:0] in,
                         input [4:0] ers1, input [4:0] ers2, input [4:0] erd,
                         input [31:0] eimm, input [4:0] eop);
        logic [47:0] m;
        m = model(in);
        instr = in;
        #1;
        $display("%-28s %h -> rs1=%0d rs2=%0d rd=%0d imm=%h alu_op=%b ctl=%b",
                 name, instr, rs1, rs2, rd, imm, alu_op, ctl);
        if (rs1 !== ers1 || rs2 !== ers2 || rd !== erd || fn3 !== in[14:12] ||
            imm !== eimm || alu_op !== eop || ctl !== m[10:0]) begin
            errors++;
            $display("  FAIL: expected rs1=%0d rs2=%0d rd=%0d imm=%h alu_op=%b ctl=%b",
                     ers1, ers2, erd, eimm, eop, m[10:0]);
        end else
            $display("  PASS");
    endtask

    // Random instructions with a fixed opcode, against the model
    task automatic sweep(input [6:0] op, input string name);
        integer k, e;
        e = 0;
        for (k = 0; k < 2000; k++) begin
            instr = $urandom;
            instr[6:0] = op;
            #1;
            if ({imm, alu_op, ctl} !== model(instr) || rs1 !== instr[19:15] || rs2 !== instr[24:20] ||
                rd !== instr[11:7] || fn3 !== instr[14:12]) begin
                e++;
                if (e <= 3) $display("  FAIL %s %h got=%h exp=%h", name, instr, {imm, alu_op, ctl}, model(instr));
            end
        end
        errors += e;
        if (e == 0) $display("PASS %-7s (2000 vectors)", name);
        else $display("FAIL %-7s %0d/2000 vectors", name, e);
    endtask

    initial begin
        $dumpfile("Decoder_tb.vcd");
        $dumpvars(0, Decoder_tb);

        $display("-- directed: hand-encoded instructions");
        //                                 instr          rs1 rs2 rd  imm            alu_op
        check("add  x14,x13,x12",          32'h00C68733, 13, 12, 14, 32'h00000000, 5'b00000);
        check("sub  x1,x2,x3",             32'h403100B3,  2,  3,  1, 32'h00000000, 5'b01000);
        check("mulh x5,x6,x7",             32'h027312B3,  6,  7,  5, 32'h00000000, 5'b10001);
        check("srai x1,x2,3",              32'h40315093,  2,  3,  1, 32'h00000403, 5'b01101);
        check("addi x1,x0,-1024 (not SUB)",32'hC0000093,  0,  0,  1, 32'hFFFFFC00, 5'b00000);
        check("addi a4,a3,-2048",          32'h80068713, 13,  0, 14, 32'hFFFFF800, 5'b00000);
        check("lw   x5,8(x6)",             32'h00832283,  6,  8,  5, 32'h00000008, 5'b00000);
        check("sw   ra,-12(sp)",           32'hFE112A23,  2,  1, 20, 32'hFFFFFFF4, 5'b00000);
        check("bne  tp,t0,-0x18",          32'hFE5214E3,  4,  5,  9, 32'hFFFFFFE8, 5'b00001);
        check("jal  tp,+0x10",             32'h0100026F,  0, 16,  4, 32'h00000010, 5'b00000);
        check("j    -8",                   32'hFF9FF06F, 31, 25,  0, 32'hFFFFFFF8, 5'b00000);
        check("jalr x1,4(x5)",             32'h004280E7,  5,  4,  1, 32'h00000004, 5'b00000);
        check("lui  a1,0x80000",           32'h800005B7,  0,  0, 11, 32'h80000000, 5'b00000);
        check("auipc x3,0x1",              32'h00001197,  0,  0,  3, 32'h00001000, 5'b00000);
        check("fence",                     32'h0FF0000F,  0, 31,  0, 32'h00000000, 5'b00000);
        check("ecall",                     32'h00000073,  0,  0,  0, 32'h00000000, 5'b00000);
        check("illegal opcode 1111111",    32'h0000007F,  0,  0,  0, 32'h00000000, 5'b00000);

        $display("-- sweep: random instruction bits per opcode, against the spec model");
        sweep(7'b0110011, "OP_REG");
        sweep(7'b0010011, "OP_IMM");
        sweep(7'b0000011, "LOAD");
        sweep(7'b0100011, "STORE");
        sweep(7'b1100011, "BRANCH");
        sweep(7'b1101111, "JAL");
        sweep(7'b1100111, "JALR");
        sweep(7'b0110111, "LUI");
        sweep(7'b0010111, "AUIPC");
        sweep(7'b0001111, "FENCE");
        sweep(7'b1110011, "SYSTEM");
        sweep(7'b1111111, "ILLEGAL");

        $display("%0d errors", errors);
        $finish;
    end

endmodule
