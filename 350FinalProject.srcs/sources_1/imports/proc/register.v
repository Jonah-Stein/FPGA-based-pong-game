module register #(parameter WIDTH=32)(clk, we, reset, dataWrite, dataOut);
    input clk, we, reset;
    input [WIDTH-1:0] dataWrite;
    output [WIDTH-1:0] dataOut;
    genvar i;
    generate
        for(i=0; i<WIDTH; i=i+1) begin: reg_loop
            dffe_ref dflipflop(.q(dataOut[i]), .d(dataWrite[i]), .clk(clk), .en(we), .clr(reset));
        end
    endgenerate
endmodule