# Smart Solar Power Tracker with MPPT on FPGA

A Maximum Power Point Tracking (MPPT) controller for a solar panel, written in Verilog and implemented on an Intel/Altera DE2-115 (Cyclone IV E) board. The FPGA runs a Perturb & Observe (P&O) algorithm, drives a PWM output that controls a DC-DC converter, and shows the live readings on the board's 16x2 LCD. An ESP32 measures the panel voltage and current and feeds them to the FPGA.

> Course project: Digital Systems Design (BECE102L), School of Electronics Engineering, Vellore Institute of Technology, Fall Semester 2025-2026. Done as a group project; this is my individual upload of the work.

**Author:** Bapanapalle Pranav

---

![Block diagram](docs/block_diagram.png)

## How it works

1. The **ESP32** reads the panel voltage (voltage divider) and current (ACS712 sensor) and presents them to the FPGA on parallel GPIO lines: `V_sensor_in[9:0]` and `I_sensor_in[7:0]`.
2. `sample_timer` creates a one-clock `sample_strobe` every 200 ms (10,000,000 clocks at 50 MHz). It has to match the ESP32's sampling delay.
3. `mppt_po` runs the P&O algorithm on every strobe. It is a three-state machine:

| State | Action |
| --- | --- |
| `S_IDLE` | First run: store the power V x I, take one step up (+1) |
| `S_OBSERVE` | Measure the new power |
| `S_ADJUST` | If the power rose, keep going in the same direction; if it fell, reverse. Store the new power as the old one |

   The duty cycle is 8 bits, starts at 128 (50 %) and is limited to 5..250.
4. `pwm_gen` turns the duty cycle into a PWM signal (50 MHz / 256 = about 195 kHz). The output is **inverted** (low while `counter < duty`) to suit a 2N2222 transistor driver in front of the converter.
5. `lcd_display` converts voltage, current and duty to decimal digits and writes them to the LCD through `lcd_controller`, an 8-bit HD44780 driver. The debug LEDs `ledg` show the duty cycle.

![RTL viewer](docs/rtl_viewer.png)

## Modules

| File | Role |
| --- | --- |
| `rtl/smartsolar_top_led.v` | Top level: timer, MPPT, PWM, multiplier (P = V x I) and LCD |
| `rtl/sample_timer.v` | Single-clock tick every `SAMPLE_COUNT` clocks (default 10,000,000) |
| `rtl/mppt_po.v` | Perturb & Observe controller |
| `rtl/pwm_gen.v` | 8-bit PWM generator (inverted output) |
| `rtl/lcd_display.v` | Text formatting and LCD state machine: `V:XX I:XXX` on line 1, `D:XXX` on line 2 |
| `rtl/lcd_controller.v` | Low-level 8-bit HD44780 write controller |
| `tb/adc_model.v` | Panel and sensor model with a lumpy peak around duty 140 |
| `tb/panel_model.v` | Panel and sensor model with a single smooth peak at duty 140 (P = 150000) |

Top-level ports: `clk50`, `reset_n_pin` (active low), `V_sensor_in[9:0]`, `I_sensor_in[7:0]`, `LCD_ON`, `LCD_RW`, `LCD_EN`, `LCD_RS`, `LCD_DATA[7:0]`, `pwm_out`, `ledg[7:0]`.

| Parameter | Value |
| --- | --- |
| Controller | ESP32 (dual core, 240 MHz) for sensing, display data and optional IoT |
| FPGA board | Terasic DE2-115, Cyclone IV E, 50 MHz clock |
| Tools | Quartus Prime, ModelSim, Arduino IDE |
| Sensors | ACS712 (current), voltage divider |
| Link ESP32 to FPGA | GPIO (parallel) |
| Power source | 5-12 V solar panel |
| Converter | Buck or boost DC-DC converter |

## Hardware validation

![DE2-115 running the design](docs/hardware_demo.jpg)

The design running on the DE2-115. The photo comes from a build of the display module that prints decimal points and the power on line 2; `lcd_display.v` in this repository is the version from the project report (voltage and current on line 1, duty on line 2).

## Simulation

Install [Icarus Verilog](https://bleyer.org/icarus/) (Windows) or `sudo apt install iverilog gtkwave` (Linux), then run:

```bash
./sim/run_all.sh        # Linux / macOS / Git Bash
sim\run_all.bat         # Windows
```

Each testbench prints one `PASS` or `FAIL` line and writes a `.vcd` waveform that opens in GTKWave. In ModelSim, add the `rtl` files and the testbench and set the testbench as the top module.

| Testbench | What it checks |
| --- | --- |
| `tb_mppt_closed_loop` | `mppt_po` and `panel_model` in a loop: duty starts at 128, climbs to the peak, then keeps hunting between 139 and 141 and reaches the maximum power of 150000 |
| `smartsolar_tb` | Whole design in a loop with `panel_model`: reset value, duty changes by at most one step per sample, duty settles at 139..141, PWM active time matches the duty cycle, `LCD_ON`/`LCD_RW` levels |
| `tb_lcd_display` | The 22 bytes sent to the LCD: init commands `38 0C 01 06`, `V:92 I:246`, then `D:140` |

`smartsolar_tb` shortens the sample timer with `defparam dut.timer0.SAMPLE_COUNT = 100`, so the RTL itself is unchanged. `tb_lcd_display` runs at full speed and simulates about 30 ms of real time.

## Notes and limitations

- **`adc_model` has a local maximum.** Its default formula gives P = 147,808 at duty 137, which is higher than the table value at duty 138 (145,632). With that model the controller reverses at 138 and hunts between about 136 and 138 instead of reaching the peak at 140. `panel_model.v` has a single smooth peak and is used by the tests. To see the effect, swap `panel_model` for `adc_model` in `tb_mppt_closed_loop`.
- `lcd_display.v` shows only the last two digits of the 10-bit voltage (the hundreds digit is not printed).
- `lcd_display.v` declares variables inside unnamed `always` blocks, so Icarus needs `-g2012` and the Quartus project must use SystemVerilog mode for this file.
- The ESP32 sketch and the Quartus pin assignment file are not part of this repository.

## Sustainable Development Goals

This project supports SDG 7 (Affordable and Clean Energy), SDG 9 (Industry, Innovation and Infrastructure), SDG 12 (Responsible Consumption and Production) and SDG 13 (Climate Action).

## Future work

- AI-based adaptive MPPT algorithms
- Cloud analytics and dashboards through the ESP32
- Multi-panel systems with distributed control
- A variable step size to reduce the oscillation around the peak

## References

1. M. Mano and M. Ciletti, *Digital Design*, 6th ed., Pearson, 2017.
2. N. Femia et al., "Optimization of Perturb and Observe MPPT Method," IEEE Trans. Power Electronics, vol. 20, no. 4, 2005.
3. S. Jain and V. Agarwal, "A New Algorithm for Rapid Tracking of Maximum Power Point," IEEE Trans. Power Electronics, vol. 17, no. 6, 2002.
4. Espressif Systems, "ESP32 Technical Reference Manual," 2023.
5. Intel Corporation, "Quartus Prime User Guide," 2022.

## License

Released under the [MIT License](LICENSE).
