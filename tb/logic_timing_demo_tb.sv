`timescale 1ns/1ps
module logic_timing_demo_tb;
    // Indexed by {a,b,c}; expected value of (a AND b) OR c.
    localparam logic [7:0] TRUTH_TABLE = 8'b11101010;
    logic clk = 0;
    logic a, b, c, y;
    logic expected, previous_output;
    bit primed = 0;
    int passed = 0;
    always #5 clk = ~clk;

    logic_timing_demo dut (
        .i_clk(clk), .i_a(a), .i_b(b), .i_c(c), .o_y(y)
    );

    task automatic sample(input logic [2:0] inputs);
        @(negedge clk);
        {a,b,c} = inputs;
        #1;
        if (primed && y !== previous_output)
            $fatal(1, "Output changed between rising edges");
        @(posedge clk);
        #1;
        if (primed) begin
            if (y !== expected)
                $fatal(1, "Case %0d: expected %b, got %b", passed, expected, y);
            passed++;
        end
        expected = TRUTH_TABLE[inputs];
        previous_output = y;
        primed = 1;
    endtask

    initial begin
        // Exercise all 64 transitions between the eight input combinations.
        for (int first = 0; first < 8; first++)
            for (int second = 0; second < 8; second++) begin
                sample(3'(first));
                sample(3'(second));
            end
        sample(3'b000); // Flush the final result.
        $display("PASS logic_timing_demo: %0d output checks passed, 0 failed", passed);
        $finish;
    end
    initial begin #10000; $fatal(1, "Timeout"); end
endmodule
