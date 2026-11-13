`timescale 1ns/1ps
// Tests:
// - Sum conservation: sum + (carry << 1), modulo 2^64.
// - Carry generation, overflow, and random operands.
module CSA_64_tb;
    logic [63:0] a,b,c;
    wire [63:0] carry,sum;
    logic [63:0] expected;
    integer i;
    CSA_64 dut(a,b,c,carry,sum);
    initial begin
        for(i=0;i<1028;i=i+1) begin
            case(i)
                0: begin a=0; b=0; c=0; end
                1: begin a='1; b='1; c='1; end
                2: begin a=1; b=1; c=0; end
                3: begin a=64'h8000000000000000; b=a; c=a; end
                default: begin a={$random,$random}; b={$random,$random}; c={$random,$random}; end
            endcase
            expected=a+b+c; #1;
            // CSA carry is unshifted; its bit k has weight 2**(k+1).
            if((sum+(carry << 1)) !== expected) $fatal(1,"CSA conservation failed vector=%0d",i);
        end
        $display("PASS CSA_64");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: CSA_64"); end
endmodule
