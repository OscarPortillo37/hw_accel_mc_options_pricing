`timescale 1ns/1ps
// Tests:
// - Reset seed and 1,024 PRNG transitions; nonzero state.
// - Synchronous midstream and held reset.
module lsfr_galois_tb;
    logic clk = 0;
    always #5 clk = ~clk;
logic reset;
    wire [31:0] value;
    logic [31:0] expected, held;
    integer i;
    lsfr_galois dut (.i_clk(clk), .i_reset(reset), .i_enable(1'b1), .o_rand(value));
    // Polynomial mask is independent of the RTL concatenation.
    function automatic [31:0] step(input [31:0] x);
        step=(x << 1) ^ (x[31] ? 32'h46000001 : 32'b0);
    endfunction
    initial begin
        reset=1;
        @(posedge clk); #1; expected=32'hACE1248B;
        if (value !== expected) $fatal(1,"Reset seed mismatch");
        @(negedge clk); reset=0;
        for(i=0;i<1024;i=i+1) begin
            expected=step(expected);
            @(posedge clk); #1;
            if(value !== expected || value === 0) $fatal(1,"PRNG cycle=%0d got=%h expected=%h",i,value,expected);
            @(negedge clk);
        end
        // Reset must have no effect between rising edges.
        held=value; reset=1; #1;
        if(value !== held) $fatal(1,"Reset acted asynchronously");
        @(posedge clk); #1;
        if(value !== 32'hACE1248B) $fatal(1,"Midstream reset failed");
        @(posedge clk); #1;
        if(value !== 32'hACE1248B) $fatal(1,"Held reset failed");
        $display("PASS lsfr_galois");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: lsfr_galois"); end
endmodule
