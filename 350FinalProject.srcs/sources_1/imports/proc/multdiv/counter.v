module counter(clock, reset, counter_out);
    input clock, reset;
    output [4:0] counter_out;
    wire ones, twos, fours, eights, sixteens;

    tff first(ones, 1'b1, clock, reset);
    tff second(twos, ones, clock, reset);
    tff third(fours, ones & twos, clock, reset);
    tff fourth(eights, ones&twos&fours, clock, reset);
    tff fifth(sixteens, ones&twos&fours&eights, clock, reset);

    assign counter_out[0] = ones;
    assign counter_out[1] = twos;
    assign counter_out[2] = fours;
    assign counter_out[3] = eights;
    assign counter_out[4] = sixteens;
endmodule

module counter5b(clock, reset, counter_out);
    input clock, reset;
    output [5:0] counter_out;
    wire ones, twos, fours, eights, sixteens, thirtytwos;

    tff first(ones, 1'b1, clock, reset);
    tff second(twos, ones, clock, reset);
    tff third(fours, ones & twos, clock, reset);
    tff fourth(eights, ones&twos&fours, clock, reset);
    tff fifth(sixteens, ones&twos&fours&eights, clock, reset);
    tff sixth(thirtytwos, ones&twos&fours&eights&sixteens, clock, reset);

    assign counter_out[0] = ones;
    assign counter_out[1] = twos;
    assign counter_out[2] = fours;
    assign counter_out[3] = eights;
    assign counter_out[4] = sixteens;
    assign counter_out[5] = thirtytwos;
endmodule

module tff(q, t, clock, clear);
    input t, clock, clear;
    output q;

    wire out_d, dff_in;
    dffe_ref theDFF(.q(out_d), .d(dff_in), .clk(clock), .en(1'b1), .clr(clear));

    assign dff_in = (~t & out_d) | (t&~out_d);
    assign q = out_d;
endmodule