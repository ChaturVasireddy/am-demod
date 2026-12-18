// Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
// Date        : Fri Dec 18 12:18:46 2026
// Host        : meow running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode funcsim
//               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_czt_trigger_1khz_0_0/system_czt_trigger_1khz_0_0_sim_netlist.v
// Design      : system_czt_trigger_1khz_0_0
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xc7z020clg400-2
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "system_czt_trigger_1khz_0_0,czt_trigger_1khz,{}" *) (* DowngradeIPIdentifiedWarnings = "yes" *) (* IP_DEFINITION_SOURCE = "module_ref" *) 
(* X_CORE_INFO = "czt_trigger_1khz,Vivado 2021.1" *) 
(* NotValidForBitStream *)
module system_czt_trigger_1khz_0_0
   (clk,
    resetn,
    trigger_out);
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *) (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME clk, ASSOCIATED_RESET resetn, FREQ_HZ 150000000, FREQ_TOLERANCE_HZ 0, PHASE 0.0, CLK_DOMAIN system_sys_ps7_0_FCLK_CLK0, INSERT_VIP 0" *) input clk;
  (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 resetn RST" *) (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME resetn, POLARITY ACTIVE_LOW, INSERT_VIP 0" *) input resetn;
  output trigger_out;

  wire clk;
  wire resetn;
  wire trigger_out;

  system_czt_trigger_1khz_0_0_czt_trigger_1khz inst
       (.clk(clk),
        .resetn(resetn),
        .trigger_out(trigger_out));
endmodule

(* ORIG_REF_NAME = "czt_trigger_1khz" *) 
module system_czt_trigger_1khz_0_0_czt_trigger_1khz
   (trigger_out,
    clk,
    resetn);
  output trigger_out;
  input clk;
  input resetn;

  wire clk;
  wire [16:0]count;
  wire count0_carry__0_n_0;
  wire count0_carry__0_n_1;
  wire count0_carry__0_n_2;
  wire count0_carry__0_n_3;
  wire count0_carry__1_n_0;
  wire count0_carry__1_n_1;
  wire count0_carry__1_n_2;
  wire count0_carry__1_n_3;
  wire count0_carry__2_n_1;
  wire count0_carry__2_n_2;
  wire count0_carry__2_n_3;
  wire count0_carry_n_0;
  wire count0_carry_n_1;
  wire count0_carry_n_2;
  wire count0_carry_n_3;
  wire [16:0]count_0;
  wire [16:1]data0;
  wire p_0_in;
  wire resetn;
  wire trigger_out;
  wire trigger_out_i_2_n_0;
  wire trigger_out_i_3_n_0;
  wire trigger_out_i_4_n_0;
  wire trigger_out_i_5_n_0;
  wire trigger_out_i_6_n_0;
  wire [3:3]NLW_count0_carry__2_CO_UNCONNECTED;

  (* ADDER_THRESHOLD = "35" *) 
  CARRY4 count0_carry
       (.CI(1'b0),
        .CO({count0_carry_n_0,count0_carry_n_1,count0_carry_n_2,count0_carry_n_3}),
        .CYINIT(count[0]),
        .DI({1'b0,1'b0,1'b0,1'b0}),
        .O(data0[4:1]),
        .S(count[4:1]));
  (* ADDER_THRESHOLD = "35" *) 
  CARRY4 count0_carry__0
       (.CI(count0_carry_n_0),
        .CO({count0_carry__0_n_0,count0_carry__0_n_1,count0_carry__0_n_2,count0_carry__0_n_3}),
        .CYINIT(1'b0),
        .DI({1'b0,1'b0,1'b0,1'b0}),
        .O(data0[8:5]),
        .S(count[8:5]));
  (* ADDER_THRESHOLD = "35" *) 
  CARRY4 count0_carry__1
       (.CI(count0_carry__0_n_0),
        .CO({count0_carry__1_n_0,count0_carry__1_n_1,count0_carry__1_n_2,count0_carry__1_n_3}),
        .CYINIT(1'b0),
        .DI({1'b0,1'b0,1'b0,1'b0}),
        .O(data0[12:9]),
        .S(count[12:9]));
  (* ADDER_THRESHOLD = "35" *) 
  CARRY4 count0_carry__2
       (.CI(count0_carry__1_n_0),
        .CO({NLW_count0_carry__2_CO_UNCONNECTED[3],count0_carry__2_n_1,count0_carry__2_n_2,count0_carry__2_n_3}),
        .CYINIT(1'b0),
        .DI({1'b0,1'b0,1'b0,1'b0}),
        .O(data0[16:13]),
        .S(count[16:13]));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT1 #(
    .INIT(2'h1)) 
    \count[0]_i_1 
       (.I0(count[0]),
        .O(count_0[0]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[10]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[10]),
        .O(count_0[10]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[11]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[11]),
        .O(count_0[11]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[12]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[12]),
        .O(count_0[12]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[13]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[13]),
        .O(count_0[13]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[14]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[14]),
        .O(count_0[14]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[15]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[15]),
        .O(count_0[15]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[16]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[16]),
        .O(count_0[16]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[1]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[1]),
        .O(count_0[1]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[2]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[2]),
        .O(count_0[2]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[3]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[3]),
        .O(count_0[3]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[4]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[4]),
        .O(count_0[4]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[5]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[5]),
        .O(count_0[5]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[6]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[6]),
        .O(count_0[6]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[7]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[7]),
        .O(count_0[7]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[8]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[8]),
        .O(count_0[8]));
  LUT5 #(
    .INIT(32'hFFFE0000)) 
    \count[9]_i_1 
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(data0[9]),
        .O(count_0[9]));
  FDRE \count_reg[0] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[0]),
        .Q(count[0]),
        .R(p_0_in));
  FDRE \count_reg[10] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[10]),
        .Q(count[10]),
        .R(p_0_in));
  FDRE \count_reg[11] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[11]),
        .Q(count[11]),
        .R(p_0_in));
  FDRE \count_reg[12] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[12]),
        .Q(count[12]),
        .R(p_0_in));
  FDRE \count_reg[13] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[13]),
        .Q(count[13]),
        .R(p_0_in));
  FDRE \count_reg[14] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[14]),
        .Q(count[14]),
        .R(p_0_in));
  FDRE \count_reg[15] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[15]),
        .Q(count[15]),
        .R(p_0_in));
  FDRE \count_reg[16] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[16]),
        .Q(count[16]),
        .R(p_0_in));
  FDRE \count_reg[1] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[1]),
        .Q(count[1]),
        .R(p_0_in));
  FDRE \count_reg[2] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[2]),
        .Q(count[2]),
        .R(p_0_in));
  FDRE \count_reg[3] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[3]),
        .Q(count[3]),
        .R(p_0_in));
  FDRE \count_reg[4] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[4]),
        .Q(count[4]),
        .R(p_0_in));
  FDRE \count_reg[5] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[5]),
        .Q(count[5]),
        .R(p_0_in));
  FDRE \count_reg[6] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[6]),
        .Q(count[6]),
        .R(p_0_in));
  FDRE \count_reg[7] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[7]),
        .Q(count[7]),
        .R(p_0_in));
  FDRE \count_reg[8] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[8]),
        .Q(count[8]),
        .R(p_0_in));
  FDRE \count_reg[9] 
       (.C(clk),
        .CE(1'b1),
        .D(count_0[9]),
        .Q(count[9]),
        .R(p_0_in));
  LUT1 #(
    .INIT(2'h1)) 
    trigger_out_i_1
       (.I0(resetn),
        .O(p_0_in));
  LUT5 #(
    .INIT(32'hFFFE0001)) 
    trigger_out_i_2
       (.I0(trigger_out_i_3_n_0),
        .I1(trigger_out_i_4_n_0),
        .I2(trigger_out_i_5_n_0),
        .I3(trigger_out_i_6_n_0),
        .I4(trigger_out),
        .O(trigger_out_i_2_n_0));
  LUT4 #(
    .INIT(16'hDFFF)) 
    trigger_out_i_3
       (.I0(count[4]),
        .I1(count[3]),
        .I2(count[6]),
        .I3(count[5]),
        .O(trigger_out_i_3_n_0));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT5 #(
    .INIT(32'hDFFFFFFF)) 
    trigger_out_i_4
       (.I0(count[0]),
        .I1(count[15]),
        .I2(count[16]),
        .I3(count[2]),
        .I4(count[1]),
        .O(trigger_out_i_4_n_0));
  LUT4 #(
    .INIT(16'hFFEF)) 
    trigger_out_i_5
       (.I0(count[12]),
        .I1(count[11]),
        .I2(count[13]),
        .I3(count[14]),
        .O(trigger_out_i_5_n_0));
  LUT4 #(
    .INIT(16'hFFDF)) 
    trigger_out_i_6
       (.I0(count[7]),
        .I1(count[8]),
        .I2(count[10]),
        .I3(count[9]),
        .O(trigger_out_i_6_n_0));
  (* X_INTERFACE_IGNORE = "true" *) 
  FDRE trigger_out_reg
       (.C(clk),
        .CE(1'b1),
        .D(trigger_out_i_2_n_0),
        .Q(trigger_out),
        .R(p_0_in));
endmodule
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;
    parameter GRES_WIDTH = 10000;
    parameter GRES_START = 10000;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
    wire GRESTORE;
    tri1 p_up_tmp;
    tri (weak1, strong0) PLL_LOCKG = p_up_tmp;

    wire PROGB_GLBL;
    wire CCLKO_GLBL;
    wire FCSBO_GLBL;
    wire [3:0] DO_GLBL;
    wire [3:0] DI_GLBL;
   
    reg GSR_int;
    reg GTS_int;
    reg PRLD_int;
    reg GRESTORE_int;

//--------   JTAG Globals --------------
    wire JTAG_TDO_GLBL;
    wire JTAG_TCK_GLBL;
    wire JTAG_TDI_GLBL;
    wire JTAG_TMS_GLBL;
    wire JTAG_TRST_GLBL;

    reg JTAG_CAPTURE_GLBL;
    reg JTAG_RESET_GLBL;
    reg JTAG_SHIFT_GLBL;
    reg JTAG_UPDATE_GLBL;
    reg JTAG_RUNTEST_GLBL;

    reg JTAG_SEL1_GLBL = 0;
    reg JTAG_SEL2_GLBL = 0 ;
    reg JTAG_SEL3_GLBL = 0;
    reg JTAG_SEL4_GLBL = 0;

    reg JTAG_USER_TDO1_GLBL = 1'bz;
    reg JTAG_USER_TDO2_GLBL = 1'bz;
    reg JTAG_USER_TDO3_GLBL = 1'bz;
    reg JTAG_USER_TDO4_GLBL = 1'bz;

    assign (strong1, weak0) GSR = GSR_int;
    assign (strong1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;
    assign (strong1, weak0) GRESTORE = GRESTORE_int;

    initial begin
	GSR_int = 1'b1;
	PRLD_int = 1'b1;
	#(ROC_WIDTH)
	GSR_int = 1'b0;
	PRLD_int = 1'b0;
    end

    initial begin
	GTS_int = 1'b1;
	#(TOC_WIDTH)
	GTS_int = 1'b0;
    end

    initial begin 
	GRESTORE_int = 1'b0;
	#(GRES_START);
	GRESTORE_int = 1'b1;
	#(GRES_WIDTH);
	GRESTORE_int = 1'b0;
    end

endmodule
`endif
