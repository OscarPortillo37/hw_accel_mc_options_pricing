// Five fixed issue slots (A..E) circulate through four multiplier stages
// and one feedback register. The fifth clock makes the old stock available
// before the same lane is issued again; no forwarding mux or tag RAM.
module path_controller (
    input logic clk, reset, launch, up, mul_valid,
    input logic [31:0] spot, strike, scaled_product,
    output logic issue, payoff_valid,
    output logic [31:0] stock, factor, payoff
);
    logic [2:0] lane;
    logic [6:0] step;
    logic [12:0] group_index;
    logic [31:0] feedback;
    logic [3:0] terminal_pipe;
    assign stock = step == 0 ? spot : feedback;
    assign factor = up ? 32'd1070080 : 32'd1028121;
    assign payoff_valid = terminal_pipe[3] && mul_valid;
    assign payoff = scaled_product > strike ? scaled_product - strike : 0;

    always_ff @(posedge clk) begin
        if (reset) begin
            issue <= 0;
            lane <= 0;
            step <= 0;
            group_index <= 0;
            terminal_pipe <= 0;
            feedback <= 0;
        end else begin
            terminal_pipe <= {terminal_pipe[2:0],issue && step == 99};
            if (mul_valid) feedback <= scaled_product;
            if (launch) begin
                lane <= 0;
                step <= 0;
                group_index <= 0;
                issue <= 1;
            end else if (issue) begin
                if (lane == 4) begin
                    lane <= 0;
                    if (step == 99) begin
                        step <= 0;
                        if (group_index == 5999) issue <= 0;
                        else group_index <= group_index + 1'b1;
                    end else step <= step + 1'b1;
                end else lane <= lane + 1'b1;
            end
        end
    end
endmodule
