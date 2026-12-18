`timescale 1ps/1ps

module regfile_tb;

    // Copied local parameters
    localparam WORD_SIZE = 32;
    localparam NUM_REGS = 32;
    localparam REG_ADDR_SIZE = 5;

    // I/Os of regfile. wires and registers flip. 
    logic clk = 0;
    logic [REG_ADDR_SIZE-1:0] orsel1;
    logic [REG_ADDR_SIZE-1:0] orsel2;
    logic [REG_ADDR_SIZE-1:0] inrsel;
    logic [WORD_SIZE-1:0] inval;
    logic inEn = 0;
    logic [WORD_SIZE-1:0] rs1v_out;
    logic [WORD_SIZE-1:0] rs2v_out;

    // Running count of failed checks, printed at the end
    integer errors = 0;

    // Generating clock
    always #5 clk = ~clk;

    regfile #(.WORD_SIZE(WORD_SIZE), .NUM_REGS(NUM_REGS), .REG_ADDR_SIZE(REG_ADDR_SIZE))
    dut(.clk(clk),
        .orsel1(orsel1),
        .orsel2(orsel2),
        .inrsel(inrsel),
        .inval(inval),
        .inEn(inEn),
        .rs1v_out(rs1v_out),
        .rs2v_out(rs2v_out));

    task automatic write(input [WORD_SIZE-1:0] writeval,
                         input [REG_ADDR_SIZE-1:0] writeaddr);

        @(negedge clk);
        inEn = 1;
        inrsel = writeaddr;
        inval = writeval;
        @(negedge clk);
        inEn = 0;
        $display("Written =%h to addr =%h",writeval,writeaddr);
    endtask

    task automatic read (output [WORD_SIZE-1:0] readval1, output [WORD_SIZE-1:0] readval2,
                        input [WORD_SIZE-1:0] compval1, input [WORD_SIZE-1:0] compval2,
                        input [REG_ADDR_SIZE-1:0] read_addr1, input [REG_ADDR_SIZE-1:0] read_addr2);

        @(negedge clk);
        orsel1 = read_addr1;
        orsel2 = read_addr2;
        @(negedge clk);
        readval1 = rs1v_out;
        readval2 = rs2v_out;
        
        $display("Read =%h from addr =%h and =%h from addr =%h",readval1,read_addr1,readval2,read_addr2);
        if (readval1 !== compval1 || readval2 !== compval2) begin
            errors++;
            $display("  FAIL: expected =%h and =%h", compval1, compval2);
        end else
            $display("  PASS");
    endtask

    initial begin
        logic [WORD_SIZE-1:0] r1, r2;
        localparam allfs = 32'hffffffff;
        integer i;

        $dumpfile("regfile_tb.vcd");
        $dumpvars(0, regfile_tb);

        $display("-- initial contents are zero");
        read(r1,r2,0,0,31,30);

        $display("-- x0 ignores writes");
        write(allfs,0);
        read(r1,r2,0,0,0,0);

        write(allfs,1);
        read(r1,r2,allfs,0,1,0);

        write(allfs,2);
        read(r1,r2,allfs,allfs,1,2);

        $display("-- every register holds a unique value, both ports");
        for (i = 1; i < NUM_REGS; i++) write(32'h01010101*i, i);
        for (i = 0; i < NUM_REGS; i++) read(r1,r2,32'h01010101*i,32'h01010101*(NUM_REGS-1-i),i,NUM_REGS-1-i);

        $display("-- overwrite, same register on both ports");
        write(32'h0badf00d,5);
        read(r1,r2,32'h0badf00d,32'h0badf00d,5,5);

        $display("-- inEn=0 blocks the write");
        @(negedge clk);
        inrsel = 3;
        inval = 32'hdeadbeef;
        @(negedge clk);
        read(r1,r2,32'h03030303,0,3,0);

        $display("-- read during write returns the old value, then the new one");
        @(negedge clk);
        inEn = 1;
        inrsel = 7;
        inval = 32'hcafef00d;
        orsel1 = 7;
        @(negedge clk);
        inEn = 0;
        if (rs1v_out !== 32'h07070707) begin
            errors++;
            $display("  FAIL: got =%h", rs1v_out);
        end else
            $display("  PASS");
        read(r1,r2,32'hcafef00d,0,7,0);

        $display("%0d errors", errors);
        $finish;
    end


    
endmodule