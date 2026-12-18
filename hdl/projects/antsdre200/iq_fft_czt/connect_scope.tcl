# Run in the Vivado Tcl Console with antsdre200.xpr open.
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
validate_bd_design
save_bd_design
generate_target all $scope_bd
make_wrapper -top -force $scope_bd
update_compile_order -fileset sources_1
