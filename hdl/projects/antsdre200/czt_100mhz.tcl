# Source with the existing system block design open after refreshing adc_czt.
# Only the ADC processing domain is rewired. FCLK0 must be configured to 100 MHz.
set czt_cells [get_bd_cells -quiet adc_czt_0]
if {[llength $czt_cells] == 0} {
    set czt_cells [get_bd_cells -quiet rx1_czt]
}
if {[llength $czt_cells] != 1} {
    error "Expected one adc_czt module reference, found [llength $czt_cells]"
}
set czt_clock [get_bd_pins sys_ps7/FCLK_CLK0]
set czt_reset [get_bd_pins sys_rstgen/peripheral_reset]
set czt_resetn [get_bd_pins sys_rstgen/peripheral_aresetn]
if {[get_property CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ [get_bd_cells sys_ps7]] != 100.0} {
    error "Configure PS FCLK0 to 100 MHz before applying this script"
}
foreach {destination source} [list     util_ad9361_adc_fifo/dout_clk $czt_clock     $czt_cells/clk $czt_clock     util_ad9361_adc_pack/clk $czt_clock     axi_ad9361_adc_dma/fifo_wr_clk $czt_clock     util_ad9361_adc_fifo/dout_rstn $czt_resetn     $czt_cells/reset $czt_reset     util_ad9361_adc_pack/reset $czt_reset] {
    set pin [get_bd_pins $destination]
    if {[llength $pin] != 1} {error "Missing pin $destination"}
    set nets [get_bd_nets -quiet -of_objects $pin]
    if {[llength $nets]} {disconnect_bd_net $nets $pin}
    connect_bd_net $source $pin
}
validate_bd_design
save_bd_design
puts "ADC FIFO output, CZT, packer and ADC DMA FIFO input use FCLK0 at 100 MHz."
