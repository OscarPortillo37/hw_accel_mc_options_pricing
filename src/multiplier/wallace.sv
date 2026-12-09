// =============================================================================
// Module      : 
// Description : 
// 
//               
// =============================================================================

// Default width preserves existing users of CSA_64.
module CSA_64 #(parameter int WIDTH = 64) (
    input   logic   [WIDTH-1:0] i_a,
    input   logic   [WIDTH-1:0] i_b,
    input   logic   [WIDTH-1:0] i_c,
    output  logic   [WIDTH-1:0] o_carry,
    output  logic   [WIDTH-1:0] o_sum
);

    genvar i;
    generate
        for (i = 0; i < WIDTH; i++) begin
            assign o_carry[i]  = (i_a[i] & i_b[i]) | (i_a[i] & i_c[i]) | (i_b[i] & i_c[i]);
            assign o_sum[i]    = i_a[i] ^ i_b[i] ^ i_c[i];
        end
    endgenerate   
    
endmodule

// Keep the original 16-input reduction tree for each group of Booth products.
module wallace #(parameter int WIDTH = 32, parameter bit PIPELINE = 1) (
    input logic i_clk,
    input logic [WIDTH/2-1:0][2*WIDTH-1:0] i_pp,
    output logic [2*WIDTH-1:0] o_carry, o_sum
);
    logic [2*WIDTH-1:0] sum, carry, low_sum, low_carry;
    wallace_16 #(.WIDTH(2*WIDTH), .PIPELINE(PIPELINE)) low (
        .i_clk(i_clk), .i_pp(i_pp[15:0]), .o_sum(low_sum), .o_carry(low_carry)
    );
    if (WIDTH == 64) begin : wide
        logic [127:0] high_sum, high_carry, merge_sum, merge_carry;
        wallace_16 #(.WIDTH(128), .PIPELINE(PIPELINE)) high (
            .i_clk(i_clk), .i_pp(i_pp[31:16]), .o_sum(high_sum), .o_carry(high_carry)
        );
        CSA_64 #(.WIDTH(128)) merge_first (
            .i_a(low_sum), .i_b(low_carry << 1), .i_c(high_sum),
            .o_sum(merge_sum), .o_carry(merge_carry)
        );
        CSA_64 #(.WIDTH(128)) merge_last (
            .i_a(merge_sum), .i_b(merge_carry << 1), .i_c(high_carry << 1),
            .o_sum(sum), .o_carry(carry)
        );
    end else begin : narrow
        assign sum = low_sum;
        assign carry = low_carry;
    end
    if (PIPELINE) begin
        always_ff @(posedge i_clk) begin
            o_sum <= sum;
            o_carry <= carry;
        end
    end else begin
        assign o_sum = sum;
        assign o_carry = carry;
    end
    // synopsys translate_off
    initial assert (WIDTH == 32 || WIDTH == 64)
        else $fatal(1, "Supported multiplier widths are 32 and 64");
    // synopsys translate_on
endmodule



