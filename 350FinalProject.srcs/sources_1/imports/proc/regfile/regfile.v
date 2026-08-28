module regfile (
	clock,
	ctrl_writeEnable, ctrl_reset, ctrl_writeReg,
	ctrl_readRegA, ctrl_readRegB, data_writeReg,
	data_readRegA, data_readRegB
);

	input clock, ctrl_writeEnable, ctrl_reset;
	input [4:0] ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
	input [31:0] data_writeReg;

	output [31:0] data_readRegA, data_readRegB;

	wire [31:0] decodeA, decodeB, decodeWriteReg;

	wire [31:0] regData [31:0];

	assign decodeWriteReg = 1'b1 << ctrl_writeReg;
	assign decodeA = 1'b1 << ctrl_readRegA;
	assign decodeB = 1'b1 << ctrl_readRegB;


	// Need to handle 0 case differently
	assign regData[0] = 32'b0;

	genvar i;
	generate
		for(i=1;i<32;i = i+1) begin : reg_loop
			wire doW;
			and doWrite(doW, decodeWriteReg[i], ctrl_writeEnable);
			singleReg regInstance(clock, doW, ctrl_reset, data_writeReg, regData[i]);
		end
	endgenerate

	generate
		for (i=0; i<32;i=i+1) begin : data_out
			triState32 outA(decodeA[i], regData[i], data_readRegA);
			triState32 outB(decodeB[i], regData[i], data_readRegB);
		end
	endgenerate

endmodule

module singleReg (input clock, input writeEnable, input reset, input [31:0]dataIn, output[31:0] dataOut);
	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : dff_loop
			dffe_ref dffInstance(.q(dataOut[i]), .d(dataIn[i]), .clk(clock), .en(writeEnable), .clr(reset));
		end
	endgenerate
endmodule

module triState32(input enable, input[31:0] data, output [31:0] o);
	assign o = enable ? data : 32'bz;
endmodule
