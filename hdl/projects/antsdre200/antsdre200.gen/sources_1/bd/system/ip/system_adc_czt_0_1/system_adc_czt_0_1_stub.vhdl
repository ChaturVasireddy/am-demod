-- Copyright 1986-2021 Xilinx, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2021.1 (win64) Build 3247384 Thu Jun 10 19:36:33 MDT 2021
-- Date        : Wed Dec 16 13:30:39 2026
-- Host        : meow running 64-bit major release  (build 9200)
-- Command     : write_vhdl -force -mode synth_stub
--               c:/Users/chatu/Documents/am-demod/hdl/projects/antsdre200/antsdre200.gen/sources_1/bd/system/ip/system_adc_czt_0_1/system_adc_czt_0_1_stub.vhdl
-- Design      : system_adc_czt_0_1
-- Purpose     : Stub declaration of top-level module interface
-- Device      : xc7z020clg400-2
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity system_adc_czt_0_1 is
  Port ( 
    clk : in STD_LOGIC;
    reset : in STD_LOGIC;
    fifo_overflow : in STD_LOGIC;
    sample_valid : in STD_LOGIC;
    sample_i : in STD_LOGIC_VECTOR ( 15 downto 0 );
    sample_q : in STD_LOGIC_VECTOR ( 15 downto 0 );
    bin_valid : out STD_LOGIC;
    pack_enable : out STD_LOGIC;
    acquisition_busy : out STD_LOGIC;
    fifo_wr_data_0 : out STD_LOGIC_VECTOR ( 15 downto 0 );
    fifo_wr_data_1 : out STD_LOGIC_VECTOR ( 15 downto 0 );
    fifo_wr_data_2 : out STD_LOGIC_VECTOR ( 15 downto 0 );
    fifo_wr_data_3 : out STD_LOGIC_VECTOR ( 15 downto 0 )
  );

end system_adc_czt_0_1;

architecture stub of system_adc_czt_0_1 is
attribute syn_black_box : boolean;
attribute black_box_pad_pin : string;
attribute syn_black_box of stub : architecture is true;
attribute black_box_pad_pin of stub : architecture is "clk,reset,fifo_overflow,sample_valid,sample_i[15:0],sample_q[15:0],bin_valid,pack_enable,acquisition_busy,fifo_wr_data_0[15:0],fifo_wr_data_1[15:0],fifo_wr_data_2[15:0],fifo_wr_data_3[15:0]";
attribute X_CORE_INFO : string;
attribute X_CORE_INFO of stub : architecture is "adc_czt,Vivado 2021.1";
begin
end;
