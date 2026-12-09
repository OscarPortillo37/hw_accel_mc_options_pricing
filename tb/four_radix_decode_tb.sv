`timescale 1ns/1ps
// Tests:
// - Signed product reconstruction from all 16 Booth lanes.
// - Extrema, bit patterns, random operands, and clocked output updates.
module four_radix_decode_tb;
    localparam realtime CLOCK_PERIOD = 2.55ns;
    realtime measured_start, measured_end;
    longint unsigned measured_cycles;
    logic clk = 0;
    always #(CLOCK_PERIOD/2) clk = ~clk;
logic signed [31:0] a,b;
    wire [15:0][33:0] pp;
    logic signed [63:0] reconstructed, term, expected;
    logic [15:0][33:0] held;
    integer i,j;
    four_radix_decode dut(clk,a,b,pp);
    initial begin
        a=0; b=0;
        @(posedge clk); #1ps;
        measured_start = $realtime - 1ps; // Initialization edge, before test vectors.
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
            #1ps; if(pp !== held) $fatal(1,"Decoder output changed before clock");
            @(posedge clk); #1ps;
            reconstructed=0;
            for(j=0;j<16;j=j+1) begin
                term=$signed(pp[j]);
                reconstructed=reconstructed+(term <<< (2*j));
            end
            expected=$signed(a)*$signed(b);
            if(reconstructed !== expected) $fatal(1,"Decode a=%h b=%h got=%h expected=%h",a,b,reconstructed,expected);
        end
        measured_end = $realtime - 1ps;
        measured_cycles = $rtoi((measured_end-measured_start)/CLOCK_PERIOD + 0.5);
        $display("TIMING SUMMARY: four_radix_decode, period=%0.3f ns", CLOCK_PERIOD/1ns);
        $display("  Measured test window: %0d cycles, %0.3f ns",
                 measured_cycles, measured_cycles*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured window): %0.3f ns",
                 ($realtime-measured_cycles*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        $display("PASS four_radix_decode");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: four_radix_decode"); end
endmodule
