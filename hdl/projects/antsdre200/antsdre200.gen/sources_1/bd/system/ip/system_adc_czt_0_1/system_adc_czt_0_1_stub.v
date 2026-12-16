// Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
// Date        : Wed Dec 16 13:30:39 2026
// Host        : meow running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_adc_czt_0_1/system_adc_czt_0_1_stub.v
// Design      : system_adc_czt_0_1
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7z020clg400-2
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* X_CORE_INFO = "adc_czt,Vivado 2021.1" *)
module system_adc_czt_0_1(clk, reset, fifo_overflow, sample_valid, 
  sample_i, sample_q, bin_valid, pack_enable, acquisition_busy, fifo_wr_data_0, fifo_wr_data_1, 
  fifo_wr_data_2, fifo_wr_data_3)
/* synthesis syn_black_box black_box_pad_pin="clk,reset,fifo_overflow,sample_valid,sample_i[15:0],sample_q[15:0],bin_valid,pack_enable,acquisition_busy,fifo_wr_data_0[15:0],fifo_wr_data_1[15:0],fifo_wr_data_2[15:0],fifo_wr_data_3[15:0]" */;
  input clk;
  input reset;
  input fifo_overflow;
  input sample_valid;
  input [15:0]sample_i;
  input [15:0]sample_q;
  output bin_valid;
  output pack_enable;
  output acquisition_busy;
  output [15:0]fifo_wr_data_0;
  output [15:0]fifo_wr_data_1;
  output [15:0]fifo_wr_data_2;
  output [15:0]fifo_wr_data_3;
endmodule
