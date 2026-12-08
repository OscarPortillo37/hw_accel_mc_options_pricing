module multiplier_32 (
    input logic i_clk,
    input logic signed [31:0] i_a, i_b,
    output logic signed [63:0] o_product
);
    multiplier #(.WIDTH(32)) core (.*);
endmodule
