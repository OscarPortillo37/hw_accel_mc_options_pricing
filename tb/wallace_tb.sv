`timescale 1ns/1ps
// Tests:
// - Sum conservation across 16 inputs: sum + (carry << 1).
// - Isolated lanes, carry generation, random inputs, and clocked updates.
module wallace_tb;
    logic clk = 0;
    always #5 clk = ~clk;
logic [15:0][63:0] pp;
    wire [63:0] carry,sum;
    logic [63:0] expected,held_carry,held_sum;
    integer i,j;
    wallace dut(clk,pp,carry,sum);
    initial begin
        pp='0; @(posedge clk); #1;
        for(i=0;i<300;i=i+1) begin
            @(negedge clk); held_carry=carry; held_sum=sum;
            pp='0;
            if(i<16) pp[i]=64'h123456789abcdef0;
            else if(i==16) begin pp[0]=1; pp[1]=1; end
            else for(j=0;j<16;j=j+1) pp[j]={$random,$random};
            expected=0;
            for(j=0;j<16;j=j+1) expected=expected+pp[j];
            #1; if({carry,sum} !== {held_carry,held_sum}) $fatal(1,"Wallace changed before clock");
            @(posedge clk); #1;
            if((sum+(carry << 1)) !== expected) $fatal(1,"Wallace vector=%0d got=%h expected=%h",i,sum+(carry << 1),expected);
        end
        $display("PASS wallace");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: wallace"); end
endmodule
