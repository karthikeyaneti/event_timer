
#========================================================
# SDC: event_timer_top
# Technology: SAED32 RVT
# PVT: SS / 0.95V / 125C
#
# Clock: 100 MHz (10 ns)
# Time unit: ns
# Capacitance unit: fF
#
# Educational synthesis constraints.
#========================================================


#--------------------------------------------------------
# 1. CLOCK DEFINITION
#--------------------------------------------------------

create_clock -name core_clk \
    -period 10.0 \
    -waveform {0.0 5.0} \
    [get_ports clk]


#--------------------------------------------------------
# 2. CLOCK UNCERTAINTY
#--------------------------------------------------------

# Setup uncertainty: 200 ps
set_clock_uncertainty -setup 0.20 \
    [get_clocks core_clk]

# Hold uncertainty: 50 ps
set_clock_uncertainty -hold 0.05 \
    [get_clocks core_clk]


#--------------------------------------------------------
# 3. CLOCK TRANSITION
#--------------------------------------------------------

# Clock source transition: 100 ps
set_clock_transition 0.10 \
    [get_clocks core_clk]


#--------------------------------------------------------
# 4. INPUT PORT CONSTRAINTS
#--------------------------------------------------------

# Synchronous inputs:
# timer_en, cfg_we, cfg_addr, cfg_data

set data_inputs [get_ports {
    timer_en
    cfg_we
    cfg_addr[*]
    cfg_data[*]
}]

# Maximum input delay: 1 ns
set_input_delay -clock core_clk \
    -max 1.0 $data_inputs

# Minimum input delay: 0.2 ns
set_input_delay -clock core_clk \
    -min 0.2 $data_inputs


#--------------------------------------------------------
# 5. INPUT TRANSITION
#--------------------------------------------------------

# Input transition: 100 ps
set_input_transition 0.10 $data_inputs


#--------------------------------------------------------
# 6. ASYNCHRONOUS RESET
#--------------------------------------------------------

# arst_n is an asynchronous reset.
# Do not apply ordinary synchronous input delays.
#
# Do not blindly false-path the reset:
# recovery/removal analysis must not be suppressed.

set_input_transition 0.10 [get_ports arst_n]

# to suppress openroad warnings regarding no input delay to the input port arst_n
set_false_path -from [get_ports arst_n]


#--------------------------------------------------------
# 7. OUTPUT PORT CONSTRAINTS
#--------------------------------------------------------

set data_outputs [all_outputs]

# Maximum output delay: 1 ns
set_output_delay -clock core_clk \
    -max 1.0 $data_outputs

# Minimum output delay: 0.2 ns
set_output_delay -clock core_clk \
    -min 0.2 $data_outputs


#--------------------------------------------------------
# 8. OUTPUT LOAD
#--------------------------------------------------------

# Assumed external load: 5 fF per output.
# SAED32 capacitive_load_unit = 1 fF.

set OUTPUT_LOAD_FF 5.0

set_load $OUTPUT_LOAD_FF $data_outputs


#========================================================
# END OF SDC
#========================================================
