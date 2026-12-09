// One unsigned division at a time. Accept i_valid while !o_busy.
// Quotient is floor(sum_raw / count), retaining the payoff's original scale.
// The sum must come from count nonnegative, signed 32-bit payoffs.
module divisor #(
    parameter int PATH_COUNT_WIDTH = 16,
    parameter int SUM_WIDTH = 31 + PATH_COUNT_WIDTH,
    parameter int FRACTION_BITS = 20,
    parameter int INTERNAL_FRACTION_BITS = 30,
    parameter int ITERATIONS = 6,
    parameter int MULTIPLIER_LATENCY = 0,
    localparam int WAIT_WIDTH = (MULTIPLIER_LATENCY < 1) ? 1 : $clog2(MULTIPLIER_LATENCY + 1),
    localparam int EXTRA_BITS = INTERNAL_FRACTION_BITS - FRACTION_BITS,
    localparam int N_WIDTH = 64,
    localparam int D_WIDTH = 32,
    localparam int PRODUCT_WIDTH = 128
) (
    input logic i_clk, i_reset, i_valid,
    input logic [SUM_WIDTH-1:0] i_sum,
    input logic [PATH_COUNT_WIDTH-1:0] i_path_count,
    output logic o_busy, o_valid, o_divide_by_zero,
    output logic [SUM_WIDTH-1:0] o_quotient
);
    typedef enum logic [2:0] {IDLE, ITERATE, CHECK_PRODUCT, CORRECT} state_t;
    state_t state;
    logic [SUM_WIDTH+EXTRA_BITS-1:0] normalized_n;
    logic [N_WIDTH-1:0] numerator;
    logic [INTERNAL_FRACTION_BITS:0] normalized_d;
    logic [D_WIDTH-1:0] denominator, factor;
    logic zero_count;
    logic [SUM_WIDTH-1:0] saved_sum, candidate;
    logic [PATH_COUNT_WIDTH-1:0] saved_count;
    logic [PRODUCT_WIDTH-1:0] n_product, candidate_product;
    logic [2*D_WIDTH-1:0] d_product;
    logic [WAIT_WIDTH-1:0] wait_cycle;
    int unsigned iteration;

    normalize #(
        .PATH_COUNT_WIDTH(PATH_COUNT_WIDTH), .SUM_WIDTH(SUM_WIDTH),
        .FRACTION_BITS(FRACTION_BITS), .INTERNAL_FRACTION_BITS(INTERNAL_FRACTION_BITS)
    ) normalization (
        .i_sum(i_sum), .i_path_count(i_path_count),
        .o_numerator(normalized_n), .o_denominator(normalized_d),
        .o_divide_by_zero(zero_count)
    );

    assign o_busy = state != IDLE;
    assign factor = (D_WIDTH'(2) << INTERNAL_FRACTION_BITS) - denominator;

    // Reuse the numerator multiplier to check candidate * original count.
    // Positive values are zero-extended for the signed multipliers.
    multiplier_64 multiply_n (
        .i_clk(i_clk),
        .i_a(state == CHECK_PRODUCT ? N_WIDTH'(candidate) : numerator),
        .i_b(state == CHECK_PRODUCT ? N_WIDTH'(saved_count) : N_WIDTH'(factor)),
        .o_product(n_product)
    );
    multiplier_32 multiply_d (
        .i_clk(i_clk), .i_a(denominator), .i_b(factor), .o_product(d_product)
    );

    always_ff @(posedge i_clk) begin
        if (i_reset) begin
            state <= IDLE;
            o_valid <= 1'b0;
            o_divide_by_zero <= 1'b0;
            o_quotient <= '0;
            wait_cycle <= '0;
            iteration <= 0;
            numerator <= '0;
            denominator <= '0;
            saved_sum <= '0;
            saved_count <= '0;
            candidate <= '0;
            candidate_product <= '0;
        end else begin
            o_valid <= 1'b0;
            o_divide_by_zero <= 1'b0;
            case (state)
                IDLE: if (i_valid) begin
                    if (zero_count) begin
                        o_divide_by_zero <= 1'b1;
                    end else begin
                        saved_sum <= i_sum;
                        saved_count <= i_path_count;
                        numerator <= N_WIDTH'(normalized_n);
                        denominator <= normalized_d;
                        iteration <= 0;
                        wait_cycle <= 0;
                        state <= ITERATE;
                    end
                end
                ITERATE: begin
                    // With no multiplier registers, capture one iteration per edge.
                    if (wait_cycle == WAIT_WIDTH'(MULTIPLIER_LATENCY)) begin
                        wait_cycle <= 0;
                        numerator <= N_WIDTH'(n_product >> INTERNAL_FRACTION_BITS);
                        denominator <= D_WIDTH'(d_product >> INTERNAL_FRACTION_BITS);
                        iteration <= iteration + 1;
                        if (iteration == ITERATIONS - 1) begin
                            // Rescale the product and remove the extra precision.
                            candidate <= SUM_WIDTH'(n_product >> (INTERNAL_FRACTION_BITS + EXTRA_BITS));
                            state <= CHECK_PRODUCT;
                        end
                    end else
                        wait_cycle <= wait_cycle + 1'b1;
                end
                CHECK_PRODUCT: begin
                    if (wait_cycle == WAIT_WIDTH'(MULTIPLIER_LATENCY)) begin
                        wait_cycle <= 0;
                        candidate_product <= n_product;
                        state <= CORRECT;
                    end else
                        wait_cycle <= wait_cycle + 1'b1;
                end
                CORRECT: begin
                    // Correct rounding against the original integers.
                    if (candidate_product > PRODUCT_WIDTH'(saved_sum)) begin
                        candidate <= candidate - 1'b1;
                        candidate_product <= candidate_product - PRODUCT_WIDTH'(saved_count);
                    end else if (PRODUCT_WIDTH'(saved_sum) - candidate_product >= PRODUCT_WIDTH'(saved_count)) begin
                        candidate <= candidate + 1'b1;
                        candidate_product <= candidate_product + PRODUCT_WIDTH'(saved_count);
                    end else begin
                        o_quotient <= candidate;
                        o_valid <= 1'b1;
                        state <= IDLE;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end

    initial begin
        assert (ITERATIONS > 0 && MULTIPLIER_LATENCY == 0 && PATH_COUNT_WIDTH > 0 &&
                SUM_WIDTH == 31 + PATH_COUNT_WIDTH &&
                FRACTION_BITS >= 0 && INTERNAL_FRACTION_BITS >= FRACTION_BITS &&
                INTERNAL_FRACTION_BITS >= PATH_COUNT_WIDTH && INTERNAL_FRACTION_BITS <= 30 &&
                SUM_WIDTH + EXTRA_BITS <= 63)
            else $fatal(1, "Invalid divider iteration count or precision");
    end
endmodule
