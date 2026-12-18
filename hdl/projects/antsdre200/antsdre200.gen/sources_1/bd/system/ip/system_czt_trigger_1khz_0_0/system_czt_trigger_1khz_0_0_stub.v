// Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
// Date        : Fri Dec 18 12:18:46 2026
// Host        : meow running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_czt_trigger_1khz_0_0/system_czt_trigger_1khz_0_0_stub.v
// Design      : system_czt_trigger_1khz_0_0
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7z020clg400-2
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* X_CORE_INFO = "czt_trigger_1khz,Vivado 2021.1" *)
module system_czt_trigger_1khz_0_0(clk, resetn, trigger_out)
/* synthesis syn_black_box black_box_pad_pin="clk,resetn,trigger_out" */;
  input clk;
  input resetn;
  output trigger_out;
endmodule
