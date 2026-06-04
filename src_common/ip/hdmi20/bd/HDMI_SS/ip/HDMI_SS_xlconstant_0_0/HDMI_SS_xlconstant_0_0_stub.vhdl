-- Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
-- Date        : Fri Feb 05 06:01:21 2021
-- Host        : DESKTOP-DF3SRO2 running 64-bit major release  (build 9200)
-- Command     : write_vhdl -force -mode synth_stub
--               F:/LWJ_Project/LWJ/Rb8sPcie4CH_ddrScan64_73_AAIAAO_FPGA060/src_common/ip/hdmi20/bd/HDMI_SS/ip/HDMI_SS_xlconstant_0_0/HDMI_SS_xlconstant_0_0_stub.vhdl
-- Design      : HDMI_SS_xlconstant_0_0
-- Purpose     : Stub declaration of top-level module interface
-- Device      : xcku060-ffva1156-2-e
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity HDMI_SS_xlconstant_0_0 is
  Port ( 
    dout : out STD_LOGIC_VECTOR ( 0 to 0 )
  );

end HDMI_SS_xlconstant_0_0;

architecture stub of HDMI_SS_xlconstant_0_0 is
attribute syn_black_box : boolean;
attribute black_box_pad_pin : string;
attribute syn_black_box of stub : architecture is true;
attribute black_box_pad_pin of stub : architecture is "dout[0:0]";
begin
end;
