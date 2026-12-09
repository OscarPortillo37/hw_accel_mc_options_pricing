`timescale 1ns/1ps
module multiplier_tb;
    localparam realtime CLOCK_PERIOD = 1ns;
    localparam int CASES = 1006;
    realtime measured_start, measured_end;
    longint unsigned measured_cycles;
    logic clk = 0;
    logic signed [31:0] a, b;
    logic signed [63:0] product, expected [0:CASES-1];
    multiplier dut (.i_clk(clk), .i_a(a), .i_b(b), .o_product(product));

    always #(CLOCK_PERIOD/2) clk = ~clk;

    initial begin
        for (int i = 0; i < CASES + 3; i++) begin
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
            if (i < CASES)
                expected[i] = a * b;
            @(posedge clk);
            #1ps;
            if (i == 0) measured_start = $realtime - 1ps;
            if (i >= 3 && product !== expected[i-3])
                $fatal(1, "Sample %0d: expected %h, got %h", i-3, expected[i-3], product);
        end
        measured_end = $realtime - 1ps;
        measured_cycles = $rtoi((measured_end-measured_start)/CLOCK_PERIOD + 0.5);
        $display("TIMING SUMMARY: multiplier, period=%0.3f ns", CLOCK_PERIOD/1ns);
        $display("  Measured test window: %0d cycles, %0.3f ns",
                 measured_cycles, measured_cycles*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured window): %0.3f ns",
                 ($realtime-measured_cycles*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        $display("PASS multiplier: %0d products", CASES);
        $finish;
    end
endmodule
