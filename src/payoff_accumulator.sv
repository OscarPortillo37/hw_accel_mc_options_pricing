module payoff_accumulator #(
    parameter int PATH_COUNT_WIDTH = 16,
    localparam int SUM_WIDTH = 31 + PATH_COUNT_WIDTH
) (
    input  logic                        i_clk,
    input  logic                        i_reset,
    input  logic [PATH_COUNT_WIDTH-1:0] i_path_count,
    input  logic signed [31:0]         i_strike,
    input  logic                       i_final_stock_valid,
    input  logic signed [31:0]         i_final_stock,
    output logic [SUM_WIDTH-1:0]       o_payoff_sum,
    output logic                       o_payoff_sum_valid
);
    logic [PATH_COUNT_WIDTH-1:0] completed, next_completed;
    logic take_payoff;
    logic [30:0] payoff;

    // Hold path count and strike fixed for the batch.
    assign take_payoff = !i_reset && i_final_stock_valid && completed < i_path_count;
    assign next_completed = completed + 1'b1;
    assign payoff = take_payoff && i_final_stock > i_strike
                  ? 31'(i_final_stock - i_strike)
                  : '0;

    // The adder's output register holds the running sum.
    kogge_stone #(.WIDTH(SUM_WIDTH)) add_payoff (
        .i_clk(i_clk),
        .i_a(i_reset ? '0 : o_payoff_sum),
        .i_b(SUM_WIDTH'(payoff)),
        .o_c(o_payoff_sum)
    );

    always_ff @(posedge i_clk) begin
        o_payoff_sum_valid <= take_payoff && next_completed == i_path_count;
        if (i_reset)
            completed <= '0;
        else if (take_payoff)
            completed <= next_completed;
    end
endmodule
