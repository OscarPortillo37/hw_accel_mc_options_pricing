// =============================================================================
// Module      : 4-Bit Radix 
// Description : Reduces n potential partial products to n/2 potential partial
// products
//               
// =============================================================================

// combinational decode for one partial product
module partial_product_gen #(parameter int WIDTH = 32) (
    input logic signed [WIDTH+1:0] i_sext_multiplier,
    input logic [2:0] i_multiplicand_window,
    output logic signed [WIDTH+1:0] o_pp
);

    always_comb begin : pp_gen
        case(i_multiplicand_window)
            3'b000: begin
                o_pp = '0;         
            end
            3'b001: begin
                o_pp = i_sext_multiplier; 
            end
            3'b010: begin
                o_pp = i_sext_multiplier;
            end
            3'b011: begin
                o_pp = i_sext_multiplier * 2; 
            end
            3'b100: begin
                o_pp = i_sext_multiplier * -2; 
            end
            3'b101: begin
                o_pp = i_sext_multiplier * -1; 
            end
            3'b110: begin
                o_pp = i_sext_multiplier * -1; 
            end
            3'b111: begin
                o_pp = '0;         
            end
        endcase    
    end 

endmodule

// One partial product decode per overlapping 3-bit Booth window.
module four_radix_decode #(parameter int WIDTH = 32, parameter bit REGISTER_OUTPUT = 1) (
    input   logic           i_clk,
    input   logic signed    [WIDTH-1:0] i_multiplier, i_multiplicand,
    output  logic signed    [WIDTH/2-1:0][WIDTH+1:0] o_pp
);
    logic [WIDTH:0] multiplicand_modified;
    logic signed [WIDTH+1:0] sext_multiplier;
    logic [WIDTH/2-1:0][WIDTH+1:0] pp_comb;

    assign multiplicand_modified = {i_multiplicand, 1'b0};
    assign sext_multiplier = {{2{i_multiplier[WIDTH-1]}}, i_multiplier};

    genvar i;
    generate
        for (i = 0; i < WIDTH/2; i++) begin
            partial_product_gen #(.WIDTH(WIDTH)) u_ppg (
                .i_sext_multiplier (sext_multiplier),
                .i_multiplicand_window (multiplicand_modified[2*(i+1):2*i]),
                .o_pp (pp_comb[i])
            );
        end
    endgenerate

    if (REGISTER_OUTPUT) begin
        always_ff @(posedge i_clk) o_pp <= pp_comb;
    end else begin
        assign o_pp = pp_comb;
    end

endmodule


