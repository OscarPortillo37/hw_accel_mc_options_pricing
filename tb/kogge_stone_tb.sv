`timescale 1ns/1ps
// Tests:
// - Walking bits, carry chains, overflow, patterns, and random additions.
// - Clocked output updates.
module kogge_stone_tb;
    logic clk = 0;
    always #5 clk = ~clk;
logic [63:0] a,b;
    wire [63:0] sum;
    logic [63:0] expected,held;
    integer i;
    kogge_stone dut(clk,a,b,sum);
    initial begin
        a=0; b=0; @(posedge clk); #1;
        for(i=0;i<1092;i=i+1) begin
            @(negedge clk); held=sum;
            if(i<64) begin a=64'b1 << i; b=0; end
            else if(i<128) begin a=(64'b1 << (i-64))-1; b=1; end
            else if(i==128) begin a='1; b=1; end
            else if(i==129) begin a='1; b='1; end
            else if(i==130) begin a=64'haaaaaaaaaaaaaaaa; b=64'h5555555555555555; end
            else begin a={$random,$random}; b={$random,$random}; end
            expected=a+b;
            #1; if(sum !== held) $fatal(1,"Adder changed before clock");
            @(posedge clk); #1;
            if(sum !== expected) $fatal(1,"Adder a=%h b=%h got=%h expected=%h",a,b,sum,expected);
        end
        $display("PASS kogge_stone");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: kogge_stone"); end
endmodule
