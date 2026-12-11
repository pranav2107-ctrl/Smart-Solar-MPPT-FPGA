// lcd_controller.v
// Low-level 8-bit HD44780 LCD controller.
module lcd_controller (
    input wire clk,
    input wire reset_n,

    // Interface from user logic
    input wire send_strobe,
    input wire [7:0] data_in,
    input wire data_is_char,

    // LCD Pin outputs
    output reg LCD_ON,
    output reg LCD_RW,
    output reg LCD_EN,
    output reg LCD_RS,
    output reg [7:0] LCD_DATA
);

    localparam S_IDLE = 0;
    localparam S_PULSE_EN = 1;
    localparam S_PULSE_WAIT = 2;

    reg [2:0] state = S_IDLE;
    reg [15:0] wait_counter;
    localparam WAIT_TIME = 200; // ~4us @ 50MHz

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= S_IDLE;
            LCD_ON <= 1'b1;   // Turn on backlight
            LCD_RW <= 1'b0;   // We only write
            LCD_EN <= 1'b0;
            LCD_RS <= 1'b0;
            LCD_DATA <= 8'h00;
            wait_counter <= 0;
        end
        else begin
            case (state)
                S_IDLE: begin
                    LCD_EN <= 0;
                    if (send_strobe) begin
                        LCD_DATA <= data_in;
                        LCD_RS <= data_is_char;
                        wait_counter <= WAIT_TIME;
                        state <= S_PULSE_EN;
                    end
                end
                S_PULSE_EN: begin
                    if (wait_counter > 0) begin
                        wait_counter <= wait_counter - 1;
                    end else begin
                        LCD_EN <= 1;
                        wait_counter <= WAIT_TIME;
                        state <= S_PULSE_WAIT;
                    end
                end
                S_PULSE_WAIT: begin
                    if (wait_counter > 0) begin
                        wait_counter <= wait_counter - 1;
                    end else begin
                        LCD_EN <= 0;
                        state <= S_IDLE;
                    end
                end
                default: begin
                    state <= S_IDLE;
                end
            endcase
        end
    end
endmodule
