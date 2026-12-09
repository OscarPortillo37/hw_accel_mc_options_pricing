`timescale 1ns/1ps
// Tests:
// - Walking bits, carry chains, overflow, patterns, and random additions.
// - Clocked output updates.
module kogge_stone_tb;
    localparam realtime CLOCK_PERIOD = 2.55ns;
    realtime measured_start, measured_end;
    longint unsigned measured_cycles;
    logic clk = 0;
    always #(CLOCK_PERIOD/2) clk = ~clk;
logic [63:0] a,b;
    wire [63:0] sum, pipelined_sum;
    logic [63:0] previous_expected, pipelined_held;
    logic [63:0] expected,held;
    integer i;
    kogge_stone dut(clk,a,b,sum);
    kogge_stone #(.PIPELINE(1)) pipelined_dut(clk,a,b,pipelined_sum);
    initial begin
        a=0; b=0; @(posedge clk); #1ps;
        measured_start = $realtime - 1ps; // Initialization edge, before test vectors.
        for(i=0;i<1092;i=i+1) begin
            @(negedge clk); held=sum; pipelined_held=pipelined_sum;
            if(i<64) begin a=64'b1 << i; b=0; end
            else if(i<128) begin a=(64'b1 << (i-64))-1; b=1; end
            else if(i==128) begin a='1; b=1; end
            else if(i==129) begin a='1; b='1; end
            else if(i==130) begin a=64'haaaaaaaaaaaaaaaa; b=64'h5555555555555555; end
            else begin a={$random,$random}; b={$random,$random}; end
            expected=a+b;
            #1ps; if(sum !== held) $fatal(1,"Adder changed before clock");
            if (pipelined_sum !== pipelined_held) $fatal(1,"Pipelined adder changed before clock");
            @(posedge clk); #1ps;
            if (i > 0 && pipelined_sum !== previous_expected)
                $fatal(1,"Pipelined adder got=%h expected=%h",pipelined_sum,previous_expected);
            previous_expected = expected;
            if(sum !== expected) $fatal(1,"Adder a=%h b=%h got=%h expected=%h",a,b,sum,expected);
        end
        @(posedge clk); #1ps;
        if (pipelined_sum !== previous_expected) $fatal(1,"Pipelined adder drain mismatch");
        measured_end = $realtime - 1ps;
        measured_cycles = $rtoi((measured_end-measured_start)/CLOCK_PERIOD + 0.5);
        $display("TIMING SUMMARY: kogge_stone, period=%0.3f ns", CLOCK_PERIOD/1ns);
        $display("  Measured test window: %0d cycles, %0.3f ns",
                 measured_cycles, measured_cycles*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured window): %0.3f ns",
                 ($realtime-measured_cycles*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        $display("PASS kogge_stone");
        $finish;
    end
    initial begin #100000; $fatal(1, "Timeout: kogge_stone"); end
endmodule
