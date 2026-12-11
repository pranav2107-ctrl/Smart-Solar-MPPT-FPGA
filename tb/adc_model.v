// adc_model.v
// VERSION 2: Modified with a "bumpy peak" to show more fluctuation.

module adc_model (
    input wire clk,
    input wire reset_n,
    input wire [7:0] duty_in, // from 0 (0%) to 255 (100%)
    output reg [9:0] V_out, // 10-bit Voltage
    output reg [9:0] I_out  // 10-bit Current
);

    localparam PEAK_DUTY = 8'd140;
    localparam MAX_V = 10'd600;
    localparam MAX_I = 10'd250;

    reg [7:0] duty_delta;

    always @(posedge clk) begin
        if (!reset_n) begin
            V_out <= 10'd0;
            I_out <= 10'd0;
            duty_delta <= 8'd0;
        end else begin

            // This 'case' statement creates a lumpy peak around D=140
            // This forces the MPPT algorithm (with STEP=1) to hunt
            // across all 5 of these points.
            case (duty_in)
                8'd138: begin V_out <= 592; I_out <= 246; end // P = 145632
                8'd139: begin V_out <= 596; I_out <= 248; end // P = 147808
                8'd140: begin V_out <= 600; I_out <= 250; end // P = 150000 (The Peak)
                8'd141: begin V_out <= 598; I_out <= 249; end // P = 148902
                8'd142: begin V_out <= 594; I_out <= 247; end // P = 146718

                default: begin // Far away from the peak, behave as before
                    // Calculate distance from the "flat top" region
                    if (duty_in > PEAK_DUTY + 2)
                        duty_delta <= duty_in - (PEAK_DUTY + 2);
                    else if (duty_in < PEAK_DUTY - 2)
                        duty_delta <= (PEAK_DUTY - 2) - duty_in;
                    else
                        duty_delta <= 0;

                    if (MAX_V > (duty_delta * 4))
                        V_out <= MAX_V - (duty_delta * 4);
                    else
                        V_out <= 10'd0;

                    if (MAX_I > (duty_delta * 2))
                        I_out <= MAX_I - (duty_delta * 2);
                    else
                        I_out <= 10'd0;
                end
            endcase
        end
    end
endmodule