module wallace_16 #(parameter int WIDTH = 64, parameter bit PIPELINE = 1) (
    input   logic                      i_clk,
    input   logic   [15:0][WIDTH-1:0]    i_pp,
    output  logic   [WIDTH-1:0]          o_carry,
    output  logic   [WIDTH-1:0]          o_sum
);
    genvar i;

    // Layer 1
    logic [4:0][WIDTH-1:0] l1_carry;
    logic [4:0][WIDTH-1:0] l1_sum;
    generate
        for (i = 0; i < 5; i++) begin : l1
            CSA_64 #(.WIDTH(WIDTH)) csa (
                .i_a (i_pp[3*i + 2]),
                .i_b (i_pp[3*i + 1]),
                .i_c (i_pp[3*i]),
                .o_carry (l1_carry[i]),
                .o_sum (l1_sum[i])
            );
        end
    endgenerate

    // Layer 2
    logic [8:0][WIDTH-1:0] l2_inputs;
    logic [2:0][WIDTH-1:0] l2_carry;
    logic [2:0][WIDTH-1:0] l2_sum;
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
            CSA_64 #(.WIDTH(WIDTH)) csa (
                .i_a (l2_inputs[3*i+2]),
                .i_b (l2_inputs[3*i+1]),
                .i_c (l2_inputs[3*i]),
                .o_carry (l2_carry[i]),
                .o_sum (l2_sum[i])
            );
        end
    endgenerate

    // Layer 3
    logic [5:0][WIDTH-1:0] l3_inputs;
    logic [1:0][WIDTH-1:0] l3_carry;
    logic [1:0][WIDTH-1:0] l3_sum;
    assign l3_inputs[5] = l2_carry[2] << 1;
    assign l3_inputs[4] = l2_sum[2]; 
    assign l3_inputs[3] = l2_carry[1] << 1;
    assign l3_inputs[2] = l2_sum[1]; 
    assign l3_inputs[1] = l2_carry[0] << 1;
    assign l3_inputs[0] = l2_sum[0];

    generate
        for (i = 0; i < 2; i++) begin : l3
            CSA_64 #(.WIDTH(WIDTH)) csa (
                .i_a (l3_inputs[3*i+2]),
                .i_b (l3_inputs[3*i+1]),
                .i_c (l3_inputs[3*i]),
                .o_carry (l3_carry[i]),
                .o_sum (l3_sum[i])
            );
        end
    endgenerate

    // Layer 4
    logic [5:0][WIDTH-1:0] l4_inputs;
    logic [1:0][WIDTH-1:0] l4_carry;
    logic [1:0][WIDTH-1:0] l4_sum;
    // Optional register boundary includes both bypass paths.
    // PIPELINE=0 connects all six reduction layers combinationally.
    if (PIPELINE) begin
        always_ff @(posedge i_clk) begin
            l4_inputs[5] <= i_pp[15];
            l4_inputs[4] <= l1_carry[4] << 1;
            l4_inputs[3] <= l3_carry[1] << 1;
            l4_inputs[2] <= l3_sum[1];
            l4_inputs[1] <= l3_carry[0] << 1;
            l4_inputs[0] <= l3_sum[0];
        end
    end else begin
        always_comb begin
            l4_inputs[5] = i_pp[15];
            l4_inputs[4] = l1_carry[4] << 1;
            l4_inputs[3] = l3_carry[1] << 1;
            l4_inputs[2] = l3_sum[1];
            l4_inputs[1] = l3_carry[0] << 1;
            l4_inputs[0] = l3_sum[0];
        end
    end

    generate
        for (i = 0; i < 2; i++) begin : l4
            CSA_64 #(.WIDTH(WIDTH)) csa (
                .i_a (l4_inputs[3*i+2]),
                .i_b (l4_inputs[3*i+1]),
                .i_c (l4_inputs[3*i]),
                .o_carry (l4_carry[i]),
                .o_sum (l4_sum[i])
            );
        end
    endgenerate

    // Layer 5
    logic [2:0][WIDTH-1:0] l5_inputs;
    logic [WIDTH-1:0] l5_carry;
    logic [WIDTH-1:0] l5_sum;
    assign l5_inputs[2] = l4_sum[1];
    assign l5_inputs[1] = l4_carry[0] << 1;
    assign l5_inputs[0] = l4_sum[0];

    CSA_64 #(.WIDTH(WIDTH)) csa_l5 (
        .i_a (l5_inputs[2]),
        .i_b (l5_inputs[1]),
        .i_c (l5_inputs[0]),
        .o_carry (l5_carry),
        .o_sum (l5_sum)
    );


    // Layer 6
    logic [2:0][WIDTH-1:0] l6_inputs;
    logic [WIDTH-1:0] l6_carry;
    logic [WIDTH-1:0] l6_sum;
    assign l6_inputs[2] = l4_carry[1] << 1;
    assign l6_inputs[1] = l5_carry << 1;
    assign l6_inputs[0] = l5_sum;

    CSA_64 #(.WIDTH(WIDTH)) csa_l6 (
        .i_a (l6_inputs[2]),
        .i_b (l6_inputs[1]),
        .i_c (l6_inputs[0]),
        .o_carry (l6_carry),
        .o_sum (l6_sum)
    );

    assign o_carry = l6_carry;
    assign o_sum = l6_sum;
endmodule
