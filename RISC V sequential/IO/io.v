`default_nettype none

// I/O registers at 0x8000_0000 + offset, word access only
//   0x00 LEDR  (rw)  [9:0]
//   0x04 HEX   (rw)  [23:0], one hex digit per display
//   0x08 SW    (r)   [9:0]
//   0x0C KEY   (r)   [3:0], 1 = pressed
//   0x10 CYCLE (r)   clocks since reset
module io (
    input  wire        clk,
    input  wire        rst,

    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    input  wire        we,
    input  wire        re,
    output reg  [31:0] rdata,

    input  wire [9:0]  sw,
    input  wire [3:0]  key,
    output reg  [9:0]  ledr,
    output reg  [23:0] hex
);

    localparam R_LEDR  = 6'h00;
    localparam R_HEX   = 6'h01;
    localparam R_SW    = 6'h02;
    localparam R_KEY   = 6'h03;
    localparam R_CYCLE = 6'h04;

    wire [5:0] reg_sel = addr[7:2];

    reg [9:0]  sw_m, sw_s;
    reg [3:0]  key_m, key_s;
    reg [31:0] cycle;

    always @(posedge clk) begin
        {sw_s, sw_m}   <= {sw_m, sw};
        {key_s, key_m} <= {key_m, key};
    end

    always @(posedge clk) begin
        if (rst) begin
            ledr  <= 10'b0;
            hex   <= 24'b0;
            cycle <= 32'b0;
        end else begin
            cycle <= cycle + 1;
            if (we) begin
                case (reg_sel)
                    R_LEDR: ledr <= wdata[9:0];
                    R_HEX:  hex  <= wdata[23:0];
                    default: ;
                endcase
            end
        end
    end

    always @(posedge clk) begin
        case (reg_sel)
            R_LEDR:  rdata <= {22'b0, ledr};
            R_HEX:   rdata <= {8'b0, hex};
            R_SW:    rdata <= {22'b0, sw_s};
            R_KEY:   rdata <= {28'b0, key_s};
            R_CYCLE: rdata <= cycle;
            default: rdata <= 32'b0;
        endcase
    end

endmodule

`default_nettype wire
