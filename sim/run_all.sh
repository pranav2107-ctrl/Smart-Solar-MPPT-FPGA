#!/usr/bin/env bash
# Runs every testbench with Icarus Verilog (iverilog + vvp).   Usage:  ./sim/run_all.sh
# -g2012 is needed because lcd_display.v declares variables inside unnamed always blocks.
# Waveforms (*.vcd) are written to sim/build and can be opened with GTKWave.
set -u
cd "$(dirname "$0")/.."
mkdir -p sim/build
fail=0

run() {                       # run <top module> <source files...>
    top=$1; shift
    if ! iverilog -g2012 -s "$top" -o "sim/build/$top.vvp" "$@"; then
        echo "$top: COMPILE ERROR"; fail=1; return
    fi
    out=$(cd sim/build && vvp "$top.vvp")
    echo "$out" | grep -E "PASS|FAIL" || { echo "$top: no result line"; fail=1; }
    echo "$out" | grep -q "FAIL" && fail=1
}

run tb_mppt_closed_loop  rtl/mppt_po.v tb/panel_model.v tb/tb_mppt_closed_loop.v
run smartsolar_tb        rtl/smartsolar_top_led.v rtl/sample_timer.v rtl/mppt_po.v rtl/pwm_gen.v rtl/lcd_display.v rtl/lcd_controller.v tb/panel_model.v tb/smartsolar_tb.v
run tb_lcd_display       rtl/lcd_controller.v rtl/lcd_display.v tb/tb_lcd_display.v   # simulates about 30 ms of real time

if [ $fail -eq 0 ]; then echo "ALL TESTBENCHES PASSED"; else echo "SOME TESTBENCHES FAILED"; fi
exit $fail
