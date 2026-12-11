`timescale 1ns / 1ps
// Top-level closed-loop test of smartsolar_top_led.
// panel_model plays the solar panel and the ESP32 sensor interface: it turns the duty cycle (shown on ledg)
// into the V_sensor_in / I_sensor_in values the FPGA expects.
// The 200 ms sample timer is shortened with defparam so the simulation stays short; the RTL is unchanged.
module smartsolar_tb;

    reg         clk50, reset_n_pin;
    wire        pwm_out;
    wire [7:0]  ledg;
    wire        LCD_ON, LCD_RW, LCD_EN, LCD_RS;
    wire [7:0]  LCD_DATA;
    wire [9:0]  V_model, I_model;

    wire        tb_sample_tick = dut.sample_tick;     // internal signal, for observation only

    integer errors, ticks, k, zeros, d0, w, last_duty;

    smartsolar_top_led dut
    (
        .clk50(clk50), .reset_n_pin(reset_n_pin),
        .V_sensor_in(V_model), .I_sensor_in(I_model[7:0]),
        .LCD_ON(LCD_ON), .LCD_RW(LCD_RW), .LCD_EN(LCD_EN), .LCD_RS(LCD_RS), .LCD_DATA(LCD_DATA),
        .pwm_out(pwm_out), .ledg(ledg)
    );

    panel_model panel
    (
        .clk(clk50), .reset_n(reset_n_pin), .duty_in(ledg), .V_out(V_model), .I_out(I_model)
    );

    defparam dut.timer0.SAMPLE_COUNT = 100;           // 100 clocks per sample instead of 10,000,000

    initial begin
        $dumpfile("smartsolar_tb.vcd");
        $dumpvars(0, smartsolar_tb);
    end

    initial begin
        clk50 = 0;
        forever #10 clk50 = ~clk50;                   // 50 MHz
    end

    // the duty cycle may change by at most one step per sample tick
    always @(posedge clk50) begin
        if (tb_sample_tick && reset_n_pin) begin
            ticks = ticks + 1;
            if (ticks > 1 && (ledg > last_duty + 1 || ledg + 1 < last_duty)) begin
                errors = errors + 1;
                $display("FAIL: duty jumped from %0d to %0d in one sample", last_duty, ledg);
            end
        end
    end
    always @(posedge clk50) if (tb_sample_tick) last_duty <= ledg;

    task pwm_window;
        begin
            @(posedge clk50);
            while (dut.pwm0.counter !== 8'd0) @(posedge clk50);
            zeros = 0;
            d0 = ledg;
            for (k = 0; k < 256; k = k + 1) begin
                if (pwm_out == 1'b0) zeros = zeros + 1;
                @(posedge clk50);
            end
            if (zeros < d0 - 2 || zeros > d0 + 2) begin
                errors = errors + 1;
                $display("FAIL: PWM window has %0d active clocks for duty %0d", zeros, d0);
            end
        end
    endtask

    initial begin
        errors = 0; ticks = 0; last_duty = 128;
        reset_n_pin = 0;
        #200;                                          // hold reset for 200 ns
        if (ledg !== 8'd128) begin
            errors = errors + 1;
            $display("FAIL: duty during reset is %0d, expected 128", ledg);
        end
        reset_n_pin = 1;

        while (ticks < 150) @(posedge clk50);

        if (ledg < 139 || ledg > 141) begin
            errors = errors + 1;
            $display("FAIL: after %0d samples duty is %0d, expected 139..141", ticks, ledg);
        end
        if (LCD_ON !== 1'b1 || LCD_RW !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: LCD_ON=%b LCD_RW=%b (expected 1 and 0)", LCD_ON, LCD_RW);
        end
        for (w = 0; w < 3; w = w + 1) pwm_window;

        if (errors == 0) $display("smartsolar_tb: PASS (duty settled at %0d, PWM matches the duty cycle)", ledg);
        else             $display("smartsolar_tb: FAIL (%0d errors)", errors);
        $finish;
    end

endmodule
