# Run in the Vivado Tcl Console with antsdre200.xpr open.
set scope_bd [get_files */system.bd]
open_bd_design $scope_bd
update_module_reference system_iq_fft_czt_axi_0_0

foreach name {czt_scope czt_trigger_1khz} {
    set pin [get_bd_pins iq_fft_czt_axi_0/$name]
    set port [get_bd_ports -quiet $name]
    if {[llength $port] == 0} {
        set port [create_bd_port -dir O $name]
    }
    set net [get_bd_nets -quiet -of_objects $port]
    if {[llength $net] == 0} {
        connect_bd_net $pin $port
    } elseif {$net ne [get_bd_nets -quiet -of_objects $pin]} {
        error "The $name external port is already connected to a different net."
    }
}
validate_bd_design
save_bd_design
generate_target all $scope_bd
make_wrapper -top -force $scope_bd
update_compile_order -fileset sources_1
