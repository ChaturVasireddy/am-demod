# Run from a Vivado command prompt. See README.md for arguments and limits.
set source_dir [file dirname [file normalize [info script]]]
set output_dir [file normalize [expr {$argc > 0 ? [lindex $argv 0] : "iq_czt_ooc"}]]
set adc_period [expr {$argc > 1 ? [lindex $argv 1] : 31.25}]
if {![string is double -strict $adc_period] || $adc_period <= 0} {
    error "ADC clock period must be positive and expressed in ns"
}
file mkdir $output_dir

set clocks_xdc [file join $output_dir clocks.xdc]
set handle [open $clocks_xdc w]
puts $handle {create_clock -name czt_aclk -period 6.666666 [get_ports s_axi_aclk]}
puts $handle [format {create_clock -name czt_adc_clk -period %s [get_ports adc_clk]} $adc_period]
puts $handle {set_clock_groups -asynchronous -group [get_clocks czt_aclk] -group [get_clocks czt_adc_clk]}
close $handle

read_verilog [list [file join $source_dir iq_fft_czt_axi.v] \
                   [file join $source_dir iq_czt_fft2048.v] \
                   [file join $source_dir iq_fft_czt_roms.v]]
read_xdc $clocks_xdc
synth_design -top iq_fft_czt_axi -part xc7z020clg400-2 -mode out_of_context
report_utilization -hierarchical -file [file join $output_dir utilization_synth.rpt]
opt_design
place_design
phys_opt_design
route_design
report_utilization -hierarchical -file [file join $output_dir utilization_routed.rpt]
report_timing_summary -check_timing_verbose -file [file join $output_dir timing_routed.rpt]
report_cdc -details -file [file join $output_dir cdc_routed.rpt]
write_checkpoint -force [file join $output_dir iq_fft_czt_routed.dcp]
