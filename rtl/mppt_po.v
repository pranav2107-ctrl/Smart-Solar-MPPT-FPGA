// mppt_po.v
// The core P&O (Perturb & Observe) MPPT algorithm.

module mppt_po (
    input wire clk,
    input wire reset_n,
    input wire sample_strobe, // Strobe from sample_timer
    input wire [9:0] V_in,    // 10-bit Voltage
    input wire [9:0] I_in,    // 10-bit Current
    output reg [7:0] duty     // 8-bit duty cycle (0-255)
);

    reg [19:0] power_reg;
    reg [19:0] power_prev;
    reg [7:0] duty_prev;

    // P&O state
    localparam [1:0]
        S_IDLE = 2'b00,
        S_OBSERVE = 2'b10,
        S_ADJUST = 2'b11;

    reg [1:0] state = S_IDLE;
    reg [19:0] P_new;
    reg [19:0] P_old;
    reg D_old; // 0 = decrement, 1 = increment

    // Initial state
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            duty <= 128; // Start at 50% duty
            duty_prev <= 128;
            power_reg <= 0;
            power_prev <= 0;
            state <= S_IDLE;
            P_new <= 0;
            P_old <= 0;
            D_old <= 1;
        end
        else begin
            // Only run on the 200ms tick
            if (sample_strobe) begin

                // State machine logic
                case (state)
                    S_IDLE: begin
                        // First run: Calculate power, store it, and perturb
                        P_old <= V_in * I_in;
                        duty <= duty + 1; // First step is always +1
                        D_old <= 1;       // D_old = 1 means we last incremented
                        state <= S_OBSERVE;
                    end

                    S_OBSERVE: begin
                        // Observe new power
                        P_new <= V_in * I_in;
                        state <= S_ADJUST;
                    end

                    S_ADJUST: begin
                        if (P_new > P_old) begin
                            // Power increased: Keep going in the same direction
                            if (D_old == 1) begin
                                duty <= duty + 1; // Keep incrementing
                                D_old <= 1;
                            end else begin
                                duty <= duty - 1; // Keep decrementing
                                D_old <= 0;
                            end
                        end
                        else begin
                            // Power decreased: Reverse direction
                            if (D_old == 1) begin
                                duty <= duty - 1; // Reverse to decrement
                                D_old <= 0;
                            end else begin
                                duty <= duty + 1; // Reverse to increment
                                D_old <= 1;
                            end
                        end
                        P_old <= P_new; // Save current power for next loop
                        state <= S_OBSERVE; // Go back to observe
                    end

                    default: begin
                        state <= S_IDLE;
                    end
                endcase

                // --- Duty Cycle Saturation ---
                // Prevent duty from rolling over
                if (duty > 250) begin // 250 is ~98%
                    duty <= 250;
                end
                if (duty < 5) begin   // 5 is ~2%
                    duty <= 5;
                end

            end // if sample_strobe
        end // else reset
    end // always
endmodule
