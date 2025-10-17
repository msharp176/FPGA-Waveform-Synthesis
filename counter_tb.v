`timescale 1 ps / 1 ps

module counter_tb();

	parameter MAX_COUNT = 100;

	reg clk, enable, reset;
	reg [3:0] increment;
	
	wire [$clog2(MAX_COUNT) - 1 : 0] count;
	wire countmax;
	
	//module counter # (parameter MAX_COUNT, parameter COUNT_BITS = $clog2(MAX_COUNT)) (input clock, enable, reset, input [3:0] increment, output reg [COUNT_BITS - 1 : 0] countOut);

	counter # ( .MAX_COUNT(MAX_COUNT) ) UUT (
		.clock(clk),
		.enable(enable),
		.reset(reset),
		.increment(increment),
		.countOut(count),
		.countIsCountMax(countmax)
	);

	initial begin
		clk = 1;
		enable = 1;
		reset = 1;
		increment = 4'd1;
		#20 reset = 0;
		#50 increment = 4'd4;
		#50 increment = 4'd3;
		#50 increment = 4'd0;
		#20 increment = 4'd1;
		#50 $finish;
	end
	
	always begin
		#1 clk = ~clk;
	end
endmodule