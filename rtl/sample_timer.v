// sample_timer.v
// Creates a 1-clock-cycle "tick" every SAMPLE_COUNT cycles.
// Must match ESP32 delay()!

module sample_timer #(
    parameter SAMPLE_COUNT = 10000000 // 50MHz / 10M = 5Hz (200ms)
) (
    input wire clk,
    input wire reset_n,
    output wire tick
);

    reg [23:0] counter; // Needs to be big enough for 10M

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            counter <= 0;
        end
        else if (counter == SAMPLE_COUNT - 1) begin
            counter <= 0;
        end
        else begin
            counter <= counter + 1;
        end
    end

    // Generate a single-cycle tick
    assign tick = (counter == SAMPLE_COUNT - 1);

endmodule
