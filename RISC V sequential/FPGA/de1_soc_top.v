`default_nettype none

// DE1-SoC board wrapper for soc.
//   KEY0     reset (held low = reset), KEY1-3 readable through the KEY register
//   SW, LEDR straight to the I/O registers
//   HEX5..0  the 24-bit HEX register, one digit per display; all dashes when the CPU halts
module de1_soc_top #(
    parameter CLK_DIV_LOG2 = 3,
    parameter INIT_FILE    = "demo/demo.hex"
)(
    input  wire       CLOCK_50,
    input  wire [3:0] KEY,
    input  wire [9:0] SW,
    output wire [9:0] LEDR,
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5
);

    reg [CLK_DIV_LOG2-1:0] div = 0;
    always @(posedge CLOCK_50) div <= div + 1'b1;
    wire clk = div[CLK_DIV_LOG2-1];

    reg [3:0] por   = 4'd0;
    reg [1:0] rst_s = 2'b11;
    always @(posedge clk) begin
        rst_s <= {rst_s[0], ~KEY[0]};
        if (~&por) por <= por + 1'b1;
    end
    wire rst = rst_s[1] | ~&por;

    wire [23:0] hex;
    wire        halted;

    soc #(.INIT_FILE(INIT_FILE)) u_soc (
        .clk(clk),
        .rst(rst),
        .sw(SW),
        .key(~KEY),
        .ledr(LEDR),
        .hex(hex),
        .halted(halted));

    function [6:0] seg7(input [3:0] d);
        case (d)
            4'h0: seg7 = 7'b1000000;
            4'h1: seg7 = 7'b1111001;
            4'h2: seg7 = 7'b0100100;
            4'h3: seg7 = 7'b0110000;
            4'h4: seg7 = 7'b0011001;
            4'h5: seg7 = 7'b0010010;
            4'h6: seg7 = 7'b0000010;
            4'h7: seg7 = 7'b1111000;
            4'h8: seg7 = 7'b0000000;
            4'h9: seg7 = 7'b0010000;
            4'hA: seg7 = 7'b0001000;
            4'hB: seg7 = 7'b0000011;
            4'hC: seg7 = 7'b1000110;
            4'hD: seg7 = 7'b0100001;
            4'hE: seg7 = 7'b0000110;
            default: seg7 = 7'b0001110;
        endcase
    endfunction

    localparam [6:0] DASH = 7'b0111111;

    assign HEX0 = halted ? DASH : seg7(hex[3:0]);
    assign HEX1 = halted ? DASH : seg7(hex[7:4]);
    assign HEX2 = halted ? DASH : seg7(hex[11:8]);
    assign HEX3 = halted ? DASH : seg7(hex[15:12]);
    assign HEX4 = halted ? DASH : seg7(hex[19:16]);
    assign HEX5 = halted ? DASH : seg7(hex[23:20]);

endmodule

`default_nettype wire
