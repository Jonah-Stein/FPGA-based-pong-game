module rbarrel_shift(shamt,A, O);
    input [4:0] shamt;
    input [31:0] A;
    output [31:0] O;

    wire [31:0] sing, doub, quad, oct;
    wire [31:0] singr, doubr, quadr, octr, hextr;

    rshift_1 single(A,singr);
    mux_2 #(32) first(sing, shamt[0], A, singr);

    rshift_2 double(sing, doubr);
    mux_2 #(32) second(doub, shamt[1], sing, doubr);

    rshift_4 quadruple(doub, quadr);
    mux_2 #(32) third(quad, shamt[2], doub, quadr);

    rshift_8 octouple(quad, octr);
    mux_2 #(32) fourth(oct, shamt[3], quad, octr);

    rshift_16 hextouple(oct, hextr);
    mux_2 #(32) fifth(O, shamt[4], oct, hextr);
endmodule

module rshift_1(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=0; i<31; i=i+1) begin
            assign O[i] = A[i+1];
        end

        for(i=31; i>30;i=i-1) begin
            assign O[i] = A[31];
        end
    endgenerate
endmodule

module rshift_2(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=0; i<30; i=i+1) begin
            assign O[i] = A[i+2];
        end

        for(i=31; i>29;i=i-1) begin
            assign O[i] = A[31];
        end
    endgenerate
endmodule

module rshift_4(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=0; i<28; i=i+1) begin
            assign O[i] = A[i+4];
        end

        for(i=31; i>27;i=i-1) begin
            assign O[i] = A[31];
        end
    endgenerate
endmodule


module rshift_8(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=0; i<24; i=i+1) begin
            assign O[i] = A[i+8];
        end

        for(i=31; i>23;i=i-1) begin
            assign O[i] = A[31];
        end
    endgenerate
endmodule

module rshift_16(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=0; i<16; i=i+1) begin
            assign O[i] = A[i+16];
        end

        for(i=31; i>15;i=i-1) begin
            assign O[i] = A[31];
        end
    endgenerate
endmodule