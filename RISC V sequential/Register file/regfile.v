module regfile #(
    parameter WORD_SIZE = 32,
    parameter NUM_REGS = 32,
    parameter REG_ADDR_SIZE = 5
)(
    input wire clk,
    input wire [REG_ADDR_SIZE-1:0] orsel1,
    input wire [REG_ADDR_SIZE-1:0] orsel2,
    input wire [REG_ADDR_SIZE-1:0] inrsel,
    input wire [WORD_SIZE-1:0] inval,
    input wire inEn,

    output reg [WORD_SIZE-1:0] rs1v_out,
    output reg [WORD_SIZE-1:0] rs2v_out
);

    reg [WORD_SIZE-1:0] regs1 [NUM_REGS-1:0];
    reg [WORD_SIZE-1:0] regs2 [NUM_REGS-1:0];

    integer i;
    initial begin
        for (i = 0; i < NUM_REGS; i = i + 1) begin
            regs1[i] = {WORD_SIZE{1'b0}};
            regs2[i] = {WORD_SIZE{1'b0}};
        end
    end

    always @(posedge clk) begin
        if(inEn) begin
            if(inrsel != 0) begin 
                regs1[inrsel] <= inval;
                regs2[inrsel] <= inval;
            end
        end
        rs1v_out <= (orsel1 == 0) ? {WORD_SIZE{1'b0}} : regs1[orsel1];
        rs2v_out <= (orsel2 == 0) ? {WORD_SIZE{1'b0}} : regs2[orsel2];
    end

endmodule