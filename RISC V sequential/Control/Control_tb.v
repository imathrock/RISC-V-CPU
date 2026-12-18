`timescale 1ns/1ps

module Control_tb;

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic [2:0] fn3 = 0;
    logic dec_reg_we = 0, dec_mem_we = 0, dec_mem_re = 0, illegal = 0;
    logic ir_we, pc_we, reg_we, mem_we, mem_re, mem_addr_alu, halted;
    logic [1:0] mem_size;

    integer errors = 0;

    Control dut(
        .clk(clk),
        .rst(rst),
        .fn3(fn3),
        .dec_reg_we(dec_reg_we),
        .dec_mem_we(dec_mem_we),
        .dec_mem_re(dec_mem_re),
        .illegal(illegal),
        .ir_we(ir_we),
        .pc_we(pc_we),
        .reg_we(reg_we),
        .mem_we(mem_we),
        .mem_addr_alu(mem_addr_alu),
        .mem_size(mem_size),
        .mem_re(mem_re),
        .halted(halted));

    // Output bundle: {ir_we, pc_we, reg_we, mem_we, mem_re, mem_addr_alu, mem_size, halted}
    wire [8:0] outs = {ir_we, pc_we, reg_we, mem_we, mem_re, mem_addr_alu, mem_size, halted};

    // Expected outputs in cycle k of an instruction, straight from the state table
    function automatic [8:0] model(input integer k, input r, input w, input l, input ill, input [2:0] f3);
        if (k == 0)            model = 9'b0_0_0_0_0_0_10_0;
        else if (k == 1)       model = 9'b1_0_0_0_0_0_10_0;
        else if (k == 2)       model = 9'b0_0_0_0_0_0_10_0;
        else if (ill)          model = 9'b0_0_0_0_0_0_10_1;
        else if (k == 3)       model = {1'b0, ~l, r & ~l, w, l, 1'b1, f3[1:0], 1'b0};
        else                   model = {1'b0, 1'b1, r, 1'b0, 1'b0, 1'b1, f3[1:0], 1'b0};
    endfunction

    task automatic do_reset();
        rst = 1;
        @(negedge clk);
        rst = 0;
    endtask

    // One instruction from FETCH to its last state. Decoder flags are random garbage until
    // instr is latched (end of LOAD_IR), then hold the real values.
    task automatic run(input string name, input r, input w, input l, input ill, input [2:0] f3,
                       input bit verbose, output integer e);
        integer k, cycles;
        e = 0;
        cycles = ill ? 8 : (l ? 5 : 4);
        for (k = 0; k < cycles; k++) begin
            if (k < 2) {dec_reg_we, dec_mem_we, dec_mem_re, illegal, fn3} = $urandom;
            else       {dec_reg_we, dec_mem_we, dec_mem_re, illegal, fn3} = {r, w, l, ill, f3};
            #1;
            if (outs !== model(k, r, w, l, ill, f3)) begin
                e++;
                if (verbose || e == 1)
                    $display("  FAIL %s cycle %0d: got %b exp %b", name, k, outs, model(k, r, w, l, ill, f3));
            end
            @(negedge clk);
        end
        if (verbose) begin
            if (e == 0) $display("PASS %-24s (%0d cycles)", name, ill ? 3 : cycles);
            else $display("FAIL %-24s", name);
        end
    endtask

    task automatic check(input string name, input r, input w, input l, input ill, input [2:0] f3);
        integer e;
        run(name, r, w, l, ill, f3, 1, e);
        errors += e;
    endtask

    task automatic expect_eq(input string name, input [8:0] got, input [8:0] exp);
        if (got !== exp) begin
            errors++;
            $display("FAIL %-24s got=%b exp=%b", name, got, exp);
        end else
            $display("PASS %-24s", name);
    endtask

    task automatic sweep();
        integer k, e, fails, halts;
        logic r, w, l, ill;
        logic [2:0] f3;
        fails = 0; halts = 0;
        for (k = 0; k < 3000; k++) begin
            {r, w, l, f3} = $urandom;
            ill = ($urandom_range(0, 19) == 0);
            run("sweep", r, w, l, ill, f3, 0, e);
            if (e) fails++;
            if (ill) begin
                halts++;
                do_reset();
            end
        end
        errors += fails;
        if (fails == 0) $display("PASS sweep (3000 instructions, %0d halts)", halts);
        else $display("FAIL sweep %0d/3000 instructions", fails);
    endtask

    initial begin
        integer k;
        $dumpfile("Control_tb.vcd");
        $dumpvars(0, Control_tb);

        $display("-- reset");
        {dec_reg_we, dec_mem_we, dec_mem_re, illegal} = 4'b1111;
        repeat (2) @(negedge clk);
        expect_eq("rst holds FETCH", outs, model(0, 0, 0, 0, 0, 0));
        rst = 0;

        $display("-- directed: one instruction per class");
        //                            reg_we mem_we mem_re illegal fn3
        check("add (OP_REG)",             1, 0, 0, 0, 3'b000);
        check("lui",                      1, 0, 0, 0, 3'b101);
        check("jal",                      1, 0, 0, 0, 3'b011);
        check("beq (branch)",             0, 0, 0, 0, 3'b000);
        check("bgeu (branch)",            0, 0, 0, 0, 3'b111);
        check("fence (no-op)",            0, 0, 0, 0, 3'b000);
        check("sb",                       0, 1, 0, 0, 3'b000);
        check("sh",                       0, 1, 0, 0, 3'b001);
        check("sw",                       0, 1, 0, 0, 3'b010);
        check("lb",                       1, 0, 1, 0, 3'b000);
        check("lhu",                      1, 0, 1, 0, 3'b101);
        check("lw",                       1, 0, 1, 0, 3'b010);
        check("no flags, fn3 110",        0, 0, 0, 0, 3'b110);
        check("illegal -> HALT",          1, 1, 1, 1, 3'b010);

        $display("-- HALT is left only by reset");
        for (k = 0; k < 4; k++) begin
            {dec_reg_we, dec_mem_we, dec_mem_re, illegal, fn3} = $urandom;
            @(negedge clk);
        end
        expect_eq("still halted", outs, model(3, 0, 0, 0, 1, 0));
        do_reset();
        expect_eq("rst leaves HALT", outs, model(0, 0, 0, 0, 0, 0));

        $display("-- reset in the middle of an instruction");
        {dec_reg_we, dec_mem_we, dec_mem_re, illegal} = 4'b1010;
        repeat (3) @(negedge clk);
        expect_eq("reached EXECUTE", outs, model(3, 1, 0, 1, 0, fn3));
        do_reset();
        expect_eq("rst from EXECUTE", outs, model(0, 0, 0, 0, 0, 0));
        check("add after mid reset",      1, 0, 0, 0, 3'b000);

        $display("-- sweep: random decoder flags and fn3, against the state table");
        sweep();

        $display("%0d errors", errors);
        $finish;
    end

endmodule
