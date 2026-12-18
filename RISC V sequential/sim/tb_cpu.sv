`timescale 1ns/1ps
// CPU-agnostic riscv-tests harness.
// Contract with the CPU: module `CPU_MODULE with ports clk, rst (active high),
// word memories reachable at `IMEM_PATH / `DMEM_PATH. Define SPLIT_MEM when they differ.
`ifndef CPU_MODULE
`define CPU_MODULE cpu
`endif
`ifndef IMEM_PATH
`define IMEM_PATH dut.mem.mem
`endif
`ifndef DMEM_PATH
`define DMEM_PATH `IMEM_PATH
`endif

module tb_cpu;
    localparam TOHOST = 32'hFFC;

    logic clk = 0, rst = 1;
    always #5 clk = ~clk;

    `CPU_MODULE dut(.clk(clk), .rst(rst));

    string hex, name;
    int unsigned maxcycles = 20000, cycles = 0;
    logic [31:0] th;

    initial begin
        if (!$value$plusargs("hex=%s", hex)) $fatal(1, "usage: +hex=<file> [+maxcycles=N] [+vcd]");
        if ($value$plusargs("maxcycles=%d", maxcycles)) ;
        name = hex;
        $readmemh(hex, `IMEM_PATH);
`ifdef SPLIT_MEM
        $readmemh(hex, `DMEM_PATH);
`endif
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_cpu.vcd");
            $dumpvars(0, tb_cpu);
        end
        repeat (2) @(negedge clk);
        rst = 0;
    end

    always @(posedge clk) if (!rst) begin
        cycles++;
        th = `DMEM_PATH[TOHOST >> 2];
        if (th == 1) begin
            $display("PASS %s (%0d cycles)", name, cycles);
            $finish;
        end else if (th != 0) begin
            $display("FAIL %s test %0d (tohost=%h)", name, th >> 1, th);
            $finish;
        end else if (cycles >= maxcycles) begin
            $display("TIMEOUT %s after %0d cycles", name, cycles);
            $finish;
        end
    end
endmodule
