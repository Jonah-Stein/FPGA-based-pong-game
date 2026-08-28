module AudioController (
    input        clk,       // 100 MHz system clock
    input        reset,
    // Memory-mapped write from CPU: bit[4]=enable, bits[3:0]=note index
    input        we,
    input [31:0] ctrl_in,
    // Audio outputs
    output       audioOut,
    output       audioEn,
    output       chSel
);
    localparam SYSTEM_FREQ = 100_000_000;

    assign audioEn = 1'b1;
    assign chSel   = 1'b0;

    reg [10:0] FREQs [0:15];
    initial $readmemh("FREQs.mem", FREQs);

    reg [3:0] note_sel  = 4'd0;
    reg       audio_en  = 1'b0;

    always @(posedge clk) begin
        if (reset) begin
            note_sel <= 4'd0;
            audio_en <= 1'b0;
        end else if (we) begin
            note_sel <= ctrl_in[3:0];
            audio_en <= ctrl_in[4];
        end
    end

    wire [10:0] selectedFreq  = FREQs[note_sel];
    wire [31:0] counterLimit  = (SYSTEM_FREQ / (2 * selectedFreq)) - 1;

    reg [31:0] counter       = 32'd0;
    reg        squareWave    = 1'b0;
    reg [3:0]  note_sel_prev = 4'hF;

    always @(posedge clk) begin
        note_sel_prev <= note_sel;
        if (reset || !audio_en) begin
            counter    <= 32'd0;
            squareWave <= 1'b0;
        end else if (note_sel != note_sel_prev) begin
            counter <= 32'd0;
        end else if (counter >= counterLimit) begin
            counter    <= 32'd0;
            squareWave <= ~squareWave;
        end else begin
            counter <= counter + 1;
        end
    end

    // 50% duty cycle when tone is active, silence otherwise
    wire [9:0] duty_cycle = squareWave ? 10'd512 : 10'd0;

    PWMSerializer pwm (
        .clk(clk),
        .reset(reset),
        .duty_cycle(duty_cycle),
        .signal(audioOut)
    );

endmodule
