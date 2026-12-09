// =============================================================================
// Module      : Kogge-Stone
// Description : Fast addition :0
// 
//               
// =============================================================================

module pg (
    input  logic i_a,
    input  logic i_b,
    output logic o_p,
    output logic o_g
);
    assign o_p = i_a ^ i_b;
    assign o_g = i_a & i_b;
endmodule

module gray (
    input  logic i_g_h,
    input  logic i_p_h,
    input  logic i_g_l,
    output logic o_g
);
    assign o_g = i_g_h | (i_p_h & i_g_l);
endmodule

module black (
    input  logic i_g_h,
    input  logic i_p_h,
    input  logic i_g_l,
    input  logic i_p_l,
    output logic o_g,
    output logic o_p
);
    assign o_g = i_g_h | (i_p_h & i_g_l);
    assign o_p = i_p_h & i_p_l;
endmodule


module kogge_stone #(
    parameter int WIDTH = 64,
    parameter bit PIPELINE = 0,
    parameter bit REGISTER_OUTPUT = 1
) (
    input   logic i_clk,
    input   logic [WIDTH-1:0] i_a,
    input   logic [WIDTH-1:0] i_b,
    output  logic [WIDTH-1:0] o_c
);
    localparam int LEVELS = $clog2(WIDTH);
    localparam int SPLIT = (LEVELS + 1) / 2;
    genvar i, j;

    // Propagates + Generates
    logic [LEVELS:0][WIDTH-1:0] p,g;
    logic [WIDTH-1:0] bit_p;
    generate
        if (PIPELINE) begin : delay_bit_propagates
            always_ff @(posedge i_clk) bit_p <= p[0];
        end else begin
            assign bit_p = p[0];
        end
    endgenerate
    generate
        for (i = 0; i < WIDTH; i++) begin
            pg pg(
                .i_a(i_a[i]),
                .i_b(i_b[i]),
                .o_p(p[0][i]),
                .o_g(g[0][i])
            );
        end
    endgenerate

    // Parallel Prefix Layers
    generate
        for (i = 1; i <= LEVELS; i++) begin : layers
            // Register the complete prefix boundary; delay the original XOR
            // propagates alongside it so every sum bit belongs to one input.
            wire [WIDTH-1:0] prev_p, prev_g;
            if (PIPELINE && i == SPLIT + 1) begin : boundary
                logic [WIDTH-1:0] saved_p, saved_g;
                always_ff @(posedge i_clk) begin
                    saved_p <= p[i-1];
                    saved_g <= g[i-1];
                end
                assign prev_p = saved_p;
                assign prev_g = saved_g;
            end else begin
                assign prev_p = p[i-1];
                assign prev_g = g[i-1];
            end
            for (j = 0; j < WIDTH; j++) begin : cells
                if (j < 2**(i-1)) begin     // pass-thru (<2^n)
                    assign p[i][j] = prev_p[j];
                    assign g[i][j] = prev_g[j];
                end
                else if (j < 2**i) begin   // gray (<2*2^n)
                    // Gray nodes never need their group propagate downstream.
                    assign p[i][j] = 1'b0;
                    gray gray(
                        .i_g_h(prev_g[j]),
                        .i_p_h(prev_p[j]),
                        .i_g_l(prev_g[j-(2**(i-1))]),
                        .o_g(g[i][j])
                    );
                end
                else begin                  // black (2*2^n <= j <= N)
                    black black(
                        .i_g_h(prev_g[j]),
                        .i_p_h(prev_p[j]),
                        .i_g_l(prev_g[j-(2**(i-1))]),
                        .i_p_l(prev_p[j-(2**(i-1))]),
                        .o_g(g[i][j]),
                        .o_p(p[i][j])
                    ); 
                end
            end
        end
    endgenerate

    // XOR'ing
    logic [WIDTH-1:0] sum, final_g;
    generate
        if (PIPELINE && LEVELS <= 1) begin : small_width_boundary
            always_ff @(posedge i_clk) final_g <= g[LEVELS];
        end else begin
            assign final_g = g[LEVELS];
        end
    endgenerate
    generate
        for (i = 0; i < WIDTH; i++) begin
            if (i == 0) begin
                assign sum[i] = bit_p[i];
            end
            else begin
                assign sum[i] = bit_p[i] ^ final_g[i-1];
            end
            
        end
    endgenerate

    if (REGISTER_OUTPUT) begin
        always_ff @(posedge i_clk) o_c <= sum;
    end else begin
        assign o_c = sum;
    end
endmodule
