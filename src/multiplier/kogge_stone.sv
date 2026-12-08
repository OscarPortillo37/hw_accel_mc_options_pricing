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
    parameter int WIDTH = 64
) (
    input   logic i_clk,
    input   logic [WIDTH-1:0] i_a,
    input   logic [WIDTH-1:0] i_b,
    output  logic [WIDTH-1:0] o_c
);
    localparam int LEVELS = $clog2(WIDTH);
    genvar i, j;

    // Propagates + Generates
    logic [LEVELS:0][WIDTH-1:0] p,g;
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
            for (j = 0; j < WIDTH; j++) begin : cells
                if (j < 2**(i-1)) begin     // pass-thru (<2^n)
                    assign p[i][j] = p[i-1][j];
                    assign g[i][j] = g[i-1][j];
                end
                else if (j < 2**i) begin   // gray (<2*2^n)
                    gray gray(
                        .i_g_h(g[i-1][j]),
                        .i_p_h(p[i-1][j]),
                        .i_g_l(g[i-1][j-(2**(i-1))]),
                        .o_g(g[i][j])
                    );
                end
                else begin                  // black (2*2^n <= j <= N)
                    black black(
                        .i_g_h(g[i-1][j]),
                        .i_p_h(p[i-1][j]),
                        .i_g_l(g[i-1][j-(2**(i-1))]),
                        .i_p_l(p[i-1][j-(2**(i-1))]),
                        .o_g(g[i][j]),
                        .o_p(p[i][j])
                    ); 
                end
            end
        end
    endgenerate

    // XOR'ing
    logic [WIDTH-1:0] sum;
    generate
        for (i = 0; i < WIDTH; i++) begin
            if (i == 0) begin
                assign sum[i] = p[0][i];
            end
            else begin
                assign sum[i] = p[0][i] ^ g[LEVELS][i-1];
            end
            
        end
    endgenerate

    always_ff @(posedge i_clk) begin
        o_c <= sum;
    end
endmodule
