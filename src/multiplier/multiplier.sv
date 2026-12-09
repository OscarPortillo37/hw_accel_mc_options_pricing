// Six-stage signed pipeline. Inputs sampled at edge n produce a result at n+5.
module multiplier #(parameter int WIDTH = 32) (
    input  logic               i_clk,
    input  logic signed [WIDTH-1:0] i_a, i_b,
    output logic signed [2*WIDTH-1:0] o_product
);
    logic signed [WIDTH/2-1:0][WIDTH+1:0] decoded;
    logic signed [WIDTH/2-1:0][2*WIDTH-1:0] partials;
    logic [2*WIDTH-1:0] sum, carry;

    four_radix_decode #(.WIDTH(WIDTH)) decode (
        .i_clk(i_clk), .i_multiplier(i_a), .i_multiplicand(i_b), .o_pp(decoded)
    );
    ppg #(.WIDTH(WIDTH)) align_partials (.i_clk(i_clk), .i_pp(decoded), .o_pp(partials));
    wallace #(.WIDTH(WIDTH)) reduce_partials (
        .i_clk(i_clk), .i_pp(partials), .o_sum(sum), .o_carry(carry)
    );
    kogge_stone #(.WIDTH(2*WIDTH), .PIPELINE(1)) add (
        .i_clk(i_clk), .i_a(sum), .i_b(carry << 1), .o_c(o_product)
    );
endmodule
