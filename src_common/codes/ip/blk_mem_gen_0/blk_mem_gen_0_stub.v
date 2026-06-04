// Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2022.2 (win64) Build 3671981 Fri Oct 14 05:00:03 MDT 2022
// Date        : Fri May  8 17:06:01 2026
// Host        : DESKTOP-7R2H8MH running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub g:/RB8S_MAX/src_common/codes/ip/blk_mem_gen_0/blk_mem_gen_0_stub.v
// Design      : blk_mem_gen_0
// Purpose     : Stub declaration of top-level module interface
// Device      : xcku060-ffva1156-2-e
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* x_core_info = "blk_mem_gen_v8_4_5,Vivado 2022.2" *)
module blk_mem_gen_0(clka, ena, wea, addra, dina, clkb, enb, addrb, doutb)
/* synthesis syn_black_box black_box_pad_pin="clka,ena,wea[0:0],addra[12:0],dina[29:0],clkb,enb,addrb[12:0],doutb[29:0]" */;
  input clka;
  input ena;
  input [0:0]wea;
  input [12:0]addra;
  input [29:0]dina;
  input clkb;
  input enb;
  input [12:0]addrb;
  output [29:0]doutb;
endmodule
