// Reset before each batch and hold configuration steady through o_price_valid.
// Inputs and outputs use 20 fractional bits; path count is a positive integer.
module mc_options_accel #(
    parameter int PATH_COUNT_WIDTH = 16,
    parameter int DIVISOR_ITERATIONS = 6,
    parameter int DIVISOR_FRACTION_BITS = 30,
    localparam int SUM_WIDTH = 31 + PATH_COUNT_WIDTH
) (
    input  logic               i_clk,
    input  logic               i_reset,
    input  logic               i_path_valid,
    input  logic signed [31:0] i_start_stock,
    input  logic signed [31:0] i_up_factor,
    input  logic signed [31:0] i_down_factor,
    input  logic [PATH_COUNT_WIDTH-1:0] i_path_count,
    input  logic signed [31:0] i_strike,
    input  logic signed [31:0] i_discount_factor,
    output logic               o_accept_path,
    output logic               o_final_stock_valid,
    output logic signed [31:0] o_final_stock,
    output logic               o_price_valid,
    output logic signed [31:0] o_price
);
    localparam int MULTIPLIER_LATENCY = 0;
    logic issue_valid;
    logic [31:0] random_bits;
    logic signed [31:0] issue_stock, factor, updated_stock;
    logic signed [63:0] product;
    wire product_valid = issue_valid;
    logic [PATH_COUNT_WIDTH-1:0] accepted_paths;
    logic [SUM_WIDTH-1:0] payoff_sum, average;
    logic payoff_sum_valid, average_valid;
    logic signed [63:0] discounted_product;

    assign factor = random_bits[0] ? i_up_factor : i_down_factor;
    // Each rescaled product is assumed to fit in 31 nonnegative bits.
    assign updated_stock = {1'b0, product[50:20]};

    // Products settle combinationally and are captured at the next clock edge.
    always_ff @(posedge i_clk) begin
        if (i_reset) begin
            accepted_paths <= '0;
            o_price_valid <= 1'b0;
            o_price <= '0;
        end else begin
            if (o_accept_path)
                accepted_paths <= accepted_paths + 1'b1;
            o_price_valid <= average_valid;
            if (average_valid)
                o_price <= {1'b0, discounted_product[50:20]};
        end
    end

    scoreboard #(.LANES(MULTIPLIER_LATENCY+1)) paths (
        .i_clk(i_clk), .i_reset(i_reset),
        .i_path_valid(i_path_valid && accepted_paths < i_path_count),
        .i_start_stock(i_start_stock),
        .i_writeback_valid(product_valid),
        .i_writeback_stock(updated_stock),
        .o_accept_path(o_accept_path), .o_issue_valid(issue_valid),
        .o_issue_stock(issue_stock),
        .o_final_stock_valid(o_final_stock_valid), .o_final_stock(o_final_stock)
    );

    lsfr_galois rng (
        .i_clk(i_clk), .i_reset(i_reset), .i_enable(issue_valid), .o_rand(random_bits)
    );

    multiplier stock_update (
        .i_clk(i_clk), .i_a(issue_stock), .i_b(factor), .o_product(product)
    );

    payoff_accumulator #(.PATH_COUNT_WIDTH(PATH_COUNT_WIDTH)) payoffs (
        .i_clk(i_clk), .i_reset(i_reset),
        .i_path_count(i_path_count), .i_strike(i_strike),
        .i_final_stock_valid(o_final_stock_valid), .i_final_stock(o_final_stock),
        .o_payoff_sum(payoff_sum), .o_payoff_sum_valid(payoff_sum_valid)
    );

    divisor #(
        .PATH_COUNT_WIDTH(PATH_COUNT_WIDTH), .ITERATIONS(DIVISOR_ITERATIONS),
        .INTERNAL_FRACTION_BITS(DIVISOR_FRACTION_BITS),
        .MULTIPLIER_LATENCY(MULTIPLIER_LATENCY)
    ) average_payoff (
        .i_clk(i_clk), .i_reset(i_reset), .i_valid(payoff_sum_valid),
        .i_sum(payoff_sum), .i_path_count(i_path_count),
        .o_busy(), .o_valid(average_valid), .o_divide_by_zero(),
        .o_quotient(average)
    );

    // The average fits the original nonnegative signed 32-bit payoff format.
    multiplier_32 discount (
        .i_clk(i_clk), .i_a({1'b0, average[30:0]}),
        .i_b(i_discount_factor), .o_product(discounted_product)
    );
endmodule
