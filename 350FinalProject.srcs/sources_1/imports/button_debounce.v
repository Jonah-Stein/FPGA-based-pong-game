module debounce_button #(
    parameter integer COUNT_MAX = 200_000  // #ms = COUNT_MAX / Clock frequency
)(
    input clk,
    input reset,
    input btn_in,
    output reg  btn_db, // indicates button is down (whether toggled or held down) 
    output reg  btn_pressed // indicates button toggled (not held down)
);

    // 2-stage synchronizer
    reg btn_meta, btn_sync;

    // tracks whether synchronized input differs from stable debounced output
    // $clog2 gives the number of bits necessary to represent COUNT_MAX
    reg [$clog2(COUNT_MAX):0] count;

    always @(posedge clk) begin
        if (reset) begin
            btn_meta    <= 1'b0;
            btn_sync    <= 1'b0;
            btn_db      <= 1'b0;
            btn_pressed <= 1'b0;
            count       <= 0;
        end else begin
            // default: no pulse unless we detect a new press
            btn_pressed <= 1'b0;

            // synchronize raw button into clk domain
            btn_meta <= btn_in;
            btn_sync <= btn_meta;

            // if synchronized input matches debounced output, reset counter
            if (btn_sync == btn_db) begin
                count <= 0;
            end else begin
                // input is different, wait until it stays different long enough
                if (count == COUNT_MAX - 1) begin
                    btn_db <= btn_sync;
                    count <= 0;

                    // generate 1-cycle pulse only when button becomes pressed
                    if (btn_sync == 1'b1)
                        btn_pressed <= 1'b1;
                end else begin
                    count <= count + 1;
                end
            end
        end
    end

endmodule