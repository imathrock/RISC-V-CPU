module ALU #(
    parameter WORD_SIZE = 32
)(
    input logic [WORD_SIZE-1:0] in_a_alu,
    input logic [WORD_SIZE-1:0] in_b_alu,
    input logic [4:0] alu_op,

    output logic Z,L,
    output logic [WORD_SIZE-1:0] out_alu
);

    // Unsigned view of incoming data
    wire [WORD_SIZE-1:0] a = in_a_alu;
    wire [WORD_SIZE-1:0] b = in_b_alu;
    // Signed view of incoming data
    wire signed [WORD_SIZE-1:0] sa = in_a_alu;
    wire signed [WORD_SIZE-1:0] sb = in_b_alu;


    wire mul_en = alu_op[4] & ~alu_op[2];
    wire div_en = alu_op[4] &  alu_op[2];

    wire [WORD_SIZE-1:0] mul_a = {WORD_SIZE{mul_en}} & a;
    wire [WORD_SIZE-1:0] mul_b = {WORD_SIZE{mul_en}} & b;
    wire a_signed = (alu_op[1:0] == 2'b01) | (alu_op[1:0] == 2'b10);
    wire b_signed = (alu_op[1:0] == 2'b01);
    wire signed [WORD_SIZE:0] ma = {a_signed & mul_a[WORD_SIZE-1], mul_a};
    wire signed [WORD_SIZE:0] mb = {b_signed & mul_b[WORD_SIZE-1], mul_b};
    wire signed [2*WORD_SIZE+1:0] prod = ma * mb;

`ifndef NO_DIV
    wire [WORD_SIZE-1:0] div_a = {WORD_SIZE{div_en}} & a;
    wire [WORD_SIZE-1:0] div_b = div_en ? b : 1;
    wire signed [WORD_SIZE-1:0] sdiv_a = div_a;
    wire signed [WORD_SIZE-1:0] sdiv_b = div_b;
    wire div0 = (div_b == 0);
    wire ovf = (div_a == {1'b1, {(WORD_SIZE-1){1'b0}}}) & (div_b == '1);
    wire signed [WORD_SIZE-1:0] quot = sdiv_a / sdiv_b;
    wire signed [WORD_SIZE-1:0] rem = sdiv_a % sdiv_b;
    wire [WORD_SIZE-1:0] quotu = div_a / div_b;
    wire [WORD_SIZE-1:0] remu = div_a % div_b;
`endif

    assign Z = (a == b);
    assign L = alu_op[1] ? (a < b) : (sa < sb);

    always @(*) begin
        case (alu_op)
            5'b00000: out_alu = a + b;
            5'b01000: out_alu = a - b;
            5'b00001: out_alu = a << b[4:0];
            5'b00010: out_alu = {{(WORD_SIZE-1){1'b0}}, sa < sb};
            5'b00011: out_alu = {{(WORD_SIZE-1){1'b0}}, a < b};
            5'b00100: out_alu = a ^ b;
            5'b00101: out_alu = a >> b[4:0];
            5'b01101: out_alu = sa >>> b[4:0];
            5'b00110: out_alu = a | b;
            5'b00111: out_alu = a & b;
            5'b10000: out_alu = prod[WORD_SIZE-1:0];
            5'b10001: out_alu = prod[2*WORD_SIZE-1:WORD_SIZE];
            5'b10010: out_alu = prod[2*WORD_SIZE-1:WORD_SIZE];
            5'b10011: out_alu = prod[2*WORD_SIZE-1:WORD_SIZE];
`ifndef NO_DIV
            5'b10100: out_alu = div0 ? '1 : ovf ? a : quot;
            5'b10101: out_alu = div0 ? '1 : quotu;
            5'b10110: out_alu = div0 ? a : ovf ? '0 : rem;
            5'b10111: out_alu = div0 ? a : remu;
`endif
            default:  out_alu = '0;
        endcase
    end
    

endmodule