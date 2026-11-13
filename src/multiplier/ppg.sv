// =============================================================================
// Module      : Partial Product Generator
// Description : Consumed 34-bit wide inputs generated from Booth, sign-extends,
// & shiftsappropriately
//               
// =============================================================================

module ppg (
    input  logic    i_clk,
    input  logic    [15:0][32:0] i_pp,
    output logic    [15:0][63:0] o_pp
);

    genvar i;
    generate
        for (i = 0; i < 16; i++) begin
            always @(posedge i_clk) begin
                o_pp[i] <= {i_pp[i] << (2*i)};
            end
        end
    endgenerate

endmodule
