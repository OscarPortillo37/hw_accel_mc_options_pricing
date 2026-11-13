`timescale 1ns/1ps
// Tests:
// - Signed product reconstruction from all 16 Booth lanes.
// - Extrema, bit patterns, random operands, and clocked output updates.
module four_radix_decode_tb;
    logic clk = 0;
    always #5 clk = ~clk;
logic signed [31:0] a,b;
    wire [15:0][33:0] pp;
    logic signed [63:0] reconstructed, term, expected;
    logic [15:0][33:0] held;
    integer i,j;
    four_radix_decode dut(clk,a,b,pp);
    initial begin
        a=0; b=0;
        @(posedge clk); #1;
        for(i=0;i<520;i=i+1) begin
            @(negedge clk); held=pp;
            case(i)
                0: begin a=0; b=-1; end
                1: begin a=-1; b=-1; end
                2: begin a=32'sh80000000; b=32'sh80000000; end
                3: begin a=32'sh7fffffff; b=32'sh7fffffff; end
                4: begin a=32'sh80000000; b=32'sh7fffffff; end
                5: begin a=1; b=32'shaaaaaaaa; end
                6: begin a=-1; b=32'sh55555555; end
                default: begin a=$random; b=$random; end
            endcase
            #1; if(pp !== held) $fatal(1,"Decoder output changed before clock");
            @(posedge clk); #1;
            reconstructed=0;
            for(j=0;j<16;j=j+1) begin
                term=$signed(pp[j]);
                reconstructed=reconstructed+(term <<< (2*j));
            end
            expected=$signed(a)*$signed(b);
            if(reconstructed !== expected) $fatal(1,"Decode a=%h b=%h got=%h expected=%h",a,b,reconstructed,expected);
        end
        $display("PASS four_radix_decode");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: four_radix_decode"); end
endmodule
