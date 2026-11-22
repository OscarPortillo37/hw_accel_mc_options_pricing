`timescale 1ns/1ps
// LATENCY >= 1. Both pipelines advance on every rising edge.
module mul_ctrl #(parameter integer LATENCY = 4)(
    input wire clk, reset, in_valid,
    output wire out_valid
);
    reg [LATENCY-1:0] valid_pipe;
    always @(posedge clk) begin
        if (reset)
            valid_pipe <= {LATENCY{1'b0}};
        else
            valid_pipe <= (valid_pipe << 1) | {{(LATENCY-1){1'b0}}, in_valid};
    end
    assign out_valid = valid_pipe[LATENCY-1];
endmodule
