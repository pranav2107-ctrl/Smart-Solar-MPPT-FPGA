@echo off
rem Runs every testbench with Icarus Verilog (iverilog + vvp). Usage: sim\run_all.bat (from anywhere)
rem -g2012 is needed because lcd_display.v declares variables inside unnamed always blocks.
cd /d "%~dp0\.."
if not exist sim\build mkdir sim\build

call :run tb_mppt_closed_loop rtl\mppt_po.v tb\panel_model.v tb\tb_mppt_closed_loop.v
call :run smartsolar_tb rtl\smartsolar_top_led.v rtl\sample_timer.v rtl\mppt_po.v rtl\pwm_gen.v rtl\lcd_display.v rtl\lcd_controller.v tb\panel_model.v tb\smartsolar_tb.v
call :run tb_lcd_display rtl\lcd_controller.v rtl\lcd_display.v tb\tb_lcd_display.v
goto :eof

:run
set TOP=%1
shift
iverilog -g2012 -s %TOP% -o sim\build\%TOP%.vvp %1 %2 %3 %4 %5 %6 %7 %8
if errorlevel 1 (echo %TOP%: COMPILE ERROR & goto :eof)
pushd sim\build
vvp %TOP%.vvp | findstr /C:"PASS" /C:"FAIL"
popd
goto :eof
