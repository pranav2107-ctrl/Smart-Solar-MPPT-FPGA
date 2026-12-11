// pwm_gen.v
// Generates a ~195kHz PWM signal from an 8-bit duty cycle.
// --- *** CRITICAL CHANGE: LOGIC IS INVERTED *** ---

module pwm_gen (
    input wire clk,       // 50MHz clock
    input wire reset_n,   // Active-low reset
    input wire [7:0] duty,  // 8-bit duty cycle (0-255)
    output wire pwm_out   // PWM output signal
);

    reg [7:0] counter = 0;

    // Counter that rolls over from 255 to 0
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            counter <= 0;
        end else begin
            counter <= counter + 1;
        end
    end

    // Compare counter to duty cycle
    // --- THIS LINE IS INVERTED for the 2N2222 driver ---
    // (counter < duty) is now 0 (ON), and the rest is 1 (OFF)
    assign pwm_out = (counter < duty) ? 1'b0 : 1'b1;

endmodule
