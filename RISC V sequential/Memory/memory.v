module memory #(
    parameter WORD_SIZE = 32,
    parameter ADDR_SIZE = 32,
    parameter ADDR_WIDTH = 10,
    parameter INIT_FILE = ""
)(
    input logic clk,
    input logic [1:0] sel_bhw,
    input logic [ADDR_SIZE-1:0] addr,
    input logic [WORD_SIZE-1:0] in_value,
    output logic [WORD_SIZE-1:0] out_value,
    input logic rw_en
);
    localparam MEM_SIZE = (1<<ADDR_WIDTH);

    wire [ADDR_WIDTH-1:0] word = addr[ADDR_WIDTH+1:2];
    wire [1:0] lane = addr[1:0];
    logic [1:0] lane_r,sel_q;

    // packed bytes + one write per byte: the pattern Quartus maps to byte-enabled M10K
    logic [3:0][7:0] mem [0:MEM_SIZE-1];
    logic [3:0] be;
    logic [WORD_SIZE-1:0] wdata;
    logic [WORD_SIZE-1:0] rdata;

    initial begin
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE,mem);
        end
    end

    always@(*) begin
        case (sel_bhw)
            2'b00:  be = 4'b0001 << lane; 
            2'b01:  be = 4'b0011 << lane; 
            default: be = 4'b1111;
        endcase
        case (sel_bhw)
            2'b00:  wdata = {4{in_value[7:0]}}; 
            2'b01:  wdata = {2{in_value[15:0]}}; 
            default: wdata = in_value;
        endcase
    end

    always @(posedge clk) begin
        if(rw_en) begin
            if (be[0]) mem[word][0] <= wdata[7:0];
            if (be[1]) mem[word][1] <= wdata[15:8];
            if (be[2]) mem[word][2] <= wdata[23:16];
            if (be[3]) mem[word][3] <= wdata[31:24];
        end
        rdata <= mem[word];
        lane_r <= addr[1:0];
        sel_q <= sel_bhw;
    end

    wire [WORD_SIZE-1:0] shifted = rdata >> (lane_r * 8);

    always@(*) begin
        case (sel_q)
            2'b00: out_value = {24'b0,shifted[7:0]};
            2'b01: out_value = {16'b0,shifted[15:0]};
            default: out_value = rdata;
        endcase
    end

endmodule