module mult(multiplicand, multiplier, clock, start, product, resultRdy, exception);
    input [31:0] multiplicand, multiplier;
    input clock, start;

    output [31:0] product;
    output resultRdy, exception;

    wire counter_reset;
    wire [4:0] counter_out;

    // Need to think about how to clear counter
    // Going to make it a contained system where it resets at 17.
    // This could delay multiplication because has to wait until starts at 0.
    // ^^ ignore this for now
    counter counts(clock, start, counter_out);

   

    wire[31:0] zeroes; 
    assign zeroes =  32'b0;
    // must be connected to control unit
    wire isSub, do_shift, do_nothing;

    mult_control controller(prod_out[2:0], do_shift, isSub, do_nothing);

    wire[31:0] intoAdder, intoShifter, lshifted;
    mux_2 #(32) multiplicandOrZeroes(intoShifter, do_nothing, multiplicand, zeroes);

    single_lshift firstshift(lshifted, intoShifter);
    mux_2 #(32) determineAdd(intoAdder, do_shift, intoShifter, lshifted);

    // result from adder
    wire [32:0] firstHalf;
    addorsub adder(prod_out[65:33], intoAdder, isSub, firstHalf);

    // Shifted output
    wire [65:0] two_shifter_in, two_shifter_out;
    assign two_shifter_in[65:33] = firstHalf;
    assign two_shifter_in[32:0] = prod_out[32:0];
    two_a_rshift finalShift(two_shifter_in, two_shifter_out);

    // Product register
    wire [65:0]prod_in, prod_out;
    wire [65:0] prod_initial_value;
    assign prod_initial_value[65:33] = 33'b0;
    assign prod_initial_value[32:1] = multiplier;
    assign prod_initial_value[0] = 1'b0; 

    mux_2 #(66) intoProdReg(prod_in, start, two_shifter_out, prod_initial_value);
    product_register prod(prod_in[65], prod_in[0], prod_in[64:33], prod_in[32:1],clock, 1'b0, prod_out);

    // Final outputs
    assign product = prod_out[32:1];
    //Result is ready when counter at 16
    // assign resultRdy = counter_out[4] & ~counter_out[3]&~counter_out[2]&~counter_out[1]&~counter_out[0];
    and isReady(resultRdy, counter_out[4] , ~counter_out[3],~counter_out[2],~counter_out[1],~counter_out[0]);

    // Check exception on prod_out
    wire upperAllOnes, upperAllZeroes;
    and (upperAllOnes,prod_out[64], prod_out[63], prod_out[62], prod_out[61], prod_out[60], prod_out[59], prod_out[58], prod_out[57],
  prod_out[56], prod_out[55], prod_out[54], prod_out[53], prod_out[52], prod_out[51], prod_out[50], prod_out[49],
  prod_out[48], prod_out[47], prod_out[46], prod_out[45], prod_out[44], prod_out[43], prod_out[42], prod_out[41],
  prod_out[40], prod_out[39], prod_out[38], prod_out[37], prod_out[36], prod_out[35], prod_out[34], prod_out[33], prod_out[32]);
    nor (upperAllZeroes, prod_out[64], prod_out[63], prod_out[62], prod_out[61], prod_out[60], prod_out[59], prod_out[58], prod_out[57],
  prod_out[56], prod_out[55], prod_out[54], prod_out[53], prod_out[52], prod_out[51], prod_out[50], prod_out[49],
  prod_out[48], prod_out[47], prod_out[46], prod_out[45], prod_out[44], prod_out[43], prod_out[42], prod_out[41],
  prod_out[40], prod_out[39], prod_out[38], prod_out[37], prod_out[36], prod_out[35], prod_out[34], prod_out[33], prod_out[32]);
    nor (exception, upperAllOnes, upperAllZeroes);
endmodule

// may need modified booths register at front and another one at the end
module product_register(bonus_bit, trailing_bit, A, Q, clock, reset, data_out);
    input [31:0] A, Q;
    input clock, reset, trailing_bit, bonus_bit;
    
    output [65:0] data_out;

    wire write_enable;
    assign write_enable = 1'b1;
    //Bonus bit
    dffe_ref bonusBit(.q(data_out[65]), .d(bonus_bit), .clk(clock), .en(write_enable), .clr(reset));
    genvar i; 
    //A
    generate
        for(i=0; i<32; i=i+1) begin: a_loop
            dffe_ref adffInstance(.q(data_out[33+i]), .d(A[i]), .clk(clock), .en(write_enable), .clr(reset));
        end
    endgenerate
    //Q
    generate
        for(i=0; i<32; i=i+1) begin: q_loop
            dffe_ref qdffInstance(.q(data_out[i+1]), .d(Q[i]), .clk(clock), .en(write_enable), .clr(reset));
        end
    endgenerate
    dffe_ref trailingBit(.q(data_out[0]), .d(trailing_bit), .clk(clock), .en(write_enable), .clr(reset));
endmodule

module single_lshift(outShift, toShift);
    input[31:0] toShift;
    output[31:0] outShift;

    assign outShift[31:1]=toShift[30:0];
    assign outShift[0] = 1'b0;
endmodule

module two_a_rshift(in, out);
    input [65:0]in;
    output [65:0] out;

    assign out[63:0] = in[65:2];
    assign out[65] = in[65];
    assign out[64] = in[65];
endmodule

module mult_control(trailing_bits, shift_left, sub, do_nothing);
    input [2:0] trailing_bits;
    output shift_left, sub, do_nothing;

    assign sub = trailing_bits[2];
    assign shift_left = (~trailing_bits[2]&trailing_bits[1]&trailing_bits[0]) | (trailing_bits[2]&~trailing_bits[1]&~trailing_bits[0]);
    
    wire firstZero, secondZero;
    nor (firstZero, trailing_bits[2], trailing_bits[1], trailing_bits[0]);
    and (secondZero, trailing_bits[2], trailing_bits[1], trailing_bits[0]);

    or(do_nothing, firstZero, secondZero);
endmodule