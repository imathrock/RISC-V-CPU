`timescale 1ps/1ps

module memory_tb;

    // Copied local parameters
    localparam WORD_SIZE = 32;
    localparam ADDR_SIZE = 32;
    localparam ADDR_WIDTH = 5;

    // I/Os of regfile. wires and registers flip. 
    logic clk = 0;
    logic [1:0] sel_bhw;
    logic [ADDR_SIZE-1:0] addr;
    logic [WORD_SIZE-1:0] in_value;
    logic [WORD_SIZE-1:0] out_value;
    logic rw_en = 0;

    // Running count of failed checks, printed at the end
    integer errors = 0;

    // Generating clock
    always #5 clk = ~clk;

    memory #(.WORD_SIZE(WORD_SIZE), .ADDR_SIZE(ADDR_SIZE), .ADDR_WIDTH(ADDR_WIDTH))
    dut(.clk(clk),
        .sel_bhw(sel_bhw),
        .addr(addr),
        .in_value(in_value),
        .out_value(out_value),
        .rw_en(rw_en));

    task automatic write(input [WORD_SIZE-1:0] writeval,
                         input [ADDR_SIZE-1:0] writeaddr, input [1:0] selbhw);

        @(negedge clk);
        rw_en = 1;
        sel_bhw = selbhw;
        in_value = writeval;
        addr = writeaddr;
        @(negedge clk);
        rw_en = 0;
        $display("Written =%h to addr =%h",writeval,writeaddr);
    endtask

    task automatic read(input [ADDR_SIZE-1:0] readaddr, 
                        input [WORD_SIZE-1:0] compval, input [1:0] selbhw);
        @(negedge clk);
        rw_en = 0;
        addr = readaddr;
        sel_bhw = selbhw;
        @(negedge clk);
        $display("Read =%h from addr =%h sel =%b", out_value, readaddr, selbhw);
        if (out_value !== compval) begin
            errors++;
            $display("  FAIL: expected =%h", compval);
        end else
            $display("  PASS");
    endtask

    initial begin
        localparam B = 2'b00, H = 2'b01, W = 2'b10;
        localparam WORDS = 1 << ADDR_WIDTH;
        logic [WORD_SIZE-1:0] exp;
        integer i;

        $dumpfile("memory_tb.vcd");
        $dumpvars(0, memory_tb);

        $display("-- every word holds a unique value");
        for (i = 0; i < WORDS; i++) write(32'h01010101*(i+1), i*4, W);
        for (i = 0; i < WORDS; i++) read(i*4, 32'h01010101*(i+1), W);

        $display("-- SB changes only its lane, upper bits of in_value ignored");
        for (i = 0; i < 4; i++) begin
            write(32'h11223344, 32'h40, W);
            write(32'hffffffab, 32'h40 + i, B);
            exp = 32'h11223344;
            exp[i*8 +: 8] = 8'hab;
            read(32'h40, exp, W);
        end

        $display("-- SH changes only its half");
        write(32'h11223344, 32'h44, W);
        write(32'hffffbeef, 32'h44, H);
        read(32'h44, 32'h1122beef, W);
        write(32'hffffcafe, 32'h46, H);
        read(32'h44, 32'hcafebeef, W);

        $display("-- byte and half reads pick the lane and zero-extend");
        read(32'h44, 32'h000000ef, B);
        read(32'h45, 32'h000000be, B);
        read(32'h46, 32'h000000fe, B);
        read(32'h47, 32'h000000ca, B);
        read(32'h44, 32'h0000beef, H);
        read(32'h46, 32'h0000cafe, H);

        $display("-- rw_en=0 blocks the write");
        @(negedge clk);
        addr = 32'h48;
        sel_bhw = W;
        in_value = 32'hdeadbeef;
        @(negedge clk);
        read(32'h48, 32'h13131313, W);

        $display("-- read during write returns the old value, then the new one");
        @(negedge clk);
        rw_en = 1;
        addr = 32'h4c;
        sel_bhw = W;
        in_value = 32'h0badf00d;
        @(negedge clk);
        rw_en = 0;
        if (out_value !== 32'h14141414) begin
            errors++;
            $display("  FAIL: got =%h", out_value);
        end else
            $display("  PASS");
        read(32'h4c, 32'h0badf00d, W);

        $display("-- addresses wrap at %0d bytes", WORDS*4);
        read(WORDS*4 + 32'h4c, 32'h0badf00d, W);

        $display("%0d errors", errors);
        $finish;
    end


    
endmodule