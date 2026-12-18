module Control (
    input  logic        clk,
    input  logic        rst,

    // from the decoder
    input  logic [2:0]  fn3,
    input  logic        dec_reg_we,
    input  logic        dec_mem_we,
    input  logic        dec_mem_re,
    input  logic        illegal,

    // to the fetcher
    output logic        ir_we,
    output logic        pc_we,

    // to the register file
    output logic        reg_we,

    // to memory
    output logic        mem_we,
    output logic        mem_addr_alu,
    output logic [1:0]  mem_size,
    output logic        mem_re,

    output logic        halted
);

    localparam S_FETCH   = 3'd0;
    localparam S_LOAD_IR = 3'd1;
    localparam S_DECODE  = 3'd2;
    localparam S_EXECUTE = 3'd3;
    localparam S_MEM_WB  = 3'd4;
    localparam S_HALT    = 3'd5;

    localparam SIZE_WORD = 2'b10;

    logic [2:0] state, next;

    always @(posedge clk) begin
        if (rst) state <= S_FETCH;
        else     state <= next;
    end

    always @(*) begin
        next         = state;
        ir_we        = 1'b0;
        pc_we        = 1'b0;
        reg_we       = 1'b0;
        mem_we       = 1'b0;
        mem_addr_alu = 1'b0;
        mem_size     = SIZE_WORD;
        mem_re       = 1'b0;
        halted       = 1'b0;

        case (state)
            S_FETCH:   next = S_LOAD_IR;
            S_LOAD_IR: begin
                ir_we = 1'b1;
                next  = S_DECODE;
            end
            S_DECODE:  next = illegal ? S_HALT : S_EXECUTE;
            S_EXECUTE: begin
                mem_addr_alu = 1'b1;
                mem_size     = fn3[1:0];
                mem_we       = dec_mem_we;
                mem_re       = dec_mem_re;
                if (dec_mem_re)
                    next = S_MEM_WB;
                else begin
                    reg_we = dec_reg_we;
                    pc_we  = 1'b1;
                    next   = S_FETCH;
                end
            end
            S_MEM_WB: begin
                mem_addr_alu = 1'b1;
                mem_size     = fn3[1:0];
                reg_we       = dec_reg_we;
                pc_we        = 1'b1;
                next         = S_FETCH;
            end
            S_HALT:    halted = 1'b1;
            default:   next = S_FETCH;
        endcase
    end

endmodule
