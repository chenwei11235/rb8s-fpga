-- Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
-- --------------------------------------------------------------------------------
-- Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
-- Date        : Tue Feb 09 09:39:36 2021
-- Host        : work37482-4 running 64-bit Service Pack 1  (build 7601)
-- Command     : write_vhdl -force -mode synth_stub
--               E:/Matlab_HDR_SDR_Sim/RB8S_HDR2SDR_Debug/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/vio_hdr2sdr/vio_hdr2sdr_stub.vhdl
-- Design      : vio_hdr2sdr
-- Purpose     : Stub declaration of top-level module interface
-- Device      : xcku040-ffva1156-2-e
-- --------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity vio_hdr2sdr is
  Port ( 
    clk : in STD_LOGIC;
    probe_out0 : out STD_LOGIC_VECTOR ( 2 downto 0 )
  );

end vio_hdr2sdr;

architecture stub of vio_hdr2sdr is
attribute syn_black_box : boolean;
attribute black_box_pad_pin : string;
attribute syn_black_box of stub : architecture is true;
attribute black_box_pad_pin of stub : architecture is "clk,probe_out0[2:0]";
attribute x_core_info : string;
attribute x_core_info of stub : architecture is "vio,Vivado 2016.4";
begin
end;
