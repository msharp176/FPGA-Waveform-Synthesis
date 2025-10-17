module controller_tb();

	reg sysEnable, sweep_en, sine_en, triangle_en, sawTooth_en, sysclk, reset, addressMax, incrementMax;
	wire  dpEnable, sineChosen, triangleChosen, sawToothChosen, controllerIsOverridingTheIncrement, controllerInc, controllerIncRst;

	controller UUT (
			.sysEnable(sysEnable),
			.sweepEnable(sweep_en),
			.sineEnable(sine_en),
			.triangleEnable(triangle_en),
			.sawToothEnable(sawTooth_en),
			.addressCounterMaximum(addressMax),
			.incrementCounterMaximum(incrementMax),
			.sysclk(sysclk),
			.dataPathEnable(dpEnable),
			.sineSelected(sineChosen),
			.triangleSelected(triangleChosen),
			.sawToothSelected(sawToothChosen),
			.controllerIncrementOverride(controllerIsOverridingTheIncrement),
			.controllerIncrement(controllerInc),
			.controllerIncrementReset(controllerIncRst),
			.reset(reset)
	);
	
	initial begin
		sysclk = 0;
		reset = 1;
		sysEnable = 1;
		sweep_en = 1;
		addressMax = 0;
		incrementMax = 0;
		#20 reset = 0;
	end
	
	always begin
		#2 sysclk = ~sysclk;
	end
		

endmodule