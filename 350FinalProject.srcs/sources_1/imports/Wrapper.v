`timescale 1ns / 1ps
/**
 * 
 * READ THIS DESCRIPTION:
 *
 * This is the Wrapper module that will serve as the header file combining your processor, 
 * RegFile and Memory elements together.
 *
 * This file will be used to generate the bitstream to upload to the FPGA.
 * We have provided a sibling file, Wrapper_tb.v so that you can test your processor's functionality.
 * 
 * We will be using our own separate Wrapper_tb.v to test your code. You are allowed to make changes to the Wrapper files 
 * for your own individual testing, but we expect your final processor.v and memory modules to work with the 
 * provided Wrapper interface.
 * 
 * Refer to Lab 5 documents for detailed instructions on how to interface 
 * with the memory elements. Each imem and dmem modules will take 12-bit 
 * addresses and will allow for storing of 32-bit values at each address. 
 * Each memory module should receive a single clock. At which edges, is 
 * purely a design choice (and thereby up to you). 
 * 
 * You must change line 36 to add the memory file of the test you created using the assembler
 * For example, you would add sample inside of the quotes on line 38 after assembling sample.s
 *
 **/

// Everything lives here
module Wrapper (
	input clk_100mhz, 
	input reset,
	input BTNU,
	input BTNR,
	input BTNL,
	input BTND,
	input [2:1] JB, // For paddle1 input
	input [2:1] JA, // For paddle2 input
	output hSync, 		// H Sync Signal
	output vSync, 		// Vertical Sync Signal
	output[3:0] VGA_R,  // Red Signal Bits
	output[3:0] VGA_G,  // Green Signal Bits
	output[3:0] VGA_B,
	output [15:0] LED,
	output audioOut,
	output audioEn,
	output chSel,
	output [4:3] JB_OUT // For solenoids: [4]=outputMot[0], [3]=outputSols[0]
	);
	wire clock, locked;


	clk_wiz_0 pll(.clk_out1(clock), .reset(reset), .locked(locked), .clk_in1(clk_100mhz));

	wire rwe, mwe;
	wire[4:0] rd, rs1, rs2;
	wire[31:0] instAddr, instData, 
		rData, regA, regB,
		memAddr, memDataIn, memDataOut, q_dmem;


	// This should be on for all the memory mapped registers
	wire mmio_address_hit = memAddr == 32'd4096 || memAddr == 32'd4097 || memAddr == 32'd4098
	|| memAddr == 32'd4099 || memAddr == 32'd5000 || memAddr == 32'd5001 || memAddr == 32'd5002 || memAddr == 32'd5003
	|| memAddr == 32'd5004 || memAddr == 32'd5005 || memAddr == 32'd5006 || memAddr == 32'd5007;


	reg [31:0] paddle1, paddle2, ballX, ballY, score1, score2, gameFlags, outputSols, outputMot;
	wire screenEnd;
	reg frame_ready;

	always @(posedge clock) begin
		if (reset) begin
			paddle1    <= 32'd220;
			paddle2    <= 32'd220;
			ballX      <= 32'd315;
			ballY      <= 32'd235;
			score1     <= 32'd0;
			score2     <= 32'd0;
			gameFlags  <= 32'd1;
			frame_ready <= 1'b0;
			outputSols <= 32'd0;
			outputMot  <= 32'd0;
		end else begin
			if (screenEnd)
				frame_ready <= 1'b1;
			else if (mwe && memAddr == 32'd5004)
				frame_ready <= 1'b0; // write-to-clear

			if (mwe && mmio_address_hit) begin
				if (memAddr == 32'd4097) paddle1    <= memDataIn;
				if (memAddr == 32'd4098) paddle2    <= memDataIn;
				if (memAddr == 32'd4099) ballX      <= memDataIn;
				if (memAddr == 32'd5000) ballY      <= memDataIn;
				if (memAddr == 32'd5001) score1     <= memDataIn;
				if (memAddr == 32'd5002) score2     <= memDataIn;
				if (memAddr == 32'd5003) gameFlags  <= memDataIn;
				if (memAddr == 32'd5006) outputSols <= memDataIn;
				if (memAddr == 32'd5007) outputMot  <= memDataIn;
			end
		end
    end

	assign JB_OUT = {outputMot[0], outputSols[0]};

	//VGA stuff
	VGAController vga(
		.paddle1y(paddle1[8:0]),
		.paddle2y(paddle2[8:0]),
		.ballX(ballX[9:0]),
		.ballY(ballY[8:0]),
		.score1(score1[17:0]),
		.score2(score2[17:0]),
		.gamePlaying(gameFlags[0]),
		.clock100(clk_100mhz),
		.clk25(clock),
		.reset(reset),
		.hSync(hSync),
		.vSync(vSync),
		.VGA_R(VGA_R),
		.VGA_G(VGA_G),
		.VGA_B(VGA_B),
		.screenEnd(screenEnd)
	);



	// Reading buttons
	wire [31:0] button_data;
	wire btnd_db, btnu_db, btnl_db, btnr_db;
	wire btnd_pressed, btnu_pressed, btnl_pressed, btnr_pressed;

	debounce_button db_u (.clk(clock), .reset(reset), .btn_in(BTNU), .btn_db(btnu_db), .btn_pressed(btnu_pressed));
	debounce_button db_d (.clk(clock), .reset(reset), .btn_in(BTND), .btn_db(btnd_db), .btn_pressed(btnd_pressed));
	debounce_button db_l (.clk(clock), .reset(reset), .btn_in(BTNL), .btn_db(btnl_db), .btn_pressed(btnl_pressed));
	debounce_button db_r (.clk(clock), .reset(reset), .btn_in(BTNR), .btn_db(btnr_db), .btn_pressed(btnr_pressed));


	wire jb1_db, jb2_db, ja1_db, ja2_db;
	wire jb1_pressed, jb2_pressed, ja1_pressed, ja2_pressed;

	debounce_button db_jb1 (.clk(clock), .reset(reset), .btn_in(JB[1]), .btn_db(jb1_db), .btn_pressed(jb1_pressed));
	debounce_button db_jb2 (.clk(clock), .reset(reset), .btn_in(JB[2]), .btn_db(jb2_db), .btn_pressed(jb2_pressed));
	debounce_button db_ja1 (.clk(clock), .reset(reset), .btn_in(JA[1]), .btn_db(ja1_db), .btn_pressed(ja1_pressed));
	debounce_button db_ja2 (.clk(clock), .reset(reset), .btn_in(JA[2]), .btn_db(ja2_db), .btn_pressed(ja2_pressed));

	wire paddle1up = jb1_db | btnl_db;
	wire paddle1down = jb2_db | btnd_db;
	wire paddle2up = ja1_db | btnu_db;
	wire paddle2down = ja2_db | btnr_db;
	assign LED[15:12] = {paddle1up, paddle1down, paddle2up, paddle2down};

	assign button_data = {28'd0, paddle2up, paddle2down, paddle1up, paddle1down};



	wire [31:0] mmio_read_data;
	assign mmio_read_data =
    (memAddr == 32'd4096) ? button_data          :
    (memAddr == 32'd4097) ? paddle1              :
    (memAddr == 32'd4098) ? paddle2              :
    (memAddr == 32'd4099) ? ballX                :
    (memAddr == 32'd5000) ? ballY                :
    (memAddr == 32'd5001) ? score1               :
    (memAddr == 32'd5002) ? score2               :
    (memAddr == 32'd5004) ? {31'd0, frame_ready} :
    (memAddr == 32'd5006) ? outputSols           :
    (memAddr == 32'd5007) ? outputMot            :
                            32'd0;
	assign q_dmem = mmio_address_hit ? mmio_read_data: memDataOut;

	// ADD YOUR MEMORY FILE HERE
	localparam INSTR_FILE = "C:/Users/jss183/Desktop/350finalproject/350FinalProject.srcs/sources_1/imports/pongdraft.mem";
	
	// Main Processing Unit
//	(* DONT_TOUCH = "TRUE" *)
	processor CPU(.clock(clock), .reset(reset), 
								
		// ROM
		.address_imem(instAddr), .q_imem(instData),
									
		// Regfile
		.ctrl_writeEnable(rwe),     .ctrl_writeReg(rd),
		.ctrl_readRegA(rs1),     .ctrl_readRegB(rs2), 
		.data_writeReg(rData), .data_readRegA(regA), .data_readRegB(regB),
									
		// RAM
		.wren(mwe), .address_dmem(memAddr), 
		.data(memDataIn), .q_dmem(q_dmem),
		
		// Debug
		.lighting(LED[2:0]));
		assign LED[11:3] = 13'b0; 
	
	// Instruction Memory (ROM)
	ROM #(.MEMFILE({INSTR_FILE}))
	InstMem(.clk(clock), 
		.addr(instAddr[11:0]), 
		.dataOut(instData));
	
	// Register File
	regfile RegisterFile(.clock(clock), 
		.ctrl_writeEnable(rwe), .ctrl_reset(reset), 
		.ctrl_writeReg(rd),
		.ctrl_readRegA(rs1), .ctrl_readRegB(rs2), 
		.data_writeReg(rData), .data_readRegA(regA), .data_readRegB(regB));
						
	// Processor Memory (RAM)
	RAM ProcMem(.clk(clock),
		.wEn(mwe),
		.addr(memAddr[11:0]),
		.dataIn(memDataIn),
		.dataOut(memDataOut));

	// bit[4]=enable, bits[3:0]=note index (0-15, C4-D6)
	AudioController audio(
		.clk(clk_100mhz),
		.reset(reset),
		.we(mwe && memAddr == 32'd5005),
		.ctrl_in(memDataIn),
		.audioOut(audioOut),
		.audioEn(audioEn),
		.chSel(chSel)
	);

endmodule
