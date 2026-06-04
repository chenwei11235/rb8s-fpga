// Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
// Date        : Thu Feb 16 09:47:29 2023
// Host        : work37482-1 running 64-bit Service Pack 1  (build 7601)
// Command     : write_verilog -force -mode funcsim
//               E:/FirmWare/RB8S_MAX/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/sdr_o2e_lut/sdr_o2e_lut_sim_netlist.v
// Design      : sdr_o2e_lut
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xcku060-ffva1156-2-e
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "sdr_o2e_lut,blk_mem_gen_v8_3_5,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "blk_mem_gen_v8_3_5,Vivado 2016.4" *) 
(* NotValidForBitStream *)
module sdr_o2e_lut
   (clka,
    ena,
    addra,
    douta);
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA CLK" *) input clka;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA EN" *) input ena;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA ADDR" *) input [10:0]addra;
  (* x_interface_info = "xilinx.com:interface:bram:1.0 BRAM_PORTA DOUT" *) output [11:0]douta;

  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire NLW_U0_dbiterr_UNCONNECTED;
  wire NLW_U0_rsta_busy_UNCONNECTED;
  wire NLW_U0_rstb_busy_UNCONNECTED;
  wire NLW_U0_s_axi_arready_UNCONNECTED;
  wire NLW_U0_s_axi_awready_UNCONNECTED;
  wire NLW_U0_s_axi_bvalid_UNCONNECTED;
  wire NLW_U0_s_axi_dbiterr_UNCONNECTED;
  wire NLW_U0_s_axi_rlast_UNCONNECTED;
  wire NLW_U0_s_axi_rvalid_UNCONNECTED;
  wire NLW_U0_s_axi_sbiterr_UNCONNECTED;
  wire NLW_U0_s_axi_wready_UNCONNECTED;
  wire NLW_U0_sbiterr_UNCONNECTED;
  wire [11:0]NLW_U0_doutb_UNCONNECTED;
  wire [10:0]NLW_U0_rdaddrecc_UNCONNECTED;
  wire [3:0]NLW_U0_s_axi_bid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_bresp_UNCONNECTED;
  wire [10:0]NLW_U0_s_axi_rdaddrecc_UNCONNECTED;
  wire [11:0]NLW_U0_s_axi_rdata_UNCONNECTED;
  wire [3:0]NLW_U0_s_axi_rid_UNCONNECTED;
  wire [1:0]NLW_U0_s_axi_rresp_UNCONNECTED;

  (* C_ADDRA_WIDTH = "11" *) 
  (* C_ADDRB_WIDTH = "11" *) 
  (* C_ALGORITHM = "1" *) 
  (* C_AXI_ID_WIDTH = "4" *) 
  (* C_AXI_SLAVE_TYPE = "0" *) 
  (* C_AXI_TYPE = "1" *) 
  (* C_BYTE_SIZE = "9" *) 
  (* C_COMMON_CLK = "0" *) 
  (* C_COUNT_18K_BRAM = "0" *) 
  (* C_COUNT_36K_BRAM = "1" *) 
  (* C_CTRL_ECC_ALGO = "NONE" *) 
  (* C_DEFAULT_DATA = "0" *) 
  (* C_DISABLE_WARN_BHV_COLL = "0" *) 
  (* C_DISABLE_WARN_BHV_RANGE = "0" *) 
  (* C_ELABORATION_DIR = "./" *) 
  (* C_ENABLE_32BIT_ADDRESS = "0" *) 
  (* C_EN_DEEPSLEEP_PIN = "0" *) 
  (* C_EN_ECC_PIPE = "0" *) 
  (* C_EN_RDADDRA_CHG = "0" *) 
  (* C_EN_RDADDRB_CHG = "0" *) 
  (* C_EN_SAFETY_CKT = "0" *) 
  (* C_EN_SHUTDOWN_PIN = "0" *) 
  (* C_EN_SLEEP_PIN = "0" *) 
  (* C_EST_POWER_SUMMARY = "Estimated Power for IP     :     2.495576 mW" *) 
  (* C_FAMILY = "kintexu" *) 
  (* C_HAS_AXI_ID = "0" *) 
  (* C_HAS_ENA = "1" *) 
  (* C_HAS_ENB = "0" *) 
  (* C_HAS_INJECTERR = "0" *) 
  (* C_HAS_MEM_OUTPUT_REGS_A = "1" *) 
  (* C_HAS_MEM_OUTPUT_REGS_B = "0" *) 
  (* C_HAS_MUX_OUTPUT_REGS_A = "0" *) 
  (* C_HAS_MUX_OUTPUT_REGS_B = "0" *) 
  (* C_HAS_REGCEA = "0" *) 
  (* C_HAS_REGCEB = "0" *) 
  (* C_HAS_RSTA = "0" *) 
  (* C_HAS_RSTB = "0" *) 
  (* C_HAS_SOFTECC_INPUT_REGS_A = "0" *) 
  (* C_HAS_SOFTECC_OUTPUT_REGS_B = "0" *) 
  (* C_INITA_VAL = "0" *) 
  (* C_INITB_VAL = "0" *) 
  (* C_INIT_FILE = "sdr_o2e_lut.mem" *) 
  (* C_INIT_FILE_NAME = "sdr_o2e_lut.mif" *) 
  (* C_INTERFACE_TYPE = "0" *) 
  (* C_LOAD_INIT_FILE = "1" *) 
  (* C_MEM_TYPE = "3" *) 
  (* C_MUX_PIPELINE_STAGES = "0" *) 
  (* C_PRIM_TYPE = "1" *) 
  (* C_READ_DEPTH_A = "2048" *) 
  (* C_READ_DEPTH_B = "2048" *) 
  (* C_READ_WIDTH_A = "12" *) 
  (* C_READ_WIDTH_B = "12" *) 
  (* C_RSTRAM_A = "0" *) 
  (* C_RSTRAM_B = "0" *) 
  (* C_RST_PRIORITY_A = "CE" *) 
  (* C_RST_PRIORITY_B = "CE" *) 
  (* C_SIM_COLLISION_CHECK = "ALL" *) 
  (* C_USE_BRAM_BLOCK = "0" *) 
  (* C_USE_BYTE_WEA = "0" *) 
  (* C_USE_BYTE_WEB = "0" *) 
  (* C_USE_DEFAULT_DATA = "0" *) 
  (* C_USE_ECC = "0" *) 
  (* C_USE_SOFTECC = "0" *) 
  (* C_USE_URAM = "0" *) 
  (* C_WEA_WIDTH = "1" *) 
  (* C_WEB_WIDTH = "1" *) 
  (* C_WRITE_DEPTH_A = "2048" *) 
  (* C_WRITE_DEPTH_B = "2048" *) 
  (* C_WRITE_MODE_A = "WRITE_FIRST" *) 
  (* C_WRITE_MODE_B = "WRITE_FIRST" *) 
  (* C_WRITE_WIDTH_A = "12" *) 
  (* C_WRITE_WIDTH_B = "12" *) 
  (* C_XDEVICEFAMILY = "kintexu" *) 
  (* downgradeipidentifiedwarnings = "yes" *) 
  sdr_o2e_lut_blk_mem_gen_v8_3_5 U0
       (.addra(addra),
        .addrb({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .clka(clka),
        .clkb(1'b0),
        .dbiterr(NLW_U0_dbiterr_UNCONNECTED),
        .deepsleep(1'b0),
        .dina({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .dinb({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .douta(douta),
        .doutb(NLW_U0_doutb_UNCONNECTED[11:0]),
        .eccpipece(1'b0),
        .ena(ena),
        .enb(1'b0),
        .injectdbiterr(1'b0),
        .injectsbiterr(1'b0),
        .rdaddrecc(NLW_U0_rdaddrecc_UNCONNECTED[10:0]),
        .regcea(1'b0),
        .regceb(1'b0),
        .rsta(1'b0),
        .rsta_busy(NLW_U0_rsta_busy_UNCONNECTED),
        .rstb(1'b0),
        .rstb_busy(NLW_U0_rstb_busy_UNCONNECTED),
        .s_aclk(1'b0),
        .s_aresetn(1'b0),
        .s_axi_araddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arburst({1'b0,1'b0}),
        .s_axi_arid({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_arready(NLW_U0_s_axi_arready_UNCONNECTED),
        .s_axi_arsize({1'b0,1'b0,1'b0}),
        .s_axi_arvalid(1'b0),
        .s_axi_awaddr({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awburst({1'b0,1'b0}),
        .s_axi_awid({1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awlen({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_awready(NLW_U0_s_axi_awready_UNCONNECTED),
        .s_axi_awsize({1'b0,1'b0,1'b0}),
        .s_axi_awvalid(1'b0),
        .s_axi_bid(NLW_U0_s_axi_bid_UNCONNECTED[3:0]),
        .s_axi_bready(1'b0),
        .s_axi_bresp(NLW_U0_s_axi_bresp_UNCONNECTED[1:0]),
        .s_axi_bvalid(NLW_U0_s_axi_bvalid_UNCONNECTED),
        .s_axi_dbiterr(NLW_U0_s_axi_dbiterr_UNCONNECTED),
        .s_axi_injectdbiterr(1'b0),
        .s_axi_injectsbiterr(1'b0),
        .s_axi_rdaddrecc(NLW_U0_s_axi_rdaddrecc_UNCONNECTED[10:0]),
        .s_axi_rdata(NLW_U0_s_axi_rdata_UNCONNECTED[11:0]),
        .s_axi_rid(NLW_U0_s_axi_rid_UNCONNECTED[3:0]),
        .s_axi_rlast(NLW_U0_s_axi_rlast_UNCONNECTED),
        .s_axi_rready(1'b0),
        .s_axi_rresp(NLW_U0_s_axi_rresp_UNCONNECTED[1:0]),
        .s_axi_rvalid(NLW_U0_s_axi_rvalid_UNCONNECTED),
        .s_axi_sbiterr(NLW_U0_s_axi_sbiterr_UNCONNECTED),
        .s_axi_wdata({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .s_axi_wlast(1'b0),
        .s_axi_wready(NLW_U0_s_axi_wready_UNCONNECTED),
        .s_axi_wstrb(1'b0),
        .s_axi_wvalid(1'b0),
        .sbiterr(NLW_U0_sbiterr_UNCONNECTED),
        .shutdown(1'b0),
        .sleep(1'b0),
        .wea(1'b0),
        .web(1'b0));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_generic_cstr" *) 
module sdr_o2e_lut_blk_mem_gen_generic_cstr
   (douta,
    clka,
    ena,
    sleep,
    addra);
  output [11:0]douta;
  input clka;
  input ena;
  input sleep;
  input [10:0]addra;

  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;

  sdr_o2e_lut_blk_mem_gen_prim_width \ramloop[0].ram.r 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_prim_width" *) 
module sdr_o2e_lut_blk_mem_gen_prim_width
   (douta,
    clka,
    ena,
    sleep,
    addra);
  output [11:0]douta;
  input clka;
  input ena;
  input sleep;
  input [10:0]addra;

  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;

  sdr_o2e_lut_blk_mem_gen_prim_wrapper_init \prim_init.ram 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_prim_wrapper_init" *) 
module sdr_o2e_lut_blk_mem_gen_prim_wrapper_init
   (douta,
    clka,
    ena,
    sleep,
    addra);
  output [11:0]douta;
  input clka;
  input ena;
  input sleep;
  input [10:0]addra;

  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_142 ;
  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_143 ;
  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_84 ;
  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_85 ;
  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_92 ;
  wire \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_93 ;
  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;
  wire \NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASOUTDBITERR_UNCONNECTED ;
  wire \NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASOUTSBITERR_UNCONNECTED ;
  wire \NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DBITERR_UNCONNECTED ;
  wire \NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_SBITERR_UNCONNECTED ;
  wire [31:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTA_UNCONNECTED ;
  wire [31:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTB_UNCONNECTED ;
  wire [3:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTPA_UNCONNECTED ;
  wire [3:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTPB_UNCONNECTED ;
  wire [31:16]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTADOUT_UNCONNECTED ;
  wire [31:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTBDOUT_UNCONNECTED ;
  wire [3:2]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTPADOUTP_UNCONNECTED ;
  wire [3:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTPBDOUTP_UNCONNECTED ;
  wire [7:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_ECCPARITY_UNCONNECTED ;
  wire [8:0]\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_RDADDRECC_UNCONNECTED ;

  (* box_type = "PRIMITIVE" *) 
  RAMB36E2 #(
    .CASCADE_ORDER_A("NONE"),
    .CASCADE_ORDER_B("NONE"),
    .CLOCK_DOMAINS("COMMON"),
    .DOA_REG(1),
    .DOB_REG(0),
    .ENADDRENA("FALSE"),
    .ENADDRENB("FALSE"),
    .EN_ECC_PIPE("FALSE"),
    .EN_ECC_READ("FALSE"),
    .EN_ECC_WRITE("FALSE"),
    .INITP_00(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_01(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_02(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_03(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_04(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_05(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_06(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_07(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_08(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_09(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0A(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0B(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0C(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0D(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0E(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INITP_0F(256'h0000000000000000000000000000000000000000000000000000000000000000),
    .INIT_00(256'h0207013E0135012C0123011A01110108003F0036002D0024001B001200090000),
    .INIT_01(256'h0417040E0405033C0333032A03210318030F0306023D0234022B022202190210),
    .INIT_02(256'h0622061A0612060A0602053A0531052905200517050E0504043B043204290420),
    .INIT_03(256'h0816080F08090802073B0734072D0726071F071707100708070106390632062A),
    .INIT_04(256'h093B0935092F09290923091D09170910090A0904083D08370831082A0824081D),
    .INIT_05(256'h0B150B100B0A0B050A3F0A3A0A340A2F0A290A230A1E0A180A120A0D0A070A01),
    .INIT_06(256'h0C270C220C1D0C180C130C0E0C090C040B3F0B3A0B350B2F0B2A0B250B200B1A),
    .INIT_07(256'h0D330D2E0D2A0D250D200D1C0D170D120D0E0D090D040C3F0C3A0C360C310C2C),
    .INIT_08(256'h0E390E350E310E2C0E280E240E1F0E1B0E170E120E0E0E090E050E000D3C0D37),
    .INIT_09(256'h0F3C0F380F340F300F2C0F270F230F1F0F1B0F170F130F0F0F0A0F060F020E3E),
    .INIT_0A(256'h103B10371033102F102B102710231020101C101810141010100C100810041000),
    .INIT_0B(256'h11361133112F112B112811241120111D111911151111110E110A11061102103E),
    .INIT_0C(256'h122F122C122812251221121E121A121712131210120C120812051201113E113A),
    .INIT_0D(256'h13261323131F131C131913151312130E130B130813041301123D123A12361233),
    .INIT_0E(256'h141B141714141411140E140A140714041401133D133A133713331330132D1329),
    .INIT_0F(256'h150D150A150715041501143E143B143714341431142E142B142814241421141E),
    .INIT_10(256'h153E153B153815351532152F152C1529152615231520151D151A151715141510),
    .INIT_11(256'h162E162B162816251622161F161C1619161616131610160D160A160716041601),
    .INIT_12(256'h171C1719171617131710170D170B170817051702163F163C1639163616331631),
    .INIT_13(256'h1808180518031800173D173A173817351732172F172C172A172717241721171E),
    .INIT_14(256'h18341831182E182C1829182618241821181E181B1819181618131810180E180B),
    .INIT_15(256'h191E191B1919191619131911190E190C1909190619041901183E183C18391836),
    .INIT_16(256'h1A071A051A021A00193D193A1938193519331930192E192B1928192619231921),
    .INIT_17(256'h1A2F1A2D1A2A1A281A251A231A201A1E1A1B1A191A161A141A111A0F1A0C1A0A),
    .INIT_18(256'h1B171B141B121B0F1B0D1B0B1B081B061B031B011A3E1A3C1A391A371A341A32),
    .INIT_19(256'h1B3D1B3B1B391B361B341B311B2F1B2D1B2A1B281B251B231B201B1E1B1C1B19),
    .INIT_1A(256'h1C231C211C1E1C1C1C1A1C171C151C131C101C0E1C0B1C091C071C041C021C00),
    .INIT_1B(256'h1D081D061D031D011C3F1C3C1C3A1C381C361C331C311C2F1C2C1C2A1C281C25),
    .INIT_1C(256'h1D2C1D2A1D281D251D231D211D1F1D1C1D1A1D181D161D131D111D0F1D0C1D0A),
    .INIT_1D(256'h1E101E0D1E0B1E091E071E051E021E001D3E1D3C1D391D371D351D331D311D2E),
    .INIT_1E(256'h1E321E301E2E1E2C1E2A1E281E251E231E211E1F1E1D1E1B1E181E161E141E12),
    .INIT_1F(256'h1F151F131F101F0E1F0C1F0A1F081F061F041F021E3F1E3D1E3B1E391E371E35),
    .INIT_20(256'h1F361F341F321F301F2E1F2C1F2A1F281F261F241F211F1F1F1D1F1B1F191F17),
    .INIT_21(256'h2017201520132011200F200D200B200920072005200320011F3F1F3D1F3B1F38),
    .INIT_22(256'h20382036203420322030202E202C202A20282026202420222020201E201C201A),
    .INIT_23(256'h21182116211421122110210E210C210A21082106210421022100203E203C203A),
    .INIT_24(256'h21382136213421322130212E212C212A21282126212421222120211E211C211A),
    .INIT_25(256'h2217221522132211220F220D220B220922072205220322022200213E213C213A),
    .INIT_26(256'h2236223422322230222E222C222A22282226222422222220221F221D221B2219),
    .INIT_27(256'h231423122310230E230C230A23082307230523032301223F223D223B22392237),
    .INIT_28(256'h23322330232E232C232A23282326232523232321231F231D231B231923182316),
    .INIT_29(256'h240F240D240B240A24082406240424022400233F233D233B2339233723352333),
    .INIT_2A(256'h242C242A24282427242524232421241F241E241C241A24182416241424132411),
    .INIT_2B(256'h250925072505250325022500243E243C243A243924372435243324312430242E),
    .INIT_2C(256'h2525252325222520251E251C251A251925172515251325122510250E250C250B),
    .INIT_2D(256'h2601253F253E253C253A253825372535253325312530252E252C252A25292527),
    .INIT_2E(256'h261D261B261926182616261426122611260F260D260B260A2608260626042603),
    .INIT_2F(256'h26382636263526332631262F262E262C262A262926272625262426222620261E),
    .INIT_30(256'h271327112710270E270C270B270927072706270427022700263F263D263B263A),
    .INIT_31(256'h272E272C272A272927272725272427222720271F271D271B271A271827162715),
    .INIT_32(256'h280828062805280328022800273E273D273B273927382736273427332731272F),
    .INIT_33(256'h28222821281F281D281C281A281828172815281428122810280F280D280B280A),
    .INIT_34(256'h283C283A283928372836283428322831282F282E282C282A2829282728252824),
    .INIT_35(256'h2916291429122911290F290E290C290B290929072906290429032901283F283E),
    .INIT_36(256'h292F292D292C292A292929272926292429222921291F291E291C291A29192917),
    .INIT_37(256'h2A082A072A052A032A022A00293F293D293C293A293829372935293429322931),
    .INIT_38(256'h2A212A1F2A1E2A1C2A1B2A192A182A162A152A132A112A102A0E2A0D2A0B2A0A),
    .INIT_39(256'h2A392A382A362A352A332A322A302A2F2A2D2A2C2A2A2A292A272A262A242A22),
    .INIT_3A(256'h2B122B102B0F2B0D2B0C2B0A2B092B072B062B042B032B012B002A3E2A3D2A3B),
    .INIT_3B(256'h2B2A2B282B272B252B242B222B212B1F2B1E2B1C2B1B2B192B182B162B152B13),
    .INIT_3C(256'h2C022C002B3F2B3D2B3C2B3A2B392B372B362B342B332B312B302B2E2B2D2B2B),
    .INIT_3D(256'h2C1A2C182C172C152C142C122C112C0F2C0E2C0C2C0B2C092C082C062C052C03),
    .INIT_3E(256'h2C312C302C2E2C2D2C2B2C2A2C282C272C252C242C222C212C1F2C1E2C1D2C1B),
    .INIT_3F(256'h2D082D072D052D042D032D012D002C3E2C3D2C3B2C3A2C382C372C352C342C33),
    .INIT_40(256'h2D1F2D1E2D1D2D1B2D1A2D182D172D152D142D122D112D102D0E2D0D2D0B2D0A),
    .INIT_41(256'h2D362D352D332D322D312D2F2D2E2D2C2D2B2D292D282D272D252D242D222D21),
    .INIT_42(256'h2E0D2E0C2E0A2E092E072E062E052E032E022E002D3F2D3D2D3C2D3B2D392D38),
    .INIT_43(256'h2E242E222E212E1F2E1E2E1D2E1B2E1A2E182E172E152E142E132E112E102E0E),
    .INIT_44(256'h2E3A2E382E372E362E342E332E322E302E2F2E2D2E2C2E2B2E292E282E262E25),
    .INIT_45(256'h2F102F0F2F0D2F0C2F0B2F092F082F062F052F042F022F012E3F2E3E2E3D2E3B),
    .INIT_46(256'h2F262F252F232F222F212F1F2F1E2F1C2F1B2F1A2F182F172F162F142F132F11),
    .INIT_47(256'h2F3C2F3A2F392F382F362F352F342F322F312F302F2E2F2D2F2B2F2A2F292F27),
    .INIT_48(256'h30113010300F300D300C300B300930083007300530043003300130002F3F2F3D),
    .INIT_49(256'h302730263024302330223020301F301E301C301B301A30183017301630143013),
    .INIT_4A(256'h303C303B303A3038303730363034303330323030302F302E302C302B302A3028),
    .INIT_4B(256'h31113110310F310D310C310B310A3108310731063104310331023100303F303E),
    .INIT_4C(256'h312631253124312331213120311F311D311C311B311931183117311531143113),
    .INIT_4D(256'h313B313A31393137313631353134313231313130312E312D312C312A31293128),
    .INIT_4E(256'h3210320F320D320C320B320A3208320732063204320332023201313F313E313D),
    .INIT_4F(256'h3225322332223221321F321E321D321C321A3219321832163215321432133211),
    .INIT_50(256'h32393238323632353234323332313230322F322E322C322B322A322832273226),
    .INIT_51(256'h330D330C330B330A3308330733063304330333023301323F323E323D323C323A),
    .INIT_52(256'h33213320331F331E331C331B331A33193317331633153314331233113310330F),
    .INIT_53(256'h33363334333333323331332F332E332D332C332A332933283327332533243323),
    .INIT_54(256'h34093408340734063404340334023401333F333E333D333C333A333933383337),
    .INIT_55(256'h341D341C341B341934183417341634153413341234113410340E340D340C340B),
    .INIT_56(256'h34313430342E342D342C342B342934283427342634253423342234213420341E),
    .INIT_57(256'h3504350335023501343F343E343D343C343B3439343834373436343434333432),
    .INIT_58(256'h3518351735153514351335123510350F350E350D350C350A3509350835073506),
    .INIT_59(256'h352B352A35293527352635253524352335213520351F351E351D351B351A3519),
    .INIT_5A(256'h353E353D353C353B353935383537353635353533353235313530352F352D352C),
    .INIT_5B(256'h36113610360F360E360C360B360A36093608360636053604360336023601353F),
    .INIT_5C(256'h3624362336223621361F361E361D361C361B3619361836173616361536143612),
    .INIT_5D(256'h3637363636353633363236313630362F362E362C362B362A3629362836263625),
    .INIT_5E(256'h370A37083707370637053704370337013700363F363E363D363C363A36393638),
    .INIT_5F(256'h371C371B371A37193718371637153714371337123711370F370E370D370C370B),
    .INIT_60(256'h372F372E372C372B372A372937283727372537243723372237213720371F371D),
    .INIT_61(256'h38013800373F373E373D373B373A373937383737373637343733373237313730),
    .INIT_62(256'h3813381238113810380F380E380D380B380A3809380838073806380538033802),
    .INIT_63(256'h382638243823382238213820381F381E381D381B381A38193818381738163815),
    .INIT_64(256'h38383837383538343833383238313830382F382E382C382B382A382938283827),
    .INIT_65(256'h390A390939073906390539043903390239013900383E383D383C383B383A3839),
    .INIT_66(256'h391C391A391939183917391639153914391339113910390F390E390D390C390B),
    .INIT_67(256'h392D392C392B392A392939283927392639243923392239213920391F391E391D),
    .INIT_68(256'h393F393E393D393C393B393A393839373936393539343933393239313930392E),
    .INIT_69(256'h3A113A103A0E3A0D3A0C3A0B3A0A3A093A083A073A063A053A033A023A013A00),
    .INIT_6A(256'h3A223A213A203A1F3A1E3A1D3A1C3A1B3A193A183A173A163A153A143A133A12),
    .INIT_6B(256'h3A343A323A313A303A2F3A2E3A2D3A2C3A2B3A2A3A293A283A273A253A243A23),
    .INIT_6C(256'h3B053B043B033B023B013B003A3E3A3D3A3C3A3B3A3A3A393A383A373A363A35),
    .INIT_6D(256'h3B163B153B143B133B123B113B103B0F3B0E3B0C3B0B3B0A3B093B083B073B06),
    .INIT_6E(256'h3B273B263B253B243B233B223B213B203B1F3B1E3B1D3B1C3B1A3B193B183B17),
    .INIT_6F(256'h3B383B373B363B353B343B333B323B313B303B2F3B2E3B2D3B2C3B2B3B293B28),
    .INIT_70(256'h3C093C083C073C063C053C043C033C023C013C003B3F3B3E3B3D3B3C3B3B3B39),
    .INIT_71(256'h3C1A3C193C183C173C163C153C143C133C123C113C103C0F3C0E3C0D3C0C3C0A),
    .INIT_72(256'h3C2B3C2A3C293C283C273C263C253C243C233C223C213C203C1F3C1D3C1C3C1B),
    .INIT_73(256'h3C3C3C3B3C3A3C393C383C373C363C353C343C323C313C303C2F3C2E3C2D3C2C),
    .INIT_74(256'h3D0D3D0C3D0A3D093D083D073D063D053D043D033D023D013D003C3F3C3E3C3D),
    .INIT_75(256'h3D1D3D1C3D1B3D1A3D193D183D173D163D153D143D133D123D113D103D0F3D0E),
    .INIT_76(256'h3D2E3D2D3D2C3D2B3D2A3D293D273D263D253D243D233D223D213D203D1F3D1E),
    .INIT_77(256'h3D3E3D3D3D3C3D3B3D3A3D393D383D373D363D353D343D333D323D313D303D2F),
    .INIT_78(256'h3E0E3E0D3E0C3E0B3E0A3E093E083E073E063E053E043E033E023E013E003D3F),
    .INIT_79(256'h3E1F3E1E3E1D3E1C3E1B3E1A3E193E183E173E163E153E143E133E123E113E0F),
    .INIT_7A(256'h3E2F3E2E3E2D3E2C3E2B3E2A3E293E283E273E263E253E243E233E223E213E20),
    .INIT_7B(256'h3E3F3E3E3E3D3E3C3E3B3E3A3E393E383E373E363E353E343E333E323E313E30),
    .INIT_7C(256'h3F0F3F0E3F0D3F0C3F0B3F0A3F093F083F073F063F053F043F033F023F013F00),
    .INIT_7D(256'h3F1F3F1E3F1D3F1C3F1B3F1A3F193F183F173F163F153F143F133F123F113F10),
    .INIT_7E(256'h3F2F3F2E3F2D3F2C3F2B3F2A3F293F283F273F263F253F243F233F223F213F20),
    .INIT_7F(256'h3F3F3F3E3F3D3F3C3F3B3F3A3F393F383F373F363F353F343F333F323F313F30),
    .INIT_A(36'h000000000),
    .INIT_B(36'h000000000),
    .INIT_FILE("NONE"),
    .IS_CLKARDCLK_INVERTED(1'b0),
    .IS_CLKBWRCLK_INVERTED(1'b0),
    .IS_ENARDEN_INVERTED(1'b0),
    .IS_ENBWREN_INVERTED(1'b0),
    .IS_RSTRAMARSTRAM_INVERTED(1'b0),
    .IS_RSTRAMB_INVERTED(1'b0),
    .IS_RSTREGARSTREG_INVERTED(1'b0),
    .IS_RSTREGB_INVERTED(1'b0),
    .RDADDRCHANGEA("FALSE"),
    .RDADDRCHANGEB("FALSE"),
    .READ_WIDTH_A(18),
    .READ_WIDTH_B(18),
    .RSTREG_PRIORITY_A("REGCE"),
    .RSTREG_PRIORITY_B("REGCE"),
    .SIM_COLLISION_CHECK("ALL"),
    .SLEEP_ASYNC("FALSE"),
    .SRVAL_A(36'h000000000),
    .SRVAL_B(36'h000000000),
    .WRITE_MODE_A("WRITE_FIRST"),
    .WRITE_MODE_B("WRITE_FIRST"),
    .WRITE_WIDTH_A(18),
    .WRITE_WIDTH_B(18)) 
    \DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram 
       (.ADDRARDADDR({addra,1'b0,1'b0,1'b0,1'b0}),
        .ADDRBWRADDR({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .ADDRENA(1'b0),
        .ADDRENB(1'b0),
        .CASDIMUXA(1'b0),
        .CASDIMUXB(1'b0),
        .CASDINA({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .CASDINB({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .CASDINPA({1'b0,1'b0,1'b0,1'b0}),
        .CASDINPB({1'b0,1'b0,1'b0,1'b0}),
        .CASDOMUXA(1'b0),
        .CASDOMUXB(1'b0),
        .CASDOMUXEN_A(1'b0),
        .CASDOMUXEN_B(1'b0),
        .CASDOUTA(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTA_UNCONNECTED [31:0]),
        .CASDOUTB(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTB_UNCONNECTED [31:0]),
        .CASDOUTPA(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTPA_UNCONNECTED [3:0]),
        .CASDOUTPB(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASDOUTPB_UNCONNECTED [3:0]),
        .CASINDBITERR(1'b0),
        .CASINSBITERR(1'b0),
        .CASOREGIMUXA(1'b0),
        .CASOREGIMUXB(1'b0),
        .CASOREGIMUXEN_A(1'b0),
        .CASOREGIMUXEN_B(1'b0),
        .CASOUTDBITERR(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASOUTDBITERR_UNCONNECTED ),
        .CASOUTSBITERR(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_CASOUTSBITERR_UNCONNECTED ),
        .CLKARDCLK(clka),
        .CLKBWRCLK(clka),
        .DBITERR(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DBITERR_UNCONNECTED ),
        .DINADIN({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .DINBDIN({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .DINPADINP({1'b0,1'b0,1'b0,1'b0}),
        .DINPBDINP({1'b0,1'b0,1'b0,1'b0}),
        .DOUTADOUT({\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTADOUT_UNCONNECTED [31:16],\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_84 ,\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_85 ,douta[11:6],\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_92 ,\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_93 ,douta[5:0]}),
        .DOUTBDOUT(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTBDOUT_UNCONNECTED [31:0]),
        .DOUTPADOUTP({\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTPADOUTP_UNCONNECTED [3:2],\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_142 ,\DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_n_143 }),
        .DOUTPBDOUTP(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_DOUTPBDOUTP_UNCONNECTED [3:0]),
        .ECCPARITY(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_ECCPARITY_UNCONNECTED [7:0]),
        .ECCPIPECE(1'b0),
        .ENARDEN(ena),
        .ENBWREN(1'b0),
        .INJECTDBITERR(1'b0),
        .INJECTSBITERR(1'b0),
        .RDADDRECC(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_RDADDRECC_UNCONNECTED [8:0]),
        .REGCEAREGCE(ena),
        .REGCEB(1'b0),
        .RSTRAMARSTRAM(1'b0),
        .RSTRAMB(1'b0),
        .RSTREGARSTREG(1'b0),
        .RSTREGB(1'b0),
        .SBITERR(\NLW_DEVICE_8SERIES.NO_BMM_INFO.SP.SIMPLE_PRIM36.ram_SBITERR_UNCONNECTED ),
        .SLEEP(sleep),
        .WEA({1'b0,1'b0,1'b0,1'b0}),
        .WEBWE({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_top" *) 
module sdr_o2e_lut_blk_mem_gen_top
   (douta,
    clka,
    ena,
    sleep,
    addra);
  output [11:0]douta;
  input clka;
  input ena;
  input sleep;
  input [10:0]addra;

  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;

  sdr_o2e_lut_blk_mem_gen_generic_cstr \valid.cstr 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* C_ADDRA_WIDTH = "11" *) (* C_ADDRB_WIDTH = "11" *) (* C_ALGORITHM = "1" *) 
(* C_AXI_ID_WIDTH = "4" *) (* C_AXI_SLAVE_TYPE = "0" *) (* C_AXI_TYPE = "1" *) 
(* C_BYTE_SIZE = "9" *) (* C_COMMON_CLK = "0" *) (* C_COUNT_18K_BRAM = "0" *) 
(* C_COUNT_36K_BRAM = "1" *) (* C_CTRL_ECC_ALGO = "NONE" *) (* C_DEFAULT_DATA = "0" *) 
(* C_DISABLE_WARN_BHV_COLL = "0" *) (* C_DISABLE_WARN_BHV_RANGE = "0" *) (* C_ELABORATION_DIR = "./" *) 
(* C_ENABLE_32BIT_ADDRESS = "0" *) (* C_EN_DEEPSLEEP_PIN = "0" *) (* C_EN_ECC_PIPE = "0" *) 
(* C_EN_RDADDRA_CHG = "0" *) (* C_EN_RDADDRB_CHG = "0" *) (* C_EN_SAFETY_CKT = "0" *) 
(* C_EN_SHUTDOWN_PIN = "0" *) (* C_EN_SLEEP_PIN = "0" *) (* C_EST_POWER_SUMMARY = "Estimated Power for IP     :     2.495576 mW" *) 
(* C_FAMILY = "kintexu" *) (* C_HAS_AXI_ID = "0" *) (* C_HAS_ENA = "1" *) 
(* C_HAS_ENB = "0" *) (* C_HAS_INJECTERR = "0" *) (* C_HAS_MEM_OUTPUT_REGS_A = "1" *) 
(* C_HAS_MEM_OUTPUT_REGS_B = "0" *) (* C_HAS_MUX_OUTPUT_REGS_A = "0" *) (* C_HAS_MUX_OUTPUT_REGS_B = "0" *) 
(* C_HAS_REGCEA = "0" *) (* C_HAS_REGCEB = "0" *) (* C_HAS_RSTA = "0" *) 
(* C_HAS_RSTB = "0" *) (* C_HAS_SOFTECC_INPUT_REGS_A = "0" *) (* C_HAS_SOFTECC_OUTPUT_REGS_B = "0" *) 
(* C_INITA_VAL = "0" *) (* C_INITB_VAL = "0" *) (* C_INIT_FILE = "sdr_o2e_lut.mem" *) 
(* C_INIT_FILE_NAME = "sdr_o2e_lut.mif" *) (* C_INTERFACE_TYPE = "0" *) (* C_LOAD_INIT_FILE = "1" *) 
(* C_MEM_TYPE = "3" *) (* C_MUX_PIPELINE_STAGES = "0" *) (* C_PRIM_TYPE = "1" *) 
(* C_READ_DEPTH_A = "2048" *) (* C_READ_DEPTH_B = "2048" *) (* C_READ_WIDTH_A = "12" *) 
(* C_READ_WIDTH_B = "12" *) (* C_RSTRAM_A = "0" *) (* C_RSTRAM_B = "0" *) 
(* C_RST_PRIORITY_A = "CE" *) (* C_RST_PRIORITY_B = "CE" *) (* C_SIM_COLLISION_CHECK = "ALL" *) 
(* C_USE_BRAM_BLOCK = "0" *) (* C_USE_BYTE_WEA = "0" *) (* C_USE_BYTE_WEB = "0" *) 
(* C_USE_DEFAULT_DATA = "0" *) (* C_USE_ECC = "0" *) (* C_USE_SOFTECC = "0" *) 
(* C_USE_URAM = "0" *) (* C_WEA_WIDTH = "1" *) (* C_WEB_WIDTH = "1" *) 
(* C_WRITE_DEPTH_A = "2048" *) (* C_WRITE_DEPTH_B = "2048" *) (* C_WRITE_MODE_A = "WRITE_FIRST" *) 
(* C_WRITE_MODE_B = "WRITE_FIRST" *) (* C_WRITE_WIDTH_A = "12" *) (* C_WRITE_WIDTH_B = "12" *) 
(* C_XDEVICEFAMILY = "kintexu" *) (* ORIG_REF_NAME = "blk_mem_gen_v8_3_5" *) (* downgradeipidentifiedwarnings = "yes" *) 
module sdr_o2e_lut_blk_mem_gen_v8_3_5
   (clka,
    rsta,
    ena,
    regcea,
    wea,
    addra,
    dina,
    douta,
    clkb,
    rstb,
    enb,
    regceb,
    web,
    addrb,
    dinb,
    doutb,
    injectsbiterr,
    injectdbiterr,
    eccpipece,
    sbiterr,
    dbiterr,
    rdaddrecc,
    sleep,
    deepsleep,
    shutdown,
    rsta_busy,
    rstb_busy,
    s_aclk,
    s_aresetn,
    s_axi_awid,
    s_axi_awaddr,
    s_axi_awlen,
    s_axi_awsize,
    s_axi_awburst,
    s_axi_awvalid,
    s_axi_awready,
    s_axi_wdata,
    s_axi_wstrb,
    s_axi_wlast,
    s_axi_wvalid,
    s_axi_wready,
    s_axi_bid,
    s_axi_bresp,
    s_axi_bvalid,
    s_axi_bready,
    s_axi_arid,
    s_axi_araddr,
    s_axi_arlen,
    s_axi_arsize,
    s_axi_arburst,
    s_axi_arvalid,
    s_axi_arready,
    s_axi_rid,
    s_axi_rdata,
    s_axi_rresp,
    s_axi_rlast,
    s_axi_rvalid,
    s_axi_rready,
    s_axi_injectsbiterr,
    s_axi_injectdbiterr,
    s_axi_sbiterr,
    s_axi_dbiterr,
    s_axi_rdaddrecc);
  input clka;
  input rsta;
  input ena;
  input regcea;
  input [0:0]wea;
  input [10:0]addra;
  input [11:0]dina;
  output [11:0]douta;
  input clkb;
  input rstb;
  input enb;
  input regceb;
  input [0:0]web;
  input [10:0]addrb;
  input [11:0]dinb;
  output [11:0]doutb;
  input injectsbiterr;
  input injectdbiterr;
  input eccpipece;
  output sbiterr;
  output dbiterr;
  output [10:0]rdaddrecc;
  input sleep;
  input deepsleep;
  input shutdown;
  output rsta_busy;
  output rstb_busy;
  input s_aclk;
  input s_aresetn;
  input [3:0]s_axi_awid;
  input [31:0]s_axi_awaddr;
  input [7:0]s_axi_awlen;
  input [2:0]s_axi_awsize;
  input [1:0]s_axi_awburst;
  input s_axi_awvalid;
  output s_axi_awready;
  input [11:0]s_axi_wdata;
  input [0:0]s_axi_wstrb;
  input s_axi_wlast;
  input s_axi_wvalid;
  output s_axi_wready;
  output [3:0]s_axi_bid;
  output [1:0]s_axi_bresp;
  output s_axi_bvalid;
  input s_axi_bready;
  input [3:0]s_axi_arid;
  input [31:0]s_axi_araddr;
  input [7:0]s_axi_arlen;
  input [2:0]s_axi_arsize;
  input [1:0]s_axi_arburst;
  input s_axi_arvalid;
  output s_axi_arready;
  output [3:0]s_axi_rid;
  output [11:0]s_axi_rdata;
  output [1:0]s_axi_rresp;
  output s_axi_rlast;
  output s_axi_rvalid;
  input s_axi_rready;
  input s_axi_injectsbiterr;
  input s_axi_injectdbiterr;
  output s_axi_sbiterr;
  output s_axi_dbiterr;
  output [10:0]s_axi_rdaddrecc;

  wire \<const0> ;
  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;

  assign dbiterr = \<const0> ;
  assign doutb[11] = \<const0> ;
  assign doutb[10] = \<const0> ;
  assign doutb[9] = \<const0> ;
  assign doutb[8] = \<const0> ;
  assign doutb[7] = \<const0> ;
  assign doutb[6] = \<const0> ;
  assign doutb[5] = \<const0> ;
  assign doutb[4] = \<const0> ;
  assign doutb[3] = \<const0> ;
  assign doutb[2] = \<const0> ;
  assign doutb[1] = \<const0> ;
  assign doutb[0] = \<const0> ;
  assign rdaddrecc[10] = \<const0> ;
  assign rdaddrecc[9] = \<const0> ;
  assign rdaddrecc[8] = \<const0> ;
  assign rdaddrecc[7] = \<const0> ;
  assign rdaddrecc[6] = \<const0> ;
  assign rdaddrecc[5] = \<const0> ;
  assign rdaddrecc[4] = \<const0> ;
  assign rdaddrecc[3] = \<const0> ;
  assign rdaddrecc[2] = \<const0> ;
  assign rdaddrecc[1] = \<const0> ;
  assign rdaddrecc[0] = \<const0> ;
  assign rsta_busy = \<const0> ;
  assign rstb_busy = \<const0> ;
  assign s_axi_arready = \<const0> ;
  assign s_axi_awready = \<const0> ;
  assign s_axi_bid[3] = \<const0> ;
  assign s_axi_bid[2] = \<const0> ;
  assign s_axi_bid[1] = \<const0> ;
  assign s_axi_bid[0] = \<const0> ;
  assign s_axi_bresp[1] = \<const0> ;
  assign s_axi_bresp[0] = \<const0> ;
  assign s_axi_bvalid = \<const0> ;
  assign s_axi_dbiterr = \<const0> ;
  assign s_axi_rdaddrecc[10] = \<const0> ;
  assign s_axi_rdaddrecc[9] = \<const0> ;
  assign s_axi_rdaddrecc[8] = \<const0> ;
  assign s_axi_rdaddrecc[7] = \<const0> ;
  assign s_axi_rdaddrecc[6] = \<const0> ;
  assign s_axi_rdaddrecc[5] = \<const0> ;
  assign s_axi_rdaddrecc[4] = \<const0> ;
  assign s_axi_rdaddrecc[3] = \<const0> ;
  assign s_axi_rdaddrecc[2] = \<const0> ;
  assign s_axi_rdaddrecc[1] = \<const0> ;
  assign s_axi_rdaddrecc[0] = \<const0> ;
  assign s_axi_rdata[11] = \<const0> ;
  assign s_axi_rdata[10] = \<const0> ;
  assign s_axi_rdata[9] = \<const0> ;
  assign s_axi_rdata[8] = \<const0> ;
  assign s_axi_rdata[7] = \<const0> ;
  assign s_axi_rdata[6] = \<const0> ;
  assign s_axi_rdata[5] = \<const0> ;
  assign s_axi_rdata[4] = \<const0> ;
  assign s_axi_rdata[3] = \<const0> ;
  assign s_axi_rdata[2] = \<const0> ;
  assign s_axi_rdata[1] = \<const0> ;
  assign s_axi_rdata[0] = \<const0> ;
  assign s_axi_rid[3] = \<const0> ;
  assign s_axi_rid[2] = \<const0> ;
  assign s_axi_rid[1] = \<const0> ;
  assign s_axi_rid[0] = \<const0> ;
  assign s_axi_rlast = \<const0> ;
  assign s_axi_rresp[1] = \<const0> ;
  assign s_axi_rresp[0] = \<const0> ;
  assign s_axi_rvalid = \<const0> ;
  assign s_axi_sbiterr = \<const0> ;
  assign s_axi_wready = \<const0> ;
  assign sbiterr = \<const0> ;
  GND GND
       (.G(\<const0> ));
  sdr_o2e_lut_blk_mem_gen_v8_3_5_synth inst_blk_mem_gen
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_v8_3_5_synth" *) 
module sdr_o2e_lut_blk_mem_gen_v8_3_5_synth
   (douta,
    clka,
    ena,
    sleep,
    addra);
  output [11:0]douta;
  input clka;
  input ena;
  input sleep;
  input [10:0]addra;

  wire [10:0]addra;
  wire clka;
  wire [11:0]douta;
  wire ena;
  wire sleep;

  sdr_o2e_lut_blk_mem_gen_top \gnbram.gnativebmg.native_blk_mem_gen 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule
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
