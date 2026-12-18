// Behavioural RV32IM reference model: one instruction per clock, unified word memory.
// Verification only (golden model for the harness), not synthesizable design.
// +trace prints one line per retired instruction: pc, instr, rd write.
module rv32_ref #(parameter WORDS = 1024) (input logic clk, input logic rst);
    logic [31:0] mem [0:WORDS-1];
    logic [31:0] x [0:31];
    logic [31:0] pc;
    bit trace;

    initial begin
        trace = $test$plusargs("trace");
        for (int i = 0; i < 32; i++) x[i] = 0;
    end

    function automatic logic [31:0] alu(input logic [2:0] f3, input logic alt, input logic m,
                                        input logic [31:0] a, input logic [31:0] b);
        logic signed [65:0] p;
        logic signed [31:0] sa, sb;
        sa = a;
        sb = b;
        if (m) begin
            case (f3)
                3'b000: return a * b;
                3'b001: begin p = $signed({a[31], a}) * $signed({b[31], b}); return p[63:32]; end
                3'b010: begin p = $signed({a[31], a}) * $signed({1'b0, b}); return p[63:32]; end
                3'b011: begin p = $signed({1'b0, a}) * $signed({1'b0, b}); return p[63:32]; end
            endcase
            if (b == 0) return f3[1] ? a : 32'hFFFFFFFF;
            if (!f3[0] && a == 32'h80000000 && b == 32'hFFFFFFFF) return f3[1] ? 32'd0 : a;
            case (f3)
                3'b100: return sa / sb;
                3'b101: return a / b;
                3'b110: return sa % sb;
                default: return a % b;
            endcase
        end
        case (f3)
            3'b000: return alt ? a - b : a + b;
            3'b001: return a << b[4:0];
            3'b010: return {31'b0, sa < sb};
            3'b011: return {31'b0, a < b};
            3'b100: return a ^ b;
            3'b101: if (alt) return sa >>> b[4:0]; else return a >> b[4:0];
            3'b110: return a | b;
            default: return a & b;
        endcase
    endfunction

    always @(posedge clk) begin
        logic [31:0] i, rs1, rs2, ii, is, ib, iu, ij, nxt, res, ea, w;
        logic [2:0] f3;
        logic [3:0] be;
        logic wr, take;
        if (rst) pc <= 0;
        else begin
            i = mem[pc[31:2] % WORDS];
            f3 = i[14:12];
            rs1 = x[i[19:15]];
            rs2 = x[i[24:20]];
            ii = {{20{i[31]}}, i[31:20]};
            is = {{20{i[31]}}, i[31:25], i[11:7]};
            ib = {{19{i[31]}}, i[31], i[7], i[30:25], i[11:8], 1'b0};
            iu = {i[31:12], 12'b0};
            ij = {{11{i[31]}}, i[31], i[19:12], i[20], i[30:21], 1'b0};
            nxt = pc + 4;
            wr = 1;
            res = 0;
            case (i[6:0])
                7'b0110111: res = iu;
                7'b0010111: res = pc + iu;
                7'b1101111: begin res = pc + 4; nxt = pc + ij; end
                7'b1100111: begin res = pc + 4; nxt = (rs1 + ii) & ~32'd1; end
                7'b1100011: begin
                    wr = 0;
                    case (f3)
                        3'b000: take = rs1 == rs2;
                        3'b001: take = rs1 != rs2;
                        3'b100: take = $signed(rs1) < $signed(rs2);
                        3'b101: take = $signed(rs1) >= $signed(rs2);
                        3'b110: take = rs1 < rs2;
                        default: take = rs1 >= rs2;
                    endcase
                    if (take) nxt = pc + ib;
                end
                7'b0000011: begin
                    ea = rs1 + ii;
                    w = mem[ea[31:2] % WORDS] >> (ea[1:0] * 8);
                    case (f3)
                        3'b000: res = {{24{w[7]}}, w[7:0]};
                        3'b001: res = {{16{w[15]}}, w[15:0]};
                        3'b100: res = {24'b0, w[7:0]};
                        3'b101: res = {16'b0, w[15:0]};
                        default: res = w;
                    endcase
                end
                7'b0100011: begin
                    wr = 0;
                    ea = rs1 + is;
                    be = (f3 == 3'b000 ? 4'b0001 : f3 == 3'b001 ? 4'b0011 : 4'b1111) << ea[1:0];
                    w = rs2 << (ea[1:0] * 8);
                    for (int k = 0; k < 4; k++)
                        if (be[k]) mem[ea[31:2] % WORDS][k*8 +: 8] = w[k*8 +: 8];
                end
                7'b0010011: res = alu(f3, f3 == 3'b101 && i[30], 0, rs1, ii);
                7'b0110011: res = alu(f3, i[30], i[25], rs1, rs2);
                default: wr = 0;
            endcase
            if (wr && i[11:7] != 0) x[i[11:7]] = res;
            if (trace) begin
                if (wr && i[11:7] != 0) $display("%08h %08h x%0d=%08h", pc, i, i[11:7], res);
                else $display("%08h %08h", pc, i);
            end
            pc <= nxt;
        end
    end
endmodule
