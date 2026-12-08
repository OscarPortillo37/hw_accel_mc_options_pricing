`timescale 1ns/1ps
module divisor_tb;
    localparam int RANDOM_CASES = 2000;
    logic clk = 0, reset = 1, valid = 0;
    logic [46:0] sum, quotient;
    logic [15:0] count;
    logic busy, done, zero_count;
    real estimate_errors[$], result_errors[$], rounding_losses[$];
    int seed = 42;
    int ignored;
    always #5 clk = ~clk;

    divisor dut (
        .i_clk(clk), .i_reset(reset), .i_valid(valid),
        .i_sum(sum), .i_path_count(count), .o_busy(busy),
        .o_valid(done), .o_divide_by_zero(zero_count), .o_quotient(quotient)
    );

    task automatic report(input string label, input real samples[$]);
        real sorted[$], total, median;
        sorted = samples;
        sorted.sort();
        total = 0;
        foreach (sorted[i]) total += sorted[i];
        median = (sorted[(sorted.size()-1)/2] + sorted[sorted.size()/2]) / 2.0;
        $display("%s: N=%0d median=%0.6f average=%0.6f max=%0.6f raw units",
                 label, sorted.size(), median, total/sorted.size(), sorted[$]);
        $display("  price units: median=%0.12f average=%0.12f max=%0.12f",
                 median/1048576.0, total/sorted.size()/1048576.0, sorted[$]/1048576.0);
    endtask

    task automatic check_division(input longint unsigned numerator, input int unsigned denominator);
        longint unsigned expected;
        real error;
        bit sampled;
        int cycles;
        @(negedge clk);
        sum = 47'(numerator);
        count = 16'(denominator);
        valid = 1;
        @(posedge clk); #1;
        if (denominator == 0) begin
            if (!zero_count || busy || done) $fatal(1, "Zero-count handling failed");
        end else begin
            if (!busy || done) $fatal(1, "Request was not accepted");
        end
        @(negedge clk);
        valid = 0;
        // Changing the input bus verifies that the request was latched.
        sum = '1;
        count = 1;
        if (denominator != 0) begin
            expected = numerator / denominator;
            sampled = 0;
            cycles = 0;
            while (!done && cycles < 20000) begin
                @(posedge clk); #1;
                cycles++;
                // The candidate is first populated when the last iteration finishes.
                if (!sampled && dut.iteration == 6) begin
                    error = real'(dut.candidate) - real'(expected);
                    estimate_errors.push_back(error < 0 ? -error : error);
                    sampled = 1;
                end
                if (zero_count) $fatal(1, "Unexpected divide-by-zero flag");
            end
            if (!done || !sampled) $fatal(1, "Division timeout");
            if (quotient !== 47'(expected) || busy)
                $fatal(1, "%0d / %0d: expected %0d, got %0d", numerator, denominator, expected, quotient);
            result_errors.push_back(real'(quotient) - real'(expected));
            rounding_losses.push_back(real'(numerator)/denominator - real'(quotient));
        end
        @(posedge clk); #1;
        if (done || zero_count) $fatal(1, "Completion/error must be a one-cycle pulse");
    endtask

    initial begin
        longint unsigned numerator, limit;
        int unsigned denominator;
        ignored = $urandom(seed);
        sum = 0;
        count = 0;
        repeat (2) @(negedge clk);
        reset = 0;
        check_division(0, 0);
        check_division(0, 1);
        check_division(100, 4);
        check_division(100, 3);
        check_division(1, 65535);
        for (int i = 0; i < 16; i++) begin
            denominator = 1 << i;
            check_division(64'(denominator) * 64'h7fffffff, denominator);
            check_division(64'(denominator + 1) * 64'h7fffffff - 1, denominator + 1);
        end
        check_division(64'd65535 * 64'h7fffffff, 65535);
        for (int i = 0; i < RANDOM_CASES; i++) begin
            denominator = (i < RANDOM_CASES/2) ? 10000 : $urandom_range(65535, 1);
            limit = 64'(denominator) * 64'h7fffffff;
            numerator = {$urandom, $urandom} % (limit + 1);
            check_division(numerator, denominator);
        end
        // Abort a request while the arithmetic pipeline is occupied.
        @(negedge clk); valid = 1; sum = 100; count = 3;
        repeat (3) @(negedge clk);
        reset = 1; valid = 0;
        @(posedge clk); #1;
        if (busy || done || zero_count) $fatal(1, "Reset did not abort division");
        @(negedge clk); reset = 0;
        check_division(123456789, 17);
        report("Pre-correction absolute error versus integer division", estimate_errors);
        report("Final error versus integer division", result_errors);
        report("Final truncation loss versus real division", rounding_losses);
        $display("PASS divisor: %0d division cases passed, 0 failed", result_errors.size());
        $display("PASS divide-by-zero handling and reset during computation");
        $finish;
    end
    initial begin #1000000000; $fatal(1, "Global timeout"); end
endmodule
