-- Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
-- Date        : Fri Feb 05 06:01:21 2021
-- Host        : DESKTOP-DF3SRO2 running 64-bit major release  (build 9200)
-- Command     : write_vhdl -force -mode funcsim
--               F:/LWJ_Project/LWJ/Rb8sPcie4CH_ddrScan64_73_AAIAAO_FPGA060/src_common/ip/hdmi20/bd/HDMI_SS/ip/HDMI_SS_xlconstant_0_0/HDMI_SS_xlconstant_0_0_sim_netlist.vhdl
-- Design      : HDMI_SS_xlconstant_0_0
-- Purpose     : This VHDL netlist is a functional simulation representation of the design and should not be modified or
--               synthesized. This netlist cannot be used for SDF annotated simulation.
-- Device      : xcku060-ffva1156-2-e
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity HDMI_SS_xlconstant_0_0 is
  port (
    dout : out STD_LOGIC_VECTOR ( 0 to 0 )
  );
  attribute NotValidForBitStream : boolean;
  attribute NotValidForBitStream of HDMI_SS_xlconstant_0_0 : entity is true;
  attribute downgradeipidentifiedwarnings : string;
  attribute downgradeipidentifiedwarnings of HDMI_SS_xlconstant_0_0 : entity is "yes";
end HDMI_SS_xlconstant_0_0;

architecture STRUCTURE of HDMI_SS_xlconstant_0_0 is
  signal \<const1>\ : STD_LOGIC;
begin
  dout(0) <= \<const1>\;
VCC: unisim.vcomponents.VCC
     port map (
      P => \<const1>\
    );
end STRUCTURE;
