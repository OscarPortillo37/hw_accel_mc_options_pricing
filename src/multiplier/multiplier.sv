// Combinational signed multiplier: zero pipeline stages. i_clk is unused.
module multiplier #(parameter int WIDTH = 32) (
    input  logic               i_clk,
    input  logic signed [WIDTH-1:0] i_a, i_b,
    output logic signed [2*WIDTH-1:0] o_product
);
    logic signed [WIDTH/2-1:0][WIDTH+1:0] decoded;
    logic signed [WIDTH/2-1:0][2*WIDTH-1:0] partials;
    logic [2*WIDTH-1:0] sum, carry;

    four_radix_decode #(.WIDTH(WIDTH), .REGISTER_OUTPUT(0)) decode (
        .i_clk(i_clk), .i_multiplier(i_a), .i_multiplicand(i_b), .o_pp(decoded)
    );
    ppg #(.WIDTH(WIDTH), .REGISTER_OUTPUT(0)) align_partials (.i_clk(i_clk), .i_pp(decoded), .o_pp(partials));
    wallace #(.WIDTH(WIDTH), .PIPELINE(0)) reduce_partials (
        .i_clk(i_clk), .i_pp(partials), .o_sum(sum), .o_carry(carry)
    );
    kogge_stone #(.WIDTH(2*WIDTH), .PIPELINE(0), .REGISTER_OUTPUT(0)) add (
        .i_clk(i_clk), .i_a(sum), .i_b(carry << 1), .o_c(o_product)
    );
endmodule
