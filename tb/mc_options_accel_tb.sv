`timescale 1ns/1ps
module mc_options_accel_tb;
    localparam int MULTIPLIER_LATENCY = 6, LANES = MULTIPLIER_LATENCY + 1;
    localparam longint unsigned SCALE = 1048576;
    localparam realtime CLOCK_PERIOD = 0.7ns;
    logic clk = 0, reset = 1, path_valid = 0;
    logic signed [31:0] spot, up_factor, down_factor, strike, discount;
    logic [15:0] count;
    logic accept_path, final_valid, price_valid;
    logic signed [31:0] final_stock, price;
    real path_losses[$], price_losses[$], integer_errors[$];
    int seed = 73, ignored;
    integer csim_trace = 0;
    string csim_trace_path;
    longint unsigned path_cycles = 0, pricing_cycles = 0, total_paths = 0;
    always #(CLOCK_PERIOD/2) clk = ~clk;

    mc_options_accel dut (
        .i_clk(clk), .i_reset(reset), .i_path_valid(path_valid),
        .i_start_stock(spot), .i_up_factor(up_factor), .i_down_factor(down_factor),
        .i_path_count(count), .i_strike(strike), .i_discount_factor(discount),
        .o_accept_path(accept_path), .o_final_stock_valid(final_valid),
        .o_final_stock(final_stock), .o_price_valid(price_valid), .o_price(price)
    );

    typedef struct {
        int due, lane, step;
        longint unsigned stock;
        real ideal_stock;
    } return_t;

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
                 median/SCALE, total/sorted.size()/SCALE, sorted[$]/SCALE);
    endtask

    task automatic run_batch(
        input int paths, input int start_raw, input int strike_raw,
        input int up_raw, input int down_raw, input int discount_raw,
        input bit bubbles
    );
        bit active[LANES], expected_accept, expected_issue, expected_final, expected_return;
        int steps[LANES], path_ids[LANES], accepted, completed, lane;
        int first_accept_cycle, last_stock_cycle;
        longint unsigned stocks[LANES], total, expected_price, selected_factor, next_stock;
        real ideal_stocks[LANES], ideal_total, ideal_price, loss;
        logic [31:0] random_state;
        return_t pending[$], returning, issued;
        bit saw_price;
        if (csim_trace != 0)
            $fdisplay(csim_trace, "B %0d %0d %0d %0d %0d %0d", paths,
                      start_raw, strike_raw, up_raw, down_raw, discount_raw);
        @(negedge clk);
        reset = 1; path_valid = 0;
        spot = start_raw; strike = strike_raw;
        up_factor = up_raw; down_factor = down_raw; discount = discount_raw;
        count = 16'(paths);
        repeat (2) @(negedge clk);
        reset = 0;
        accepted = 0; completed = 0; total = 0; ideal_total = 0; saw_price = 0;
        first_accept_cycle = -1; last_stock_cycle = -1;
        random_state = 32'hACE1248B;
        foreach (active[i]) begin
            active[i] = 0; steps[i] = 0; stocks[i] = 0; ideal_stocks[i] = 0;
        end
        for (int cycle = 0; cycle < paths*120 + 25000; cycle++) begin
            if (cycle != 0) @(negedge clk);
            // Keep requesting after the limit to test the acceptance cap.
            path_valid = !bubbles || $urandom_range(3, 0) != 0;
            #1ps;
            lane = cycle % LANES;
            expected_accept = !active[lane] && accepted < paths && path_valid;
            expected_issue = active[lane] || expected_accept;
            expected_return = pending.size() != 0;
            if (expected_return) expected_return = pending[0].due == cycle;
            expected_final = 0;
            if (expected_return) expected_final = pending[0].step == 100;
            if (accept_path !== expected_accept || dut.issue_valid !== expected_issue)
                $fatal(1, "Issue/accept mismatch at cycle %0d", cycle);
            if (final_valid !== expected_final || dut.product_valid[MULTIPLIER_LATENCY-1] !== expected_return)
                $fatal(1, "Writeback valid mismatch at cycle %0d", cycle);
            if (dut.random_bits !== random_state) $fatal(1, "RNG advancement mismatch");

            if (expected_accept) begin
                if (accepted == 0) first_accept_cycle = cycle;
                active[lane] = 1; steps[lane] = 0; stocks[lane] = 64'(start_raw);
                ideal_stocks[lane] = real'(start_raw);
                path_ids[lane] = accepted;
                accepted++;
            end
            if (expected_issue) begin
                if (dut.issue_stock !== 32'(stocks[lane])) $fatal(1, "Feedback stock mismatch");
                if (csim_trace != 0)
                    $fdisplay(csim_trace, "U %0d %0d", path_ids[lane], random_state[0]);
                selected_factor = random_state[0] ? 64'(up_raw) : 64'(down_raw);
                next_stock = (stocks[lane] * selected_factor) >> 20;
                if (next_stock > 64'h7fffffff) $fatal(1, "Test input overflow");
                steps[lane]++;
                ideal_stocks[lane] *= real'(selected_factor)/SCALE;
                issued.due = cycle + MULTIPLIER_LATENCY; issued.lane = lane; issued.step = steps[lane];
                issued.stock = next_stock; issued.ideal_stock = ideal_stocks[lane];
                pending.push_back(issued);
                random_state = (random_state << 1) ^ (random_state[31] ? 32'h46000001 : 0);
            end
            if (expected_return) begin
                returning = pending.pop_front();
                if (dut.updated_stock !== 32'(returning.stock)) $fatal(1, "Multiplier result mismatch");
                stocks[returning.lane] = returning.stock;
                if (expected_final) begin
                    if (final_stock !== 32'(returning.stock)) $fatal(1, "Terminal stock mismatch");
                    active[returning.lane] = 0; completed++;
                    if (completed == paths) last_stock_cycle = cycle;
                    if (returning.stock > 64'(strike_raw)) total += returning.stock - 64'(strike_raw);
                    if (returning.ideal_stock > strike_raw) ideal_total += returning.ideal_stock - strike_raw;
                    loss = returning.ideal_stock - real'(returning.stock);
                    path_losses.push_back(loss < 0 ? -loss : loss);
                end
            end
            @(posedge clk); #1ps;
            if (price_valid) begin
                if (completed != paths || accepted != paths || pending.size() != 0)
                    $fatal(1, "Premature price");
                expected_price = ((total / paths) * 64'(discount_raw)) >> 20;
                if (price !== 32'(expected_price))
                    $fatal(1, "Batch %0d: expected price %0d, got %0d", paths, expected_price, price);
                if (csim_trace != 0)
                    $fdisplay(csim_trace, "E %0d %0d %0d %0d", total, expected_price,
                              last_stock_cycle-first_accept_cycle, cycle-last_stock_cycle);
                integer_errors.push_back(real'(price) - real'(expected_price));
                ideal_price = (ideal_total / paths) * (real'(discount_raw)/SCALE);
                loss = ideal_price - real'(price);
                price_losses.push_back(loss < 0 ? -loss : loss);
                path_cycles += last_stock_cycle-first_accept_cycle;
                pricing_cycles += cycle-last_stock_cycle;
                total_paths += paths;
                // Edge-to-edge latency excludes reset and the 1 ps sampling delay.
                $display("TIMING paths=%0d bubbles=%0b period=%0.3f ns", paths, bubbles, CLOCK_PERIOD/1ns);
                $display("  First accepted path -> last stock captured: %0d cycles, %0.3f ns",
                         last_stock_cycle-first_accept_cycle,
                         (last_stock_cycle-first_accept_cycle)*CLOCK_PERIOD/1ns);
                $display("  Last stock captured -> price_valid: %0d cycles, %0.3f ns",
                         cycle-last_stock_cycle, (cycle-last_stock_cycle)*CLOCK_PERIOD/1ns);
                $display("  Total first accepted path -> price_valid: %0d cycles, %0.3f ns",
                         cycle-first_accept_cycle, (cycle-first_accept_cycle)*CLOCK_PERIOD/1ns);
                saw_price = 1;
                break;
            end
        end
        if (!saw_price) $fatal(1, "Batch timeout");
        repeat (10) begin
            @(posedge clk); #1ps;
            if (price_valid || final_valid || accept_path) $fatal(1, "Duplicate completion or extra path");
        end
    endtask

    initial begin
        if ($value$plusargs("CSIM_TRACE=%s", csim_trace_path)) begin
            csim_trace = $fopen(csim_trace_path, "w");
            if (csim_trace == 0) $fatal(1, "Cannot open CSIM_TRACE");
            $fdisplay(csim_trace, "V 1 %0d", LANES);
        end
        ignored = $urandom(seed);
        run_batch(1, 100*SCALE, 95*SCALE, SCALE, SCALE, SCALE, 0);
        run_batch(3, 100*SCALE, 110*SCALE, SCALE, SCALE, SCALE, 1);
        run_batch(5, 100*SCALE, 95*SCALE, SCALE+1000, SCALE-1000, SCALE-10000, 0);
        run_batch(6, 100*SCALE, 100*SCALE, SCALE+1000, SCALE-1000, SCALE-10000, 1);
        run_batch(17, 100*SCALE, 90*SCALE, SCALE+2000, SCALE-2000, SCALE-10000, 1);
        run_batch(64, 100*SCALE, 95*SCALE, SCALE+1000, SCALE-1000, SCALE-10000, 0);
        for (int i = 0; i < 24; i++)
            run_batch($urandom_range(40, 1), 100*SCALE, $urandom_range(105, 90)*SCALE,
                      SCALE+1500, SCALE-1500, SCALE-10000, 1);
        if ($test$plusargs("LONG_RUN"))
            run_batch(10000, 100*SCALE, 95*SCALE, SCALE+1000, SCALE-1000, SCALE-10000, 1);
        report("Terminal stock absolute error versus unrounded arithmetic", path_losses);
        report("Price absolute error versus unrounded arithmetic", price_losses);
        report("Price error versus integer reference", integer_errors);
        $display("TIMING SUMMARY: %0d batches, %0d paths, period=%0.3f ns",
                 price_losses.size(), total_paths, CLOCK_PERIOD/1ns);
        $display("  Path generation total: %0d cycles, %0.3f ns",
                 path_cycles, path_cycles*CLOCK_PERIOD/1ns);
        $display("  Final pricing total: %0d cycles, %0.3f ns",
                 pricing_cycles, pricing_cycles*CLOCK_PERIOD/1ns);
        $display("  MEASURED EXECUTION TOTAL: %0d cycles, %0.3f ns",
                 path_cycles+pricing_cycles, (path_cycles+pricing_cycles)*CLOCK_PERIOD/1ns);
        $display("  Testbench overhead (outside measured batches): %0.3f ns",
                 ($realtime-(path_cycles+pricing_cycles)*CLOCK_PERIOD)/1ns);
        $display("  Simulation elapsed including overhead: %0.3f ns", $realtime/1ns);
        if (csim_trace != 0) $fclose(csim_trace);
        $display("PASS mc_options_accel");
        $finish;
    end
    initial begin #1000000000; $fatal(1, "Global timeout"); end
endmodule
