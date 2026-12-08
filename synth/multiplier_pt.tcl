# Run after multiplier_dc.tcl with pt_shell -f synth/multiplier_pt.tcl.
# STA_TOP must match the synthesis run.
set root [file normalize [file join [file dirname [info script]] ..]]
set top multiplier_32
if {[info exists env(STA_TOP)]} { set top $env(STA_TOP) }
if {$top ni {multiplier_32 multiplier_64}} { error "STA_TOP must be multiplier_32 or multiplier_64" }
set out [file join $root build sta $top]
source [file join $out libraries.tcl]
read_verilog [file join $out mapped.v]
current_design $top
link_design $top
read_sdc [file join $out constraints.sdc]
update_timing
redirect [file join $out pt_units.rpt] { report_units }
redirect [file join $out pt_check.rpt] { check_timing -verbose }
redirect [file join $out pt_setup.rpt] {
    report_timing -delay_type max -max_paths 20 -nworst 1 -path_type full \
        -nets -transition_time -capacitance
}
redirect [file join $out pt_register_setup.rpt] {
    report_timing -from [all_registers -output_pins] -to [all_registers -data_pins] \
        -delay_type max -max_paths 20 -nworst 1 -path_type full \
        -nets -transition_time -capacitance
}
redirect [file join $out pt_hold.rpt] {
    report_timing -delay_type min -max_paths 10 -path_type full
}
redirect [file join $out pt_coverage.rpt] { report_analysis_coverage }
puts "Pre-layout PrimeTime reports written to $out"
exit
