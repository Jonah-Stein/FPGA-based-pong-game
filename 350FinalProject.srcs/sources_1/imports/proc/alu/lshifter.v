module lbarrel_shift(shamt,A, O);
    input [4:0] shamt;
    input [31:0] A;
    output [31:0] O;

    wire [31:0] sing, doub, quad, oct;
    wire [31:0] singr, doubr, quadr, octr, hextr;

    lshift_1 single(A,singr);
    mux_2 #(32) first(sing, shamt[0], A, singr);

    lshift_2 double(sing, doubr);
    mux_2 #(32) second(doub, shamt[1], sing, doubr);

    lshift_4 quadruple(doub, quadr);
    mux_2 #(32) third(quad, shamt[2], doub, quadr);

    lshift_8 octouple(quad, octr);
    mux_2 #(32) fourth(oct, shamt[3], quad, octr);

    lshift_16 hextouple(oct, hextr);
    mux_2 #(32) fifth(O, shamt[4], oct, hextr);
endmodule

module lshift_1(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=1;i<=31; i=i+1) begin
            assign O[i] = A[i-1]; 
        end
        assign O[0]=1'b0;
    endgenerate
endmodule

module lshift_2(A, O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=2; i<=31; i=i+1) begin
            assign O[i] = A[i-2];
        end
        for(i=0; i<2; i=i+1) begin
            assign O[i] = 1'b0;
        end
    endgenerate
endmodule

module lshift_4(A,O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=4; i<=31; i=i+1) begin
            assign O[i] = A[i-4];
        end
        for(i=0; i<4; i=i+1) begin
            assign O[i] = 1'b0;
        end
    endgenerate
endmodule

module lshift_8(A,O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=8; i<=31; i=i+1) begin
            assign O[i] = A[i-8];
        end
        for(i=0; i<8; i=i+1) begin
            assign O[i] = 1'b0;
        end
    endgenerate
endmodule

module lshift_16(A,O);
    input [31:0] A;
    output [31:0] O;

    genvar i;
    generate
        for(i=16; i<=31; i=i+1) begin
            assign O[i] = A[i-16];
        end
        for(i=0; i<16; i=i+1) begin
            assign O[i] = 1'b0;
        end
    endgenerate
endmodule