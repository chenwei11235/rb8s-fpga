// Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
// Date        : Wed Feb 24 18:26:44 2021
// Host        : work37482-4 running 64-bit Service Pack 1  (build 7601)
// Command     : write_verilog -force -mode funcsim
//               e:/Matlab_HDR_SDR_Sim/RB8S_HDR2SDR_Debug_Opt/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/mult_16x16/mult_16x16_sim_netlist.v
// Design      : mult_16x16
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xcku040-ffva1156-2-e
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "mult_16x16,mult_gen_v12_0_12,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "mult_gen_v12_0_12,Vivado 2016.4" *) 
(* NotValidForBitStream *)
module mult_16x16
   (CLK,
    A,
    B,
    P);
  (* x_interface_info = "xilinx.com:signal:clock:1.0 clk_intf CLK" *) input CLK;
  (* x_interface_info = "xilinx.com:signal:data:1.0 a_intf DATA" *) input [15:0]A;
  (* x_interface_info = "xilinx.com:signal:data:1.0 b_intf DATA" *) input [15:0]B;
  (* x_interface_info = "xilinx.com:signal:data:1.0 p_intf DATA" *) output [31:0]P;

  wire [15:0]A;
  wire [15:0]B;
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
  (* C_HAS_CE = "0" *) 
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
  mult_16x16_mult_gen_v12_0_12 U0
       (.A(A),
        .B(B),
        .CE(1'b1),
        .CLK(CLK),
        .P(P),
        .PCASC(NLW_U0_PCASC_UNCONNECTED[47:0]),
        .SCLR(1'b0),
        .ZERO_DETECT(NLW_U0_ZERO_DETECT_UNCONNECTED[1:0]));
endmodule

(* C_A_TYPE = "1" *) (* C_A_WIDTH = "16" *) (* C_B_TYPE = "1" *) 
(* C_B_VALUE = "10000001" *) (* C_B_WIDTH = "16" *) (* C_CCM_IMP = "0" *) 
(* C_CE_OVERRIDES_SCLR = "0" *) (* C_HAS_CE = "0" *) (* C_HAS_SCLR = "0" *) 
(* C_HAS_ZERO_DETECT = "0" *) (* C_LATENCY = "2" *) (* C_MODEL_TYPE = "0" *) 
(* C_MULT_TYPE = "1" *) (* C_OPTIMIZE_GOAL = "1" *) (* C_OUT_HIGH = "31" *) 
(* C_OUT_LOW = "0" *) (* C_ROUND_OUTPUT = "0" *) (* C_ROUND_PT = "0" *) 
(* C_VERBOSITY = "0" *) (* C_XDEVICEFAMILY = "kintexu" *) (* ORIG_REF_NAME = "mult_gen_v12_0_12" *) 
(* downgradeipidentifiedwarnings = "yes" *) 
module mult_16x16_mult_gen_v12_0_12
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
  (* C_HAS_CE = "0" *) 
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
  mult_16x16_mult_gen_v12_0_12_viv i_mult
       (.A(A),
        .B(B),
        .CE(1'b0),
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
YEECtzRjzmEGfKOq9MDML+tnnHP7e0e+7bCFicYCUGu62lXK9iXz+wJycNCen9F+zqsynmhwFXIL
3H4uWsxZA8/5ziMFWLS1l17ZnIhLC9OzLUaQQtrp3glDAvOnUioRahnX1A+1e5fasNVgNZssW6ep
LvUk97jXw6CGSTZKAISQpqjEM1E+vlsBBWkWfBkNuCuTv7vF4ewo/vCfAu5xAxhbyxBLsLdeAflw
UNkRXpWA6ynISQUKMqjl2p40y8FeMnk+8yIx+gablDkWw4Ia6AdLvVNkv/0WHL8Ac4pJWnhAbJsO
Zt9wbQIjgSZ0wfKdvxMJQwwOXrpuGAqzWSD+2w==

`pragma protect key_keyowner="Synplicity", key_keyname="SYNP05_001", key_method="rsa"
`pragma protect encoding = (enctype="base64", line_length=76, bytes=256)
`pragma protect key_block
lSLwpiYUAA17JBSoOycNrUwlTDu2YgLQ2YyXPj5pnXpbVgWqjKmFD72SX4vYDnO2lBDPmpEK29B7
vHMPJJckvIC6cLcbjDN4Fu2ttSiaoTQQsFIBWZvc9b8mJABTy4+tsw10KI/DLhNB5iri99t9OFZP
po49cHQ7Ojk+O0qUsM3EM2t0wjgnUmz1wm3ILmsH8I7CTXYwfnhWRCFuOPVJ9JKRDxGWT+hoeXyg
hGkSVe21jKVo/i1Tn4/5Dt1+9PkeGxLupMb2qQEFkI4FfpBp0aVS5BpIuAuYoOpR/a70amEZIm10
wmF/FoGtLpyoVbj97agDauC0esyhAHVy8fa4jQ==

`pragma protect data_method = "AES128-CBC"
`pragma protect encoding = (enctype = "BASE64", line_length = 76, bytes = 7488)
`pragma protect data_block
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
EEFKUdnYr9L3gUhu6BA0O9zddDvM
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
