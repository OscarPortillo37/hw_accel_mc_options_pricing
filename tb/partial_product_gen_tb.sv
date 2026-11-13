`timescale 1ns/1ps
// Tests:
// - All eight Booth codes.
// - Signed boundaries and random operands.
module partial_product_gen_tb;
    logic signed [33:0] x, pp, expected;
    logic [2:0] window;
    integer i,j;
    partial_product_gen dut(x,window,pp);
    initial begin
        for (i=0;i<8;i=i+1) begin
            window=i;
            for (j=0;j<260;j=j+1) begin
                case(j)
                    0: x=0;
                    1: x=1;
                    2: x=-1;
                    3: x=34'sh080000000;
                    4: x=-34'sh080000000;
                    default: x=$signed($random);
                endcase
                case(i)
                    0,7: expected=0;
                    1,2: expected=x;
                    3: expected=x <<< 1;
                    4: expected=-(x <<< 1);
                    5,6: expected=-x;
                endcase
                #1;
                if (pp !== expected) $fatal(1,"Booth window=%b x=%h got=%h expected=%h",window,x,pp,expected);
            end
        end
        $display("PASS partial_product_gen");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: partial_product_gen"); end
endmodule
