`timescale 1ns/1ps
module multiplier_tb;
    localparam realtime CLOCK_PERIOD = 0.7ns;
    localparam int LATENCY = 6;
    localparam int CASES = 1006;
    realtime measured_start, measured_end;
    longint unsigned measured_cycles;
    logic clk = 0;
    logic signed [31:0] a, b;
    logic signed [63:0] product, expected [0:CASES-1];
    logic signed [63:0] wide_a, wide_b;
    logic signed [127:0] wide_product, wide_expected [0:CASES-1];
    multiplier dut (.i_clk(clk), .i_a(a), .i_b(b), .o_product(product));
    multiplier_64 wide_dut (.i_clk(clk), .i_a(wide_a), .i_b(wide_b), .o_product(wide_product));

    always #(CLOCK_PERIOD/2) clk = ~clk;

    initial begin
        for (int i = 0; i < CASES + LATENCY - 1; i++) begin
            @(negedge clk);
            case (i)
                0: begin a = 0; b = -1; end
                1: begin a = 7; b = -9; end
                2: begin a = -7; b = -9; end
                3: begin a = 32'sh80000000; b = -1; end
                4: begin a = 32'sh80000000; b = 32'sh80000000; end
                5: begin a = 32'sh7fffffff; b = 32'sh80000000; end
                default: begin a = $urandom; b = $urandom; end
            endcase
            // Directed signed extrema, then exercise all 64 input bits.
            case (i)
                0: begin wide_a = 0; wide_b = -1; end
                1: begin wide_a = 7; wide_b = -9; end
                2: begin wide_a = -7; wide_b = -9; end
                3: begin wide_a = 64'sh8000000000000000; wide_b = -1; end
                4: begin wide_a = 64'sh8000000000000000; wide_b = wide_a; end
                5: begin wide_a = 64'sh7fffffffffffffff; wide_b = 64'sh8000000000000000; end
                default: begin wide_a = {$urandom, $urandom}; wide_b = {$urandom, $urandom}; end
            endcase
            if (i < CASES) begin
                expected[i] = a * b;
                wide_expected[i] = wide_a * wide_b;
            end
            @(posedge clk);
            #1ps;
            if (i == 0) measured_start = $realtime - 1ps;
            if (i >= LATENCY-1 && product !== expected[i-(LATENCY-1)])
                $fatal(1, "Sample %0d: expected %h, got %h", i-(LATENCY-1), expected[i-(LATENCY-1)], product);
            if (i >= LATENCY-1 && wide_product !== wide_expected[i-(LATENCY-1)])
                $fatal(1, "64-bit sample %0d: expected %h, got %h",
                       i-(LATENCY-1), wide_expected[i-(LATENCY-1)], wide_product);
        end
        measured_end = $realtime - 1ps;
        measured_cycles = $rtoi((measured_end-measured_start)/CLOCK_PERIOD + 0.5);
        $display("TIMING SUMMARY: multiplier, period=%0.3f ns", CLOCK_PERIOD/1ns);
        $display("  Measured test window: %0d cycles, %0.3f ns",
                 measured_cycles, measured_cycles*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured window): %0.3f ns",
                 ($realtime-measured_cycles*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        $display("PASS multiplier: %0d products per width (32 and 64 bits)", CASES);
        $finish;
    end
endmodule
