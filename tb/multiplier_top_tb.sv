`timescale 1ns/1ps
module multiplier_top_tb;
    bit clk;
    logic reset, valid;
    logic signed [31:0] a,b;
    wire signed [63:0] product;
    wire out_valid;
    bit due[0:1031];
    logic signed [63:0] expected[0:1031];
    int checked;
    always #5 clk = ~clk;
    multiplier_top dut (.i_clk(clk), .i_reset(reset), .i_valid(valid),
        .i_a(a), .i_b(b), .o_product(product), .o_valid(out_valid));
    initial begin
        for (int n=0;n<1028;n++) begin
            @(negedge clk);
            reset = n==0 || n==20;
            valid = n<1024 && (n<24 || n%7!=0);
            a=$random; b=$random;
            case(n)
                1: begin a=-3; b=7; end
                2: begin a=32'sh80000000; b=-1; end
                3: begin a=32'sh80000000; b=a; end
                4: begin a=32'sh7fffffff; b=a; end
                5: a=0;
            endcase
            @(posedge clk);
            if (reset)
                for (int k=n;k<=n+3;k++) due[k]=0;
            else if (valid) begin
                due[n+3]=1;
                expected[n+3]=a*b;
            end
            #1;
            if (out_valid !== due[n]) $fatal(1,"valid mismatch on edge %0d",n);
            if (out_valid) begin
                if (product !== expected[n])
                    $fatal(1,"edge %0d expected %h got %h",n,expected[n],product);
                checked++;
            end
        end
        $display("PASS multiplier_top: %0d products, 1028 edges",checked);
        $finish;
    end
endmodule
