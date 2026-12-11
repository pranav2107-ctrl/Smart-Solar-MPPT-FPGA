// smartsolar_top_led.v
// FINAL HARDWARE VERSION - 8-BIT ONBOARD LCD
module smartsolar_top_led (
    input wire clk50,
    input wire reset_n_pin,

    // --- Inputs from ESP32 ---
    input wire [9:0] V_sensor_in,
    input wire [7:0] I_sensor_in,

    // --- 8-BIT ONBOARD LCD Interface ---
    output wire LCD_ON,
    output wire LCD_RW,
    output wire LCD_EN,
    output wire LCD_RS,
    output wire [7:0] LCD_DATA,

    // --- "Throttle" Output ---
    output wire pwm_out,

    // --- Debug ---
    output wire [7:0] ledg
);

    // --- Internal Signals ---
    wire sample_tick;
    wire [7:0] duty;
    wire [19:0] P_sense;

    // Pad the 8-bit current input to 10 bits for P&O
    wire [9:0] V_sense = V_sensor_in;
    wire [9:0] I_sense = {2'b00, I_sensor_in};

    // 1. Sample Timer (200ms)
    sample_timer #(.SAMPLE_COUNT(10000000)) timer0 (
        .clk(clk50),
        .reset_n(reset_n_pin),
        .tick(sample_tick)
    );

    // 2. MPPT Controller (P&O Brain)
    mppt_po mppt0 (
        .clk(clk50),
        .reset_n(reset_n_pin),
        .sample_strobe(sample_tick),
        .V_in(V_sense),
        .I_in(I_sense),
        .duty(duty)
    );

    // 3. PWM Generator (INVERTED for 2N2222)
    pwm_gen pwm0 (
        .clk(clk50),
        .reset_n(reset_n_pin),
        .duty(duty),
        .pwm_out(pwm_out)
    );

    // 4. LCD Controller (8-BIT)
    assign P_sense = V_sense * I_sense;

    lcd_display lcd0 (
        .clk(clk50),
        .reset_n(reset_n_pin),
        .V_in(V_sense),
        .I_in(I_sense),
        .P_in(P_sense),
        .Duty_in(duty),

        .LCD_ON(LCD_ON),
        .LCD_RW(LCD_RW),
        .LCD_EN(LCD_EN),
        .LCD_RS(LCD_RS),
        .LCD_DATA(LCD_DATA)
    );

    assign ledg = duty; // Show duty on debug LEDs

endmodule
