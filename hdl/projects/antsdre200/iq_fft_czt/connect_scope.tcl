# Run in the Vivado Tcl Console with antsdre200.xpr open.
set trigger_rtl [file normalize [file join [file dirname [info script]] czt_trigger_1khz.v]]
if {[llength [get_files -quiet $trigger_rtl]] == 0} {
    add_files -norecurse $trigger_rtl
}
update_compile_order -fileset sources_1

set scope_bd [get_files */system.bd]
open_bd_design $scope_bd
update_module_reference system_iq_fft_czt_axi_0_0

set scope_pin [get_bd_pins iq_fft_czt_axi_0/czt_scope]
set scope_port [get_bd_ports -quiet czt_scope]
if {[llength $scope_port] == 0} {
    set scope_port [create_bd_port -dir O czt_scope]
}
set scope_net [get_bd_nets -quiet -of_objects $scope_port]
if {[llength $scope_net] == 0} {
    connect_bd_net $scope_pin $scope_port
} elseif {$scope_net ne [get_bd_nets -quiet -of_objects $scope_pin]} {
    error "The czt_scope external port is already connected to a different net."
}
set czt_cell iq_fft_czt_axi_0
foreach {port direction} {
    czt_spi_owner O czt_spi_csn O czt_spi_clk O czt_spi_mosi O czt_spi_miso I
} {
    set pin [get_bd_pins $czt_cell/$port]
    set external [get_bd_ports -quiet $port]
    if {[llength $external] == 0} {
        set external [create_bd_port -dir $direction $port]
    }
    set net [get_bd_nets -quiet -of_objects $external]
    if {[llength $net] == 0} {
        connect_bd_net $pin $external
    } elseif {$net ne [get_bd_nets -quiet -of_objects $pin]} {
        error "$port is already connected to a different net."
    }
}
set trigger_cell czt_trigger_1khz_0
if {[llength [get_bd_cells -quiet $trigger_cell]] == 0} {
    create_bd_cell -type module -reference czt_trigger_1khz $trigger_cell
}
foreach {generator_pin czt_pin} {clk s_axi_aclk resetn s_axi_aresetn} {
    set pin [get_bd_pins $trigger_cell/$generator_pin]
    set source_net [get_bd_nets -of_objects [get_bd_pins $czt_cell/$czt_pin]]
    if {[llength [get_bd_nets -quiet -of_objects $pin]] == 0} {
        connect_bd_net -net $source_net $pin
    }
}
set trigger_port [get_bd_ports -quiet czt_trigger]
if {[llength $trigger_port] == 0} {
    set trigger_port [create_bd_port -dir O czt_trigger]
}
set trigger_output [get_bd_pins $trigger_cell/trigger_out]
foreach sink [list [get_bd_pins $czt_cell/trigger_in] $trigger_port] {
    set sink_net [get_bd_nets -quiet -of_objects $sink]
    if {[llength $sink_net] == 0} {
        connect_bd_net $trigger_output $sink
    } elseif {$sink_net ne [get_bd_nets -quiet -of_objects $trigger_output]} {
        error "$sink is already connected to a different net."
    }
}

validate_bd_design
save_bd_design
generate_target all $scope_bd
make_wrapper -top -force $scope_bd
update_compile_order -fileset sources_1
