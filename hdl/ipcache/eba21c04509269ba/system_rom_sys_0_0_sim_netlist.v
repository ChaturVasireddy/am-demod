// Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
// Date        : Sat Sep  5 17:47:35 2026
// Host        : CHATURVASIR0775 running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode funcsim -rename_top decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix -prefix
//               decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix_ system_rom_sys_0_0_sim_netlist.v
// Design      : system_rom_sys_0_0
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xc7z020clg400-2
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix_sysid_rom
   (rom_data,
    rom_addr,
    clk);
  output [24:0]rom_data;
  input [8:0]rom_addr;
  input clk;

  wire clk;
  wire [8:0]rom_addr;
  wire [24:0]rom_data;
  wire \rom_data[10]_i_1_n_0 ;
  wire \rom_data[11]_i_1_n_0 ;
  wire \rom_data[12]_i_1_n_0 ;
  wire \rom_data[12]_i_2_n_0 ;
  wire \rom_data[12]_i_3_n_0 ;
  wire \rom_data[13]_i_1_n_0 ;
  wire \rom_data[13]_i_2_n_0 ;
  wire \rom_data[13]_i_3_n_0 ;
  wire \rom_data[16]_i_1_n_0 ;
  wire \rom_data[16]_i_2_n_0 ;
  wire \rom_data[19]_i_1_n_0 ;
  wire \rom_data[1]_i_1_n_0 ;
  wire \rom_data[1]_i_2_n_0 ;
  wire \rom_data[20]_i_1_n_0 ;
  wire \rom_data[20]_i_2_n_0 ;
  wire \rom_data[21]_i_1_n_0 ;
  wire \rom_data[21]_i_2_n_0 ;
  wire \rom_data[22]_i_1_n_0 ;
  wire \rom_data[22]_i_2_n_0 ;
  wire \rom_data[24]_i_1_n_0 ;
  wire \rom_data[24]_i_2_n_0 ;
  wire \rom_data[25]_i_1_n_0 ;
  wire \rom_data[25]_i_2_n_0 ;
  wire \rom_data[27]_i_1_n_0 ;
  wire \rom_data[27]_i_2_n_0 ;
  wire \rom_data[27]_i_3_n_0 ;
  wire \rom_data[28]_i_1_n_0 ;
  wire \rom_data[28]_i_2_n_0 ;
  wire \rom_data[29]_i_1_n_0 ;
  wire \rom_data[29]_i_2_n_0 ;
  wire \rom_data[29]_i_3_n_0 ;
  wire \rom_data[2]_i_1_n_0 ;
  wire \rom_data[2]_i_2_n_0 ;
  wire \rom_data[30]_i_1_n_0 ;
  wire \rom_data[30]_i_2_n_0 ;
  wire \rom_data[30]_i_3_n_0 ;
  wire \rom_data[31]_i_1_n_0 ;
  wire \rom_data[31]_i_2_n_0 ;
  wire \rom_data[3]_i_1_n_0 ;
  wire \rom_data[3]_i_2_n_0 ;
  wire \rom_data[3]_i_3_n_0 ;
  wire \rom_data[4]_i_1_n_0 ;
  wire \rom_data[4]_i_2_n_0 ;
  wire \rom_data[5]_i_1_n_0 ;
  wire \rom_data[5]_i_2_n_0 ;
  wire \rom_data[6]_i_1_n_0 ;
  wire \rom_data[6]_i_2_n_0 ;
  wire \rom_data[7]_i_1_n_0 ;
  wire \rom_data[7]_i_2_n_0 ;
  wire \rom_data[8]_i_1_n_0 ;
  wire \rom_data[8]_i_2_n_0 ;
  wire \rom_data[9]_i_1_n_0 ;

  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[10]_i_1 
       (.I0(\rom_data[30]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[27]_i_3_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[10]_i_1_n_0 ));
  LUT5 #(
    .INIT(32'h20000000)) 
    \rom_data[11]_i_1 
       (.I0(rom_addr[8]),
        .I1(rom_addr[1]),
        .I2(\rom_data[30]_i_2_n_0 ),
        .I3(rom_addr[6]),
        .I4(rom_addr[7]),
        .O(\rom_data[11]_i_1_n_0 ));
  LUT5 #(
    .INIT(32'h80800300)) 
    \rom_data[12]_i_1 
       (.I0(\rom_data[12]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[12]_i_3_n_0 ),
        .I4(rom_addr[8]),
        .O(\rom_data[12]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000004000800)) 
    \rom_data[12]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[5]),
        .I3(rom_addr[3]),
        .I4(rom_addr[0]),
        .I5(rom_addr[2]),
        .O(\rom_data[12]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000070000000000)) 
    \rom_data[12]_i_3 
       (.I0(rom_addr[0]),
        .I1(rom_addr[1]),
        .I2(rom_addr[4]),
        .I3(rom_addr[5]),
        .I4(rom_addr[3]),
        .I5(rom_addr[2]),
        .O(\rom_data[12]_i_3_n_0 ));
  LUT5 #(
    .INIT(32'h80800300)) 
    \rom_data[13]_i_1 
       (.I0(\rom_data[13]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[13]_i_3_n_0 ),
        .I4(rom_addr[8]),
        .O(\rom_data[13]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000000007000)) 
    \rom_data[13]_i_2 
       (.I0(rom_addr[0]),
        .I1(rom_addr[1]),
        .I2(rom_addr[4]),
        .I3(rom_addr[3]),
        .I4(rom_addr[5]),
        .I5(rom_addr[2]),
        .O(\rom_data[13]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000070000000800)) 
    \rom_data[13]_i_3 
       (.I0(rom_addr[0]),
        .I1(rom_addr[1]),
        .I2(rom_addr[4]),
        .I3(rom_addr[5]),
        .I4(rom_addr[3]),
        .I5(rom_addr[2]),
        .O(\rom_data[13]_i_3_n_0 ));
  LUT5 #(
    .INIT(32'h20000000)) 
    \rom_data[16]_i_1 
       (.I0(rom_addr[8]),
        .I1(rom_addr[1]),
        .I2(\rom_data[16]_i_2_n_0 ),
        .I3(rom_addr[6]),
        .I4(rom_addr[7]),
        .O(\rom_data[16]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT5 #(
    .INIT(32'h00002000)) 
    \rom_data[16]_i_2 
       (.I0(rom_addr[4]),
        .I1(rom_addr[5]),
        .I2(rom_addr[3]),
        .I3(rom_addr[0]),
        .I4(rom_addr[2]),
        .O(\rom_data[16]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair5" *) 
  LUT4 #(
    .INIT(16'h0004)) 
    \rom_data[19]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[27]_i_3_n_0 ),
        .I2(rom_addr[1]),
        .I3(rom_addr[8]),
        .O(\rom_data[19]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair7" *) 
  LUT3 #(
    .INIT(8'h04)) 
    \rom_data[1]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[1]_i_2_n_0 ),
        .I2(rom_addr[8]),
        .O(\rom_data[1]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000000620001)) 
    \rom_data[1]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[2]),
        .I2(rom_addr[0]),
        .I3(rom_addr[3]),
        .I4(rom_addr[5]),
        .I5(rom_addr[4]),
        .O(\rom_data[1]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000808000000300)) 
    \rom_data[20]_i_1 
       (.I0(\rom_data[30]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[20]_i_2_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[20]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair4" *) 
  LUT4 #(
    .INIT(16'h0400)) 
    \rom_data[20]_i_2 
       (.I0(rom_addr[4]),
        .I1(rom_addr[5]),
        .I2(rom_addr[3]),
        .I3(rom_addr[2]),
        .O(\rom_data[20]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[21]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[21]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[21]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000030000000800)) 
    \rom_data[21]_i_2 
       (.I0(rom_addr[0]),
        .I1(rom_addr[1]),
        .I2(rom_addr[4]),
        .I3(rom_addr[5]),
        .I4(rom_addr[3]),
        .I5(rom_addr[2]),
        .O(\rom_data[21]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000808003000000)) 
    \rom_data[22]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[22]_i_2_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[22]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair2" *) 
  LUT5 #(
    .INIT(32'h00001000)) 
    \rom_data[22]_i_2 
       (.I0(rom_addr[4]),
        .I1(rom_addr[3]),
        .I2(rom_addr[5]),
        .I3(rom_addr[0]),
        .I4(rom_addr[2]),
        .O(\rom_data[22]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[24]_i_1 
       (.I0(\rom_data[30]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[24]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[24]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0120000000000000)) 
    \rom_data[24]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[3]),
        .I3(rom_addr[5]),
        .I4(rom_addr[0]),
        .I5(rom_addr[2]),
        .O(\rom_data[24]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[25]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[25]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[25]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000001608000)) 
    \rom_data[25]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[2]),
        .I2(rom_addr[0]),
        .I3(rom_addr[3]),
        .I4(rom_addr[5]),
        .I5(rom_addr[4]),
        .O(\rom_data[25]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000000004550400)) 
    \rom_data[27]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[27]_i_2_n_0 ),
        .I2(rom_addr[2]),
        .I3(rom_addr[1]),
        .I4(\rom_data[27]_i_3_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[27]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair3" *) 
  LUT4 #(
    .INIT(16'h0008)) 
    \rom_data[27]_i_2 
       (.I0(rom_addr[0]),
        .I1(rom_addr[5]),
        .I2(rom_addr[3]),
        .I3(rom_addr[4]),
        .O(\rom_data[27]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair2" *) 
  LUT5 #(
    .INIT(32'h00100000)) 
    \rom_data[27]_i_3 
       (.I0(rom_addr[4]),
        .I1(rom_addr[3]),
        .I2(rom_addr[5]),
        .I3(rom_addr[0]),
        .I4(rom_addr[2]),
        .O(\rom_data[27]_i_3_n_0 ));
  LUT6 #(
    .INIT(64'h0000808000000300)) 
    \rom_data[28]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[28]_i_2_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[28]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair0" *) 
  LUT5 #(
    .INIT(32'h00001A00)) 
    \rom_data[28]_i_2 
       (.I0(rom_addr[2]),
        .I1(rom_addr[0]),
        .I2(rom_addr[3]),
        .I3(rom_addr[5]),
        .I4(rom_addr[4]),
        .O(\rom_data[28]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[29]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[29]_i_3_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[29]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair4" *) 
  LUT4 #(
    .INIT(16'h0008)) 
    \rom_data[29]_i_2 
       (.I0(rom_addr[4]),
        .I1(rom_addr[3]),
        .I2(rom_addr[5]),
        .I3(rom_addr[2]),
        .O(\rom_data[29]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000000001648000)) 
    \rom_data[29]_i_3 
       (.I0(rom_addr[1]),
        .I1(rom_addr[2]),
        .I2(rom_addr[0]),
        .I3(rom_addr[3]),
        .I4(rom_addr[5]),
        .I5(rom_addr[4]),
        .O(\rom_data[29]_i_3_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[2]_i_1 
       (.I0(\rom_data[16]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[2]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[2]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0100000002000200)) 
    \rom_data[2]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[3]),
        .I3(rom_addr[5]),
        .I4(rom_addr[0]),
        .I5(rom_addr[2]),
        .O(\rom_data[2]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000808003000000)) 
    \rom_data[30]_i_1 
       (.I0(\rom_data[30]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[30]_i_3_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[30]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair1" *) 
  LUT5 #(
    .INIT(32'h00000020)) 
    \rom_data[30]_i_2 
       (.I0(rom_addr[4]),
        .I1(rom_addr[5]),
        .I2(rom_addr[3]),
        .I3(rom_addr[0]),
        .I4(rom_addr[2]),
        .O(\rom_data[30]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair1" *) 
  LUT5 #(
    .INIT(32'h00000840)) 
    \rom_data[30]_i_3 
       (.I0(rom_addr[2]),
        .I1(rom_addr[0]),
        .I2(rom_addr[5]),
        .I3(rom_addr[3]),
        .I4(rom_addr[4]),
        .O(\rom_data[30]_i_3_n_0 ));
  LUT5 #(
    .INIT(32'h00000010)) 
    \rom_data[31]_i_1 
       (.I0(rom_addr[6]),
        .I1(rom_addr[2]),
        .I2(\rom_data[31]_i_2_n_0 ),
        .I3(rom_addr[1]),
        .I4(rom_addr[8]),
        .O(\rom_data[31]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair3" *) 
  LUT4 #(
    .INIT(16'h0040)) 
    \rom_data[31]_i_2 
       (.I0(rom_addr[0]),
        .I1(rom_addr[3]),
        .I2(rom_addr[5]),
        .I3(rom_addr[4]),
        .O(\rom_data[31]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000000054040000)) 
    \rom_data[3]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[3]_i_2_n_0 ),
        .I2(rom_addr[2]),
        .I3(\rom_data[3]_i_3_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[3]_i_1_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair6" *) 
  LUT4 #(
    .INIT(16'h0002)) 
    \rom_data[3]_i_2 
       (.I0(rom_addr[0]),
        .I1(rom_addr[3]),
        .I2(rom_addr[5]),
        .I3(rom_addr[4]),
        .O(\rom_data[3]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair6" *) 
  LUT4 #(
    .INIT(16'h0004)) 
    \rom_data[3]_i_3 
       (.I0(rom_addr[0]),
        .I1(rom_addr[5]),
        .I2(rom_addr[3]),
        .I3(rom_addr[4]),
        .O(\rom_data[3]_i_3_n_0 ));
  LUT6 #(
    .INIT(64'h80008000000F0000)) 
    \rom_data[4]_i_1 
       (.I0(\rom_data[30]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[4]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[4]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h00000080006C0032)) 
    \rom_data[4]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[2]),
        .I2(rom_addr[0]),
        .I3(rom_addr[3]),
        .I4(rom_addr[5]),
        .I5(rom_addr[4]),
        .O(\rom_data[4]_i_2_n_0 ));
  LUT5 #(
    .INIT(32'h80800300)) 
    \rom_data[5]_i_1 
       (.I0(\rom_data[13]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[5]_i_2_n_0 ),
        .I4(rom_addr[8]),
        .O(\rom_data[5]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000183100002020)) 
    \rom_data[5]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[5]),
        .I3(rom_addr[0]),
        .I4(rom_addr[3]),
        .I5(rom_addr[2]),
        .O(\rom_data[5]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h20002000000F0000)) 
    \rom_data[6]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[1]),
        .I2(rom_addr[7]),
        .I3(rom_addr[6]),
        .I4(\rom_data[6]_i_2_n_0 ),
        .I5(rom_addr[8]),
        .O(\rom_data[6]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000100220022)) 
    \rom_data[6]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[5]),
        .I3(rom_addr[3]),
        .I4(rom_addr[0]),
        .I5(rom_addr[2]),
        .O(\rom_data[6]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair7" *) 
  LUT3 #(
    .INIT(8'h04)) 
    \rom_data[7]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[7]_i_2_n_0 ),
        .I2(rom_addr[8]),
        .O(\rom_data[7]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000000100020002)) 
    \rom_data[7]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[5]),
        .I3(rom_addr[3]),
        .I4(rom_addr[0]),
        .I5(rom_addr[2]),
        .O(\rom_data[7]_i_2_n_0 ));
  (* SOFT_HLUTNM = "soft_lutpair5" *) 
  LUT3 #(
    .INIT(8'h04)) 
    \rom_data[8]_i_1 
       (.I0(rom_addr[6]),
        .I1(\rom_data[8]_i_2_n_0 ),
        .I2(rom_addr[8]),
        .O(\rom_data[8]_i_1_n_0 ));
  LUT6 #(
    .INIT(64'h0000101100002202)) 
    \rom_data[8]_i_2 
       (.I0(rom_addr[1]),
        .I1(rom_addr[4]),
        .I2(rom_addr[5]),
        .I3(rom_addr[0]),
        .I4(rom_addr[3]),
        .I5(rom_addr[2]),
        .O(\rom_data[8]_i_2_n_0 ));
  LUT6 #(
    .INIT(64'h0000808000000300)) 
    \rom_data[9]_i_1 
       (.I0(\rom_data[29]_i_2_n_0 ),
        .I1(rom_addr[7]),
        .I2(rom_addr[6]),
        .I3(\rom_data[27]_i_3_n_0 ),
        .I4(rom_addr[1]),
        .I5(rom_addr[8]),
        .O(\rom_data[9]_i_1_n_0 ));
  FDRE \rom_data_reg[10] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[10]_i_1_n_0 ),
        .Q(rom_data[9]),
        .R(1'b0));
  FDRE \rom_data_reg[11] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[11]_i_1_n_0 ),
        .Q(rom_data[10]),
        .R(1'b0));
  FDRE \rom_data_reg[12] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[12]_i_1_n_0 ),
        .Q(rom_data[11]),
        .R(1'b0));
  FDRE \rom_data_reg[13] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[13]_i_1_n_0 ),
        .Q(rom_data[12]),
        .R(1'b0));
  FDRE \rom_data_reg[16] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[16]_i_1_n_0 ),
        .Q(rom_data[13]),
        .R(1'b0));
  FDRE \rom_data_reg[19] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[19]_i_1_n_0 ),
        .Q(rom_data[14]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[1] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[1]_i_1_n_0 ),
        .Q(rom_data[0]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[20] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[20]_i_1_n_0 ),
        .Q(rom_data[15]),
        .R(1'b0));
  FDRE \rom_data_reg[21] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[21]_i_1_n_0 ),
        .Q(rom_data[16]),
        .R(1'b0));
  FDRE \rom_data_reg[22] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[22]_i_1_n_0 ),
        .Q(rom_data[17]),
        .R(1'b0));
  FDRE \rom_data_reg[24] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[24]_i_1_n_0 ),
        .Q(rom_data[18]),
        .R(1'b0));
  FDRE \rom_data_reg[25] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[25]_i_1_n_0 ),
        .Q(rom_data[19]),
        .R(1'b0));
  FDRE \rom_data_reg[27] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[27]_i_1_n_0 ),
        .Q(rom_data[20]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[28] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[28]_i_1_n_0 ),
        .Q(rom_data[21]),
        .R(1'b0));
  FDRE \rom_data_reg[29] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[29]_i_1_n_0 ),
        .Q(rom_data[22]),
        .R(1'b0));
  FDRE \rom_data_reg[2] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[2]_i_1_n_0 ),
        .Q(rom_data[1]),
        .R(1'b0));
  FDRE \rom_data_reg[30] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[30]_i_1_n_0 ),
        .Q(rom_data[23]),
        .R(1'b0));
  FDRE \rom_data_reg[31] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[31]_i_1_n_0 ),
        .Q(rom_data[24]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[3] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[3]_i_1_n_0 ),
        .Q(rom_data[2]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[4] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[4]_i_1_n_0 ),
        .Q(rom_data[3]),
        .R(1'b0));
  FDRE \rom_data_reg[5] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[5]_i_1_n_0 ),
        .Q(rom_data[4]),
        .R(1'b0));
  FDRE \rom_data_reg[6] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[6]_i_1_n_0 ),
        .Q(rom_data[5]),
        .R(1'b0));
  FDRE \rom_data_reg[7] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[7]_i_1_n_0 ),
        .Q(rom_data[6]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[8] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[8]_i_1_n_0 ),
        .Q(rom_data[7]),
        .R(rom_addr[7]));
  FDRE \rom_data_reg[9] 
       (.C(clk),
        .CE(1'b1),
        .D(\rom_data[9]_i_1_n_0 ),
        .Q(rom_data[8]),
        .R(1'b0));
endmodule

(* CHECK_LICENSE_TYPE = "system_rom_sys_0_0,sysid_rom,{}" *) (* DowngradeIPIdentifiedWarnings = "yes" *) (* IP_DEFINITION_SOURCE = "package_project" *) 
(* X_CORE_INFO = "sysid_rom,Vivado 2021.1" *) 
(* NotValidForBitStream *)
module decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix
   (clk,
    rom_addr,
    rom_data);
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *) (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME clk, FREQ_HZ 100000000, FREQ_TOLERANCE_HZ 0, PHASE 0.0, CLK_DOMAIN system_sys_ps7_0_FCLK_CLK0, INSERT_VIP 0" *) input clk;
  input [8:0]rom_addr;
  output [31:0]rom_data;

  wire \<const0> ;
  wire clk;
  wire [8:0]rom_addr;
  wire [30:0]\^rom_data ;

  assign rom_data[31] = \^rom_data [26];
  assign rom_data[30:24] = \^rom_data [30:24];
  assign rom_data[23] = \<const0> ;
  assign rom_data[22] = \^rom_data [18];
  assign rom_data[21:18] = \^rom_data [21:18];
  assign rom_data[17] = \<const0> ;
  assign rom_data[16] = \^rom_data [16];
  assign rom_data[15] = \<const0> ;
  assign rom_data[14] = \^rom_data [18];
  assign rom_data[13:11] = \^rom_data [13:11];
  assign rom_data[10] = \^rom_data [0];
  assign rom_data[9:0] = \^rom_data [9:0];
  GND GND
       (.G(\<const0> ));
  decalper_eb_ot_sdeen_pot_pi_dehcac_xnilix_sysid_rom inst
       (.clk(clk),
        .rom_addr(rom_addr),
        .rom_data({\^rom_data [26],\^rom_data [30:27],\^rom_data [25:24],\^rom_data [18],\^rom_data [21:19],\^rom_data [16],\^rom_data [13:11],\^rom_data [0],\^rom_data [9:1]}));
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
