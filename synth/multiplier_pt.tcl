# Run after multiplier_dc.tcl with pt_shell -f synth/multiplier_pt.tcl.
# STA_TOP must match the synthesis run.
set root [file normalize [file join [file dirname [info script]] ..]]
set top multiplier_32_registered
if {[info exists env(STA_TOP)]} { set top $env(STA_TOP) }
if {$top ni {multiplier_32 multiplier_64 multiplier_32_registered multiplier_64_registered logic_timing_demo}} {
    error "Unsupported STA_TOP: $top"
}
set out [file join $root build sta $top]
source [file join $out libraries.tcl]
read_verilog [file join $out mapped.v]
current_design $top
link_design $top
read_sdc [file join $out constraints.sdc]
# Change only the analysis clock; retain the netlist synthesized at STA_PERIOD.
set analysis_period 2.55
if {[info exists env(STA_ANALYSIS_PERIOD)]} {
    set analysis_period $env(STA_ANALYSIS_PERIOD)
}
if {$analysis_period <= 0} { error "STA_ANALYSIS_PERIOD must be positive" }
if {$top eq "logic_timing_demo" || [string match *_registered $top]} {
    create_clock -name clk -period $analysis_period [get_ports i_clk]
} else {
    create_clock -name clk -period $analysis_period
}
update_timing
# With multiple paths requested, explicitly include positive-slack paths.
set_app_var timing_report_always_use_valid_start_end_points true
redirect [file join $out pt_units.rpt] { report_units }
redirect [file join $out pt_check.rpt] { check_timing -verbose }
redirect [file join $out pt_setup.rpt] {
    report_timing -delay_type max -slack_lesser_than 1.0e9 -max_paths 20 -nworst 1 -path_type full \
        -nets -transition_time -capacitance
}
redirect [file join $out pt_register_setup.rpt] {
    if {[sizeof_collection [all_registers]] > 0} {
        report_timing -from [all_registers -clock_pins] -to [all_registers -data_pins] \
            -delay_type max -slack_lesser_than 1.0e9 -max_paths 20 -nworst 1 -path_type full \
            -nets -transition_time -capacitance
    } else {
        puts "No internal registers: use the setup report for input-to-output timing."
    }
}
redirect [file join $out pt_hold.rpt] {
    report_timing -delay_type min -slack_lesser_than 1.0e9 -max_paths 10 -path_type full
}
redirect [file join $out pt_coverage.rpt] { report_analysis_coverage }
redirect [file join $out pt_disabled_arcs.rpt] { report_disable_timing }
puts "Pre-layout PrimeTime reports written to $out"
exit
