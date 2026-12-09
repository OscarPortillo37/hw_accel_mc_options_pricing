# Run after multiplier_dc.tcl with pt_shell -f synth/multiplier_pt.tcl.
# STA_TOP must match the synthesis run.
set root [file normalize [file join [file dirname [info script]] ..]]
set top multiplier_32
if {[info exists env(STA_TOP)]} { set top $env(STA_TOP) }
if {$top ni {multiplier_32 multiplier_64 logic_timing_demo}} {
    error "STA_TOP must be multiplier_32, multiplier_64, or logic_timing_demo"
}
set out [file join $root build sta $top]
source [file join $out libraries.tcl]
read_verilog [file join $out mapped.v]
current_design $top
link_design $top
read_sdc [file join $out constraints.sdc]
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
