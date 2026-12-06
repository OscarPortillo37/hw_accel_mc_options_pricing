// =============================================================================
// Module      : LSFR (Linear-Shift Feedback Register) PRNG
// Description : Galois LSFR
//               
// =============================================================================

module lsfr_galois_enabled (
    input wire enable,
	input wire i_clk,
	input wire i_reset,
	output reg [31:0] o_rand
);

	always @(posedge i_clk) begin
		if (i_reset == 1'b1) begin
		    o_rand <= 32'hACE1248B;
        end
        else if (enable) begin
            // Taps: 32, 30, 26, 25
            o_rand <= {
                o_rand[30],
                o_rand[29] ^ o_rand[31],    // tap 30
                o_rand[28:26],
                o_rand[25] ^ o_rand[31],    // tap 26
                o_rand[24] ^ o_rand[31],    // tap 25
                o_rand[23:0],
                o_rand[31]                  // feedback
            };
        end
	end

endmodule

// Original free-running interface for standalone users.
module lsfr_galois(input wire i_clk, i_reset, output wire [31:0] o_rand);
    lsfr_galois_enabled rng (.enable(1'b1), .i_clk(i_clk),
        .i_reset(i_reset), .o_rand(o_rand));
endmodule
