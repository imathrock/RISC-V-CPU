module top(
    input  wire        inc,
    input  wire        reset,
	 input  wire		  startstop,
    output wire [41:0] d
);

	reg a;
	
    wire [23:0] num;
    wire [6:0]  en;
	 
   always @(negedge startstop) begin
		 a <= ~a;
	end
	
	assign en[0] = a;
	wire incc;
	clkdiv div (inc, reset, incc);
	
    genvar i;
    generate
        for (i = 0; i < 6; i = i + 1) begin : gen
            bcdcounter #(.MAX((i == 3 || i == 5) ? 5 : 9)) sw (
                .inc   (incc),
                .reset (reset),
                .en    (en[i]),
                .num   (num[i*4 +: 4]),
                .carry (en[i+1])
            );

            display dsply (
                .num     (num[i*4 +: 4]),
                .display (d[i*7 +: 7])
            );
        end
    endgenerate

endmodule

module clkdiv #(parameter HALF_PERIOD = 250_000)(
input wire clk,
input wire reset,
output reg slowclk);

	reg [24:0] count;
	
	always @(posedge clk) begin
		if(!reset) begin
			count <= 0;
			slowclk <= 0;
		end else if (count == HALF_PERIOD -1) begin
			count <= 0;
			slowclk <= ~slowclk;
		end else begin
			count <= count + 1;
		end
	end

endmodule

module bcdcounter #(parameter MAX = 9) (
input wire inc,
input wire reset,
input wire en,
output reg [3:0] num,
output wire carry);
	
	assign carry = en && (num == MAX);
	
	always @(posedge inc or negedge reset) begin
		if(!reset) begin
			num <= 4'h0;
		end else if(en) begin
			num <= (num == MAX) ? 4'h0 : num + 1;
		end
	end

endmodule

module display(
input wire [3:0] num,
output reg [6:0]display);
	
	always @(*) begin
		case (num)
			4'h0: display = 7'h40;
			4'h1: display = 7'h79;
			4'h2: display = 7'h24;
			4'h3: display = 7'h30;
			4'h4: display = 7'h19;
			4'h5: display = 7'h12;
			4'h6: display = 7'h02;
			4'h7: display = 7'h78;
			4'h8: display = 7'h00;
			4'h9: display = 7'h10;
			4'hA: display = 7'h08;
			4'hB: display = 7'h03;  
			4'hC: display = 7'h46;
			4'hD: display = 7'h21;  
			4'hE: display = 7'h06;
			4'hF: display = 7'h0E;
			default: display = 7'h7F; 
		endcase
	end
	
endmodule