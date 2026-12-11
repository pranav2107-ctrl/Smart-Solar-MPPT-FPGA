// lcd_display.v
// Formats text and sends it to the 8-bit controller.
// --- FIX: Separated reg declaration from assignment ---

module lcd_display (
    input wire clk,
    input wire reset_n,
    input wire [9:0] V_in,
    input wire [9:0] I_in,
    input wire [19:0] P_in,
    input wire [7:0] Duty_in,

    // 8-BIT LCD Interface
    output wire LCD_ON,
    output wire LCD_RW,
    output wire LCD_EN,
    output wire LCD_RS,
    output wire [7:0] LCD_DATA
);

    // BCD conversion (simple)
    reg [11:0] bcd_V;
    always @(*) begin
        reg [9:0] temp_V; // <-- FIX: Declaration
        temp_V = V_in;    // <-- FIX: Assignment

        bcd_V = 0;
        bcd_V[3:0] = temp_V % 10; temp_V = temp_V / 10;
        bcd_V[7:4] = temp_V % 10; temp_V = temp_V / 10;
        bcd_V[11:8] = temp_V % 10;
    end

    reg [11:0] bcd_I;
    always @(*) begin
        reg [9:0] temp_I; // <-- FIX: Declaration
        temp_I = I_in;    // <-- FIX: Assignment

        bcd_I = 0;
        bcd_I[3:0] = temp_I % 10; temp_I = temp_I / 10;
        bcd_I[7:4] = temp_I % 10; temp_I = temp_I / 10;
        bcd_I[11:8] = temp_I % 10;
    end

    reg [11:0] bcd_D;
    always @(*) begin
        reg [7:0] temp_D; // <-- FIX: Declaration
        temp_D = Duty_in; // <-- FIX: Assignment

        bcd_D = 0;
        bcd_D[3:0] = temp_D % 10; temp_D = temp_D / 10;
        bcd_D[7:4] = temp_D % 10; temp_D = temp_D / 10;
        bcd_D[11:8] = temp_D % 10;
    end

    // ASCII '0' = 8'h30
    wire [7:0] V_tens = bcd_V[7:4] + 8'h30;
    wire [7:0] V_ones = bcd_V[3:0] + 8'h30;
    wire [7:0] I_huns = bcd_I[11:8] + 8'h30;
    wire [7:0] I_tens = bcd_I[7:4] + 8'h30;
    wire [7:0] I_ones = bcd_I[3:0] + 8'h30;
    wire [7:0] D_huns = bcd_D[11:8] + 8'h30;
    wire [7:0] D_tens = bcd_D[7:4] + 8'h30;
    wire [7:0] D_ones = bcd_D[3:0] + 8'h30;

    reg [7:0] data_to_lcd;
    reg data_is_char;
    reg send_strobe;

    reg [6:0] state = 0;
    reg [23:0] wait_counter;
    localparam WAIT_TIME = 50000; // 1ms @ 50MHz

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= 0;
            send_strobe <= 0;
            wait_counter <= 0;
            data_to_lcd <= 8'h00;
            data_is_char <= 0;
        end else begin
            send_strobe <= 0;
            if (wait_counter > 0) begin
                wait_counter <= wait_counter - 1;
            end
            else begin
                case (state)
                    // 8-BIT INIT SEQUENCE
                    0:  begin data_to_lcd <= 8'h38; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= 250000; end
                    1:  begin data_to_lcd <= 8'h0C; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    2:  begin data_to_lcd <= 8'h01; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= 100000; end
                    3:  begin data_to_lcd <= 8'h06; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end

                    // Line 1: "V:XX I:XXX"
                    4:  begin data_to_lcd <= 8'h80; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    5:  begin data_to_lcd <= "V"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    6:  begin data_to_lcd <= ":"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    7:  begin data_to_lcd <= V_tens; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    8:  begin data_to_lcd <= V_ones; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    9:  begin data_to_lcd <= " "; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    10: begin data_to_lcd <= "I"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    11: begin data_to_lcd <= ":"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    12: begin data_to_lcd <= I_huns; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    13: begin data_to_lcd <= I_tens; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    14: begin data_to_lcd <= I_ones; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end

                    // Line 2: "D:XXX"
                    15: begin data_to_lcd <= 8'hC0; data_is_char <= 0; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    16: begin data_to_lcd <= "D"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    17: begin data_to_lcd <= ":"; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    18: begin data_to_lcd <= D_huns; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    19: begin data_to_lcd <= D_tens; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    20: begin data_to_lcd <= D_ones; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end
                    21: begin data_to_lcd <= " "; data_is_char <= 1; state <= state + 1; send_strobe <= 1; wait_counter <= WAIT_TIME; end

                    // Loop back
                    22: begin state <= 4; end // Go back to writing Line 1

                    default: begin state <= 0; end
                endcase
            end
        end
    end

    lcd_controller ctrl (
        .clk(clk),
        .reset_n(reset_n),
        .send_strobe(send_strobe),
        .data_in(data_to_lcd),
        .data_is_char(data_is_char),
        .LCD_ON(LCD_ON),
        .LCD_RW(LCD_RW),
        .LCD_EN(LCD_EN),
        .LCD_RS(LCD_RS),
        .LCD_DATA(LCD_DATA)
    );
endmodule
