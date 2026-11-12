// =============================================================================
// Module      : Partial Product Generator
// Description : Consumed 34-bit wide inputs generated from Booth, sign-extends,
// & shiftsappropriately
//               
// =============================================================================

module ppg (
    input  i_clk,
    input wire signed [33:0] i_pp0,  i_pp1,  i_pp2,  i_pp3,
    input wire signed [33:0] i_pp4,  i_pp5,  i_pp6,  i_pp7,
    input wire signed [33:0] i_pp8,  i_pp9,  i_pp10, i_pp11,
    input wire signed [33:0] i_pp12, i_pp13, i_pp14, i_pp15,

    output wire signed [63:0] o_pp0,  o_pp1,  o_pp2,  o_pp3,
    output wire signed [63:0] o_pp4,  o_pp5,  o_pp6,  o_pp7,
    output wire signed [63:0] o_pp8,  o_pp9,  o_pp10, o_pp11,
    output wire signed [63:0] o_pp12, o_pp13, o_pp14, o_pp15
);
    wire [34*16-1:0]    packed_i_pp;
    reg  [64*16-1:0]    packed_o_pp;
    assign packed_i_pp = {
        i_pp15, i_pp14, i_pp13, i_pp12,
        i_pp11, i_pp10, i_pp9,  i_pp8,
        i_pp7,  i_pp6,  i_pp5,  i_pp4,
        i_pp3,  i_pp2,  i_pp1,  i_pp0
    };
    assign {
        o_pp15, o_pp14, o_pp13, o_pp12,
        o_pp11, o_pp10, o_pp9,  o_pp8,
        o_pp7,  o_pp6,  o_pp5,  o_pp4,
        o_pp3,  o_pp2,  o_pp1,  o_pp0
    } = packed_o_pp;

    genvar i;
    generate
        for (i = 0; i < 16; i++) begin
            always @(posedge i_clk) begin
                packed_o_pp[(i+1)*64 - 1:i*64] <= {{30{packed_i_pp[(i+1)*34-1]}},packed_i_pp[(i+1)*34-1:i*34]} << (2*i);
            end
        end
    endgenerate

endmodule
