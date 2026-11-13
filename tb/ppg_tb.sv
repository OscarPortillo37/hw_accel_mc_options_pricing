`timescale 1ns/1ps
// Tests:
// - Sign extension and shifting across all 16 lanes.
// - Zero, negative values, +/-2^32, random inputs, and clocked updates.
module ppg_tb;
    logic clk = 0;
    always #5 clk = ~clk;
logic [15:0][33:0] pp;
    wire [15:0][63:0] out_pp;
    logic [15:0][63:0] expected,held;
    logic signed [63:0] extended;
    integer i,j;
    ppg dut(clk,pp,out_pp);
    initial begin
        pp='0; @(posedge clk); #1;
        for(i=0;i<260;i=i+1) begin
            @(negedge clk); held=out_pp;
            for(j=0;j<16;j=j+1) begin
                case(i)
                    0: pp[j]=0;
                    1: pp[j]=34'sh100000000;
                    2: pp[j]=-34'sh100000000;
                    3: pp[j]=-1;
                    default: pp[j]={$random,$random};
                endcase
                extended=$signed(pp[j]);
                expected[j]=extended <<< (2*j);
            end
            #1; if(out_pp !== held) $fatal(1,"PPG changed before clock");
            @(posedge clk); #1;
            for(j=0;j<16;j=j+1)
                if(out_pp[j] !== expected[j]) $fatal(1,"PPG vector=%0d lane=%0d input=%h got=%h expected=%h",i,j,pp[j],out_pp[j],expected[j]);
        end
        $display("PASS ppg");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: ppg"); end
endmodule
