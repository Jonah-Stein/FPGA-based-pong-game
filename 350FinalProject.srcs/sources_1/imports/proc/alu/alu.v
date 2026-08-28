module alu(data_operandA, data_operandB, ctrl_ALUopcode, ctrl_shiftamt, data_result, isNotEqual, isLessThan, overflow);
        
    input [31:0] data_operandA, data_operandB;
    input [4:0] ctrl_ALUopcode, ctrl_shiftamt;

    output [31:0] data_result;
    output isNotEqual, isLessThan, overflow;

    wire [31:0] add, sub, anding, oring, ls, rs;
    wire add_overflow, sub_overflow, aorsoverflow, doingaddsub;

    // MAKING OP DECISION

    // Make it so that 01000 also invokes rs
    wire [2:0] outdec;
    wire isBTSTinsn, isABSDIFinsn;
    assign isBTSTinsn = ~ctrl_ALUopcode[4] & ctrl_ALUopcode[3] & ~ctrl_ALUopcode[2] & ~ctrl_ALUopcode[1] & ~ctrl_ALUopcode[0];
    assign isABSDIFinsn = ~ctrl_ALUopcode[4] & ctrl_ALUopcode[3] & ~ctrl_ALUopcode[2] & ~ctrl_ALUopcode[1] & ctrl_ALUopcode[0];
    or (outdec[2], ctrl_ALUopcode[2], isBTSTinsn);
    or (outdec[0], ctrl_ALUopcode[0], isBTSTinsn, isABSDIFinsn);
    assign outdec[1] = ctrl_ALUopcode[1];
    mux_8 #(32) main_val(data_result, outdec, add, sub, anding, oring, ls, rs,  {32{1'b0}}, {32{1'b0}});

    mux_2 #(1) ovflw(overflow, ctrl_ALUopcode[0], add_overflow, sub_overflow);


    // overflow seems to be exact opposite
    wire axb, axs, axd, naxb;
    xor (axb, data_operandA[31], data_operandB[31]);
    xor (axs, data_operandA[31], add[31]);
    xor (axd, data_operandA[31], sub[31]);
    not (naxb, axb);
    and (add_overflow, naxb, axs);
    and (sub_overflow, axb, axd);

    // addition
    wire dismiss_acout;
    double_layer_lookahead adder(1'b0, data_operandA, data_operandB, dismiss_acout, add);

    // subtraction
    wire [31:0] flipped;
    wire dismiss_scout;
    
    genvar i;
    generate
        for(i=0;i<32;i=i+1)begin
            not(flipped[i], data_operandB[i]);
        end
    endgenerate
    double_layer_lookahead subtract(1'b1, data_operandA, flipped, dismiss_scout, sub);

    // And
    generate
        for(i=0;i<32;i=i+1) begin
            and(anding[i], data_operandA[i], data_operandB[i]);
        end
    endgenerate

    // Or
    generate
        for(i=0;i<32;i=i+1) begin
            or (oring[i], data_operandA[i], data_operandB[i]);
        end
    endgenerate



    // left shift
    lbarrel_shift lshift(ctrl_shiftamt, data_operandA, ls);

    // right shift
    rbarrel_shift rshift(ctrl_shiftamt, data_operandA, rs);

    or (isNotEqual,
    sub[0],  sub[1],  sub[2],  sub[3],  sub[4],  sub[5],  sub[6],  sub[7],
    sub[8],  sub[9],  sub[10], sub[11], sub[12], sub[13], sub[14], sub[15],
    sub[16], sub[17], sub[18], sub[19], sub[20], sub[21], sub[22], sub[23],
    sub[24], sub[25], sub[26], sub[27], sub[28], sub[29], sub[30], sub[31]);

    xor (isLessThan, sub[31], sub_overflow);

endmodule