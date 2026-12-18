`default_nettype none

module soc #(
    parameter INIT_FILE = ""
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [9:0]  sw,
    input  wire [3:0]  key,
    output wire [9:0]  ledr,
    output wire [23:0] hex,
    output wire        halted
);

    wire [31:0] io_addr, io_wdata, io_rdata;
    wire        io_we, io_re;

    cpu #(.INIT_FILE(INIT_FILE)) core (
        .clk(clk),
        .rst(rst),
        .io_addr(io_addr),
        .io_wdata(io_wdata),
        .io_we(io_we),
        .io_re(io_re),
        .io_rdata(io_rdata),
        .halted(halted));

    io periph (
        .clk(clk),
        .rst(rst),
        .addr(io_addr),
        .wdata(io_wdata),
        .we(io_we),
        .re(io_re),
        .rdata(io_rdata),
        .sw(sw),
        .key(key),
        .ledr(ledr),
        .hex(hex));

endmodule

`default_nettype wire
