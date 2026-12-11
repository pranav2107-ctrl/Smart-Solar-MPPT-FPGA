`timescale 1ns / 1ps
// Checks the bytes that lcd_display sends to the HD44780 for one full screen:
// 4 initialisation commands, then "V:XX I:XXX" on line 1 and "D:XXX" on line 2.
// A byte is captured at every falling edge of LCD_EN, so the test waits for events, not fixed times.
module tb_lcd_display;

    reg         clk, reset_n;
    wire        LCD_ON, LCD_RW, LCD_EN, LCD_RS;
    wire [7:0]  LCD_DATA;

    integer     errors, n, i;
    reg [7:0]   got_data [0:31];
    reg         got_rs   [0:31];
    reg [7:0]   exp_data [0:31];
    reg         exp_rs   [0:31];

    // V = 592, I = 246, P = 145632, duty = 140
    lcd_display dut
    (
        .clk(clk), .reset_n(reset_n),
        .V_in(10'd592), .I_in(10'd246), .P_in(20'd145632), .Duty_in(8'd140),
        .LCD_ON(LCD_ON), .LCD_RW(LCD_RW), .LCD_EN(LCD_EN), .LCD_RS(LCD_RS), .LCD_DATA(LCD_DATA)
    );

    always #10 clk = ~clk;                             // 50 MHz

    always @(negedge LCD_EN) begin
        if (reset_n && n < 22) begin
            got_data[n] = LCD_DATA;
            got_rs[n]   = LCD_RS;
            n = n + 1;
        end
    end

    task expect_byte;
        input [31:0]  idx;
        input         rs;
        input [7:0]   data;
        begin
            exp_rs[idx] = rs;
            exp_data[idx] = data;
        end
    endtask

    initial begin
        $dumpfile("tb_lcd_display.vcd");
        $dumpvars(0, tb_lcd_display);
    end

    initial begin
        errors = 0; n = 0;
        clk = 0; reset_n = 0;
        // commands (RS = 0) and characters (RS = 1)
        expect_byte(0, 0, 8'h38);  expect_byte(1, 0, 8'h0C);  expect_byte(2, 0, 8'h01);  expect_byte(3, 0, 8'h06);
        expect_byte(4, 0, 8'h80);
        expect_byte(5, 1, "V");    expect_byte(6, 1, ":");    expect_byte(7, 1, "9");    expect_byte(8, 1, "2");
        expect_byte(9, 1, " ");    expect_byte(10, 1, "I");   expect_byte(11, 1, ":");
        expect_byte(12, 1, "2");   expect_byte(13, 1, "4");   expect_byte(14, 1, "6");
        expect_byte(15, 0, 8'hC0);
        expect_byte(16, 1, "D");   expect_byte(17, 1, ":");
        expect_byte(18, 1, "1");   expect_byte(19, 1, "4");   expect_byte(20, 1, "0");   expect_byte(21, 1, " ");

        repeat (5) @(posedge clk);
        #1 reset_n = 1;

        while (n < 22) @(posedge clk);

        for (i = 0; i < 22; i = i + 1)
            if (got_data[i] !== exp_data[i] || got_rs[i] !== exp_rs[i]) begin
                errors = errors + 1;
                $display("FAIL: byte %0d: got RS=%b data=%h, expected RS=%b data=%h",
                         i, got_rs[i], got_data[i], exp_rs[i], exp_data[i]);
            end
        if (LCD_ON !== 1'b1 || LCD_RW !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: LCD_ON=%b LCD_RW=%b (expected 1 and 0)", LCD_ON, LCD_RW);
        end

        if (errors == 0) $display("tb_lcd_display: PASS (22 bytes: init commands, line 1 and line 2)");
        else             $display("tb_lcd_display: FAIL (%0d errors)", errors);
        $finish;
    end

    // safety net: one screen takes about 30 ms at full speed
    initial begin
        #100_000_000;
        $display("tb_lcd_display: FAIL (timeout, %0d bytes captured)", n);
        $finish;
    end

endmodule
