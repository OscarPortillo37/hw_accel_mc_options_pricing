// STA wrapper: input and output registers around the combinational multiplier.
// Inputs sampled on edge n produce a registered result on edge n+1.
module multiplier_64_registered (
    input logic i_clk,
    input logic signed [63:0] i_a, i_b,
    output logic signed [127:0] o_product
);
    logic signed [63:0] a_reg, b_reg;
    logic signed [127:0] product_comb;

    always_ff @(posedge i_clk) begin
        a_reg <= i_a;
        b_reg <= i_b;
        o_product <= product_comb;
    end

    multiplier #(.WIDTH(64)) core (
        .i_clk(i_clk), .i_a(a_reg), .i_b(b_reg), .o_product(product_comb)
    );
endmodule
