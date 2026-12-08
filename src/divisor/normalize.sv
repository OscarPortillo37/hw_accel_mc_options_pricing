// Add guard precision to the fixed-point sum, then normalize both operands.
module normalize #(
    parameter int PATH_COUNT_WIDTH = 16,
    parameter int SUM_WIDTH = 31 + PATH_COUNT_WIDTH,
    parameter int FRACTION_BITS = 20,
    parameter int INTERNAL_FRACTION_BITS = 30,
    localparam int EXTRA_BITS = INTERNAL_FRACTION_BITS - FRACTION_BITS,
    localparam int NUMERATOR_WIDTH = SUM_WIDTH + EXTRA_BITS
) (
    input  logic [SUM_WIDTH-1:0]        i_sum,
    input  logic [PATH_COUNT_WIDTH-1:0] i_path_count,
    output logic [NUMERATOR_WIDTH-1:0] o_numerator,
    output logic [INTERNAL_FRACTION_BITS:0] o_denominator,
    output logic                       o_divide_by_zero
);
    int unsigned leading_zeros, shift;

    always_comb begin
        leading_zeros = PATH_COUNT_WIDTH;
        // The highest set bit wins, giving k = floor(log2(count)) + 1.
        for (int bit_index = 0; bit_index < PATH_COUNT_WIDTH; bit_index++) begin
            if (i_path_count[bit_index])
                leading_zeros = PATH_COUNT_WIDTH - 1 - bit_index;
        end
        shift = PATH_COUNT_WIDTH - leading_zeros;
        o_divide_by_zero = i_path_count == '0;

        // The sum already contains FRACTION_BITS; the count is an integer.
        o_numerator = (NUMERATOR_WIDTH'(i_sum) << EXTRA_BITS) >> shift;
        o_denominator = {i_path_count, {INTERNAL_FRACTION_BITS{1'b0}}} >> shift;
        if (o_divide_by_zero) begin
            o_numerator = '0;
            o_denominator = '0;
        end
    end

    // Preserve the count exactly when normalizing it.
    initial begin
        assert (FRACTION_BITS >= 0 && INTERNAL_FRACTION_BITS >= FRACTION_BITS &&
                INTERNAL_FRACTION_BITS >= PATH_COUNT_WIDTH)
            else $fatal(1, "Internal precision must cover input precision and count width");
    end
endmodule
