# Usage with Vitis IDE:
# In Vitis IDE create a Single Application Debug launch configuration,
# change the debug type to 'Attach to running target' and provide this 
# tcl script in 'Execute Script' option.
# Path of this script: C:\Users\chatu\Documents\am-demod\hdl\projects\antsdre200\antsdre200.sdk\my-app_system\_ide\scripts\debugger_my-app-default.tcl
# 
# 
# Usage with xsct:
# To debug using xsct, launch xsct and run below command
# source C:\Users\chatu\Documents\am-demod\hdl\projects\antsdre200\antsdre200.sdk\my-app_system\_ide\scripts\debugger_my-app-default.tcl
# 
connect -url tcp:127.0.0.1:3121
targets -set -nocase -filter {name =~"APU*"}
rst -system
after 3000
targets -set -filter {jtag_cable_name =~ "Digilent JTAG-HS3 210299C0F101" && level==0 && jtag_device_ctx=="jsn-JTAG-HS3-210299C0F101-23727093-0"}
fpga -file C:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.sdk/my-app/_ide/bitstream/system_top.bit
targets -set -nocase -filter {name =~"APU*"}
loadhw -hw C:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.sdk/system_top/export/system_top/hw/system_top.xsa -mem-ranges [list {0x40000000 0xbfffffff}] -regs
configparams force-mem-access 1
targets -set -nocase -filter {name =~"APU*"}
source C:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.sdk/my-app/_ide/psinit/ps7_init.tcl
ps7_init
ps7_post_config
targets -set -nocase -filter {name =~ "*A9*#0"}
dow C:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.sdk/my-app/Debug/my-app.elf
configparams force-mem-access 0
targets -set -nocase -filter {name =~ "*A9*#0"}
con
