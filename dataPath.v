/**************************************************************************************************
*
*	Name: Matthew Sharp
*	Date: 5/7/2025
*	Description: DATAPATH.V contains the code used for the datapath module for the waveform
* 	synthesizer project. See AUDIOPLAYER.V for the top module and important clarifications about the
*	overall design.
*
*	Idea of operation: When the Wolfson audio codec is ready to put out a new voltage value on the
*	DAC output, the audio driver module (IP) raises the ADVANCE signal HIGH. This happens at the
*	selected sampling frequency, 48kHz. This signal increments a counter, the output of which drives the
*	address bus of 3 different ROM modules, corresponding to a sine, triangle, and sawtooth waveform.
*	As the codec continues putting new samples out on the audio output, the sound will be played.
*	By making the address counter jump by more than 1 address every time the ADVANCE signal goes HIGH,
*	we can play multiples of the original frequency stored in the ROM.
*
***************************************************************************************************/

module dataPath(
			/* CONTROL SIGNALS FROM CONTROLLER */
			input 	dataPathEnable,							// Enables the audio output. When LOW, put all zeroes out on the audio data bus.
						sineEnable,									// Put a sine at the output
						sawToothEnable,							// Put a sawtooth at the output.
						triangleEnable,							// Put a triangle at the output.
						controllerOverride,						// Goes HIGH during a sweep operation, relenquishing control over the address counter increment to the controller.
						controllerOverrideIncrement,			// Controller increment control signal during a sweep operation.
						controllerOverrideIncrementReset,	// Resets the address counter increment during a sweep operation.
						
						sysclk,	// 50 MHz on-board clock.
						reset, 	// system reset
						
						incBtn,	// user-controlled button which increments the address counter increment value by 1 at the negative edge.

						/* INPUT SIGNALS FROM AUDIO CODEC */
						CODEC_DAC_Clock, 
						CODEC_ADC_Clock, 
						CODEC_BCLK, 
						CODEC_ADC_DATA,
						TB_ADVANCE,		// Used only during simulation!!! Simulates the ADVANCE signal coming from the audio codec to increment the address counter.

			/* OUTPUT SIGNALS TO AUDIO CODEC */
			output 	CODEC_I2C_CLK, 
						CODEC_XCLK, 
						CODEC_DAC_DATA,
						
			/* OUTPUT CONTROL FLAGS TO CONTROLLER */
						repeatCounterMaximum,		// Goes HIGH when the address counter is pointing at the end of the ROM.
						incrementCounterMaximum,	// Goes HIGH when the address counter increment is as high as it can go (15).
			output 	[6:0] incDisplay,				// Output to seven segment display, showing the current value of the address counter increment.
			inout 	CODEC_I2C_SDA					// I2C data link to audio codec.
		);
		
		/**************************************** COMPILE-TIME PARAMETERS ***************************************/
		
		parameter AUDIO_DATA_LENGTH = 799;								// Each ROM module has 799 entries
		parameter AUDIO_ADDR_BITS = $clog2(AUDIO_DATA_LENGTH);	// The address bus is the ceiling of the base 2 log of the number of rom entries wide.
	
		/********************************************************************************************************/
						
						
		wire [AUDIO_ADDR_BITS - 1 : 0] addr;														// Address bus to ROM
		wire advance;			// Advance signal. Goes HIGH when the CODEC is ready for new data to put out on the DAC.
				
		assign incrementCounterMaximum = &addressCounterIncrement;		// The maximum value of the address counter increment is when it is at 15. (all ones)
		
		/***************************************************************************************************/
		
		/**************************************** ROM DATA *************************************************/
		
		// 24-bit audio data outputs from ROM modules. 
		// ( I call these ROMs but they are really BRAM implemented as ROM, since write enable is always disabled. )
		wire [23:0] sineData, triangleData, sawToothData;
				
		sine sineAudio (
			.address ( addr ),	// Address bus controlled by address counter
			.clock ( sysclk ),	// 50 MHz clock to synchronize data output with audio driver input
			.data ( 24'h0 ),		// Do not write new data into the ROM
			.wren ( 1'h0 ),		// Permanently disable the write function
			.rden ( 1'h1 ),		// Always have reading the ROM enabled.
			.q ( sineData )		// The output is the 24-bit audio data corresponding to the sine waveform.
		);
		
		// I will not explain the remaining modules' hookup. They are all effectively identical, with different output busses.
		
		triangle triangleAudio (
			.address ( addr ),
			.clock ( sysclk ),
			.data ( 24'h0 ),
			.wren ( 1'h0 ),
			.rden ( 1'h1 ),
			.q ( triangleData )
		);
			
		sawTooth sawtoothAudio (
			.address ( addr ),
			.clock ( sysclk ),
			.data ( 24'h0 ),
			.wren ( 1'h0 ),
			.rden ( 1'h1 ),
			.q ( sawToothData )
		);
		
		/***************************************************************************************************/
		
		
		/************************************** ADDRESS CONTROL ********************************************/
		
		/* NOTE: For additional information about the increment control idea of operation, see the clarification in the top module */
		
		// The EXTERNAL INCREMENT CONTROL module keeps track of the address counter increment value during manual operation.
		btnCounter externalIncrementControl(
			.incBtn(incBtn),						// Increment the address counter increment value by 1 every time the button is pushed.
			.reset(reset),							// System reset.
			.countOut(externalIncrement) 		// Output address counter increment.
		);
		
		
		// The CONTROLLER INCREMENT CONTROL module keeps track of the address counter increment value during a frequency sweep operation.
		btnCounter controllerIncrementControl(		
			.incBtn(controllerOverrideIncrement),		// Incre,ment the address counter increment value by 1 every time it is requested by the controller.
			.reset(controllerOverrideIncrementReset),	// Reset to zero when requested by the controller.
			.countOut(overiddenIncrement)					// Output address counter increment.
		);
		
		
		wire [3:0] 	addressCounterIncrement,	// 4 bit increment value sent to the address counter. 
						externalIncrement, 			// 4 bit increment value controlled by the user during manual operation.
						overiddenIncrement;			// 4-bit increment value controlled by the controller during a frequency sweep.
		
		
		// Multiplexer to select between the externally controlled address counter increment and the one controlled by the controller during a sweep.
		// Selects the controller increment value when a controller override (sweep operation) is asserted.
		assign addressCounterIncrement = (controllerOverride) ? overiddenIncrement : externalIncrement;
		
		
		wire addressCounterMaximum;	// Signal to indicate the address counter is pointing at the end of the ROM during a sweep.
		
		/* ADDRESS COUNTER MODULE - This module keeps track of where in the ROM to output the waveform data from */
		counter # ( .MAX_COUNT(AUDIO_DATA_LENGTH) ) addrCounter (
			.clock(advance),									// Change the requested address of the ROM every time the CODEC requests new data.
			//.clock(TB_ADVANCE),
			.enable(dataPathEnable),										// Always enable the counter
			.reset(reset),										// Set back to zero on system reset.
			.increment(addressCounterIncrement),		// The increment by which to count is controlled by either the controller during a sweep operation, or by the user during manual operation.
			.countOut(addr),									// The output of this counter is the address bus.
			.countIsCountMax(addressCounterMaximum) 	// Goes HIGH when this counter points to the end of the ROM.
		);
		
		
		reg [7:0] repeatCounter = 0;						// Register which increments every time the addressCounterMaximum signal 
																	// goes HIGH during a sweep operation. When this counter is all ones,
																	// controllerIncrement signal goes high, incrementing the address counter increment value
		
		
		always @ (posedge addressCounterMaximum) begin
			if (controllerOverride) begin
				repeatCounter = repeatCounter + 1;
			end
		end
		
		// Set the control flag to trigger the increase of the increment HIGH when the repeat counter is all ones.
		assign repeatCounterMaximum = &repeatCounter;
		
		
		// Converts the current address counter increment value to a human-readable graphic on the seven-segment display.
		convertToSevenSD display (
			.hex_in(addressCounterIncrement),
			.sevenSegments(incDisplay) 
		);
		
		/***************************************************************************************************/
		
		
		
		/************************************** AUDIO OUTPUT ***********************************************/
		
		wire [23:0] leftChannel, rightChannel;	// Left and right channel 24-bit audio data to be put out on the DAC output.
		
		assign rightChannel = leftChannel;	// Use MONO audio output.
		
		// The OUTPUT SELECT module controls which ROM output audio data is sent to the DAC on the audio CODEC,
		// based on the control signals from the controller.
		synchronousMux24 outputSelect (
			/* CONTROL SIGNALS */
			.enable(dataPathEnable),	// Datapath enable. When LOW, put all zeroes out on the DAC.
			.in1_select(sineEnable),			// Choose the SINE input
			.in2_select(triangleEnable),	// Choose the TRIANGLE input
			.in3_select(sawToothEnable),	// Choose the SAWTOOTH input
			
			.sysclk(sysclk),				 // 50MHz system clock
			
			/* AUDIO DATA */
			.inData1(sineData),
			.inData2(triangleData),
			.inData3(sawToothData),
			
			/* AUDIO OUTPUT */
			.dataOut(leftChannel),
		);
		
		// Instance of the audio driver Intellectual Property Module. This IP accepts the left and right channel
		// audio data and communicates with the Wolfson WM8731 audio codec on the board to put the data on the DAC
		// When the DAC is ready for new data, it sets the ADVANCE signal high, which triggers the update of the data
		// output from the ROMs in the dataPath. The advance signal is synchronized with the 50MHz clock, at the
		// sampling rate of 48kHz.
		audio_driver AUDIO_IP (
			.CLOCK_50(sysclk),			// 50 MHz clock
			.reset(reset),					// System reset
			.dac_left(leftChannel),		// Left and right channel, as chosen by the DATASELECT module
			.dac_right(rightChannel),	
			.adc_left(),					// Leave unconnected, as we are not using the audio input.
			.adc_right(),
			.advance(advance),			// ADVANCE signal goes HIGH when the CODEC is ready to put new data out on the DAC.
			
			/* DATA SIGNALS TO/FROM AUDIO CODEC */
			.FPGA_I2C_SCLK(CODEC_I2C_CLK),
			.FPGA_I2C_SDAT(CODEC_I2C_SDA),
			.AUD_XCK(CODEC_XCLK),
			.AUD_DACLRCK(CODEC_DAC_Clock),
			.AUD_ADCLRCK(CODEC_ADC_Clock),
			.AUD_BCLK(CODEC_BCLK),
			.AUD_ADCDAT(CODEC_ADC_DATA),
			.AUD_DACDAT(CODEC_DAC_DATA)
		);
		
		/***************************************************************************************************/
	
endmodule

// This is a 24-bit multiplexer module, with separate control signals for each input, and enable function.
// The output from this module is synchronized with the system clock, and is all zeroes when the module is
// disabled.
module synchronousMux24 (
			input 			enable, 		// Module enable. When LOW, the output is all zeroes.
								in1_select, // Put the first data input on the output
								in2_select, // Put the second data input on the output
								in3_select, // Put the third data input on the output
								sysclk,		// System clock to synchronize output to.
			input [23:0] 	inData1,		// 24-bit data input 1
								inData2, 	// 24-bit data input 2
								inData3, 	// 24-bit data input 3
			output reg [23:0] dataOut	// 24-bit data output.
	);
	
	always @ (posedge sysclk) begin									// Synchronize the data output with the system clock.
		if (!enable) begin dataOut <= 24'h0; end					// If disabled, the module output will be all zeroes.
		else if (in1_select) begin dataOut <= inData1; end		// Select the first data input to be sent to the output. 
		else if (in2_select) begin dataOut <= inData2; end		// Select the second data input to be sent to the output.
		else if (in3_select) begin dataOut <= inData3; end		// Select the third data input to be sent to the output.
		else begin dataOut <= 24'h0; end								// If none selected, effectively "disable" the module.
	end

endmodule


// The COUNTER module increments the output value on every positive edge of the clock by the value provided on the
// 4-bit increment input data bus. So, if increment = 4, and countOut = 76, on the next positive clock edge, the
// countOut will be 80. When the count output plus the increment value will exceed the MAX_COUNT parameter value,
// An output flag is set HIGH, indicating the counter has rolled over.
module counter # (parameter MAX_COUNT, parameter COUNT_BITS = $clog2(MAX_COUNT)) (
				input clock, 
						enable, 
						reset, 
				input [3:0] increment, 
				output reg [COUNT_BITS - 1 : 0] countOut, 
				output reg countIsCountMax
	);

	always @ (posedge clock) begin								// Output is triggered at the positive edge of the clock.
		countIsCountMax <= 0;										// Reset the output maximum count flag.
		if (reset) begin countOut <= 0; end						// Set the count output to zero if a reset condition is issued.
		else if (~enable) begin countOut <= countOut; end	// If the module is disabled, hold the current count value.
		else begin
		// If the output count will exceed the maximum allowable count, then reset the output to zero ("roll over"),
		// and raise a control flag indicating this has happened.
			if ((countOut + increment)	> MAX_COUNT) begin	
				countOut <= 0;
				countIsCountMax <= 1;
			end else begin
				countOut <= countOut + increment;				// Under normal operation, increase the output count by the increment value.
			end
		end
	end
	
endmodule


// The BUTTON COUNTER module interprets user button presses to control a counter.
// When a button is pushed, the input line, incBtn, is pulled LOW, as the buttons are implemented
// with pull-up resistors. This increments the output counter. For the purposes of this project,
// I will design the module such that the minimum count output is 1.
module btnCounter (input incBtn, reset, output reg [3:0] countOut);

	initial begin
		countOut = 1;		// Initialize the output count to 1. 	
	end

	always @ (negedge incBtn) begin: incrementExternal
		if (reset) begin
			countOut <= 1;							// If the module is reset, set the counter output to be 1.
		end else begin
			if (&countOut) begin					// Otherwise:
				countOut <= 1;						//	If the output count is all ones, instead of rolling over the output to zero, roll over to 1.
			end else begin
				countOut <= countOut + 1;		// Under normal operation, increase the output count by 1.
			end
		end
	end

endmodule


// The CONVERT TO SEVEN SD module converts an input single hexadecimal digit (represented in binary),
// and converts it to a combination to illuminate the corresponding lights on a seven segment display.
module convertToSevenSD(input [3:0] hex_in, output reg [6:0] sevenSegments);

	// Output structure: { 6, 5, 4, 3, 2, 1, 0 }

	// Use a case structure for the assignment.
	always @(hex_in) begin
		case (hex_in)
			0  : sevenSegments = 7'b100_0000;	// 0
			1  : sevenSegments = 7'b111_1001;	// 1
			2  : sevenSegments = 7'b010_0100;	// 2
			3  : sevenSegments = 7'b011_0000;	// 3
			4  : sevenSegments = 7'b001_1001;	// 4
			5  : sevenSegments = 7'b001_0010;	// 5
			6  : sevenSegments = 7'b000_0010;	// 6
			7  : sevenSegments = 7'b111_1000;	// 7
			8  : sevenSegments = 7'b000_0000;	// 8
			9  : sevenSegments = 7'b001_1000;	// 9
			10 : sevenSegments = 7'b000_1000;	// a
			11 : sevenSegments = 7'b000_0011;	// b
			12 : sevenSegments = 7'b100_0110;	// c
			13 : sevenSegments = 7'b010_0001;	// d
			14 : sevenSegments = 7'b000_0110;	// e
			15 : sevenSegments = 7'b000_1110;	// f
			default : sevenSegments = 7'b111_1111;	// Blank
		endcase
	end

endmodule 