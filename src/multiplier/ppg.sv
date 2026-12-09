// =============================================================================
// Module      : Partial Product Generator
// Description : Consumed 34-bit wide inputs generated from Booth, sign-extends,
// & shifts appropriately
//               
// =============================================================================

module ppg #(parameter int WIDTH = 32, parameter bit REGISTER_OUTPUT = 1) (
    input  logic i_clk,
    input  logic signed     [WIDTH/2-1:0][WIDTH+1:0] i_pp,
    output logic signed     [WIDTH/2-1:0][2*WIDTH-1:0] o_pp
);

    genvar i;
    generate
        for (i = 0; i < WIDTH/2; i++) begin
            if (REGISTER_OUTPUT) begin
                always_ff @(posedge i_clk) begin
                    o_pp[i] <= {{(WIDTH-2){i_pp[i][WIDTH+1]}}, i_pp[i]} << (2*i);
                end
            end else begin
                assign o_pp[i] = {{(WIDTH-2){i_pp[i][WIDTH+1]}}, i_pp[i]} << (2*i);
            end
        end
    endgenerate

endmodule
