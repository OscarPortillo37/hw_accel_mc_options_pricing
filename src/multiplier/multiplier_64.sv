module multiplier_64 (
    input logic i_clk,
    input logic signed [63:0] i_a, i_b,
    output logic signed [127:0] o_product
);
    multiplier #(.WIDTH(64)) core (.*);
endmodule
