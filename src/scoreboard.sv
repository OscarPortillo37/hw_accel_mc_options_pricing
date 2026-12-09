module scoreboard #(parameter int LANES = 1) (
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
    logic active;
    logic [6:0] step;
    logic signed [31:0] stock;
    logic writeback_valid;

    // Combinational multiplication feeds this single state register directly.
    assign o_accept_path = !i_reset && i_path_valid && !active;
    assign o_issue_valid = !i_reset && (active || i_path_valid);
    assign o_issue_stock = active ? stock : i_start_stock;
    assign writeback_valid = !i_reset && i_writeback_valid && o_issue_valid;
    assign o_final_stock_valid = writeback_valid && active && step == 7'd99;
    assign o_final_stock = i_writeback_stock;

    always_ff @(posedge i_clk) begin
        if (i_reset) begin
            active <= 0;
            step <= 0;
            stock <= 0;
        end else if (writeback_valid) begin
            active <= !o_final_stock_valid;
            step <= o_final_stock_valid ? 7'd0 : (active ? step + 7'd1 : 7'd1);
            stock <= i_writeback_stock;
        end
    end
    // synopsys translate_off
    initial assert (LANES == 1) else $fatal(1, "Combinational multiplier uses one lane");
    // synopsys translate_on
endmodule
