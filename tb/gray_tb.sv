`timescale 1ns/1ps
// Tests:
// - All eight input combinations for group generate.
module gray_tb;
    logic gh,ph,gl,g;
    gray dut(gh,ph,gl,g);
    integer i;
    initial begin
        for (i=0;i<8;i=i+1) begin
            {gh,ph,gl}=i; #1;
            if (g !== (gh | (ph & gl))) $fatal(1, "gray inputs=%b",{gh,ph,gl});
        end
        $display("PASS gray");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: gray"); end
endmodule
