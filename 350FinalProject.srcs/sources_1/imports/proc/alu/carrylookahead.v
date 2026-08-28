module carrylookahead_8(cin, a, b, Cout, S, P, G);
    input cin;
    input [7:0] a, b;

    output Cout, P, G;
    output [7:0] S;

    wire [7:0] g, p;
    // c[i] = c_i+1
    wire [7:0] c;

    wire tp0cin;

    xor s0(S[0], cin, a[0], b[0]);
    or dop0(p[0], a[0], b[0]);
    and dog0(g[0], a[0], b[0]);
    and t(tp0cin, p[0], cin);
    or doc1(c[0], g[0], tp0cin);

    genvar i, j,k;
    generate
        for(i=1; i <=7; i=i+1) begin: TERMS
            // calculate generate
            and (g[i], a[i], b[i]);
            // calculate propogate
            or (p[i], a[i], b[i]);

            wire [i+1:0] eqs;
            assign eqs[0] = 1'b0;
            wire [i:0] endings;

            for(j=i; j>0; j= j-1) begin
                assign endings[j]=g[j-1];
            end
            assign endings[0]=cin;

            for(j=0; j<=i; j= j+1) begin :SUMS
                wire [i-j+1:0] expression;
                assign expression[0] = 1'b1;

                for(k=j; k<=i; k=k+1) begin
                    and (expression[k-j+1], p[k], expression[k-j]);
                end
                wire tempVal;
                and (tempVal,  expression[i-j+1], endings[j]);
                or (eqs[j+1], tempVal, eqs[j]);
            end

            or (c[i], g[i], eqs[i+1]);
            xor(S[i], a[i], b[i], c[i-1]);
        end

        wire [6:0] endingsG;
        wire [7:0] eqsG;
        assign eqsG[0] = 1'b0;

        for(i=0;i<7; i=i+1)begin
            assign endingsG[i]=g[i];
        end
    
        for(i=0; i<=6; i=i+1) begin: EXPS
            wire [7-i:0] expression;
            assign expression[0] = 1'b1;
            for(j=i; j<7; j=j+1) begin
                and (expression[j-i+1],p[j+1], expression[j-i]);
            end
            wire tempVal;
            and (tempVal, expression[7-i], endingsG[i]);
            or (eqsG[i+1], tempVal, eqsG[i]); 
        end
        // Fill G
        or (G, g[7], eqsG[7]);

    endgenerate
    and doP(P, p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7]);
    assign Cout = c[7];

endmodule

module double_layer_lookahead(Cin, A, B, Cout, S);
    input Cin;
    input [31:0] A,B;
    output [31:0] S;
    output Cout;


    wire [3:0] P, G;
    wire [4:0] c;
    wire [3:0] couts;
    assign c[0] = Cin;

    genvar i,j,k;
    generate
        for(i=0; i <=3; i=i+1) begin: TERMS
            carrylookahead_8 flayer(c[i], A[8*i +:8], B[8*i +:8], couts[i],S[8*i +:8], P[i], G[i]);

            wire [i+1:0] eqs;
            assign eqs[0] = 1'b0;
            wire [i:0] endings;

            for(j=i; j>0; j= j-1) begin
                assign endings[j]=G[j-1];
            end
            assign endings[0]=c[0];

            for(j=0; j<=i; j= j+1) begin :SUMS
                wire [i-j+1:0] expression;
                assign expression[0] = 1'b1;

                for(k=j; k<=i; k=k+1) begin
                    and (expression[k-j+1], P[k], expression[k-j]);
                end
                wire tempVal;
                and (tempVal,  expression[i-j+1], endings[j]);
                or (eqs[j+1], tempVal, eqs[j]);
            end

            or (c[i+1], G[i], eqs[i+1]);
        end
    endgenerate
    assign Cout=couts[3];

endmodule