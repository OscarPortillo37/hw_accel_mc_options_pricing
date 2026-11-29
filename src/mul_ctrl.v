`timescale 1ns/1ps
// LATENCY >= 1. Both pipelines advance on every rising edge.
// out_valid is in_valid delayed by exactly LATENCY clock cycles.
// Synchronous, active-high reset clears all in-flight valids.
module mul_ctrl #(parameter integer LATENCY = 4)(
    input wire clk, reset, in_valid,
    output wire out_valid
);
    reg [LATENCY-1:0] valid_pipe;
    always @(posedge clk) begin
        if (reset)
            valid_pipe <= {LATENCY{1'b0}};
        else
            // in_valid is zero-extended to LATENCY bits; legal for LATENCY == 1
            valid_pipe <= (valid_pipe << 1) | in_valid;
    end
    assign out_valid = valid_pipe[LATENCY-1];
endmodule
