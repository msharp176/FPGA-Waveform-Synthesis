/**************************************************************************************************
*
*	Name: Matthew Sharp
*	Date: 5/7/2025
*	Description: EE 417 Final Project - Waveform Synthesis on an FPGA. This project plays sinusoidal,
*	triangular, and sawtooth waveforms on the audio output, and has the option to modify the output
*	frequency either manually or in a sweep function.
*
***************************************************************************************************/

`timescale 1 ps / 1 ps

// Module AUDIOPLAYER is the top module of the waveform synthesis final project. It instantiates
// the datapath and controller, and facilitates entry points for user control signals and those
// coming from the Wolfson WM8731 audio codec.

/* A POINT OF CLARIFICATION: 
	Throughout this code, I refer to two different increments, which may be confusing.
	
	The first increment is the address counter increment. This is the increment that
	determines how many addresses to skip at the next positive edge of the ADVANCE 
	signal coming from the wolfson audio codec.
		For example: If the address counter is pointing to address 88 in the ROM, and the
		address counter increment is set to 2, it will increase the address to 90, thus
		playing through the contents of the ROM at twice the original rate. So, if the sine
		data contained in the ROM is 60Hz, the output signal will be played at 120Hz.
	
	This increment value is controlled by an increment handler module, which increments the
	address counter increment value by 1 at every negative edge of the external increment button,
	KEY0, which is controlled by the user, or by the controller during a frequency sweep operation.
	This is the second increment.
*/


module audioPlayer
		(	input sysclk,			// 50MHz on-board clock
					reset, 			// reset switch controlled by user.
					CODEC_DAC_Clock, CODEC_ADC_Clock, CODEC_BCLK, CODEC_ADC_DATA, 	// Input signals coming from the wolfson audio codec.
					incBtn, 			// Button KEY0 controlled by the user. Increments the address counter increment when pulled LOW.
					sysEnable,		// System enable switch controlled by user.
					sweep_en, 		// Switch controlled by user to request a sweep operation be performed with the waveform of choice
					sine_en, triangle_en, sawTooth_en, 										// Waveform select switches controlled by user.
					TB_ADVANCE,		// used only within testbench to simulate the ADVANCE signal coming from wolfson audio codec.
			output CODEC_I2C_CLK, CODEC_XCLK, CODEC_DAC_DATA, 	// Output data signals to wolfson audio codec.
			output [6:0] incDisplay,	// Seven segment display which shows the current address counter increment value
			inout CODEC_I2C_SDA );		// I2C data link to wolfson audio codec.
			
		wire repeatMax, incrementMax;
		wire sineChosen, triangleChosen, sawToothChosen, dpEnable;	
		wire controllerIsOverridingTheIncrement, controllerInc, controllerIncRst;
		
		// Controller module instantiation
		controller M0 (
			/* USER CONTROL SIGNALS */
			.sysEnable(sysEnable),						// System enable
			.sweepEnable(sweep_en),						// Enable a sweep operation
			.sineEnable(sine_en),						// Select a sinusoidal waveform output.
			.triangleEnable(triangle_en),				// Select a triangular waveform output.
			.sawToothEnable(sawTooth_en),				// Select a sawtooth waveform output.
			.reset(reset),									// System reset
			
			/* CONTROL FLAGS FROM DATAPATH */
			.repeatCounterMaximum(repeatMax),		// Goes HIGH when we read through all the contents of the ROM.
			.incrementCounterMaximum(incrementMax),	// Goes HIGH when the address counter increment is as high as it can go.
			
			.sysclk(sysclk),								// On-board 50MHz clock.
			
			/* CONTROL SIGNALS TO DATAPATH */
			.dataPathEnable(dpEnable),					// Datapath enable.
			.sineSelected(sineChosen),					// Sine waveform output
			.triangleSelected(triangleChosen),		// Triangle waveform output
			.sawToothSelected(sawToothChosen),		// Sawtooth waveform output
			
			// goes HIGH during a sweep operation, relenquishes control of the address counter increment to the controller.
			.controllerIncrementOverride(controllerIsOverridingTheIncrement),
			.controllerIncrement(controllerInc),			// Increment button control from controller during a sweep operation
			.controllerIncrementReset(controllerIncRst)	// Resets the address counter increment value during a sweep operation
		);
		
		dataPath M1 (
			/* CONTROL SIGNALS FROM CONTROLLER */
			.dataPathEnable(dpEnable),				// Datapath enable
			.sineEnable(sineChosen),				// Sine waveform at the output
			.sawToothEnable(sawToothChosen),		// sawtooth waveform at the output
			.triangleEnable(triangleChosen),		// triangle waveform at the output
			.reset(reset),								// system reset
			.incBtn(incBtn),							// External increment button, for user control during manual operation
			
			// Goes HIGH during a sweep operation, relenquishing control over the address counter increment to the controller.
			.controllerOverride(controllerIsOverridingTheIncrement),
			.controllerOverrideIncrement(controllerInc),				// Controller increment control signal during a sweep operation.
			.controllerOverrideIncrementReset(controllerIncRst),	// Resets the address counter increment during a sweep operation.

			/* CONTROL FLAGS TO CONTROLLER */
			.repeatCounterMaximum(repeatMax),			// Goes HIGH when the address counter is pointed to the last index of the ROM
			.incrementCounterMaximum(incrementMax),	// Goes HIGH when the address counter increment is as high as it can go. (15)
			
			.sysclk(sysclk),	// 50MHz on-board clock

			/* SIGNALS TO/FROM WOLFSON WM8731 AUDIO CODEC */
			.CODEC_DAC_Clock(CODEC_DAC_Clock),
			.CODEC_ADC_Clock(CODEC_ADC_Clock),
			.CODEC_BCLK(CODEC_BCLK),
			.CODEC_ADC_DATA(CODEC_ADC_DATA),
			.CODEC_I2C_CLK(CODEC_I2C_CLK),
			.CODEC_XCLK(CODEC_XCLK),
			.CODEC_DAC_DATA(CODEC_DAC_DATA),
			.CODEC_I2C_SDA(CODEC_I2C_SDA),
			.TB_ADVANCE(TB_ADVANCE),			// Used only during simulation!!! Simulates the ADVANCE signal coming from the audio codec to increment the address counter.
			
			.incDisplay(incDisplay)				// Seven segments to display, showing the current value of the address counter increment.
		);

endmodule