`timescale 1 ps / 1 ps

module audioPlayer_tb();

	reg clk, enable, reset, incBtn, sweep_en, sine_en, triangle_en, sawTooth_en;
	wire [23:0] audioData;
	wire [3:0] incrementValue;
	wire [7:0] repeatCounter;
	wire addressMax, incrementMax, controllerOverride, controllerInc, controllerReset;
	wire [9:0] addr;

	audioPlayer UUT (
		.sysclk(clk),
		.reset(reset),
		.incBtn(incBtn),
		.sysEnable(enable),
		.sweep_en(sweep_en),
		.sine_en(sine_en),
		.triangle_en(triangle_en),
		.sawTooth_en(sawTooth_en),
		.TB_ADVANCE(clk)
	);

	assign audioData = UUT.M1.leftChannel;
	assign incrementValue = UUT.M1.incrementByN;
	assign repeatCounter = UUT.M0.repeatCounter;
	assign addressMax = UUT.addressMax;
	assign incrementMax = UUT.incrementMax;
	assign controllerOverride = UUT.controllerIsOverridingTheIncrement;
	assign controllerInc = UUT.controllerInc;
	assign controllerReset = UUT.controllerIncRst;
	assign addr = UUT.M1.addr;
	
	initial begin
		clk = 0;
		reset = 1;
		enable = 1;
		incBtn = 1;
		sine_en = 0;
		triangle_en = 0;
		sawTooth_en = 0;
		sweep_en = 1;
		#20 reset = 0;
		#20000 $finish;
	end
	
	always begin
		#2 clk = ~clk;
	end
	
endmodule

/*
module audioPlayer
		(	input sysclk, reset, CODEC_DAC_Clock, CODEC_ADC_Clock, CODEC_BCLK, CODEC_ADC_DATA, incBtn, sysEnable,
					sweep_en, sine_en, triangle_en, sawTooth_en,
			output CODEC_I2C_CLK, CODEC_XCLK, CODEC_DAC_DATA,
			output [6:0] incDisplay,
			inout CODEC_I2C_SDA );
*/