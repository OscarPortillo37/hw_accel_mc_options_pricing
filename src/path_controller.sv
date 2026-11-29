// A single feedback path owns the multiplier until its last step returns.
module path_controller (
    input logic clk, reset, launch, up,
    input logic mul_valid,
    input logic [31:0] scaled_product,
    output logic issue, payoff_valid,
    output logic [31:0] stock, factor, payoff
);
    typedef enum logic [1:0] {IDLE, ISSUE, WAIT_PRODUCT} state_t;
    state_t state;
    logic [6:0] step;
    localparam logic [31:0] START_STOCK = 32'd104857600, STRIKE = 32'd104857600;
    assign issue = state == ISSUE;
    assign factor = up ? 32'd1070080 : 32'd1028121;
    assign payoff_valid = state == WAIT_PRODUCT && mul_valid && step == 7'd99;
    assign payoff = scaled_product > STRIKE ? scaled_product - STRIKE : 32'd0;

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            step <= 0;
            stock <= START_STOCK;
        end else case (state)
            IDLE: if (launch) begin
                stock <= START_STOCK;
                step <= 0;
                state <= ISSUE;
            end
            ISSUE: state <= WAIT_PRODUCT;
            WAIT_PRODUCT: if (mul_valid) begin
                stock <= scaled_product;
                if (step == 7'd99) state <= IDLE;
                else begin
                    step <= step + 1'b1;
                    state <= ISSUE;
                end
            end
            default: state <= IDLE;
        endcase
    end
endmodule
