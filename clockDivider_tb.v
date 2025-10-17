module clockDivider_tb();

	wire clkOut;
	reg clkIn;
	
	wire [3:0] count;
	
	clockDivider # (.FACTOR(8)) UUT (clkIn, clkOut);
	
	assign count = UUT.counter;
	
	initial begin
		clkIn = 0;
		#100 $finish;
	end
	
	always begin
		#1 clkIn = ~clkIn;
	end

endmodule