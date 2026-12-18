`timescale 1ns/1ps

module Fetcher_tb;

    localparam WORD_SIZE = 32;
    localparam RESET_PC  = 32'h0000_0000;

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic pc_we = 0, ir_we = 0;
    logic [31:0] mem_rdata = 0;
    logic [WORD_SIZE-1:0] imm = 0;
    logic [2:0] fn3 = 0;
    logic is_branch = 0, is_jal = 0, is_jalr = 0;

    // ALU in the loop: branches compare a,b with alu_op {00,fn3}, JALR adds a+imm
    logic [WORD_SIZE-1:0] a = 0, b = 0;
    wire  [WORD_SIZE-1:0] alu_out;
    wire Z, L;
    wire [4:0] alu_op = is_branch ? {2'b00, fn3} : 5'b00000;
    wire [WORD_SIZE-1:0] alu_b = is_branch ? b : imm;

    wire [WORD_SIZE-1:0] pc, pc_plus4;
    wire [31:0] instr;

    integer errors = 0;

    ALU #(.WORD_SIZE(WORD_SIZE)) alu(
        .in_a_alu(a),
        .in_b_alu(alu_b),
        .alu_op(alu_op),
        .Z(Z),
        .L(L),
        .out_alu(alu_out));

    Fetcher #(.WORD_SIZE(WORD_SIZE), .RESET_PC(RESET_PC)) dut(
        .clk(clk),
        .rst(rst),
        .pc_we(pc_we),
        .ir_we(ir_we),
        .mem_rdata(mem_rdata),
        .imm(imm),
        .fn3(fn3),
        .is_branch(is_branch),
        .is_jal(is_jal),
        .is_jalr(is_jalr),
        .alu_out(alu_out),
        .Z(Z),
        .L(L),
        .pc(pc),
        .pc_plus4(pc_plus4),
        .instr(instr));

    // Next PC straight from the RISC-V spec
    function automatic [31:0] model(input [31:0] p, input [2:0] f3, input br, input jal, input jalr,
                                    input [31:0] ra, input [31:0] rb, input [31:0] im);
        logic t;
        case (f3)
            3'b000:  t = (ra == rb);
            3'b001:  t = (ra != rb);
            3'b100:  t = ($signed(ra) <  $signed(rb));
            3'b101:  t = ($signed(ra) >= $signed(rb));
            3'b110:  t = (ra <  rb);
            3'b111:  t = (ra >= rb);
            default: t = 1'b0;
        endcase
        if (jalr)             model = (ra + im) & ~32'd1;
        else if (jal | br&t)  model = p + im;
        else                  model = p + 4;
    endfunction

    task automatic set_pc(input [31:0] target);
        @(negedge clk);
        {is_branch, is_jal, is_jalr} = 3'b001;
        a = target; imm = 0; pc_we = 1;
        @(negedge clk);
        pc_we = 0;
        {is_branch, is_jal, is_jalr} = 3'b000;
    endtask

    // One PC update from a known PC, checked against an expected value worked out by hand
    task automatic step(input string name, input [31:0] start,
                        input [2:0] f3, input br, input jal, input jalr,
                        input [31:0] ra, input [31:0] rb, input [31:0] im, input [31:0] exp);
        set_pc(start);
        fn3 = f3; {is_branch, is_jal, is_jalr} = {br, jal, jalr};
        a = ra; b = rb; imm = im; pc_we = 1;
        @(negedge clk);
        pc_we = 0;
        $display("%-32s pc %h -> %h", name, start, pc);
        if (pc !== exp || exp !== model(start, f3, br, jal, jalr, ra, rb, im)) begin
            errors++;
            $display("  FAIL: expected %h (model %h)", exp, model(start, f3, br, jal, jalr, ra, rb, im));
        end else
            $display("  PASS");
        {is_branch, is_jal, is_jalr} = 3'b000;
    endtask

    task automatic expect_eq(input string name, input [31:0] got, input [31:0] exp);
        if (got !== exp) begin
            errors++;
            $display("FAIL %-32s got=%h exp=%h", name, got, exp);
        end else
            $display("PASS %-32s %h", name, got);
    endtask

    // Random control and operands, against the spec model
    task automatic sweep();
        integer k, e;
        logic [31:0] p, exp;
        logic [2:0] kind;
        e = 0;
        for (k = 0; k < 5000; k++) begin
            @(negedge clk);
            p = pc;
            kind = $urandom_range(0, 3);
            {is_branch, is_jal, is_jalr} = (kind == 0) ? 3'b000 : (kind == 1) ? 3'b100 :
                                           (kind == 2) ? 3'b010 : 3'b001;
            fn3 = $urandom;
            a = $urandom;
            b = ($urandom_range(0, 3) == 0) ? a : $urandom;
            imm = $signed($urandom_range(0, 8191)) - 4096;
            pc_we = $urandom_range(0, 1);
            exp = pc_we ? model(p, fn3, is_branch, is_jal, is_jalr, a, b, imm) : p;
            @(negedge clk);
            if (pc !== exp || pc_plus4 !== pc + 4) begin
                e++;
                if (e <= 3) $display("  FAIL pc=%h ctl=%b fn3=%b a=%h b=%h imm=%h got=%h exp=%h",
                                     p, {is_branch, is_jal, is_jalr}, fn3, a, b, imm, pc, exp);
            end
        end
        pc_we = 0;
        {is_branch, is_jal, is_jalr} = 3'b000;
        errors += e;
        if (e == 0) $display("PASS sweep (5000 vectors)");
        else $display("FAIL sweep %0d/5000 vectors", e);
    endtask

    initial begin
        $dumpfile("Fetcher_tb.vcd");
        $dumpvars(0, Fetcher_tb);

        $display("-- reset");
        pc_we = 1; ir_we = 1; mem_rdata = 32'hDEADBEEF;
        repeat (2) @(negedge clk);
        expect_eq("pc held at RESET_PC", pc, RESET_PC);
        expect_eq("instr reset to nop", instr, 32'h00000013);
        expect_eq("pc_plus4", pc_plus4, RESET_PC + 4);
        pc_we = 0; ir_we = 0;
        rst = 0;

        $display("-- instruction register");
        @(negedge clk);
        mem_rdata = 32'h00C68733; ir_we = 1;
        @(negedge clk);
        ir_we = 0; mem_rdata = 32'hFFFFFFFF;
        expect_eq("ir_we latches mem_rdata", instr, 32'h00C68733);
        @(negedge clk);
        expect_eq("instr holds without ir_we", instr, 32'h00C68733);

        $display("-- pc_we gating");
        set_pc(32'h100);
        repeat (3) @(negedge clk);
        expect_eq("pc holds without pc_we", pc, 32'h100);

        $display("-- directed: hand-worked next PC");
        //                               start     fn3     br jal jalr  a            b            imm           expected
        step("sequential",               32'h100, 3'b000, 0, 0, 0, 32'h0,        32'h0,        32'h0,        32'h104);
        step("beq taken",                32'h100, 3'b000, 1, 0, 0, 32'h5,        32'h5,        32'h10,       32'h110);
        step("beq not taken",            32'h100, 3'b000, 1, 0, 0, 32'h5,        32'h6,        32'h10,       32'h104);
        step("bne taken, backward",      32'h100, 3'b001, 1, 0, 0, 32'h5,        32'h6,        32'hFFFFFFE8, 32'h0E8);
        step("bne not taken",            32'h100, 3'b001, 1, 0, 0, 32'h7,        32'h7,        32'hFFFFFFE8, 32'h104);
        step("blt -1 < 1 taken",         32'h100, 3'b100, 1, 0, 0, 32'hFFFFFFFF, 32'h1,        32'h20,       32'h120);
        step("blt 1 < -1 not taken",     32'h100, 3'b100, 1, 0, 0, 32'h1,        32'hFFFFFFFF, 32'h20,       32'h104);
        step("bge equal taken",          32'h100, 3'b101, 1, 0, 0, 32'h3,        32'h3,        32'h20,       32'h120);
        step("bge -1 >= 1 not taken",    32'h100, 3'b101, 1, 0, 0, 32'hFFFFFFFF, 32'h1,        32'h20,       32'h104);
        step("bltu 1 < 0xFFFFFFFF taken",32'h100, 3'b110, 1, 0, 0, 32'h1,        32'hFFFFFFFF, 32'h20,       32'h120);
        step("bltu 0xFFFFFFFF < 1 not",  32'h100, 3'b110, 1, 0, 0, 32'hFFFFFFFF, 32'h1,        32'h20,       32'h104);
        step("bgeu 0xFFFFFFFF >= 1 taken",32'h100,3'b111, 1, 0, 0, 32'hFFFFFFFF, 32'h1,        32'h20,       32'h120);
        step("bgeu 1 >= 0xFFFFFFFF not", 32'h100, 3'b111, 1, 0, 0, 32'h1,        32'hFFFFFFFF, 32'h20,       32'h104);
        step("fn3 010 never taken",      32'h100, 3'b010, 1, 0, 0, 32'h5,        32'h5,        32'h20,       32'h104);
        step("jal forward",              32'h100, 3'b000, 0, 1, 0, 32'h0,        32'h0,        32'h10,       32'h110);
        step("jal backward",             32'h100, 3'b000, 0, 1, 0, 32'h0,        32'h0,        32'hFFFFFFF8, 32'h0F8);
        step("jalr rs1+imm",             32'h100, 3'b000, 0, 0, 1, 32'h200,      32'h0,        32'h4,        32'h204);
        step("jalr clears bit 0",        32'h100, 3'b000, 0, 0, 1, 32'h201,      32'h0,        32'h0,        32'h200);
        step("jalr negative imm",        32'h100, 3'b000, 0, 0, 1, 32'h300,      32'h0,        32'hFFFFFFFF, 32'h2FE);

        $display("-- sweep: random control and operands, against the spec model");
        sweep();

        $display("%0d errors", errors);
        $finish;
    end

endmodule
