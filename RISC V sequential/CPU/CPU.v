`default_nettype none

module cpu #(
    parameter INIT_FILE = ""
)(
    input  wire        clk,
    input  wire        rst,

    // I/O bus: addresses with bit 31 set, word access only
    output wire [31:0] io_addr,
    output wire [31:0] io_wdata,
    output wire        io_we,
    output wire        io_re,
    input  wire [31:0] io_rdata,

    output wire        halted
);

    localparam WORD_SIZE = 32;

    // fetcher
    wire [WORD_SIZE-1:0] pc, pc_plus4;
    wire [31:0]          instr;

    // decoder
    wire [4:0]           rs1, rs2, rd;
    wire [2:0]           fn3;
    wire [WORD_SIZE-1:0] imm;
    wire [4:0]           alu_op;
    wire                 alu_a_pc, alu_b_imm;
    wire                 dec_reg_we, dec_mem_we, dec_mem_re;
    wire [1:0]           wb_sel;
    wire                 is_branch, is_jal, is_jalr, illegal;

    // control
    wire                 ir_we, pc_we, reg_we, mem_we, mem_re, mem_addr_alu;
    wire [1:0]           mem_size;

    // datapath
    wire [WORD_SIZE-1:0] rs1v, rs2v;
    wire [WORD_SIZE-1:0] alu_a, alu_b, alu_out;
    wire                 Z, L;
    wire [WORD_SIZE-1:0] mem_addr, mem_out;
    wire                 is_io;
    logic                is_io_q;
    logic [WORD_SIZE-1:0] rd_data, load_val, wb_val;

    Fetcher #(.WORD_SIZE(WORD_SIZE)) fetch (
        .clk(clk),
        .rst(rst),
        .pc_we(pc_we),
        .ir_we(ir_we),
        .mem_rdata(mem_out),
        .imm(imm),
        .fn3(fn3),
        .is_branch(is_branch),
        .is_jal(is_jal),
        .is_jalr(is_jalr),
        .alu_out(alu_out),
        .Z(Z),
        .L(L),
        .pc(pc),
        .pc_plus4(pc_plus4),
        .instr(instr));

    Decoder #(.WORD_SIZE(WORD_SIZE)) dec (
        .instr(instr),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .fn3(fn3),
        .imm(imm),
        .alu_op(alu_op),
        .alu_a_pc(alu_a_pc),
        .alu_b_imm(alu_b_imm),
        .reg_we(dec_reg_we),
        .wb_sel(wb_sel),
        .mem_we(dec_mem_we),
        .mem_re(dec_mem_re),
        .is_branch(is_branch),
        .is_jal(is_jal),
        .is_jalr(is_jalr),
        .illegal(illegal));

    Control ctl (
        .clk(clk),
        .rst(rst),
        .fn3(fn3),
        .dec_reg_we(dec_reg_we),
        .dec_mem_we(dec_mem_we),
        .dec_mem_re(dec_mem_re),
        .illegal(illegal),
        .ir_we(ir_we),
        .pc_we(pc_we),
        .reg_we(reg_we),
        .mem_we(mem_we),
        .mem_addr_alu(mem_addr_alu),
        .mem_size(mem_size),
        .mem_re(mem_re),
        .halted(halted));

    regfile #(.WORD_SIZE(WORD_SIZE)) rf (
        .clk(clk),
        .orsel1(rs1),
        .orsel2(rs2),
        .inrsel(rd),
        .inval(wb_val),
        .inEn(reg_we),
        .rs1v_out(rs1v),
        .rs2v_out(rs2v));

    assign alu_a = alu_a_pc  ? pc  : rs1v;
    assign alu_b = alu_b_imm ? imm : rs2v;

    ALU #(.WORD_SIZE(WORD_SIZE)) alu (
        .in_a_alu(alu_a),
        .in_b_alu(alu_b),
        .alu_op(alu_op),
        .Z(Z),
        .L(L),
        .out_alu(alu_out));

    assign mem_addr = mem_addr_alu ? alu_out : pc;
    assign is_io    = mem_addr[31];

    assign io_addr  = mem_addr;
    assign io_wdata = rs2v;
    assign io_we    = mem_we & is_io;
    assign io_re    = mem_re & is_io;

    always @(posedge clk) is_io_q <= is_io;

    memory #(.WORD_SIZE(WORD_SIZE),.INIT_FILE(INIT_FILE)) mem (
        .clk(clk),
        .sel_bhw(mem_size),
        .addr(mem_addr),
        .in_value(rs2v),
        .out_value(mem_out),
        .rw_en(mem_we & ~is_io));

    always @(*) begin
        rd_data = is_io_q ? io_rdata : mem_out;
        case (fn3)
            3'b000:  load_val = {{24{rd_data[7]}},  rd_data[7:0]};
            3'b001:  load_val = {{16{rd_data[15]}}, rd_data[15:0]};
            default: load_val = rd_data;
        endcase
        case (wb_sel)
            2'b00:   wb_val = alu_out;
            2'b01:   wb_val = load_val;
            2'b10:   wb_val = pc_plus4;
            default: wb_val = imm;
        endcase
    end

endmodule

`default_nettype wire
