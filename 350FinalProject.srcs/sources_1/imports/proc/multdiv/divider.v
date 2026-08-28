module divider(dividend, divisor, clock, start, quotient, remainder, resultRdy, exception);
    input [31:0] divisor, dividend;
    input clock, start;

    output [31:0] quotient, remainder;
    output resultRdy, exception;

    // Need to deal with negatives properly
    // DEALING WITH NEGATIVES
    
    wire[31:0] chosen_divisor, chosen_dividend, negativeDividend, negativeDivisor;

    subtractor negateDividend(32'b0, dividend, negativeDividend);
    subtractor negateDivisor(32'b0, divisor, negativeDivisor);

    mux_2 #(32) chooseDivisor(chosen_divisor, divisor[31], divisor, negativeDivisor);
    mux_2 #(32) chooseDividend(chosen_dividend, dividend[31], dividend, negativeDividend);

    wire [63:0] rq_reg_in, rq_reg_out;
    rq_register remquot(rq_reg_out, rq_reg_in, clock);

    wire [5:0] counter_out;
    counter5b counts(clock, start, counter_out);

    wire[63:0] into_adder;
    wire [31:0] difference;

    // SHIFT
    assign into_adder[63:1] = rq_reg_out[62:0];

    // SUBTRACT
    subtractor doSub(into_adder[63:32], chosen_divisor, difference);

    // CHOOSE INPUT
    wire [63:0]normal_rq_in;
    mux_2 #(32) doRestore(normal_rq_in[63:32], difference[31], difference, into_adder[63:32]);
    assign into_adder[0] = ~difference[31];

    assign normal_rq_in[31:0] = into_adder[31:0];

    wire [63:0] initial_rq_value;
    assign initial_rq_value[63:32] = 32'b0;
    assign initial_rq_value[31:0] = chosen_dividend;
    mux_2 #(64) chooseRegInput(rq_reg_in, start, normal_rq_in, initial_rq_value);

    // Decide ready -- Need to account for negatives

    assign resultRdy = counter_out[5]&~counter_out[4]&~counter_out[3]&~counter_out[2]&~counter_out[1]&~counter_out[0];

    wire [31:0] negativeRemainder, negativeQuotient;

    subtractor negateRemainder(32'b0, rq_reg_out[63:32], negativeRemainder);
    subtractor negateQuotient(32'b0, rq_reg_out[31:0], negativeQuotient);
    
    wire snremainder, snquotient;
    // 1 if dividend and divisor sign s agree
    assign snquotient = (divisor[31]&dividend[31]) | ~(divisor[31] | dividend[31]);
    // 0 if current remainder has same sign as dividend
    xor (snremainder, rq_reg_out[63],dividend[31]);
    
    mux_2 #(32) chooseQuotient(quotient, snquotient, negativeQuotient, rq_reg_out[31:0]);
    mux_2 #(32) chooseRemainder(remainder, snremainder, rq_reg_out[63:32],negativeRemainder);

    // Then need to do exceptions
    nor( exception, divisor[31], divisor[30], divisor[29], divisor[28], divisor[27], divisor[26], divisor[25], divisor[24], 
        divisor[23], divisor[22], divisor[21], divisor[20], divisor[19], divisor[18], divisor[17], divisor[16],
        divisor[15], divisor[14], divisor[13], divisor[12], divisor[11], divisor[10], divisor[9],  divisor[8],
        divisor[7],  divisor[6],  divisor[5],  divisor[4],  divisor[3],  divisor[2],  divisor[1],  divisor[0]
    );
endmodule

module rq_register(q, d, clk);
    input[63:0] d;
    input clk;

    output[63:0] q;

    genvar i;
    generate
        for (i=0; i<64; i= i+1) begin: dff_loop
            dffe_ref rqdf(q[i], d[i], clk, 1'b1, 1'b0);
        end
    endgenerate
endmodule

module subtractor(minuend, subtrahend, difference);
    input [31:0] minuend, subtrahend;
    output [31:0] difference;
    wire cout;

    double_layer_lookahead actualAddedr(1'b1, minuend, ~subtrahend, cout,difference);
endmodule