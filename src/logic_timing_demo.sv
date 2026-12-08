// Inputs sampled at edge n produce the corresponding output after edge n+1.
module logic_timing_demo (
    input  logic i_clk,
    input  logic i_a, i_b, i_c,
    output logic o_y
);
    logic a_reg, b_reg, c_reg;
    logic and_result;

    assign and_result = a_reg & b_reg;

    always_ff @(posedge i_clk) begin
        a_reg <= i_a;
        b_reg <= i_b;
        c_reg <= i_c;
        o_y <= and_result | c_reg;
    end
endmodule
