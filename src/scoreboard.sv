module scoreboard (
    input  logic               i_clk,
    input  logic               i_reset,
    input  logic               i_path_valid,
    input  logic signed [31:0] i_start_stock,
    input  logic               i_writeback_valid,
    input  logic signed [31:0] i_writeback_stock,
    output logic               o_accept_path,
    output logic               o_issue_valid,
    output logic signed [31:0] o_issue_stock,
    output logic               o_final_stock_valid,
    output logic signed [31:0] o_final_stock
);
    localparam int LANES = 5;
    typedef struct packed {
        logic               active;
        logic        [6:0]  step;   // Completed updates
        logic signed [31:0] stock;
    } lane_t;
    lane_t scoreboard [LANES-1:0];
    logic [2:0] issue_ptr, writeback_ptr;
    logic writeback_valid;

    // A product issued at edge n writes back at n+4, one slot before reissue.
    assign writeback_ptr = issue_ptr == 3'd4 ? 3'd0 : issue_ptr + 3'd1;
    assign o_accept_path = !i_reset && i_path_valid && !scoreboard[issue_ptr].active;
    assign o_issue_valid = !i_reset && (scoreboard[issue_ptr].active || i_path_valid);
    assign o_issue_stock = scoreboard[issue_ptr].active ? scoreboard[issue_ptr].stock : i_start_stock;

    // Feed back the rescaled product and issue valid sampled four edges earlier.
    assign writeback_valid = !i_reset && i_writeback_valid && scoreboard[writeback_ptr].active;
    assign o_final_stock_valid = writeback_valid && scoreboard[writeback_ptr].step == 7'd99;
    assign o_final_stock = i_writeback_stock;

    always_ff @(posedge i_clk) begin
        if (i_reset) begin
            issue_ptr <= '0;
            for (int i = 0; i < LANES; i++) begin
                scoreboard[i] <= '0;
            end
        end else begin
            issue_ptr <= writeback_ptr;
            if (o_accept_path) begin
                scoreboard[issue_ptr] <= '{active: 1'b1, step: 7'd0, stock: i_start_stock};
            end
            if (writeback_valid) begin
                scoreboard[writeback_ptr] <= '{
                    active: !o_final_stock_valid,
                    step: scoreboard[writeback_ptr].step + 7'd1,
                    stock: i_writeback_stock
                };
            end
        end
    end
endmodule
