// =============================================================================
// Module      : 
// Description : 
// 
//               
// =============================================================================

module CSA_64 (
    input   logic   [63:0] i_a,
    input   logic   [63:0] i_b,
    input   logic   [63:0] i_c,
    output  logic   [63:0] o_carry,
    output  logic   [63:0] o_sum
);

    genvar i;
    generate
        for (i = 0; i < 64; i++) begin
            assign o_carry[i]  = (i_a[i] & i_b[i]) | (i_a[i] & i_c[i]) | (i_b[i] & i_c[i]);
            assign o_sum[i]    = i_a[i] ^ i_b[i] ^ i_c[i];
        end
    endgenerate   
    
endmodule



module wallace (
    input i_clk,
    input   logic   [15:0][63:0]    i_pp,
    output  logic   [63:0]          o_carry,
    output  logic   [63:0]          o_sum
);
    genvar i;

    // Layer 1
    logic [4:0][63:0] l1_carry;
    logic [4:0][63:0] l1_sum;
    generate
        for (i = 0; i < 5; i++) begin : l1
            CSA_64 csa (
                .i_a (i_pp[3*i + 2]),
                .i_b (i_pp[3*i + 1]),
                .i_c (i_pp[3*i]),
                .o_carry (l1_carry[i]),
                .o_sum (l1_sum[i])
            );
        end
    endgenerate

    // Layer 2
    logic [8:0][63:0] l2_inputs;
    logic [2:0][63:0] l2_carry;
    logic [2:0][63:0] l2_sum;
    assign l2_inputs[8] = l1_sum[4]; 
    assign l2_inputs[7] = l1_carry[3] << 1;
    assign l2_inputs[6] = l1_sum[3]; 
    assign l2_inputs[5] = l1_carry[2] << 1;
    assign l2_inputs[4] = l1_sum[2]; 
    assign l2_inputs[3] = l1_carry[1] << 1;
    assign l2_inputs[2] = l1_sum[1]; 
    assign l2_inputs[1] = l1_carry[0] << 1;
    assign l2_inputs[0] = l1_sum[0];

    generate
        for (i = 0; i < 3; i++) begin : l2
            CSA_64 csa (
                .i_a (l2_inputs[3*i+2]),
                .i_b (l2_inputs[3*i+1]),
                .i_c (l2_inputs[3*i]),
                .o_carry (l2_carry[i]),
                .o_sum (l2_sum[i])
            );
        end
    endgenerate

    // Layer 3
    logic [5:0][63:0] l3_inputs;
    logic [1:0][63:0] l3_carry;
    logic [1:0][63:0] l3_sum;
    assign l3_inputs[5] = l2_carry[2] << 1;
    assign l3_inputs[4] = l2_sum[2]; 
    assign l3_inputs[3] = l2_carry[1] << 1;
    assign l3_inputs[2] = l2_sum[1]; 
    assign l3_inputs[1] = l2_carry[0] << 1;
    assign l3_inputs[0] = l2_sum[0];

    generate
        for (i = 0; i < 2; i++) begin : l3
            CSA_64 csa (
                .i_a (l3_inputs[3*i+2]),
                .i_b (l3_inputs[3*i+1]),
                .i_c (l3_inputs[3*i]),
                .o_carry (l3_carry[i]),
                .o_sum (l3_sum[i])
            );
        end
    endgenerate

    // Layer 4
    logic [5:0][63:0] l4_inputs;
    logic [1:0][63:0] l4_carry;
    logic [1:0][63:0] l4_sum;
    assign l4_inputs[5] = i_pp[15];
    assign l4_inputs[4] = l1_carry[4] << 1;
    assign l4_inputs[3] = l3_carry[1] << 1;
    assign l4_inputs[2] = l3_sum[1];
    assign l4_inputs[1] = l3_carry[0] << 1;
    assign l4_inputs[0] = l3_sum[0];

    generate
        for (i = 0; i < 2; i++) begin : l4
            CSA_64 csa (
                .i_a (l4_inputs[3*i+2]),
                .i_b (l4_inputs[3*i+1]),
                .i_c (l4_inputs[3*i]),
                .o_carry (l4_carry[i]),
                .o_sum (l4_sum[i])
            );
        end
    endgenerate

    // Layer 5
    logic [2:0][63:0] l5_inputs;
    logic [63:0] l5_carry;
    logic [63:0] l5_sum;
    assign l5_inputs[2] = l4_sum[1];
    assign l5_inputs[1] = l4_carry[0] << 1;
    assign l5_inputs[0] = l4_sum[0];

    CSA_64 csa_l5 (
        .i_a (l5_inputs[2]),
        .i_b (l5_inputs[1]),
        .i_c (l5_inputs[0]),
        .o_carry (l5_carry),
        .o_sum (l5_sum)
    );


    // Layer 6
    logic [2:0][63:0] l6_inputs;
    logic [63:0] l6_carry;
    logic [63:0] l6_sum;
    assign l6_inputs[2] = l4_carry[1] << 1;
    assign l6_inputs[1] = l5_carry << 1;
    assign l6_inputs[0] = l5_sum;

    CSA_64 csa_l6 (
        .i_a (l6_inputs[2]),
        .i_b (l6_inputs[1]),
        .i_c (l6_inputs[0]),
        .o_carry (l6_carry),
        .o_sum (l6_sum)
    );

    always_ff @(posedge i_clk) begin
        o_carry <= l6_carry;
        o_sum <= l6_sum;
    end
endmodule
