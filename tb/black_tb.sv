`timescale 1ns/1ps
// Tests:
// - All 16 input combinations for group generate and propagate.
module black_tb;
    logic gh,ph,gl,pl,g,p;
    black dut(gh,ph,gl,pl,g,p);
    integer i;
    initial begin
        for (i=0;i<16;i=i+1) begin
            {gh,ph,gl,pl}=i; #1;
            if ({g,p} !== {gh | (ph & gl),ph & pl}) $fatal(1, "black inputs=%b",{gh,ph,gl,pl});
        end
        $display("PASS black");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: black"); end
endmodule
