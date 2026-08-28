module addorsub(first_num, second_num, sub, res);
    //32nd bit is bonus bit
    input [32:0] first_num;
    input [31:0]second_num;
    input sub;
    output [32:0] res;

    wire cout;

    wire [31:0] chosen_second, negated_second;
    assign negated_second = ~second_num;
    assign chosen_second = sub ? negated_second: second_num;

    double_layer_lookahead adder(.Cin(sub), .A(first_num[31:0]), .B(chosen_second), .Cout(cout), .S(res[31:0]));
    // Calculating the bonus bit
    xor bonus(res[32], cout, first_num[32], chosen_second[31]);
endmodule