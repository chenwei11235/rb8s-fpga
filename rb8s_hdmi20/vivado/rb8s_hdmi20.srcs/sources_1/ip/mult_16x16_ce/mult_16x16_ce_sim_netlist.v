// Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
// Date        : Thu Feb 16 09:49:52 2023
// Host        : work37482-1 running 64-bit Service Pack 1  (build 7601)
// Command     : write_verilog -force -mode funcsim
//               E:/FirmWare/RB8S_MAX/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/mult_16x16_ce/mult_16x16_ce_sim_netlist.v
// Design      : mult_16x16_ce
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xcku060-ffva1156-2-e
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "mult_16x16_ce,mult_gen_v12_0_12,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "mult_gen_v12_0_12,Vivado 2016.4" *) 
(* NotValidForBitStream *)
module mult_16x16_ce
   (CLK,
    A,
    B,
    CE,
    P);
  (* x_interface_info = "xilinx.com:signal:clock:1.0 clk_intf CLK" *) input CLK;
  (* x_interface_info = "xilinx.com:signal:data:1.0 a_intf DATA" *) input [15:0]A;
  (* x_interface_info = "xilinx.com:signal:data:1.0 b_intf DATA" *) input [15:0]B;
  (* x_interface_info = "xilinx.com:signal:clockenable:1.0 ce_intf CE" *) input CE;
  (* x_interface_info = "xilinx.com:signal:data:1.0 p_intf DATA" *) output [31:0]P;

  wire [15:0]A;
  wire [15:0]B;
  wire CE;
  wire CLK;
  wire [31:0]P;
  wire [47:0]NLW_U0_PCASC_UNCONNECTED;
  wire [1:0]NLW_U0_ZERO_DETECT_UNCONNECTED;

  (* C_A_TYPE = "1" *) 
  (* C_A_WIDTH = "16" *) 
  (* C_B_TYPE = "1" *) 
  (* C_B_VALUE = "10000001" *) 
  (* C_B_WIDTH = "16" *) 
  (* C_CCM_IMP = "0" *) 
  (* C_CE_OVERRIDES_SCLR = "0" *) 
  (* C_HAS_CE = "1" *) 
  (* C_HAS_SCLR = "0" *) 
  (* C_HAS_ZERO_DETECT = "0" *) 
  (* C_LATENCY = "2" *) 
  (* C_MODEL_TYPE = "0" *) 
  (* C_MULT_TYPE = "1" *) 
  (* C_OPTIMIZE_GOAL = "1" *) 
  (* C_OUT_HIGH = "31" *) 
  (* C_OUT_LOW = "0" *) 
  (* C_ROUND_OUTPUT = "0" *) 
  (* C_ROUND_PT = "0" *) 
  (* C_VERBOSITY = "0" *) 
  (* C_XDEVICEFAMILY = "kintexu" *) 
  (* downgradeipidentifiedwarnings = "yes" *) 
  mult_16x16_ce_mult_gen_v12_0_12 U0
       (.A(A),
        .B(B),
        .CE(CE),
        .CLK(CLK),
        .P(P),
        .PCASC(NLW_U0_PCASC_UNCONNECTED[47:0]),
        .SCLR(1'b0),
        .ZERO_DETECT(NLW_U0_ZERO_DETECT_UNCONNECTED[1:0]));
endmodule

(* C_A_TYPE = "1" *) (* C_A_WIDTH = "16" *) (* C_B_TYPE = "1" *) 
(* C_B_VALUE = "10000001" *) (* C_B_WIDTH = "16" *) (* C_CCM_IMP = "0" *) 
(* C_CE_OVERRIDES_SCLR = "0" *) (* C_HAS_CE = "1" *) (* C_HAS_SCLR = "0" *) 
(* C_HAS_ZERO_DETECT = "0" *) (* C_LATENCY = "2" *) (* C_MODEL_TYPE = "0" *) 
(* C_MULT_TYPE = "1" *) (* C_OPTIMIZE_GOAL = "1" *) (* C_OUT_HIGH = "31" *) 
(* C_OUT_LOW = "0" *) (* C_ROUND_OUTPUT = "0" *) (* C_ROUND_PT = "0" *) 
(* C_VERBOSITY = "0" *) (* C_XDEVICEFAMILY = "kintexu" *) (* ORIG_REF_NAME = "mult_gen_v12_0_12" *) 
(* downgradeipidentifiedwarnings = "yes" *) 
module mult_16x16_ce_mult_gen_v12_0_12
   (CLK,
    A,
    B,
    CE,
    SCLR,
    ZERO_DETECT,
    P,
    PCASC);
  input CLK;
  input [15:0]A;
  input [15:0]B;
  input CE;
  input SCLR;
  output [1:0]ZERO_DETECT;
  output [31:0]P;
  output [47:0]PCASC;

  wire \<const0> ;
  wire [15:0]A;
  wire [15:0]B;
  wire CE;
  wire CLK;
  wire [31:0]P;
  wire [47:0]NLW_i_mult_PCASC_UNCONNECTED;
  wire [1:0]NLW_i_mult_ZERO_DETECT_UNCONNECTED;

  assign PCASC[47] = \<const0> ;
  assign PCASC[46] = \<const0> ;
  assign PCASC[45] = \<const0> ;
  assign PCASC[44] = \<const0> ;
  assign PCASC[43] = \<const0> ;
  assign PCASC[42] = \<const0> ;
  assign PCASC[41] = \<const0> ;
  assign PCASC[40] = \<const0> ;
  assign PCASC[39] = \<const0> ;
  assign PCASC[38] = \<const0> ;
  assign PCASC[37] = \<const0> ;
  assign PCASC[36] = \<const0> ;
  assign PCASC[35] = \<const0> ;
  assign PCASC[34] = \<const0> ;
  assign PCASC[33] = \<const0> ;
  assign PCASC[32] = \<const0> ;
  assign PCASC[31] = \<const0> ;
  assign PCASC[30] = \<const0> ;
  assign PCASC[29] = \<const0> ;
  assign PCASC[28] = \<const0> ;
  assign PCASC[27] = \<const0> ;
  assign PCASC[26] = \<const0> ;
  assign PCASC[25] = \<const0> ;
  assign PCASC[24] = \<const0> ;
  assign PCASC[23] = \<const0> ;
  assign PCASC[22] = \<const0> ;
  assign PCASC[21] = \<const0> ;
  assign PCASC[20] = \<const0> ;
  assign PCASC[19] = \<const0> ;
  assign PCASC[18] = \<const0> ;
  assign PCASC[17] = \<const0> ;
  assign PCASC[16] = \<const0> ;
  assign PCASC[15] = \<const0> ;
  assign PCASC[14] = \<const0> ;
  assign PCASC[13] = \<const0> ;
  assign PCASC[12] = \<const0> ;
  assign PCASC[11] = \<const0> ;
  assign PCASC[10] = \<const0> ;
  assign PCASC[9] = \<const0> ;
  assign PCASC[8] = \<const0> ;
  assign PCASC[7] = \<const0> ;
  assign PCASC[6] = \<const0> ;
  assign PCASC[5] = \<const0> ;
  assign PCASC[4] = \<const0> ;
  assign PCASC[3] = \<const0> ;
  assign PCASC[2] = \<const0> ;
  assign PCASC[1] = \<const0> ;
  assign PCASC[0] = \<const0> ;
  assign ZERO_DETECT[1] = \<const0> ;
  assign ZERO_DETECT[0] = \<const0> ;
  GND GND
       (.G(\<const0> ));
  (* C_A_TYPE = "1" *) 
  (* C_A_WIDTH = "16" *) 
  (* C_B_TYPE = "1" *) 
  (* C_B_VALUE = "10000001" *) 
  (* C_B_WIDTH = "16" *) 
  (* C_CCM_IMP = "0" *) 
  (* C_CE_OVERRIDES_SCLR = "0" *) 
  (* C_HAS_CE = "1" *) 
  (* C_HAS_SCLR = "0" *) 
  (* C_HAS_ZERO_DETECT = "0" *) 
  (* C_LATENCY = "2" *) 
  (* C_MODEL_TYPE = "0" *) 
  (* C_MULT_TYPE = "1" *) 
  (* C_OPTIMIZE_GOAL = "1" *) 
  (* C_OUT_HIGH = "31" *) 
  (* C_OUT_LOW = "0" *) 
  (* C_ROUND_OUTPUT = "0" *) 
  (* C_ROUND_PT = "0" *) 
  (* C_VERBOSITY = "0" *) 
  (* C_XDEVICEFAMILY = "kintexu" *) 
  (* downgradeipidentifiedwarnings = "yes" *) 
  mult_16x16_ce_mult_gen_v12_0_12_viv i_mult
       (.A(A),
        .B(B),
        .CE(CE),
        .CLK(CLK),
        .P(P),
        .PCASC(NLW_i_mult_PCASC_UNCONNECTED[47:0]),
        .SCLR(1'b0),
        .ZERO_DETECT(NLW_i_mult_ZERO_DETECT_UNCONNECTED[1:0]));
endmodule
`pragma protect begin_protected
`pragma protect version = 1
`pragma protect encrypt_agent = "XILINX"
`pragma protect encrypt_agent_info = "Xilinx Encryption Tool 2015"
`pragma protect key_keyowner="Cadence Design Systems.", key_keyname="cds_rsa_key", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=64)
`pragma protect key_block
bFAU4jIi/OTjA94vyfnsINNZ7LQWPG29HYkOd7NDkV8lqkXg9mHJMdeO/ddubgSM/sXxKlaXmA3R
hjN3ZgzXnQ==

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-VERIF-SIM-RSA-1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
W4pzVOdCk+Osd8V98r7V424v8cMuJ1L0a2T97bjbYz9BlDO5CsA4mcoNmSuAJFfazBJHS9h+h7LE
KqqXnmtym3qUkXiQdJNFGAe/G4Ovlcklh8LNrMAFBTlnBMiUTEKq7LIeO66Gua02Y/CNVE7QLRmT
qtz5VkYAYCV1hNYQa3k=

`pragma protect key_keyowner="Synopsys", key_keyname="SNPS-VCS-RSA-1", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=128)
`pragma protect key_block
2tP45HcM2W2S/CUrxpXf22Jx9C2GPG9qdptdnbsVyOBzOknq3dZxUr6F7BuApQ+kwIyDuLVal2Je
65TF2B6mOjh8T9V6NrR+TPe8eWIjv0YJkDEVs+CRnIhskOOLkjFF8Q/pZewPfNjOuNcj3NcANJpp
LdLum3sfyqDD8w2O+4U=

`pragma protect key_keyowner="Aldec", key_keyname="ALDEC15_001", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
iUSxrlEtEIUWrfmSGGc5rEqWsgwtYNtDuohLyKA9r9sc438enelL+pkPMweQgpxELN+5b9Tzja6s
WrutVGs8CgDIVDvzskrCs/IA+qNqUVe1aD8BKxjgQSVXWIhINgLsicgn6SrPI/Qz6L+mQSXsCbYM
u11kSPVCaXbgVjwbU++KCOAGgNoiE0cd5DEbJ99aAVPo1cZ1hmQnpMxwlLDKb6wwCcp/6aJsTJ7u
t/Zx39OPZ7lOcT0DkS0HyIK0jMBnpdj+aD2HTaiCsGksVDbO9lBgmJk1/wprTeehoYlY/At9IGcl
gfaHRLmzjxPOoDl0ILBaYSZhY2cyamDGFPOM3A==

`pragma protect key_keyowner="ATRENTA", key_keyname="ATR-SG-2015-RSA-3", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
PAF2wcbv+xa/IjRBjPbtAGboK+pB8eyLGc2kWWsniJuUUbHG2DsOmrnVYHw1tbZzhNHrdtSAYba0
GEfPliCJfoeYxFtoQeg9UOP05fSwgTFTJwaTQMC/x9COnSWzNccNzkiDjVAdC70PJ0Wy4vbChycz
apxSfj0hQ3PyiBtg4d2m3ISitycO4STLtlvzoe9wGBP15u+SRMtWvpy4v1X7Se0gq+pbm4UD0QSu
M1RGOMf1CdqDRvvRTMJLvaQFL1A3r8/d5YGEEAG/ZrZ7Jn3yHePnwk9CkjjCtbSa8ZowOhdo0kRQ
3VXl4b/QkGyKlms6UI1CdudkR/1eXKk+oOy+Mg==

`pragma protect key_keyowner="Xilinx", key_keyname="xilinx_2016_05", key_method="rsa"
`pragma protect encoding = (enctype="BASE64", line_length=76, bytes=256)
`pragma protect key_block
ip5seGgbaB1WFLqbtP2FDkxBilP47VvmybKUe7Mmnq4U9GIiaj6WuAi35cp5ZmEWP1U/urjIASXD
/O2rMjjxQfJgWYFVLXPHNjuNfMtgOw4zWj8yDVzLbWFBKhzgJSzvethgJSV3H2JzMnyXs6Qq5ADS
y/Zk35yGxgORErmwMw4e3b1cQZ3cJ1GBM1LUY2uby9k4uunnQPN09yI5QAKJmlWaQIVsKr4W9AHP
V1KOjSi13CX4/J/Mmztnjv+Vm3ImkJdgHzljirA4FE8biujTSK/Yh3sNQ4NE/eEBIGQTuV2Btmaa
DgybzA5DG85vb0DOBqqXjwo6j6KZ59rn+bE/7A==

`pragma protect key_keyowner="Mentor Graphics Corporation", key_keyname="MGC-PREC-RSA", key_method="rsa"
`pragma protect encoding = (enctype="base64", line_length=76, bytes=256)
`pragma protect key_block
ZC/znmpMUwfRYy7PJYeyqIEC8kWw47y3N90rCFqlBPFYXL1Iggq580qOKAqo2RgI5RfrOgSyl43+
OxzTbUYrfpvKgYEGJvEEoU/RUS7jy5u+lWPkruMEWaDQRIeVim2M7cxWYJE9q30oQT5OKqnar4eD
O3vAsFhO7o3YbOeIbz1xUaX0oN5s+fj/5uByqQ/N72SuYVsqUv32N+iPA1Te7y1eae8j4vPYsFH3
gHfEQChf6FhBKMQof7btr0nwWUBxxENjHzLsN9KYjVHXdSuUNyIYiIZBe1EFjFwxN0I0tSuzgLmw
0KwLcPT9ZplTFLDfnFLciyGW4Dz06IKQ25WuMA==

`pragma protect key_keyowner="Synplicity", key_keyname="SYNP05_001", key_method="rsa"
`pragma protect encoding = (enctype="base64", line_length=76, bytes=256)
`pragma protect key_block
lcSN40ezwNmJ8fC1cNvWlHzz/hnvcbnj8aFodq5Ip1KEGXzAbWdhY2fGFVuQBeWTvkSkB48JFwAi
2s0Fvo+u6t12bR21oOCW9T4/bjVpR3/XW1dSQIjBE+IcxTtyph27lBAw1G4X+DUeaKSGaDfaH1TC
btIWEmuNvvGG1iQiWRGo6cWbDC1ZyYZYaYDETCklGlwojvcLc5KTNVX1kSG97USfrbC0aMHpi654
WdZG5Hc1vRI9wT8hLYh8K/GdoyNrP9uBfCHW8Kyc/hHXS2sFQOlClpqG+6jUGFgrhRZQpnWc3hef
va08P6IVHME9yuYLudb/zk1PGJ/avWOw6ZLi6Q==

`pragma protect data_method = "AES128-CBC"
`pragma protect encoding = (enctype = "BASE64", line_length = 76, bytes = 7552)
`pragma protect data_block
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
qy6wA7niFNb0SjLFoZ9q1tdxDxXNbRMVxRhIVg==
`pragma protect end_protected
`ifndef GLBL
`define GLBL
`timescale  1 ps / 1 ps

module glbl ();

    parameter ROC_WIDTH = 100000;
    parameter TOC_WIDTH = 0;

//--------   STARTUP Globals --------------
    wire GSR;
    wire GTS;
    wire GWE;
    wire PRLD;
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

    assign (weak1, weak0) GSR = GSR_int;
    assign (weak1, weak0) GTS = GTS_int;
    assign (weak1, weak0) PRLD = PRLD_int;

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

endmodule
`endif
