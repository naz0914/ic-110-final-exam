# Stage 2: Logic Synthesis (Synopsys Design Compiler)
# Prerequisite: copy .synopsys_dc.setup from Lab 3/4/5 syn/ into this folder

read_file -format verilog ../01_RTL/EDE.v
current_design EDE
link
uniquify

source EDE_DC.sdc
check_design > check_design.rpt

# Eliminate assign / tri statements before synthesis so Innovus imports cleanly
set verilogout_no_tri true
set_fix_multiple_port_nets -all -buffer_constants

compile_ultra

# Timing (Setup + Hold), Area, Power reports
report_timing -delay_type max -max_paths 10 > timing_max.rpt
report_timing -delay_type min -max_paths 10 > timing_min.rpt
report_area   -hierarchy                    > area.rpt
report_power  -hierarchy                    > power.rpt

# Export Gate-Level Netlist, DDC, SDF, SDC
change_names -rules verilog -hierarchy
write -format verilog -hierarchy -output EDE_syn.v
write -format ddc     -hierarchy -output EDE_syn.ddc
write_sdf -version 2.1 -context verilog EDE_syn.sdf
write_sdc EDE_syn.sdc
exit
