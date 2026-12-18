module Fetcher #(
    parameter WORD_SIZE = 32,
    parameter RESET_PC  = 32'h0000_0000
)(
    input  logic                  clk,
    input  logic                  rst,

    // from the control FSM
    input  logic                  pc_we,
    input  logic                  ir_we,

    // from memory
    input  logic [31:0]           mem_rdata,

    // from the decoder
    input  logic [WORD_SIZE-1:0]  imm,
    input  logic [2:0]            fn3,
    input  logic                  is_branch,
    input  logic                  is_jal,
    input  logic                  is_jalr,

    // from the ALU
    input  logic [WORD_SIZE-1:0]  alu_out,
    input  logic                  Z,
    input  logic                  L,

    output logic [WORD_SIZE-1:0]  pc,
    output logic [WORD_SIZE-1:0]  pc_plus4,
    output logic [31:0]           instr
);

    logic taken;
    always @(*) begin
        case (fn3)
            3'b000:  taken =  Z;
            3'b001:  taken = ~Z;
            3'b100,
            3'b110:  taken =  L;
            3'b101,
            3'b111:  taken = ~L;
            default: taken = 1'b0;
        endcase
    end

    wire [WORD_SIZE-1:0] pc_imm = pc + imm;
    assign pc_plus4 = pc + 4;

    logic [WORD_SIZE-1:0] pc_next;
    always @(*) begin
        if (is_jalr)                           pc_next = {alu_out[WORD_SIZE-1:1], 1'b0};
        else if (is_jal | (is_branch & taken)) pc_next = pc_imm;
        else                                   pc_next = pc_plus4;
    end

    always @(posedge clk) begin
        if (rst) begin
            pc    <= RESET_PC;
            instr <= 32'h0000_0013;
        end else begin
            if (pc_we) pc    <= pc_next;
            if (ir_we) instr <= mem_rdata;
        end
    end

endmodule
