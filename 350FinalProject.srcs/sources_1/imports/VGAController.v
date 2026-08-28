module VGAController(
    input [8:0] paddle1y,
    input [8:0] paddle2y,
    input [9:0] ballX,
    input [8:0] ballY,
    input [17:0] score1,
    input [17:0] score2,
    input gamePlaying,
    input clock100,
    input clk25,
    input reset,
    output hSync,
	output vSync,
	output[3:0] VGA_R,
	output[3:0] VGA_G,
	output[3:0] VGA_B,
	output screenEnd
);

    localparam 
		VIDEO_WIDTH = 640,  // Standard VGA Width
		VIDEO_HEIGHT = 480, // Standard VGA Height
        BITS_PER_COLOR = 12;
    
    localparam 
        PADDLE1_X = 30,
        PADDLE2_X = 600,
        PADDLE_HEIGHT = 40,
        PADDLE_WIDTH = 10,
        BALL_WIDTH = 10;
// barrier between paddle and end is 20-30px

    
    wire active, screenEnd;
	wire[9:0] x;
	wire[8:0] y;

    wire in_paddle1, in_paddle2, in_ball;
    assign in_paddle1 = (x >= PADDLE1_X) && (x < PADDLE1_X + PADDLE_WIDTH) && (y >= paddle1y) && (y < paddle1y + PADDLE_HEIGHT);
    assign in_paddle2 = (x >= PADDLE2_X) && (x < PADDLE2_X + PADDLE_WIDTH) && (y >= paddle2y) && (y < paddle2y + PADDLE_HEIGHT);
    assign in_ball = (x >= ballX) && (x < ballX + BALL_WIDTH) && (y >= ballY) && (y < ballY + BALL_WIDTH);

    // 5x7 drawing
    // each unit block is 8x8 pixels
    localparam
        SCORE1_X  = 140,
        SCORE2_X  = 460,
        SCORES_Y  = 20,
        DIGIT_W   = 40, // 5*8
        DIGIT_H   = 56; // 7*8

    wire in_score1 = (x >= SCORE1_X) && (x < SCORE1_X + DIGIT_W) && (y >= SCORES_Y) && (y < SCORES_Y + DIGIT_H);
    wire in_score2 = (x >= SCORE2_X) && (x < SCORE2_X + DIGIT_W) && (y >= SCORES_Y) && (y < SCORES_Y + DIGIT_H);

    // col/row within the grid
    // divided by 8 for the scaling
    wire [2:0] s1_col = (x - SCORE1_X) >> 3;
    wire [2:0] s1_row = (y - SCORES_Y)  >> 3;
    wire [2:0] s2_col = (x - SCORE2_X) >> 3;
    wire [2:0] s2_row = (y - SCORES_Y)  >> 3;

    // returns drawing information, which can then be accessed by the column value from above
    function [4:0] digit_row;
        input [3:0] d;
        input [2:0] r;
        begin
            case ({d, r})
                // 0
                7'h00: digit_row = 5'b01110;
                7'h01: digit_row = 5'b10001;
                7'h02: digit_row = 5'b10001;
                7'h03: digit_row = 5'b10001;
                7'h04: digit_row = 5'b10001;
                7'h05: digit_row = 5'b10001;
                7'h06: digit_row = 5'b01110;
                // 1
                7'h08: digit_row = 5'b00100;
                7'h09: digit_row = 5'b01100;
                7'h0A: digit_row = 5'b00100;
                7'h0B: digit_row = 5'b00100;
                7'h0C: digit_row = 5'b00100;
                7'h0D: digit_row = 5'b00100;
                7'h0E: digit_row = 5'b01110;
                // 2
                7'h10: digit_row = 5'b01110;
                7'h11: digit_row = 5'b10001;
                7'h12: digit_row = 5'b00001;
                7'h13: digit_row = 5'b00110;
                7'h14: digit_row = 5'b01000;
                7'h15: digit_row = 5'b10000;
                7'h16: digit_row = 5'b11111;
                // 3
                7'h18: digit_row = 5'b11110;
                7'h19: digit_row = 5'b00001;
                7'h1A: digit_row = 5'b00001;
                7'h1B: digit_row = 5'b01110;
                7'h1C: digit_row = 5'b00001;
                7'h1D: digit_row = 5'b00001;
                7'h1E: digit_row = 5'b11110;
                // 4
                7'h20: digit_row = 5'b00010;
                7'h21: digit_row = 5'b00110;
                7'h22: digit_row = 5'b01010;
                7'h23: digit_row = 5'b10010;
                7'h24: digit_row = 5'b11111;
                7'h25: digit_row = 5'b00010;
                7'h26: digit_row = 5'b00010;
                // 5
                7'h28: digit_row = 5'b11111;
                7'h29: digit_row = 5'b10000;
                7'h2A: digit_row = 5'b10000;
                7'h2B: digit_row = 5'b11110;
                7'h2C: digit_row = 5'b00001;
                7'h2D: digit_row = 5'b00001;
                7'h2E: digit_row = 5'b11110;
                // 6
                7'h30: digit_row = 5'b01110;
                7'h31: digit_row = 5'b10000;
                7'h32: digit_row = 5'b10000;
                7'h33: digit_row = 5'b11110;
                7'h34: digit_row = 5'b10001;
                7'h35: digit_row = 5'b10001;
                7'h36: digit_row = 5'b01110;
                // 7
                7'h38: digit_row = 5'b11111;
                7'h39: digit_row = 5'b00001;
                7'h3A: digit_row = 5'b00010;
                7'h3B: digit_row = 5'b00100;
                7'h3C: digit_row = 5'b01000;
                7'h3D: digit_row = 5'b01000;
                7'h3E: digit_row = 5'b01000;
                // 8
                7'h40: digit_row = 5'b01110;
                7'h41: digit_row = 5'b10001;
                7'h42: digit_row = 5'b10001;
                7'h43: digit_row = 5'b01110;
                7'h44: digit_row = 5'b10001;
                7'h45: digit_row = 5'b10001;
                7'h46: digit_row = 5'b01110;
                // 9
                7'h48: digit_row = 5'b01110;
                7'h49: digit_row = 5'b10001;
                7'h4A: digit_row = 5'b10001;
                7'h4B: digit_row = 5'b01111;
                7'h4C: digit_row = 5'b00001;
                7'h4D: digit_row = 5'b00001;
                7'h4E: digit_row = 5'b01110;
                // W (10)
                7'h50: digit_row = 5'b10001;
                7'h51: digit_row = 5'b10001;
                7'h52: digit_row = 5'b10001;
                7'h53: digit_row = 5'b10101;
                7'h54: digit_row = 5'b11011;
                7'h55: digit_row = 5'b11011;
                7'h56: digit_row = 5'b01010;
                // I (11)
                7'h58: digit_row = 5'b01110;
                7'h59: digit_row = 5'b00100;
                7'h5A: digit_row = 5'b00100;
                7'h5B: digit_row = 5'b00100;
                7'h5C: digit_row = 5'b00100;
                7'h5D: digit_row = 5'b00100;
                7'h5E: digit_row = 5'b01110;
                // N (12)
                7'h60: digit_row = 5'b10001;
                7'h61: digit_row = 5'b11001;
                7'h62: digit_row = 5'b11001;
                7'h63: digit_row = 5'b10101;
                7'h64: digit_row = 5'b10011;
                7'h65: digit_row = 5'b10011;
                7'h66: digit_row = 5'b10001;
                default: digit_row = 5'b00000;
            endcase
        end
    endfunction

    wire [4:0] s1_rowbits = digit_row(score1[3:0], s1_row);
    wire [4:0] s2_rowbits = digit_row(score2[3:0], s2_row);

    wire fin_score1Pixel = in_score1 && s1_rowbits[4 - s1_col];
    wire fin_score2Pixel = in_score2 && s2_rowbits[4 - s2_col];

    VGATimingGenerator #(
		.HEIGHT(VIDEO_HEIGHT), // Use the standard VGA Values
		.WIDTH(VIDEO_WIDTH))
	Display( 
		.clk25(clk25),  	   // 25MHz Pixel Clock
		.reset(reset),		   // Reset Signal
		.screenEnd(screenEnd), // High for one cycle when between two frames
		.active(active),	   // High when drawing pixels
		.hSync(hSync),  	   // Set Generated H Signal
		.vSync(vSync),		   // Set Generated V Signal
		.x(x), 				   // X Coordinate (from left)
		.y(y)); 			   // Y Coordinate (from top)	
    
    
    // "WIN" for endscreen
    localparam WIN_Y = 84;
    localparam WIN1_W = 100, WIN1_I = 140, WIN1_N = 180;
    localparam WIN2_W = 420, WIN2_I = 460, WIN2_N = 500;

    wire p1_won = (score1 > score2);
    wire in_win_y = (y >= WIN_Y) && (y < WIN_Y + DIGIT_H);
    wire [2:0] win_row = (y - WIN_Y) >> 3;

    wire in_p1w = ~gamePlaying && p1_won && (x >= WIN1_W) && (x < WIN1_W + DIGIT_W) && in_win_y;
    wire in_p1i = ~gamePlaying && p1_won && (x >= WIN1_I) && (x < WIN1_I + DIGIT_W) && in_win_y;
    wire in_p1n = ~gamePlaying && p1_won && (x >= WIN1_N) && (x < WIN1_N + DIGIT_W) && in_win_y;
    wire in_p2w = ~gamePlaying && ~p1_won && (x >= WIN2_W) && (x < WIN2_W + DIGIT_W) && in_win_y;
    wire in_p2i = ~gamePlaying && ~p1_won && (x >= WIN2_I) && (x < WIN2_I + DIGIT_W) && in_win_y;
    wire in_p2n = ~gamePlaying && ~p1_won && (x >= WIN2_N) && (x < WIN2_N + DIGIT_W) && in_win_y;

    wire [2:0] p1w_col = (x - WIN1_W) >> 3;
    wire [2:0] p1i_col = (x - WIN1_I) >> 3;
    wire [2:0] p1n_col = (x - WIN1_N) >> 3;
    wire [2:0] p2w_col = (x - WIN2_W) >> 3;
    wire [2:0] p2i_col = (x - WIN2_I) >> 3;
    wire [2:0] p2n_col = (x - WIN2_N) >> 3;

    wire [4:0] w_rowbits = digit_row(4'hA, win_row);
    wire [4:0] i_rowbits = digit_row(4'hB, win_row);
    wire [4:0] n_rowbits = digit_row(4'hC, win_row);

    wire fin_win_pixel =
        (in_p1w && w_rowbits[4 - p1w_col]) ||
        (in_p1i && i_rowbits[4 - p1i_col]) ||
        (in_p1n && n_rowbits[4 - p1n_col]) ||
        (in_p2w && w_rowbits[4 - p2w_col]) ||
        (in_p2i && i_rowbits[4 - p2i_col]) ||
        (in_p2n && n_rowbits[4 - p2n_col]);

    wire in_beforeShape = fin_score1Pixel | fin_score2Pixel | fin_win_pixel;
    wire is_item = ((in_paddle1 | in_paddle2 | in_ball | fin_score1Pixel | fin_score2Pixel) & gamePlaying) | (~gamePlaying & in_beforeShape);

    wire[BITS_PER_COLOR-1:0] colorOut; 
    assign colorOut = active ? (is_item ? 12'hFFF: 12'h000) : 12'd0; // When not active, output black


    assign {VGA_R, VGA_G, VGA_B} = colorOut;
endmodule