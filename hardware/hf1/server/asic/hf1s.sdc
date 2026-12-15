# Exploratory 50 MHz integration budget in ns. No timing closure implied.
create_clock -name core -period 20.0 [get_ports clk]
set_clock_uncertainty 0.5 [get_clocks core]
set_input_delay  4.0 -clock core [get_ports {rst commands[*] lanes[*] in_valid out_ready}]
set_output_delay 4.0 -clock core [all_outputs]
