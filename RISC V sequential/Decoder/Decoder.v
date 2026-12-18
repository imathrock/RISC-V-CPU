module Decoder #(
    parameter WORD_SIZE = 32,   
    parameter REG_ADDR = 5,     
    parameter ALU_OP_W = 5      
)(
    input  logic [31:0]           instr,
    // instruction fields
    output logic [REG_ADDR-1:0]   rs1,
    output logic [REG_ADDR-1:0]   rs2,
    output logic [REG_ADDR-1:0]   rd,
    output logic [2:0]            fn3,
    // immediate
    output logic [WORD_SIZE-1:0]  imm,
    // ALU control
    output logic [ALU_OP_W-1:0]   alu_op,
    output logic                  alu_a_pc,
    output logic                  alu_b_imm,
    // writeback
    output logic                  reg_we,
    output logic [1:0]            wb_sel,
    // memory
    output logic                  mem_we,
    output logic                  mem_re,
    // next PC
    output logic                  is_branch,
    output logic                  is_jal,
    output logic                  is_jalr,
    output logic                  illegal
);

    localparam OP_LUI    = 7'b0110111;  // Load upper immediate
    localparam OP_AUIPC  = 7'b0010111;  // Add upper immediate to PC
    localparam OP_JAL    = 7'b1101111;  // Jump and Link 
    localparam OP_JALR   = 7'b1100111;  // Jump and Link Register
    localparam OP_BRANCH = 7'b1100011;  // Branch
    localparam OP_LOAD   = 7'b0000011;  // Load
    localparam OP_STORE  = 7'b0100011;  // Store
    localparam OP_IMM    = 7'b0010011;  // I-type ALU
    localparam OP_REG    = 7'b0110011;  // R-type, and RV32M
    localparam OP_FENCE  = 7'b0001111;  // treat as a no-op for now
    localparam OP_SYSTEM = 7'b1110011;  // ECALL/EBREAK/CSRs, later

    wire [6:0] opcode = instr[6:0];
    wire [6:0] fn7    = instr[31:25];

    assign rd  = instr[11:7];
    assign fn3 = instr[14:12];
    assign rs1 = instr[19:15];
    assign rs2 = instr[24:20];

    wire [WORD_SIZE-1:0] imm_i = {{(WORD_SIZE-11){instr[31]}}, instr[30:20]};
    wire [WORD_SIZE-1:0] imm_s = {{(WORD_SIZE-11){instr[31]}}, instr[30:25], instr[11:7]};
    wire [WORD_SIZE-1:0] imm_b = {{(WORD_SIZE-12){instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
    wire [WORD_SIZE-1:0] imm_u = {instr[31:12], 12'b0};
    wire [WORD_SIZE-1:0] imm_j = {{(WORD_SIZE-20){instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};

    localparam WB_ALU = 2'b00, WB_MEM = 2'b01, WB_PC4 = 2'b10, WB_IMM = 2'b11;
    localparam ALU_ADD = 5'b00000;

    always @(*) begin
        imm       = '0;
        alu_op    = ALU_ADD;
        alu_a_pc  = 1'b0;
        alu_b_imm = 1'b0;
        reg_we    = 1'b0;
        wb_sel    = WB_ALU;
        mem_we    = 1'b0;
        mem_re    = 1'b0;
        is_branch = 1'b0;
        is_jal    = 1'b0;
        is_jalr   = 1'b0;
        illegal   = 1'b0;

        case (opcode)
            OP_REG: begin
                alu_op = {fn7[0], fn7[5], fn3};
                reg_we = 1'b1;
`ifdef NO_DIV
                if (fn7[0] & fn3[2]) illegal = 1'b1;
`endif
            end
            OP_IMM: begin
                imm       = imm_i;
                alu_op    = {1'b0, (fn3 == 3'b101) & fn7[5], fn3};
                alu_b_imm = 1'b1;
                reg_we    = 1'b1;
            end
            OP_LOAD: begin
                imm       = imm_i;
                alu_b_imm = 1'b1;
                reg_we    = 1'b1;
                wb_sel    = WB_MEM;
                mem_re    = 1'b1;
            end
            OP_STORE: begin
                imm       = imm_s;
                alu_b_imm = 1'b1;
                mem_we    = 1'b1;
            end
            OP_BRANCH: begin
                imm       = imm_b;
                alu_op    = {2'b00, fn3};
                is_branch = 1'b1;
            end
            OP_JAL: begin
                imm    = imm_j;
                reg_we = 1'b1;
                wb_sel = WB_PC4;
                is_jal = 1'b1;
            end
            OP_JALR: begin
                imm       = imm_i;
                alu_b_imm = 1'b1;
                reg_we    = 1'b1;
                wb_sel    = WB_PC4;
                is_jalr   = 1'b1;
            end
            OP_LUI: begin
                imm    = imm_u;
                reg_we = 1'b1;
                wb_sel = WB_IMM;
            end
            OP_AUIPC: begin
                imm       = imm_u;
                alu_a_pc  = 1'b1;
                alu_b_imm = 1'b1;
                reg_we    = 1'b1;
            end
            OP_FENCE, OP_SYSTEM: ;
            default: illegal = 1'b1;
        endcase
    end


endmodule