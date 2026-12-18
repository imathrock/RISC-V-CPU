create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]

# CPU clock = CLOCK_50 / 2^CLK_DIV_LOG2, from the top bit of the divider; keep -divide_by in sync
create_generated_clock -name cpu_clk -source [get_ports CLOCK_50] -divide_by 8 [get_registers {div[2]}]

derive_clock_uncertainty

set_false_path -from [get_ports {KEY[*] SW[*]}]
set_false_path -to   [get_ports {LEDR[*] HEX*}]
