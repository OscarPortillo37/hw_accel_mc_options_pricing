`timescale 1ns/1ps
// Tests:
// - Sum conservation across 16 inputs: sum + (carry << 1).
// - Isolated lanes, carry generation, random inputs, and clocked updates.
module wallace_tb;
    localparam realtime CLOCK_PERIOD = 2.55ns;
    realtime measured_start, measured_end;
    longint unsigned measured_cycles;
    logic clk = 0;
    always #(CLOCK_PERIOD/2) clk = ~clk;
logic [15:0][63:0] pp;
    wire [63:0] carry,sum;
    logic [63:0] expected, previous_expected, held_carry, held_sum;
    integer i,j;
    wallace dut(clk,pp,carry,sum);
    initial begin
        pp='0; repeat (2) begin @(posedge clk); #1ps; end
        measured_start = $realtime - 1ps; // Initialization edge, before test vectors.
        for(i=0;i<301;i=i+1) begin
            @(negedge clk); held_carry=carry; held_sum=sum;
            pp='0;
            if(i<16) pp[i]=64'h123456789abcdef0;
            else if(i==16) begin pp[0]=1; pp[1]=1; end
            else for(j=0;j<16;j=j+1) pp[j]={$random,$random};
            expected=0;
            for(j=0;j<16;j=j+1) expected=expected+pp[j];
            #1ps; if({carry,sum} !== {held_carry,held_sum}) $fatal(1,"Wallace changed before clock");
            @(posedge clk); #1ps;
            if(i > 0 && (sum+(carry << 1)) !== previous_expected) $fatal(1,"Wallace vector=%0d got=%h expected=%h",i-1,sum+(carry << 1),previous_expected);
            previous_expected = expected;
        end
        measured_end = $realtime - 1ps;
        measured_cycles = $rtoi((measured_end-measured_start)/CLOCK_PERIOD + 0.5);
        $display("TIMING SUMMARY: wallace, period=%0.3f ns", CLOCK_PERIOD/1ns);
        $display("  Measured test window: %0d cycles, %0.3f ns",
                 measured_cycles, measured_cycles*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured window): %0.3f ns",
                 ($realtime-measured_cycles*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        $display("PASS wallace");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: wallace"); end
endmodule
