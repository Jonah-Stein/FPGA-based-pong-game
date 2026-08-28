/**
 * READ THIS DESCRIPTION!
 *
 * This is your processor module that will contain the bulk of your code submission. You are to implement
 * a 5-stage pipelined processor in this module, accounting for hazards and implementing bypasses as
 * necessary.
 *
 * Ultimately, your processor will be tested by a master skeleton, so the
 * testbench can see which controls signal you active when. Therefore, there needs to be a way to
 * "inject" imem, dmem, and regfile interfaces from some external controller module. The skeleton
 * file, Wrapper.v, acts as a small wrapper around your processor for this purpose. Refer to Wrapper.v
 * for more details.
 *
 * As a result, this module will NOT contain the RegFile nor the memory modules. Study the inputs 
 * very carefully - the RegFile-related I/Os are merely signals to be sent to the RegFile instantiated
 * in your Wrapper module. This is the same for your memory elements. 
 *
 *
 */
module processor(
    // Control signals
    clock,                          // I: The master clock
    reset,                          // I: A reset signal

    // Imem
    address_imem,                   // O: The address of the data to get from imem
    q_imem,                         // I: The data from imem

    // Dmem
    address_dmem,                   // O: The address of the data to get or put from/to dmem
    data,                           // O: The data to write to dmem
    wren,                           // O: Write enable for dmem
    q_dmem,                         // I: The data from dmem

    // Regfile
    ctrl_writeEnable,               // O: Write enable for RegFile
    ctrl_writeReg,                  // O: Register to write to in RegFile
    ctrl_readRegA,                  // O: Register to read from port A of RegFile
    ctrl_readRegB,                  // O: Register to read from port B of RegFile
    data_writeReg,                  // O: Data to write to for RegFile
    data_readRegA,                  // I: Data from port A of RegFile
    data_readRegB,                  // I: Data from port B of RegFile
    
    lighting
	 
	);

	// Control signals
	input clock, reset;
	
	// Imem
    output [31:0] address_imem;
	input [31:0] q_imem;

	// Dmem
	output [31:0] address_dmem, data;
	output wren;
	input [31:0] q_dmem;

	// Regfile
	output ctrl_writeEnable;
	output [4:0] ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
	output [31:0] data_writeReg;
	input [31:0] data_readRegA, data_readRegB;
	
	// Debugging
	output [2:0] lighting;

	/* YOUR CODE STARTS HERE */
    wire [4:0] ctrl_writeReg_temp;
    wire [31:0] data_writeReg_temp;
    wire [31:0] data_operationResult;
    wire [4:0] mw_write_reg_in, mw_write_reg_out;
    wire wbIsException, mIsException;
    wire[31:0] mwexc_out, xmexc_out;
    wire [31:0] mstageDWrite;
    wire [31:0] xmo_out, mwo_out;
    wire stall, stallForLoad;

    // ===================
    assign lighting = mwexc_out[2:0];
    // ===================
    wire [31:0] nop;
    assign nop = 32'b0;
    //======PC Stage======
    wire [31:0] nextpc_in, pcounter;
    wire pcStall;
    assign pcStall = stall | stallForLoad;
    register #(.WIDTH(32)) PC_NEXT(.clk(~clock), .we(~pcStall), .reset(reset), .dataWrite(nextpc_in), .dataOut(pcounter));
    assign address_imem = pcounter;

    wire [31:0] incremented_pc;
    double_layer_lookahead pc_incremet(.Cin(1'b0), .A(32'b00000000000000000000000000000001), .B(pcounter), .Cout(), .S(incremented_pc));

    //======FETCH STAGE======
    wire [31:0] fdinsn_in, fdinsn_out, fdpc_out;
    wire fdStall;
    assign fdStall = stall | stallForLoad;

    //should be q_imem
    register #(.WIDTH(32)) FD_INSN(.clk(~clock), .we(~fdStall), .reset(reset), .dataWrite(fdinsn_in), .dataOut(fdinsn_out));
    register #(.WIDTH(32)) FD_PC(.clk(~clock), .we(~fdStall), .reset(reset), .dataWrite(incremented_pc), .dataOut(fdpc_out)); 
    
    //=====DECODE STAGE=====
    wire [4:0]regtoreadA, regtoreadB, dopcode;
    assign dopcode = fdinsn_out[31:27];

    wire dbex_insn, readrd;
    assign dbex_insn = dopcode[4] & ~dopcode[3] & dopcode[2] & dopcode[1] & ~dopcode[0];
    assign regtoreadA = dbex_insn ? 5'b11110 : fdinsn_out[21:17];

    // Read the $rd if this logic is true
    // Checking if sw, jr, bne, or blt instruction
    assign regtoreadB = (~dopcode[4] & ~dopcode[3]&((dopcode[2] &(dopcode[1] | ~dopcode[0])) | (~dopcode[2] & dopcode[1] & ~dopcode[0]))) ? fdinsn_out[26:22] : fdinsn_out[16:12];

    assign ctrl_readRegA = regtoreadA;
    assign ctrl_readRegB = regtoreadB;

    wire [31:0] dxa_out, dxb_out, dxpc_out;
    register #(.WIDTH(32)) DX_REGA(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(data_readRegA), .dataOut(dxa_out)); 
    register #(.WIDTH(32)) DX_REGB(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(data_readRegB), .dataOut(dxb_out));
    register #(.WIDTH(32)) DX_PC(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(fdpc_out), .dataOut(dxpc_out));

    // Latch instruction
    wire [31:0] dxinsn_in, dxinsn_out;
    register #(.WIDTH(32)) DX_INSN(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(dxinsn_in), .dataOut(dxinsn_out));



    //======EXECUTE STAGE====
    wire [31:0] alu_out;
    wire alu_isneq, alu_islt, alu_overflow;
    wire [31:0] immediate;
    assign immediate[16:0] = dxinsn_out[16:0];

    // Sign extend immediate
    genvar i;
    generate
        for(i=31; i > 16; i = i-1) begin :signextend
            assign immediate[i] = dxinsn_out[16];
        end
    endgenerate

    wire [4:0] opcode, alu_op, shamt;

    // Don't need to do this for btst
    assign shamt = dxinsn_out[11:7];
    assign opcode = dxinsn_out[31:27];
    wire xbex_insn;
    assign xbex_insn = opcode[4] & ~opcode[3] & opcode[2] & opcode[1] & ~opcode[0];

    // Bypass logic

    wire [31:0] alu_operandA, temp_opA;
    wire [4:0]regToCompareA;
    assign regToCompareA = xbex_insn ? 5'b11110 : dxinsn_out[21:17];
    wire aRegMatchesM, aRegMatchesWb, aRegMatchesMAndNotZero, aRegMatchesWbAndNotZero;
    nor (aRegMatchesM, (regToCompareA[4] ^ mw_write_reg_in[4]), (regToCompareA[3] ^ mw_write_reg_in[3]), (regToCompareA[2] ^ mw_write_reg_in[2]), (regToCompareA[1] ^ mw_write_reg_in[1]),(regToCompareA[0] ^ mw_write_reg_in[0]));
    nor (aRegMatchesWb, (regToCompareA[4] ^ ctrl_writeReg_temp[4]), (regToCompareA[3] ^ ctrl_writeReg_temp[3]), (regToCompareA[2] ^ ctrl_writeReg_temp[2]), (regToCompareA[1] ^ ctrl_writeReg_temp[1]),(regToCompareA[0] ^ ctrl_writeReg_temp[0]));

    wire mregIsNotZero, wbregIsNotZero;
    or (mregIsNotZero, mw_write_reg_in[4], mw_write_reg_in[3], mw_write_reg_in[2], mw_write_reg_in[1], mw_write_reg_in[0]);
    or (wbregIsNotZero, ctrl_writeReg_temp[4], ctrl_writeReg_temp[3], ctrl_writeReg_temp[2], ctrl_writeReg_temp[1], ctrl_writeReg_temp[0]);
    assign aRegMatchesMAndNotZero = aRegMatchesM & mregIsNotZero;
    assign aRegMatchesWbAndNotZero = aRegMatchesWb & wbregIsNotZero;
    

    wire [1:0] sel_regA_data, sel_tempA;
    assign sel_tempA[1] = (aRegMatchesMAndNotZero & mwwe_in);
    assign sel_tempA[0] = (aRegMatchesWbAndNotZero & mwwe_out) | (aRegMatchesMAndNotZero & mwwe_in);

    mux_4 #(.WIDTH(32)) choose_regA_data (temp_opA, sel_tempA, dxa_out, data_writeReg_temp, dxa_out, mstageDWrite);

    assign sel_regA_data[1] = xbex_insn & (wbIsException | mIsException);
    assign sel_regA_data[0] = xbex_insn & mIsException;
    mux_4 #(.WIDTH(32)) check_regA_exceptions (alu_operandA, sel_regA_data, temp_opA, temp_opA, mwexc_out, xmexc_out);

    wire [31:0] xb_reg_data;
    wire [4:0] regToCompareB;
    assign regToCompareB = (~opcode[4] & ~opcode[3]&((opcode[2] &(opcode[1] | ~opcode[0])) | (~opcode[2] & opcode[1] & ~opcode[0]))) ? dxinsn_out[26:22] : dxinsn_out[16:12];
    wire bRegMatchesM, bRegMatchesWb, bRegMatchesMAndNotZero, bRegMatchesWbAndNotZero;
    nor (bRegMatchesM, (regToCompareB[4] ^ mw_write_reg_in[4]), (regToCompareB[3] ^ mw_write_reg_in[3]), (regToCompareB[2] ^ mw_write_reg_in[2]), (regToCompareB[1] ^ mw_write_reg_in[1]),(regToCompareB[0] ^ mw_write_reg_in[0]));
    nor (bRegMatchesWb, (regToCompareB[4] ^ ctrl_writeReg_temp[4]), (regToCompareB[3] ^ ctrl_writeReg_temp[3]), (regToCompareB[2] ^ ctrl_writeReg_temp[2]), (regToCompareB[1] ^ ctrl_writeReg_temp[1]),(regToCompareB[0] ^ ctrl_writeReg_temp[0]));

    assign bRegMatchesMAndNotZero = bRegMatchesM & mregIsNotZero;
    assign bRegMatchesWbAndNotZero = bRegMatchesWb & wbregIsNotZero;   

    wire [1:0] sel_regB_data;


    assign sel_regB_data[1] = (bRegMatchesMAndNotZero & mwwe_in);
    assign sel_regB_data[0] = (bRegMatchesWbAndNotZero & mwwe_out) | (bRegMatchesMAndNotZero & mwwe_in);

    mux_4 #(.WIDTH(32)) choose_regB_data (xb_reg_data, sel_regB_data, dxb_out, data_writeReg_temp, dxb_out, mstageDWrite);

    // Decode bypassing
    // Check if dxinsn == load
    wire dxIsLoad, fdaRegMatchesRd, fdbRegMatchesRd, fdIsSw;
    wire [4:0] dxRd;
    assign dxRd = dxinsn_out[26:22];
    assign fdIsSw = ~dopcode[4] & ~dopcode[3] & dopcode[2] & dopcode[1] & dopcode[0];
 
    assign dxIsLoad = ~opcode[4] & opcode[3] & ~opcode[2] & ~opcode[1] & ~opcode[0];
    nor (fdaRegMatchesRd, (dxRd[4] ^ regtoreadA[4]), (dxRd[3] ^ regtoreadA[3]), (dxRd[2] ^ regtoreadA[2]), (dxRd[1] ^ regtoreadA[1]), (dxRd[0] ^ regtoreadA[0]));
    nor (fdbRegMatchesRd, (dxRd[4] ^ regtoreadB[4]), (dxRd[3] ^ regtoreadB[3]), (dxRd[2] ^ regtoreadB[2]), (dxRd[1] ^ regtoreadB[1]), (dxRd[0] ^ regtoreadB[0]));

    assign stallForLoad = dxIsLoad & (fdaRegMatchesRd | (fdbRegMatchesRd & ~fdIsSw));

    wire [31:0] alu_operandB;
    // Check all opcode 0 to add both registers together, otherwise use immediate
    wire use_immediate_alu;

    // Use immediate when: 
    assign use_immediate_alu = ~opcode[4] & (~opcode[3]& (opcode[2]&opcode[0])  | (opcode[3]&~opcode[2]&~opcode[1]&~opcode[0]));

    assign alu_operandB = use_immediate_alu ? immediate : xb_reg_data;
    wire [4:0] other_alu_op;

    // If there is a branch instruction, then we need to subtract: rs-rd. Otherwise for addi, we add
    wire xbranch_insn = ~opcode[4] & ~opcode[3] & opcode[1] & ~opcode[0];
    assign other_alu_op = xbranch_insn? 5'b00001 : 5'b0;

    assign alu_op = (use_immediate_alu | xbranch_insn) ? other_alu_op: dxinsn_out[6:2];
    // Replace dxa_out with alu_operandA
    alu ALU(.data_operandA(alu_operandA), .data_operandB(alu_operandB), .ctrl_ALUopcode(alu_op), .ctrl_shiftamt(shamt), .data_result(alu_out), .isNotEqual(alu_isneq), .isLessThan(alu_islt), .overflow(alu_overflow));

    wire do_mult, do_div, multdiv_resultRdy_in;
    wire [31:0] multdiv_exc_in;
    wire xmultdivinsn, sevenmdzeroes;
    nor(sevenmdzeroes, opcode[4], opcode[3], opcode[2], opcode[1], opcode[0], dxinsn_out[6], dxinsn_out[5]);
    assign xmultdivinsn = sevenmdzeroes & dxinsn_out[4] & dxinsn_out[3];

    wire [31:0] multdiv_result_in;

    wire multdiv_busy_in, multdiv_busy_out, mult_insn, div_insn, is_multdiv_exc;
    assign mult_insn = xmultdivinsn & ~dxinsn_out[2];
    assign div_insn = xmultdivinsn & dxinsn_out[2];
    assign do_mult = mult_insn & ~multdiv_busy_out;
    assign do_div = div_insn & ~multdiv_busy_out;

    assign multdiv_busy_in = (multdiv_busy_out& ~multdiv_resultRdy_in) | (do_mult | do_div);
    register #(.WIDTH(1)) MULTDIV_BUSY(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(multdiv_busy_in), .dataOut(multdiv_busy_out));
    assign stall = multdiv_busy_in;

    multdiv MDUNIT(.data_operandA(alu_operandA), .data_operandB(alu_operandB), .ctrl_MULT(do_mult), .ctrl_DIV(do_div), .clock(clock), .data_result(multdiv_result_in), .data_exception(is_multdiv_exc),.data_resultRDY(multdiv_resultRdy_in));
    assign multdiv_exc_in[31:3] = 28'b0;
    wire [2:0] potential_md_exc;
    assign potential_md_exc = mult_insn ? 3'b100 : 3'b101;
    assign multdiv_exc_in[2:0] = is_multdiv_exc ? potential_md_exc : 3'b0;

    // assign
    // P/W registers
    wire multdiv_rdy_out;
    wire [31:0] multdiv_result_out, multdiv_insn_out, multdiv_exc_out;
    register #(.WIDTH(32)) MULTDIV_EXC(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(multdiv_exc_in), .dataOut(multdiv_exc_out));
    register #(.WIDTH(1)) MULTDIV_RDY(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(multdiv_resultRdy_in), .dataOut(multdiv_rdy_out));
    register #(.WIDTH(32)) MULTDIV_RESULT(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(multdiv_result_in), .dataOut(multdiv_result_out));
    register #(.WIDTH(32)) MULTDIV_INSN(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(dxinsn_out), .dataOut(multdiv_insn_out));



    // Provide calculated values to branch logic
    wire [31:0]branch_pc_val;
    wire jump_or_branch, branch_taken;
    double_layer_lookahead branch_pc(.Cin(1'b0), .A(dxpc_out), .B(immediate), .Cout(), .S(branch_pc_val));

    // Don't think this needs to be used
    assign jump_or_branch = (opcode[4] & opcode[3] & opcode[2] &(opcode[1] | opcode[0])) | (~opcode[3] & opcode[2] & opcode[1] & ~opcode[0]);

    wire bne_satisfied, blt_satisfied;

    or(bne_satisfied,
    alu_out[31], alu_out[30], alu_out[29], alu_out[28],
    alu_out[27], alu_out[26], alu_out[25], alu_out[24],
    alu_out[23], alu_out[22], alu_out[21], alu_out[20],
    alu_out[19], alu_out[18], alu_out[17], alu_out[16],
    alu_out[15], alu_out[14], alu_out[13], alu_out[12],
    alu_out[11], alu_out[10], alu_out[9],  alu_out[8],
    alu_out[7],  alu_out[6],  alu_out[5],  alu_out[4],
    alu_out[3],  alu_out[2],  alu_out[1], alu_out[0]);

    assign blt_satisfied = bne_satisfied & ~alu_out[31];

    assign branch_taken = xbranch_insn & ((~opcode[2] & bne_satisfied) | (opcode[2] & blt_satisfied));

    // Need to edit taking_bex to check whether bex insn called.
    wire pc_sel_msb, pc_sel_lsb, can_take_bex, taking_bex;

    // if rstatus != 0
    or (can_take_bex,
     alu_operandA[31], alu_operandA[30], alu_operandA[29], alu_operandA[28],
     alu_operandA[27], alu_operandA[26], alu_operandA[25], alu_operandA[24],
     alu_operandA[23], alu_operandA[22], alu_operandA[21], alu_operandA[20],
     alu_operandA[19], alu_operandA[18], alu_operandA[17], alu_operandA[16],
     alu_operandA[15], alu_operandA[14], alu_operandA[13], alu_operandA[12],
     alu_operandA[11], alu_operandA[10], alu_operandA[9],  alu_operandA[8],
     alu_operandA[7],  alu_operandA[6],  alu_operandA[5],  alu_operandA[4],
     alu_operandA[3],  alu_operandA[2],  alu_operandA[1],  alu_operandA[0]);
    
    assign taking_bex = can_take_bex & xbex_insn;

    wire [31:0] target_ext;
    assign target_ext[26:0] = dxinsn_out[26:0];
    generate
        for (i=31; i >26; i = i-1) begin :t_ext
            assign target_ext[i] = 1'b0;
        end
    endgenerate


    wire [1:0]pc_mux_sel;
    assign pc_mux_sel[1] = branch_taken | taking_bex | (~opcode[4] & ~opcode[3] & ~opcode[2] &  opcode[0]);
    assign pc_mux_sel[0] = branch_taken | (~opcode[4]&~opcode[3]&opcode[2]&~opcode[1]&~opcode[0]);
    mux_4 #(.WIDTH(32)) choose_pc (nextpc_in, pc_mux_sel, incremented_pc, xb_reg_data, target_ext, branch_pc_val);

    // flush instructions fd and dx -- For when taking a branch or switching PCs
    assign fdinsn_in = (~pc_mux_sel[1] & ~pc_mux_sel[0]) ? q_imem : nop; // Need to add lw
    assign dxinsn_in = (pc_mux_sel[1] | pc_mux_sel[0] | stallForLoad) ? nop: fdinsn_out;  

    // CUSTOM INSTRUCTIONS
    wire [31:0] btst_data, absdiff_data, clamp_data;
    assign btst_data = {31'b0, alu_out[0]};

    // absdif and Clamp
    wire sel_absdif_data = rtypeinsn & ~dxinsn_out[6] & dxinsn_out[5] & ~dxinsn_out[4] & ~dxinsn_out[3] & dxinsn_out[2];

    wire [31:0] second_adder_out, second_adder_A, second_adder_B;
    assign second_adder_A = sel_absdif_data ? alu_operandB : immediate;
    // assign second_adder_B = sel_absdif_data ? alu_operandA : alu_operandA;
    assign second_adder_B = alu_operandA;



    double_layer_lookahead subtractor(.Cin(1'b1), .A(second_adder_A), .B(~second_adder_B), .Cout(), .S(second_adder_out));
    assign absdiff_data = (alu_out[31]) ? second_adder_out : alu_out;


    // Check if rs is negative. Check immediate - rs should be positive
    wire [1:0] clamp_sel = {second_adder_out[31], alu_operandA[31]};
    mux_4 #(.WIDTH(32)) choose_clamp (clamp_data, clamp_sel, alu_operandA, 32'b0, immediate, immediate);

    // ========================================
    wire [31:0]xmo_in;
    wire jal_insn, setx_insn;
    wire [2:0] xmo_o_sel;
    // Need to make this have options for BTST, CLAMP, and ABSDIFF
    wire rtypeinsn = ~opcode[4] & ~opcode[3] & ~opcode[2] & ~opcode[1] & ~opcode[0];
    wire choose_pure_alu = rtypeinsn & ~dxinsn_out[6] & ~dxinsn_out[5];
    assign jal_insn = ~opcode[4]&~opcode[3]&~opcode[2]&opcode[1]&opcode[0];
    assign setx_insn = opcode[4] & ~opcode[3] & opcode[2] & ~opcode[1] & opcode[0];
    wire sel_btst_data = rtypeinsn & ~dxinsn_out[6] & dxinsn_out[5] & ~dxinsn_out[4] & ~dxinsn_out[3] & ~dxinsn_out[2];
    
    wire sel_clamp_data = ~opcode[4] & opcode[3] & ~opcode[2] & ~opcode[1] & opcode[0];

    assign xmo_o_sel[2] = jal_insn | sel_btst_data | sel_absdif_data | sel_clamp_data;
    assign xmo_o_sel[1] = sel_absdif_data | sel_clamp_data | setx_insn | choose_pure_alu;
    assign xmo_o_sel[0] = setx_insn | sel_btst_data | sel_clamp_data;


    // assign xmo_o_sel[1] = jal_insn;
    // assign xmo_o_sel[0] = jal_insn | setx_insn;
    mux_8 #(.WIDTH(32)) choose_xmo (xmo_in, xmo_o_sel, alu_out, alu_out, alu_out, target_ext, dxpc_out, btst_data, absdiff_data, clamp_data);

    // ========================================
    // Check exceptions for the alu ops
    wire xIsException; // Use alu_overflow
    wire x_add_or_sub_insn;
    nor(x_add_or_sub_insn, opcode[2], opcode[1], opcode[0], dxinsn_out[6], dxinsn_out[5], dxinsn_out[4], dxinsn_out[3]);

    // Checks whether there is signed overflow and the insn is either add, sub, or addi
    assign xIsException = alu_overflow & (~opcode[4]&~opcode[3] & (x_add_or_sub_insn | (opcode[2]&~opcode[1]&opcode[0])));

    wire [31:0] xmexc_in;
    assign xmexc_in[31:2] = 29'b0;
    assign xmexc_in[0] = xIsException & (~opcode[4] & ~opcode[3] & ~opcode[2] & ~opcode[1] & ~opcode[0] & ~dxinsn_out[6] & ~dxinsn_out[5] & ~dxinsn_out[4]&~dxinsn_out[3]);
    wire temp_exc_all_zeroes;
    nor (temp_exc_all_zeroes, opcode[2], opcode[1], opcode[0], dxinsn_out[6], dxinsn_out[5], dxinsn_out[4], dxinsn_out[3]);
    assign xmexc_in[1] = xIsException & (~opcode[4]&~opcode[3] & ((opcode[2]&~opcode[1]&opcode[0]) | (temp_exc_all_zeroes&dxinsn_out[2])));

    // wire xmstall;
    // assign xmstall = stall | 

    // Latch calculated values
    register #(.WIDTH(32)) XMEXC_OUT(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(xmexc_in), .dataOut(xmexc_out));

    register #(.WIDTH(32)) XMO_OUT(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(xmo_in), .dataOut(xmo_out));

    wire [31:0] xmb_out;
    register #(.WIDTH(32)) XMB_OUT(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(xb_reg_data), .dataOut(xmb_out));

    // Latch instruction
    wire [31:0] xminsn_out;
    register #(.WIDTH(32)) XM_INSN(.clk(~clock), .we(~stall), .reset(reset), .dataWrite(dxinsn_out), .dataOut(xminsn_out));

    //======MEMORY STAGE=====
    // Only write on sw instruction
    wire [4:0] xmoc;
    assign xmoc = xminsn_out[31:27];
    wire m_swinsn;
    assign m_swinsn = ~xminsn_out[31] & ~xminsn_out[30] & xminsn_out[29] & xminsn_out[28] & xminsn_out[27];
    assign wren = m_swinsn;

    wire mIsMultDiv, msevenmdzeroes;
    nor(msevenmdzeroes, xmoc[4], xmoc[3], xmoc[2], xmoc[1], xmoc[0], xminsn_out[6], xminsn_out[5]);
    assign mIsMultDiv = msevenmdzeroes & xminsn_out[4] & xminsn_out[3];

    assign address_dmem = xmo_out;

    or (mIsException, xmexc_out[2], xmexc_out[1], xmexc_out[0]);
    // This is the register that is written to in the next stage. If it matches the register being saved, then override the data
    
    wire rdSameAsW;
    nor (rdSameAsW,
     (ctrl_writeReg_temp[4] ^ xminsn_out[26]),
     (ctrl_writeReg_temp[3] ^ xminsn_out[25]),
     (ctrl_writeReg_temp[2] ^ xminsn_out[24]),
     (ctrl_writeReg_temp[1] ^ xminsn_out[23]),
     (ctrl_writeReg_temp[0] ^ xminsn_out[22])
    );

    // This is where the bug is
    assign data = (rdSameAsW & ~m_swinsn) ?  data_writeReg_temp : xmb_out;

    wire mwwe_in;
    assign mwwe_in = (~xmoc[4] & ((~xmoc[2] & ~xmoc[1] & ~xmoc[0]) | (~xmoc[3]& xmoc[0] & ((xmoc[2] & ~xmoc[1]) | (~xmoc[2] & xmoc[1]))))) | (xmoc[4] & ~xmoc[3] & xmoc[2] & ~xmoc[1] & xmoc[0]) | (~xmoc[4] & xmoc[3] & ~xmoc[2] & ~xmoc[1] & xmoc[0]) & ~mIsMultDiv;
    // Calculating write_reg and write_enable for memory stage
    wire mwjalinsn, mwsetxinsn, mwlwinsn;
    wire [1:0] mw_wr_in_sel;
    assign mwjalinsn = ~xmoc[4]&~xmoc[3]&~xmoc[2]&xmoc[1]&xmoc[0];
    assign mwsetxinsn = xmoc[4] & ~xmoc[3] & xmoc[2] & ~xmoc[1] & xmoc[0];
    assign mwlwinsn = ~xmoc[4] & xmoc[3] & ~xmoc[2] & ~xmoc[1] & ~xmoc[0];

    //MIGHT HAVE TO CHANGE WITH MULTDIV EXCEPTIONS
    assign mw_wr_in_sel[1] = mwjalinsn | mIsMultDiv;
    assign mw_wr_in_sel[0] = mwjalinsn | mwsetxinsn | mIsException;
    mux_4 #(.WIDTH(5)) choose_mw_write_reg_in (mw_write_reg_in, mw_wr_in_sel, xminsn_out[26:22], 5'b11110, 5'b00000, 5'b11111);

    // only xmo_out if not a lw instruction
    // assign mstageDWrite = mIsException ? xmexc_out : xmo_out;
    wire [1:0] msdw_sel;
    assign msdw_sel[1] = mIsException;
    assign msdw_sel[0] = mwlwinsn;
    mux_4 #(.WIDTH(32)) choose_mstageDWrite(mstageDWrite, msdw_sel, xmo_out, q_dmem, xmexc_out, xmexc_out);

    wire [31:0] mwexc_in;
    assign mwexc_in = mIsMultDiv ? 32'b0 : xmexc_out;
    // Latch exception
    register #(.WIDTH(32)) MWEXC_OUT(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(mwexc_in), .dataOut(mwexc_out));
 
    // Latch write_reg and write_enable data
    register #(.WIDTH(5)) MWWR_OUT(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(mw_write_reg_in), .dataOut(mw_write_reg_out));

    wire mwwe_out;
    register #(.WIDTH(1)) MWWE_OUT(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(mwwe_in), .dataOut(mwwe_out));

    // Latch data
    register #(.WIDTH(32)) MWO_OUT(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(xmo_out), .dataOut(mwo_out));

    wire [31:0] mwd_out;
    register #(.WIDTH(32)) MWD_OUT(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(q_dmem), .dataOut(mwd_out));

    // Latch instruction
    wire [31:0] mwinsn_out;
    register #(.WIDTH(32)) MW_INSN(.clk(~clock), .we(1'b1), .reset(reset), .dataWrite(xminsn_out), .dataOut(mwinsn_out));

    //======WRITEBACK STAGE==
    wire wbIsMultDiv, wbMultDivInsn, wbsevenmdzeroes, wbmd_has_exception;
    wire [4:0] wbmd_opcode, mdWriteReg;
    assign wbmd_opcode = multdiv_insn_out[31:27];
    nor(wbsevenmdzeroes, wbmd_opcode[4], wbmd_opcode[3], wbmd_opcode[2], wbmd_opcode[1], wbmd_opcode[0], multdiv_insn_out[6], multdiv_insn_out[5]);
    // Result ready and the valid multdiv instruction
    assign wbIsMultDiv = multdiv_rdy_out & (wbsevenmdzeroes & multdiv_insn_out[4] & multdiv_insn_out[3]);
    or (wbmd_has_exception, multdiv_exc_out[2],multdiv_exc_out[1], multdiv_exc_out[0]);
    assign mdWriteReg = multdiv_insn_out[26:22];

    
    // Need to find the control for the mux to write back and change this
    wire isLw, wbIsExceptionAlu;
    or (wbIsExceptionAlu, mwexc_out[2], mwexc_out[1], mwexc_out[0]);
    assign isLw = ~mwinsn_out[31]& mwinsn_out[30] & ~mwinsn_out[29] & ~mwinsn_out[28] & ~mwinsn_out[27];
    
    assign wbIsException = wbIsMultDiv ? wbmd_has_exception : wbIsExceptionAlu;
    wire [31:0] wbexc;
    assign wbexc = wbIsMultDiv ? multdiv_exc_out : mwexc_out;
    assign data_operationResult = wbIsMultDiv ? multdiv_result_out : mwo_out;
    // Eventually, change this mux to include multdiv results
    wire [1:0]data_writeReg_sel;
    assign data_writeReg_sel[1] = wbIsException;
    assign data_writeReg_sel[0] = isLw;
    mux_4 #(.WIDTH(32)) choose_data_wr (data_writeReg_temp, data_writeReg_sel, data_operationResult, mwd_out, wbexc, wbexc);
    assign data_writeReg = data_writeReg_temp;

    wire [4:0] mwoc;
    assign mwoc = mwinsn_out[31:27];
    
    // need to change this
    assign ctrl_writeEnable = mwwe_out;

    wire [4:0] normal_write_reg_out;
    assign normal_write_reg_out = wbIsMultDiv ? mdWriteReg: mw_write_reg_out;
    assign ctrl_writeReg_temp = wbIsException ? 5'b11110 : normal_write_reg_out;
    assign ctrl_writeReg = ctrl_writeReg_temp;

	/* END CODE */

endmodule
