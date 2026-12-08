// Signed 32 x 32 pipeline. Inputs sampled at edge n produce a result at n+3.
module multiplier (
    input  logic               i_clk,
    input  logic signed [31:0] i_a, i_b,
    output logic signed [63:0] o_product
);
    logic signed [15:0][33:0] decoded;
    logic signed [15:0][63:0] partials;
    logic [63:0] sum, carry;

    four_radix_decode decode (
        .i_clk(i_clk), .i_multiplier(i_a), .i_multiplicand(i_b), .o_pp(decoded)
    );
    ppg align_partials (.i_clk(i_clk), .i_pp(decoded), .o_pp(partials));
    wallace reduce_partials (
        .i_clk(i_clk), .i_pp(partials), .o_sum(sum), .o_carry(carry)
    );
    kogge_stone add (
        .i_clk(i_clk), .i_a(sum), .i_b(carry << 1), .o_c(o_product)
    );
endmodule
