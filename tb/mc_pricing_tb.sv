`timescale 1ns/1ps
module mc_pricing_tb;
    logic clk = 0, reset = 1, start = 0;
    logic [31:0] spot_q20 = 100 << 20, strike_q20 = 100 << 20;
    wire busy, price_valid;
    wire [31:0] price;
    mc_pricing_top dut (.*);
    always #1 clk = ~clk;
    logic [31:0] payoffs[0:29999], steps[0:499], final_words[0:1];
    int paths, updates, cycles;
    always @(posedge clk) begin
        if (reset) begin
            paths = 0;
            updates = 0;
            cycles = 0;
        end else begin
            if (busy) cycles++;
            if (cycles > 3100000) $fatal(1,"timeout");
            if (dut.mul_valid && updates < 3000000) begin
                if (updates < 500 && dut.scaled_product !== steps[updates])
                    $fatal(1,"stock mismatch at step %0d",updates);
                updates++;
            end
            if (dut.payoff_valid) begin
                if (paths >= 30000 || dut.payoff !== payoffs[paths])
                    $fatal(1,"payoff mismatch at path %0d",paths);
                paths++;
                if (paths == 5 && $test$plusargs("smoke")) begin
                    $display("PASS first 500 updates and five payoffs");
                    $finish;
                end
            end
            if (dut.average_valid && dut.average !== final_words[0]) $fatal(1,"bad average");
        end
    end
    initial begin
        $readmemh("results/payoffs.hex",payoffs);
        $readmemh("results/steps.hex",steps);
        $readmemh("results/final.hex",final_words);
        repeat (2) @(negedge clk);
        reset = 0; start = 1;
        @(negedge clk); start = 0;
        repeat (35) @(negedge clk);
        reset = 1;
        @(negedge clk);
        if (busy || price_valid) $fatal(1,"failed to abort");
        reset = 0;
        for (int job=0; job<2; job++) begin
            if (job == 1) begin
                spot_q20 = 120 << 20;
                strike_q20 = 110 << 20;
                $readmemh("results/payoffs2.hex",payoffs);
                $readmemh("results/steps2.hex",steps);
                $readmemh("results/final2.hex",final_words);
            end
            start = 1;
            @(negedge clk); start = 0;
            spot_q20 = 0; strike_q20 = 0; // must use latched contract
            if (!busy) $fatal(1,"start ignored");
            repeat (20) @(negedge clk);
            start = 1; @(negedge clk); start = 0; // ignored while busy
            while (!price_valid) @(negedge clk);
            if (price !== final_words[1] || busy || paths != 30000 || updates != 3000000)
                $fatal(1,"bad completion");
            $display("PASS paths=%0d updates=%0d cycles=%0d price_raw=%0d price=%0.9f",
                     paths,updates,cycles,price,$itor(price)/1048576.0);
            @(negedge clk);
            if (price_valid) $fatal(1,"price_valid pulse too long");
            paths = 0; updates = 0; cycles = 0;
        end
        $finish;
    end
endmodule
