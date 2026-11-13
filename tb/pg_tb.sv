`timescale 1ns/1ps
// Tests:
// - All four input combinations for propagate and generate.
module pg_tb;
    logic a,b,p,g;
    pg dut(a,b,p,g);
    integer i;
    initial begin
        for (i=0;i<4;i=i+1) begin
            {a,b}=i; #1;
            if ({p,g} !== {a ^ b,a & b}) $fatal(1, "pg a=%b b=%b",a,b);
        end
        $display("PASS pg");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: pg"); end
endmodule
