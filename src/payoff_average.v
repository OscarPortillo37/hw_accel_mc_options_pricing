// One unsigned 32-bit payoff per valid edge. Fixed batch size: 30000.
// Output keeps the input binary point, rounded toward zero.
module payoff_average (
    input wire clk, reset, in_valid,
    input wire [31:0] payoff,
    output reg out_valid,
    output reg [31:0] average
);
    reg [14:0] count;
    reg [46:0] sum;
    wire [46:0] next_sum = sum + {15'b0,payoff};

    // Restoring division: shift in one dividend bit and produce one
    // quotient bit per edge. The partial remainder is always < 30000.
    reg [46:0] work;
    reg [14:0] remainder;
    reg [5:0] bits_left;
    wire [15:0] trial = {remainder,work[46]};
    wire take = trial >= 16'd30000;
    wire [15:0] reduced = take ? trial - 16'd30000 : trial;

    always @(posedge clk) begin
        if (reset) begin
            count <= 0;
            sum <= 0;
            bits_left <= 0;
            out_valid <= 0;
            average <= 0;
        end else begin
            out_valid <= 0;
            if (in_valid) begin
                if (count == 15'd29999) begin
                    count <= 0;
                    sum <= 0;
                end else begin
                    count <= count + 1'b1;
                    sum <= next_sum;
                end
            end
            if (in_valid && count == 15'd29999) begin
                work <= next_sum;
                remainder <= 0;
                bits_left <= 47;
            end else if (bits_left != 0) begin
                work <= {work[45:0],take};
                remainder <= reduced[14:0];
                bits_left <= bits_left - 1'b1;
                if (bits_left == 1) begin
                    average <= {work[30:0],take};
                    out_valid <= 1;
                end
            end
        end
    end
endmodule
