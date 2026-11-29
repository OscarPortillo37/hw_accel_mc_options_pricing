module mc_pricing_top (
    input logic clk, reset, start,
    output logic busy, price_valid,
    output logic [31:0] price
);
    typedef enum logic [2:0] {IDLE, LAUNCH_PATH, RUN_PATH, WAIT_AVG, WAIT_PRICE} state_t;
    state_t state;
    logic [14:0] path_index;
    logic [31:0] random_word, stock, factor, payoff, average;
    logic path_issue, payoff_valid, average_valid, mul_valid;
    logic [63:0] product;
    wire discount_issue = state == WAIT_AVG && average_valid;
    wire [31:0] scaled_product = product[51:20]; // nonnegative Q20, truncate once
    assign busy = state != IDLE;

    wire rng_reset = reset || state == IDLE;
    wire launch_path = state == LAUNCH_PATH;
    lsfr_galois_enabled rng (.i_clk(clk), .i_reset(rng_reset),
        .enable(path_issue), .o_rand(random_word));
    path_controller path (.clk(clk), .reset(reset), .launch(launch_path),
        .up(random_word[31]), .mul_valid(mul_valid), .scaled_product(scaled_product),
        .issue(path_issue), .stock(stock), .factor(factor), .payoff_valid(payoff_valid),
        .payoff(payoff));
    multiplier_top mul (.i_clk(clk), .i_reset(reset), .i_valid(path_issue || discount_issue),
        .i_a(discount_issue ? average : stock), .i_b(discount_issue ? 32'd997436 : factor),
        .o_product(product), .o_valid(mul_valid));
    payoff_average avg (.clk(clk), .reset(reset), .in_valid(payoff_valid),
        .payoff(payoff), .out_valid(average_valid), .average(average));

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            price_valid <= 0;
            price <= 0;
            path_index <= 0;
        end else begin
            price_valid <= 0;
            case (state)
                IDLE: if (start) begin
                    path_index <= 0;
                    state <= LAUNCH_PATH;
                end
                LAUNCH_PATH: state <= RUN_PATH;
                RUN_PATH: if (payoff_valid) begin
                    if (path_index == 15'd29999) state <= WAIT_AVG;
                    else begin
                        path_index <= path_index + 1'b1;
                        state <= LAUNCH_PATH;
                    end
                end
                WAIT_AVG: if (average_valid) state <= WAIT_PRICE;
                WAIT_PRICE: if (mul_valid) begin
                    price <= scaled_product;
                    price_valid <= 1;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
