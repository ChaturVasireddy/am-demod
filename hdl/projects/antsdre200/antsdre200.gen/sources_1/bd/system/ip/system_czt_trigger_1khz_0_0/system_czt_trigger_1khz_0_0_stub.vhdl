-- Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
-- Date        : Fri Dec 18 12:18:46 2026
-- Host        : meow running 64-bit major release  (build 9200)
-- Command     : write_vhdl -force -mode synth_stub
--               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_czt_trigger_1khz_0_0/system_czt_trigger_1khz_0_0_stub.vhdl
-- Design      : system_czt_trigger_1khz_0_0
-- Purpose     : Stub declaration of top-level module interface
-- Device      : xc7z020clg400-2
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity system_czt_trigger_1khz_0_0 is
  Port ( 
    clk : in STD_LOGIC;
    resetn : in STD_LOGIC;
    trigger_out : out STD_LOGIC
  );

end system_czt_trigger_1khz_0_0;

architecture stub of system_czt_trigger_1khz_0_0 is
attribute syn_black_box : boolean;
attribute black_box_pad_pin : string;
attribute syn_black_box of stub : architecture is true;
attribute black_box_pad_pin of stub : architecture is "clk,resetn,trigger_out";
attribute X_CORE_INFO : string;
attribute X_CORE_INFO of stub : architecture is "czt_trigger_1khz,Vivado 2021.1";
begin
end;
