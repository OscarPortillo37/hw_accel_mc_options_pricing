// =============================================================================
// Module      : 4-Bit Radix 
// Description : Reduces n potential partial products to n/2 potential partial
// products
//               
// =============================================================================

// combinational decode for one partial product
module partial_product_gen (
    input logic signed [33:0] i_sext_multiplier, 
    input logic [2:0] i_multiplicand_window,
    output logic signed [33:0] o_pp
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

// instantiation of sixteen partial product decodes, each of which represents one of the 3 bit windows across the multiplicand 
module four_radix_decode (
    input   logic           i_clk,
    input   logic signed    [31:0] i_multiplier, i_multiplicand,
    output  logic signed    [15:0][33:0] o_pp
);
    logic [32:0] multiplicand_modified;
    logic signed [33:0] sext_multiplier;
    logic [15:0][33:0] pp_comb;

    assign multiplicand_modified = {i_multiplicand, 1'b0};
    assign sext_multiplier = {{2{i_multiplier[31]}}, i_multiplier};

    genvar i;
    generate
        for (i = 0; i < 16; i++) begin
            partial_product_gen u_ppg (
                .i_sext_multiplier (sext_multiplier),
                .i_multiplicand_window (multiplicand_modified[2*(i+1):2*i]),
                .o_pp (pp_comb[i])
            );
        end
    endgenerate

    always_ff @(posedge i_clk) begin
        o_pp <= pp_comb;
    end

endmodule


