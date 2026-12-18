`timescale 1ns/1ps
// Memory-mapped I/O test: runs mmio/mmio.S on soc, loaded through INIT_FILE.
module tb_soc;
    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    logic [9:0]  sw  = 10'h3C9;
    logic [3:0]  key = 4'b1010;
    wire  [9:0]  ledr;
    wire  [23:0] hex;
    wire         halted;

    soc #(.INIT_FILE("mmio/mmio.hex")) dut(
        .clk(clk), .rst(rst), .sw(sw), .key(key),
        .ledr(ledr), .hex(hex), .halted(halted));

    int errors = 0, cycles = 0;
    logic [31:0] w0, w1;

    task automatic expect_eq(input string name, input [31:0] got, input [31:0] exp);
        if (got !== exp) begin
            errors++;
            $display("FAIL %-22s got=%h exp=%h", name, got, exp);
        end else
            $display("PASS %-22s %h", name, got);
    endtask

    initial begin
        #1 {w1, w0} = {dut.core.mem.mem[1], dut.core.mem.mem[0]};
        repeat (2) @(negedge clk);
        rst = 0;
        while (dut.core.mem.mem[32'hFFC >> 2] !== 1 && !halted && cycles < 2000) begin
            @(negedge clk);
            cycles++;
        end
        expect_eq("finished", {halted, cycles < 2000}, 1);
        expect_eq("LEDR", ledr, 10'h2A5);
        expect_eq("HEX = SW", hex, 24'h3C9);
        expect_eq("CYCLE delta (lw)", dut.core.mem.mem[32'h100 >> 2], 5);
        expect_eq("LEDR readback", dut.core.mem.mem[32'h104 >> 2], 10'h2A5);
        expect_eq("KEY", dut.core.mem.mem[32'h108 >> 2], 4'b1010);
        expect_eq("lb SW sign-extends", dut.core.mem.mem[32'h10C >> 2], 32'hFFFF_FFC9);
        expect_eq("RAM word 0 untouched", dut.core.mem.mem[0], w0);
        expect_eq("RAM word 1 untouched", dut.core.mem.mem[1], w1);
        $display("%0d errors (%0d cycles)", errors, cycles);
        $finish;
    end
endmodule
