// Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
// Date        : Fri Dec 18 18:13:42 2026
// Host        : meow running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_iq_fft_czt_axi_0_0/system_iq_fft_czt_axi_0_0_stub.v
// Design      : system_iq_fft_czt_axi_0_0
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7z020clg400-2
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* X_CORE_INFO = "iq_fft_czt_axi,Vivado 2021.1" *)
module system_iq_fft_czt_axi_0_0(adc_clk, adc_rst, adc_valid_i0, adc_valid_q0, 
  adc_data_i0, adc_data_q0, czt_scope, trigger_in, czt_spi_owner, czt_spi_csn, czt_spi_clk, 
  czt_spi_mosi, czt_spi_miso, s_axi_aclk, s_axi_aresetn, s_axi_awaddr, s_axi_awprot, 
  s_axi_awvalid, s_axi_awready, s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready, 
  s_axi_bresp, s_axi_bvalid, s_axi_bready, s_axi_araddr, s_axi_arprot, s_axi_arvalid, 
  s_axi_arready, s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready)
/* synthesis syn_black_box black_box_pad_pin="adc_clk,adc_rst,adc_valid_i0,adc_valid_q0,adc_data_i0[15:0],adc_data_q0[15:0],czt_scope,trigger_in,czt_spi_owner,czt_spi_csn,czt_spi_clk,czt_spi_mosi,czt_spi_miso,s_axi_aclk,s_axi_aresetn,s_axi_awaddr[5:0],s_axi_awprot[2:0],s_axi_awvalid,s_axi_awready,s_axi_wdata[31:0],s_axi_wstrb[3:0],s_axi_wvalid,s_axi_wready,s_axi_bresp[1:0],s_axi_bvalid,s_axi_bready,s_axi_araddr[5:0],s_axi_arprot[2:0],s_axi_arvalid,s_axi_arready,s_axi_rdata[31:0],s_axi_rresp[1:0],s_axi_rvalid,s_axi_rready" */;
  input adc_clk;
  input adc_rst;
  input adc_valid_i0;
  input adc_valid_q0;
  input [15:0]adc_data_i0;
  input [15:0]adc_data_q0;
  output czt_scope;
  input trigger_in;
  output czt_spi_owner;
  output czt_spi_csn;
  output czt_spi_clk;
  output czt_spi_mosi;
  input czt_spi_miso;
  input s_axi_aclk;
  input s_axi_aresetn;
  input [5:0]s_axi_awaddr;
  input [2:0]s_axi_awprot;
  input s_axi_awvalid;
  output s_axi_awready;
  input [31:0]s_axi_wdata;
  input [3:0]s_axi_wstrb;
  input s_axi_wvalid;
  output s_axi_wready;
  output [1:0]s_axi_bresp;
  output s_axi_bvalid;
  input s_axi_bready;
  input [5:0]s_axi_araddr;
  input [2:0]s_axi_arprot;
  input s_axi_arvalid;
  output s_axi_arready;
  output [31:0]s_axi_rdata;
  output [1:0]s_axi_rresp;
  output s_axi_rvalid;
  input s_axi_rready;
endmodule
