// Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
// Date        : Tue Feb 09 09:39:36 2021
// Host        : work37482-4 running 64-bit Service Pack 1  (build 7601)
// Command     : write_verilog -force -mode synth_stub
//               E:/Matlab_HDR_SDR_Sim/RB8S_HDR2SDR_Debug/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/vio_hdr2sdr/vio_hdr2sdr_stub.v
// Design      : vio_hdr2sdr
// Purpose     : Stub declaration of top-level module interface
// Device      : xcku040-ffva1156-2-e
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* x_core_info = "vio,Vivado 2016.4" *)
module vio_hdr2sdr(clk, probe_out0)
/* synthesis syn_black_box black_box_pad_pin="clk,probe_out0[2:0]" */;
  input clk;
  output [2:0]probe_out0;
endmodule
