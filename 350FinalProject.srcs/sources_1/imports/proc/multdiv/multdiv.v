module multdiv(
	data_operandA, data_operandB, 
	ctrl_MULT, ctrl_DIV, 
	clock, 
	data_result, data_exception, data_resultRDY);

    input [31:0] data_operandA, data_operandB;
    input ctrl_MULT, ctrl_DIV, clock;

    output [31:0] data_result;
    output data_exception, data_resultRDY;
    wire resultRdyWire;
    // Need some kind of mechanism to reset the counters
    wire isMultiplying, isDividing, lastMultiplied;
    wire mult_rdy, div_rdy;

    // Need to change the reset wires
    wire writeIsMultiplying, writeIsDividing;

    dffe_ref lMultiplied(lastMultiplied, ctrl_MULT, clock, (ctrl_MULT | ctrl_DIV), 1'b0);
    dffe_ref multiplying(isMultiplying, 1'b1, clock, ctrl_MULT, mult_rdy);
    dffe_ref dividing(isDividing, 1'b1, clock, ctrl_DIV, div_rdy);

    wire [31:0] mult_out;
    wire mult_exc;
    mult multiplier(data_operandA, data_operandB, clock, ctrl_MULT, mult_out, mult_rdy, mult_exc);

    wire [31:0] quotient, remainder;
    wire div_exc;
    divider div(data_operandA, data_operandB, clock, ctrl_DIV, quotient, remainder, div_rdy, div_exc);


    // Choose outputs 
    wire chooseMultiplication; // Might need to use this to choose
    mux_2 #(1) resRdy(data_resultRDY, lastMultiplied, (~isDividing & div_rdy), (~isMultiplying & mult_rdy));
    mux_2 #(1) chooseExc(data_exception, lastMultiplied, div_exc, mult_exc);
    mux_2 #(32) chooseRes(data_result, lastMultiplied, quotient, mult_out);
endmodule