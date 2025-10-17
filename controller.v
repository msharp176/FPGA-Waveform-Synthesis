/**************************************************************************************************
*
*	Name: Matthew Sharp
*	Date: 5/7/2025
*	Description: CONTROLLER.V contains the code used for the controller module for the waveform
* 	synthesizer project. See AUDIOPLAYER.V for the top module and important clarifications about the
*	overall design.
*
*	The controller interprets user inputs, for selecting the desired waveform and whether or not
*	to perform a frequency sweep, and produces corresponding signals to interface with the datapath.
*
***************************************************************************************************/

module controller(
			input 		sysEnable,							// System enable, controlled by the user
							sweepEnable,						// External switch to request sweep operation
							sineEnable,							// Switch to request manually controlled sine
							triangleEnable,					// Switch to request manually controlled triangle wave
							sawToothEnable,					// Switch to request manually controlled sawtooth wave
							repeatCounterMaximum,			// Goes HIGH when the address counter has gone through enough cycles of the ROM.
							incrementCounterMaximum,		// Goes HIGH when the increment counter = 15.
							sysclk,								// 50 MHz system clock
							reset,								// user-controlled reset switch
			output reg	dataPathEnable,					// Turns ON the datapath when raised HIGH
							sineSelected,						// Control signal to dataPath for when a sine output should be produced
							triangleSelected,					// Control signal to dataPath for when a triangle output should be produced
							sawToothSelected,					// Control signal to dataPath for when a sawtooth output should be produced
							controllerIncrementOverride,	// Indicates that a sweep operation has been requested, and that the control over
																	// the incrementByN signal for the address counter should be relenquished to the controller
							controllerIncrement,				// Control signal to increment the controller override increment value during a sweep
							controllerIncrementReset		// Control signal to reset the controller override increment value.
			);
			
			always @ (posedge sysclk) begin				// All signals from the datapath for the controller are synchronized with the 50MHz clock.
				// Set baseline values. Only change the necessary outputs when certain conditions are satisfied.
				dataPathEnable <= 1;
				sineSelected <= 0;
				triangleSelected <= 0;
				sawToothSelected <= 0;
				controllerIncrement <= 1;
				controllerIncrementReset <= 0;
				controllerIncrementOverride <= 0;
				
				// If the user has turned OFF the enable switch, disable the audio output
				if (~sysEnable) begin dataPathEnable <= 0; end 
				
				// Manually controlled waveform selection
				else if (sineEnable) begin sineSelected <= 1; end
				else if (triangleEnable) begin triangleSelected <= 1; end
				else if (sawToothEnable) begin sawToothSelected <= 1; end
				else begin dataPathEnable <= 0; end		// If none are selected, disable the dataPath.
				
				// Separate the sweep and waveform selection so we can sweep through all signal types.
				if (sweepEnable) begin
				
					// Signal to the datapath that the address counter increment will be controlled by the controller
					controllerIncrementOverride <= 1;
					
					// When we have repeated the contents of the ROM for the maximum number of periods,
					// Increment the overidden increment value
					if (repeatCounterMaximum) begin
					
						// The increment handler module is negative edge triggered so to be compatible with the
						// pushbuttons on the board (which have pull-up resistors). To maintain consistency, I use the same module for both the
						// user-controlled increment and the override increment handler.
						controllerIncrement <= 0;
					end
					if (incrementCounterMaximum && repeatCounterMaximum) begin
						controllerIncrementReset <= 1;	// If we are at the maximum increment and repeated the frequency enough times, reset the counter
					end
				end
			end

endmodule