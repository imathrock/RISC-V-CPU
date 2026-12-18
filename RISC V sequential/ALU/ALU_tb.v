`timescale 1ns/1ps

module ALU_tb;

    localparam WORD_SIZE = 32;

    localparam ADD  = 5'b00000, SUB  = 5'b01000, SLL    = 5'b00001, SLT   = 5'b00010,
               SLTU = 5'b00011, XOR  = 5'b00100, SRL    = 5'b00101, SRA   = 5'b01101,
               OR   = 5'b00110, AND  = 5'b00111, MUL    = 5'b10000, MULH  = 5'b10001,
               MULHSU = 5'b10010, MULHU = 5'b10011, DIV = 5'b10100, DIVU  = 5'b10101,
               REM  = 5'b10110, REMU = 5'b10111;

    logic [WORD_SIZE-1:0] a, b;
    logic [4:0] op;
    logic [WORD_SIZE-1:0] out;
    logic Z, L;

    integer errors = 0;

    ALU #(.WORD_SIZE(WORD_SIZE)) dut(
        .in_a_alu(a),
        .in_b_alu(b),
        .alu_op(op),
        .Z(Z),
        .L(L),
        .out_alu(out));

    // Expected result straight from the RISC-V spec
    function automatic [31:0] model(input [4:0] f, input [31:0] x, input [31:0] y);
        logic signed [31:0] sx, sy;
        logic signed [65:0] p;
        sx = x;
        sy = y;
        case (f)
            ADD:    model = x + y;
            SUB:    model = x - y;
            SLL:    model = x << y[4:0];
            SLT:    model = (sx < sy) ? 1 : 0;
            SLTU:   model = (x < y) ? 1 : 0;
            XOR:    model = x ^ y;
            SRL:    model = x >> y[4:0];
            SRA:    model = sx >>> y[4:0];
            OR:     model = x | y;
            AND:    model = x & y;
            MUL:    model = x * y;
            MULH:   begin p = $signed({x[31], x}) * $signed({y[31], y}); model = p[63:32]; end
            MULHSU: begin p = $signed({x[31], x}) * $signed({1'b0, y}); model = p[63:32]; end
            MULHU:  begin p = $signed({1'b0, x}) * $signed({1'b0, y}); model = p[63:32]; end
            DIV:    if (y == 0) model = 32'hFFFFFFFF;
                    else if (x == 32'h80000000 && y == 32'hFFFFFFFF) model = x;
                    else model = sx / sy;
            DIVU:   if (y == 0) model = 32'hFFFFFFFF; else model = x / y;
            REM:    if (y == 0) model = x;
                    else if (x == 32'h80000000 && y == 32'hFFFFFFFF) model = 0;
                    else model = sx % sy;
            REMU:   if (y == 0) model = x; else model = x % y;
            default: model = 0;
        endcase
    endfunction

    function automatic [31:0] corner(input integer i);
        case (i)
            0: corner = 32'h00000000;
            1: corner = 32'h00000001;
            2: corner = 32'hFFFFFFFF;
            3: corner = 32'h80000000;
            4: corner = 32'h7FFFFFFF;
            5: corner = 32'h0000001F;
            default: corner = 32'h00000020;
        endcase
    endfunction

    // Drive one vector and compare out, Z and L. Returns 1 on mismatch.
    function automatic logic bad(input [31:0] exp);
        logic expL;
        expL = op[1] ? (a < b) : ($signed(a) < $signed(b));
        bad = (out !== exp) || (Z !== (a == b)) || (L !== expL);
    endfunction

    task automatic check(input [4:0] f, input [31:0] x, input [31:0] y, input [31:0] exp);
        op = f;
        a = x;
        b = y;
        #1;
        $display("op=%b a=%h b=%h -> %h Z=%b L=%b", op, a, b, out, Z, L);
        if (bad(exp)) begin
            errors++;
            $display("  FAIL: expected =%h", exp);
        end else
            $display("  PASS");
    endtask

    // Every corner pair plus random vectors against the model
    task automatic sweep(input [4:0] f, input string name);
        integer i, j, n, e;
        e = 0;
        n = 0;
        op = f;
        for (i = 0; i < 7; i++)
            for (j = 0; j < 7; j++) begin
                a = corner(i);
                b = corner(j);
                #1;
                n++;
                if (bad(model(f, a, b))) begin
                    e++;
                    if (e <= 3) $display("  FAIL %s a=%h b=%h got=%h exp=%h", name, a, b, out, model(f, a, b));
                end
            end
        for (i = 0; i < 2000; i++) begin
            a = $urandom;
            b = (i % 4 == 0) ? $urandom % 8 : $urandom;
            #1;
            n++;
            if (bad(model(f, a, b))) begin
                e++;
                if (e <= 3) $display("  FAIL %s a=%h b=%h got=%h exp=%h", name, a, b, out, model(f, a, b));
            end
        end
        errors += e;
        if (e == 0) $display("PASS %-6s (%0d vectors)", name, n);
        else $display("FAIL %-6s %0d/%0d vectors", name, e, n);
    endtask

    initial begin
        $dumpfile("ALU_tb.vcd");
        $dumpvars(0, ALU_tb);

        $display("-- directed: values worked out by hand");
        check(ADD,    32'hFFFFFFFF, 32'h00000001, 32'h00000000);
        check(SUB,    32'h00000000, 32'h00000001, 32'hFFFFFFFF);
        check(SLL,    32'h00000001, 32'h00000021, 32'h00000002);
        check(SLT,    32'hFFFFFFFF, 32'h00000001, 32'h00000001);
        check(SLTU,   32'hFFFFFFFF, 32'h00000001, 32'h00000000);
        check(SRL,    32'h80000000, 32'h00000004, 32'h08000000);
        check(SRA,    32'h80000000, 32'h00000004, 32'hF8000000);
        check(MUL,    32'h00010000, 32'h00010000, 32'h00000000);
        check(MULH,   32'h80000000, 32'h80000000, 32'h40000000);
        check(MULH,   32'hFFFFFFFF, 32'h00000001, 32'hFFFFFFFF);
        check(MULHSU, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFF);
        check(MULHU,  32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFE);
        check(DIV,    32'hFFFFFFF9, 32'h00000002, 32'hFFFFFFFD);
        check(REM,    32'hFFFFFFF9, 32'h00000002, 32'hFFFFFFFF);
        check(DIVU,   32'hFFFFFFF9, 32'h00000002, 32'h7FFFFFFC);
        check(REMU,   32'hFFFFFFF9, 32'h00000002, 32'h00000001);
        check(DIV,    32'h00000007, 32'h00000000, 32'hFFFFFFFF);
        check(REM,    32'h00000007, 32'h00000000, 32'h00000007);
        check(DIV,    32'h80000000, 32'hFFFFFFFF, 32'h80000000);
        check(REM,    32'h80000000, 32'hFFFFFFFF, 32'h00000000);
        check(5'b11111, 32'h12345678, 32'h12345678, 32'h00000000);

        $display("-- sweep: corners x corners + random, against the spec model");
        sweep(ADD, "ADD");       sweep(SUB, "SUB");       sweep(SLL, "SLL");
        sweep(SLT, "SLT");       sweep(SLTU, "SLTU");     sweep(XOR, "XOR");
        sweep(SRL, "SRL");       sweep(SRA, "SRA");       sweep(OR, "OR");
        sweep(AND, "AND");       sweep(MUL, "MUL");       sweep(MULH, "MULH");
        sweep(MULHSU, "MULHSU"); sweep(MULHU, "MULHU");   sweep(DIV, "DIV");
        sweep(DIVU, "DIVU");     sweep(REM, "REM");       sweep(REMU, "REMU");

        $display("%0d errors", errors);
        $finish;
    end

endmodule
