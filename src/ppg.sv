// =============================================================================
// Module      : Partial Product Generator
// Description : Consumed 34-bit wide inputs generated from Booth, sign-extends,
// & shifts appropriately
//               
// =============================================================================

module ppg (
    input  logic i_clk,
    input  logic signed     [15:0][33:0] i_pp,
    output logic signed     [15:0][63:0] o_pp
);

    genvar i;
    generate
        for (i = 0; i < 16; i++) begin
            always_ff @(posedge i_clk) begin
                o_pp[i] <= {{30{i_pp[i][33]}}, i_pp[i]} << (2*i);
            end
        end
    endgenerate

endmodule
