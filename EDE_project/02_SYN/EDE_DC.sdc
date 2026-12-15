# =============================================================================
# EDE_DC.sdc (100 MHz / Period = 10.0 ns)
# [Workstation Reminder]
# Prefer adapting Lab 4 syn/CORE.sdc (or another year's .sdc) on adfp58 so
# N16ADFP environment parameters (set_operating_conditions / set_wire_load_model
# / set_driving_cell) are preserved. Remove any Lab 3 set_multicycle_path!
# =============================================================================

# 1. Clock definition & ideal network
create_clock -name clk -period 10.0 [get_ports clk]
set_dont_touch_network [get_clocks clk]
set_ideal_network      [get_ports clk]
set_fix_hold           [get_clocks clk]
set_clock_uncertainty  0.1 [get_clocks clk]
set_clock_latency      0.5 [get_clocks clk]

# 2. Active-High asynchronous reset (rst)
set_ideal_network      [get_ports rst]
set_dont_touch_network [get_ports rst]
set_false_path -from   [get_ports rst]

# 3. I/O timing delays
set_input_delay  -max 1.0 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  -min 0.2 -clock clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay -max 1.0 -clock clk [all_outputs]
set_output_delay -min 0.2 -clock clk [all_outputs]

# 4. Output load & fanout
set_load 0.05 [all_outputs]
set_max_fanout 20 [all_inputs]
