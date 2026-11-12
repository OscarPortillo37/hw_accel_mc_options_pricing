/*
four radix decoder of 32 bit multiplicand
inputs: two 32 bit signed inputs (multiplier and multiplicand)
outputs: sixteen 34 bit ONES-COMPLEMENT signed outputs, 33 bit value, 1 bit sign (integer multiples of the multiplicand as described below)

using a 3 bit sliding window every two bits:

Window (\(Q_{2i+1}, Q_{2i}, Q_{2i-1}\))	Recoded Multiple	Operation
000                                     0	                Add 0
001	                                    +M	                Add multiplicand
010                                 	+M	                Add multiplicand
011                                 	+2M	                Add 2 × multiplicand (left shift M by 1)
100                                 	-2M	                Subtract 2 × multiplicand (two's complement of 2M)
101                                 	-M	                Subtract multiplicand (two's complement of M)
110                                 	-M	                Subtract multiplicand (two's complement of M)
111                                 	0	                Add 0

*/

// combinational decode for one partial product
module partial_product_gen (
    input logic signed [31:0] multiplier, 
    input logic [2:0] multiplicand_window,
    output logic [32:0] partial_product,
    output logic sign
);

    wire [32:0] base_x1, base_x2

    always_comb begin : pp_gen
        case(multiplicand_window)
            3'b000: begin
                partial_product = 32'h0000;         
                sign = 0;
            end
            3'b001: begin
                partial_product = base_x1; 
                sign = 0;
            end
            3'b010: begin
                partial_product = base_x1; 
                sign = 0;
            end
            3'b011: begin
                partial_product = base_x2; 
                sign = 0;
            end
            3'b100: begin
                partial_product = base_x2; 
                sign = 1;
            end
            3'b101: begin
                partial_product = base_x1; 
                sign = 1;
            end
            3'b110: begin
                partial_product = base_x1; 
                sign = 1;
            end
            3'b111: begin
                partial_product = 32'h0000;         
                sign = 0;
            end
        endcase    
    end 

endmodule

// instantiation of sixteen partial product decodes, each of which represents one of the 3 bit windows across the multiplicand 
module four_radix_decode (

    input logic [31:0] multiplier, multiplicand,
    output logic [15:0][32:0] partial_products,
    output logic [15:0] sign

);

    logic [15:0][3:0] partial_product_recode;
    
    genvar i;
    generate
        for (i = 0; i < 16; i++) begin
            assign partial_product_recode[i] = {multiplicand[(2 * i) + 2], multiplicand[(2 * i) + 1], multiplicand[2 * i]};
            
            partial_product_gen u_ppg (
                .multiplier (multiplier),
                .multiplicand_window (partial_product_recode[i]),
                .partial_product (partial_products[i]),
                .sign (sign[i])
            );
        end
    endgenerate
endmodule


