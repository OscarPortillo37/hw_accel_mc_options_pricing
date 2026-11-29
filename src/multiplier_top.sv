// Signed 32x32 multiplier. A sample accepted at edge n is available
// after edge n+3. All four stages advance on every rising edge.
module multiplier_top (
    input wire i_clk, i_reset, i_valid,
    input wire signed [31:0] i_a, i_b,
    output wire signed [63:0] o_product,
    output wire o_valid
);
    wire signed [15:0][33:0] decoded;
    wire signed [15:0][63:0] partials;
    wire [63:0] sum, carry;

    four_radix_decode decode (.i_clk(i_clk), .i_multiplier(i_a),
        .i_multiplicand(i_b), .o_pp(decoded));
    ppg align_pp (.i_clk(i_clk), .i_pp(decoded), .o_pp(partials));
    wallace reduce_pp (.i_clk(i_clk), .i_pp(partials), .o_sum(sum), .o_carry(carry));
    // Wallace returns unshifted carry bits.
    kogge_stone final_add (.i_clk(i_clk), .i_a(sum), .i_b(carry << 1), .o_c(o_product));
    mul_ctrl #(.LATENCY(4)) validity (.clk(i_clk), .reset(i_reset),
        .in_valid(i_valid), .out_valid(o_valid));
endmodule
