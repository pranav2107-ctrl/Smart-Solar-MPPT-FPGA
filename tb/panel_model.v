// panel_model.v
// Simple solar panel + sensor model for simulation (same style as adc_model.v, but without
// the lookup table). Voltage and current fall linearly with the distance of the duty cycle
// from the optimum, so the power curve has exactly one maximum, at duty = 140 (P = 150000).
module panel_model (
    input  wire       clk,
    input  wire       reset_n,
    input  wire [7:0] duty_in,
    output reg  [9:0] V_out,
    output reg  [9:0] I_out
);

    localparam PEAK_DUTY = 8'd140;
    localparam MAX_V     = 10'd600;
    localparam MAX_I     = 10'd250;

    wire [7:0] delta = (duty_in > PEAK_DUTY) ? (duty_in - PEAK_DUTY) : (PEAK_DUTY - duty_in);

    always @(posedge clk) begin
        if (!reset_n) begin
            V_out <= 10'd0;
            I_out <= 10'd0;
        end else begin
            if (MAX_V > (delta * 4)) V_out <= MAX_V - (delta * 4);
            else                     V_out <= 10'd0;

            if (MAX_I > (delta * 2)) I_out <= MAX_I - (delta * 2);
            else                     I_out <= 10'd0;
        end
    end

endmodule
