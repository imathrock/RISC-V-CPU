module tests(input wire clk, input wire reset, output reg [9:0]leds );

	always @(posedge clk or negedge reset) begin	
		if (!reset) begin
			leds <= 10'd0;
		end else begin
			leds <= leds+1;
		end
	end

endmodule