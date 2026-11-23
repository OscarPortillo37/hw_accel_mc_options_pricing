`timescale 1ns/1ps
module check_pipe #(parameter integer L=4)(input logic clk, output bit done);
    logic reset, in_valid;
    wire out_valid;
    logic signed [15:0] a,b;
    logic signed [31:0] product [0:L-1];
    mul_ctrl #(.LATENCY(L)) dut(clk,reset,in_valid,out_valid);
    // Substitute for Oscar's datapath: a signed product with L registered stages.
    always @(posedge clk) begin
        product[0] <= a*b;
        for (int i=1;i<L;i++) product[i] <= product[i-1];
    end
    // Independent scoreboard indexed by the edge where each result is due.
    bit due[0:79];
    int expected[0:79];
    int checked;
    initial begin
        for (int n=0;n<64;n++) begin
            @(negedge clk);
            reset = n==0 || n==19 || n==20;
            in_valid = n<54 && (n<25 || n%3!=1);
            a = 16'(3*n-80);
            b = 16'(23-2*n);
            @(posedge clk);
            if (reset)
                for (int k=n;k<80;k++) due[k]=0;
            else if (in_valid) begin
                due[n+L-1]=1;
                expected[n+L-1]=int'(a)*int'(b);
            end
            #1;
            if (out_valid !== due[n]) $fatal(1,"valid mismatch L=%0d edge=%0d",L,n);
            if (out_valid) begin
                if (product[L-1] !== expected[n]) $fatal(1,"product mismatch at %0d",n);
                checked++;
            end
        end
        $display("PASS latency=%0d checked_products=%0d",L,checked);
        done=1;
    end
endmodule
module tb;
    bit clk;
    always #5 clk=~clk;
    wire a,b,c;
    check_pipe #(1) one(clk,a);
    check_pipe #(4) four(clk,b);
    check_pipe #(6) six(clk,c);
    initial begin wait(a && b && c); $display("ALL PASS"); $finish; end
    initial begin #1000; $fatal(1,"timeout"); end
endmodule
