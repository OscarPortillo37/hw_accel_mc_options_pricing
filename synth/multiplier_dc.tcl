# Run from the repository root with dc_shell -f synth/multiplier_dc.tcl.
# Optional environment variables: STA_TOP, STA_PERIOD, STA_DC_SETUP.
# STA_PERIOD is in the loaded library's time units (normally ns).
set root [file normalize [file join [file dirname [info script]] ..]]
set top multiplier_32_registered
# Synthesize tightly; PrimeTime separately evaluates the 2.55 ns operating budget.
# This is a trial constraint, not a validated post-layout operating period.
set period 2.0
if {[info exists env(STA_TOP)]} { set top $env(STA_TOP) }
if {[info exists env(STA_PERIOD)]} { set period $env(STA_PERIOD) }
if {$top ni {multiplier_32 multiplier_64 multiplier_32_registered multiplier_64_registered logic_timing_demo}} {
    error "Unsupported STA_TOP: $top"
}
if {$period <= 0} { error "STA_PERIOD must be positive" }

# Use the course library configuration, including its search paths and corner.
if {[info exists env(STA_DC_SETUP)]} {
    source $env(STA_DC_SETUP)
} elseif {![info exists target_library] || $target_library eq "" || $target_library eq "your_library.db"} {
    source /home/ecelrc/students/lj22597/vlsi_26/lab3/.synopsys_dc.setup
}
if {![info exists target_library] || $target_library eq ""} {
    error "Load the course .synopsys_dc.setup or set STA_DC_SETUP"
}
set out [file join $root build sta $top]
file mkdir $out
define_design_lib WORK -path [file join $out work]

# Read synthesizable RTL only; src/cmd_fl also contains simulation testbenches.
if {$top eq "logic_timing_demo"} {
    set sources [list [file join $root src logic_timing_demo.sv]]
} else {
    set sources {}
    foreach name {kogge_stone four_radix_decode ppg wallace multiplier} {
        lappend sources [file join $root src multiplier ${name}.sv]
    }
    lappend sources [file join $root src multiplier ${top}.sv]
}
analyze -format sverilog $sources
elaborate $top
current_design $top
link
check_design

# Baseline block characterization with ideal input timing and unloaded outputs.
# Replace these boundary assumptions when integrating with the scoreboard.
if {$top eq "logic_timing_demo" || [string match *_registered $top]} {
    create_clock -name clk -period $period [get_ports i_clk]
} else {
    # Combinational block: virtual clock constrains input-to-output delay.
    create_clock -name clk -period $period
}
set data_inputs [remove_from_collection [all_inputs] [get_ports i_clk]]
set_input_delay 0 -clock clk $data_inputs
set_output_delay 0 -clock clk [all_outputs]
set_input_transition 0 $data_inputs
set_load 0 [all_outputs]
set_clock_uncertainty 0 [get_clocks clk]
set_auto_wire_load_selection false

# Map the combinational multiplier (or the registered logic demo).
compile -map_effort high
change_names -rules verilog -hierarchy
redirect [file join $out design_check.rpt] { check_design }
redirect [file join $out timing_check.rpt] { check_timing }
redirect [file join $out area.rpt] { report_area -hierarchy }
redirect [file join $out clocks.rpt] { report_clock }
redirect [file join $out libraries.rpt] { list_libs }
redirect [file join $out setup.rpt] {
    report_timing -delay_type max -slack_lesser_than 1.0e9 -max_paths 20 -nworst 1 -path_type full -nets -transition_time -capacitance
}
redirect [file join $out register_setup.rpt] {
    if {[sizeof_collection [all_registers]] > 0} {
        report_timing -from [all_registers -clock_pins] -to [all_registers -data_pins] \
            -delay_type max -slack_lesser_than 1.0e9 -max_paths 20 -nworst 1 -path_type full -nets -transition_time -capacitance
    } else {
        puts "No internal registers: use the setup report for input-to-output timing."
    }
}
redirect [file join $out hold.rpt] {
    report_timing -delay_type min -slack_lesser_than 1.0e9 -max_paths 10 -path_type full
}
write -format verilog -hierarchy -output [file join $out mapped.v]
write -format ddc -hierarchy -output [file join $out mapped.ddc]
write_sdc [file join $out constraints.sdc]

# PrimeTime must use the same cell libraries and search paths as synthesis.
set settings [open [file join $out libraries.tcl] w]
puts $settings [list set search_path $search_path]
puts $settings [list set link_path [concat * $target_library]]
close $settings
puts "Reports and mapped netlist written to $out"
exit
