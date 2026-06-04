// Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
// Date        : Thu Feb 16 09:50:40 2023
// Host        : work37482-1 running 64-bit Service Pack 1  (build 7601)
// Command     : write_verilog -force -mode funcsim
//               E:/FirmWare/RB8S_MAX/rb8s_hdmi20/vivado/rb8s_hdmi20.srcs/sources_1/ip/hlg1000_o2e_lut2/hlg1000_o2e_lut2_sim_netlist.v
// Design      : hlg1000_o2e_lut2
// Purpose     : This verilog netlist is a functional simulation representation of the design and should not be modified
//               or synthesized. This netlist cannot be used for SDF annotated simulation.
// Device      : xcku060-ffva1156-2-e
// --------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

(* CHECK_LICENSE_TYPE = "hlg1000_o2e_lut2,blk_mem_gen_v8_3_5,{}" *) (* downgradeipidentifiedwarnings = "yes" *) (* x_core_info = "blk_mem_gen_v8_3_5,Vivado 2016.4" *) 
(* NotValidForBitStream *)
module hlg1000_o2e_lut2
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
  (* C_INIT_FILE = "hlg1000_o2e_lut2.mem" *) 
  (* C_INIT_FILE_NAME = "hlg1000_o2e_lut2.mif" *) 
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
  hlg1000_o2e_lut2_blk_mem_gen_v8_3_5 U0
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
module hlg1000_o2e_lut2_blk_mem_gen_generic_cstr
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

  hlg1000_o2e_lut2_blk_mem_gen_prim_width \ramloop[0].ram.r 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_prim_width" *) 
module hlg1000_o2e_lut2_blk_mem_gen_prim_width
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

  hlg1000_o2e_lut2_blk_mem_gen_prim_wrapper_init \prim_init.ram 
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_prim_wrapper_init" *) 
module hlg1000_o2e_lut2_blk_mem_gen_prim_wrapper_init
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
    .INIT_00(256'h091F090B0835081F080807300716063B061F0600051F043A0410031E021D0000),
    .INIT_01(256'h0D290D1B0D0C0C3E0C2F0C1F0C100C000B300B1F0B0E0A3D0A2B0A190A060933),
    .INIT_02(256'h10331027101C101010040F380F2C0F1F0F130F060E3A0E2D0E1F0E120E050D37),
    .INIT_03(256'h131C13121308123E1234122A12201215120B12001135112A112011151109103E),
    .INIT_04(256'h1531152915201517150E1505143B1432142914201416140D1403133A13301326),
    .INIT_05(256'h17381730172817201717170F1707163F1636162E1625161D1614160C1603153A),
    .INIT_06(256'h1934192C1925191D1916190E1906183F1837182F182718201818181018081800),
    .INIT_07(256'h1B271B201B191B121B0B1B041A3C1A351A2E1A271A201A181A111A0A1A02193B),
    .INIT_08(256'h1D131D0C1D061C3F1C381C321C2B1C241C1D1C171C101C091C021B3B1B351B2E),
    .INIT_09(256'h1E391E331E2C1E261E201E191E131E0D1E061E001D3A1D331D2D1D261D201D19),
    .INIT_0A(256'h201A2014200E200820021F3C1F361F301F2A1F241F1E1F181F111F0B1F051E3F),
    .INIT_0B(256'h2131212C21262121211C21172111210C21062101203B20362030202B2025201F),
    .INIT_0C(256'h223F223A22352231222C22272222221E22192214220F220A22052200213B2136),
    .INIT_0D(256'h24052401233D233923342330232C23272323231E231A23162311230C23082303),
    .INIT_0E(256'h25052502243E243A24362432242E242A24262422241E241A24162412240E2409),
    .INIT_0F(256'h2601253D253925362532252F252B252725242520251C251825152511250D2509),
    .INIT_10(256'h263726342631262D262A262726232620261C261926162612260F260B26082604),
    .INIT_11(256'h272A272727242721271E271B271727142711270E270B270727042701263E263B),
    .INIT_12(256'h281A281728142811280E280B280828052802273F273C2739273627332730272D),
    .INIT_13(256'h290629042901283E283B2839283628332830282E282B282828252822281F281D),
    .INIT_14(256'h2930292E292B2929292629242921291E291C2919291629142911290E290C2909),
    .INIT_15(256'h2A182A162A132A112A0E2A0C2A0A2A072A052A022A00293D293B293829352933),
    .INIT_16(256'h2A3E2A3C2A392A372A352A322A302A2E2A2B2A292A272A242A222A1F2A1D2A1B),
    .INIT_17(256'h2B222B202B1D2B1B2B192B172B152B122B102B0E2B0C2B092B072B052B032B00),
    .INIT_18(256'h2C042C022C002B3E2B3C2B3A2B372B352B332B312B2F2B2D2B2B2B282B262B24),
    .INIT_19(256'h2C252C232C212C1F2C1D2C1B2C192C172C152C132C112C0E2C0C2C0A2C082C06),
    .INIT_1A(256'h2D042D022D002C3E2C3C2C3A2C382C372C352C332C312C2F2C2D2C2B2C292C27),
    .INIT_1B(256'h2D222D202D1E2D1D2D1B2D192D172D152D132D112D0F2D0E2D0C2D0A2D082D06),
    .INIT_1C(256'h2D3F2D3D2D3B2D3A2D382D362D342D322D312D2F2D2D2D2B2D292D282D262D24),
    .INIT_1D(256'h2E1B2E192E172E162E142E122E102E0F2E0D2E0B2E092E082E062E042E022E01),
    .INIT_1E(256'h2E352E342E322E302E2F2E2D2E2B2E2A2E282E262E252E232E212E202E1E2E1C),
    .INIT_1F(256'h2F0F2F0E2F0C2F0A2F092F072F062F042F022F012E3F2E3E2E3C2E3A2E392E37),
    .INIT_20(256'h2F282F272F252F232F222F202F1F2F1D2F1C2F1A2F192F172F152F142F122F11),
    .INIT_21(256'h30002F3F2F3D2F3C2F3A2F392F372F362F342F332F312F302F2E2F2D2F2B2F2A),
    .INIT_22(256'h301730163015301330123010300F300D300C300A300930083006300530033002),
    .INIT_23(256'h302E302D302B302A3029302730263024302330213020301F301D301C301A3019),
    .INIT_24(256'h3104310331013100303F303D303C303B3039303830363035303430323031302F),
    .INIT_25(256'h31193118311731153114311331113110310F310D310C310B3109310831073105),
    .INIT_26(256'h312E312D312B312A31293128312631253124312231213120311F311D311C311B),
    .INIT_27(256'h320232013200313E313D313C313B31393138313731363134313331323131312F),
    .INIT_28(256'h321632143213321232113210320E320D320C320B320A32083207320632053203),
    .INIT_29(256'h32293228322632253224322332223220321F321E321D321C321B321932183217),
    .INIT_2A(256'h323B323A323932383237323632343233323232313230322F322D322C322B322A),
    .INIT_2B(256'h330D330C330B330A330933083307330633043303330233013300323F323E323C),
    .INIT_2C(256'h331F331E331D331C331B331A331933173316331533143313331233113310330F),
    .INIT_2D(256'h3330332F332E332D332C332B332A332933283327332633253324332233213320),
    .INIT_2E(256'h34013400333F333E333D333C333B333A33393338333733363335333433333332),
    .INIT_2F(256'h341234113410340F340E340D340C340B340A3409340834073405340434033402),
    .INIT_30(256'h342234213420341F341E341D341C341B341A3419341834173416341534143413),
    .INIT_31(256'h343234313430342F342E342D342C342B342A3429342834273426342534243423),
    .INIT_32(256'h35013500343F343E343D343C343B343A34393439343834373436343534343433),
    .INIT_33(256'h3510350F350E350D350D350C350B350A35093508350735063505350435033502),
    .INIT_34(256'h351F351E351D351C351B351B351A351935183517351635153514351335123511),
    .INIT_35(256'h352E352D352C352B352A35293528352735263526352535243523352235213520),
    .INIT_36(256'h353C353B353A35393538353735373536353535343533353235313530352F352F),
    .INIT_37(256'h360A36093608360736063606360536043603360236013600353F353F353E353D),
    .INIT_38(256'h3618361736163615361436133612361236113610360F360E360D360C360C360B),
    .INIT_39(256'h3625362436233623362236213620361F361E361E361D361C361B361A36193618),
    .INIT_3A(256'h3632363136313630362F362E362D362D362C362B362A36293628362836273626),
    .INIT_3B(256'h363F363E363E363D363C363B363A363A36393638363736363636363536343633),
    .INIT_3C(256'h370C370B370A370A370937083707370637063705370437033702370237013700),
    .INIT_3D(256'h371937183717371637153715371437133712371237113710370F370E370E370D),
    .INIT_3E(256'h37253724372337233722372137203720371F371E371D371C371C371B371A3719),
    .INIT_3F(256'h37313730372F372F372E372D372C372C372B372A372937293728372737263726),
    .INIT_40(256'h373D373C373B373B373A37393738373837373736373537353734373337333732),
    .INIT_41(256'h3809380838073806380638053804380438033802380138013800373F373E373E),
    .INIT_42(256'h3814381438133812381138113810380F380E380E380D380C380C380B380A3809),
    .INIT_43(256'h3820381F381E381D381D381C381B381B381A3819381938183817381638163815),
    .INIT_44(256'h382B382A38293829382838273827382638253825382438233822382238213820),
    .INIT_45(256'h3836383538343834383338323832383138303830382F382E382E382D382C382B),
    .INIT_46(256'h39013900383F383F383E383D383D383C383B383B383A38393839383838373836),
    .INIT_47(256'h390B390B390A3909390939083907390739063905390539043903390339023901),
    .INIT_48(256'h3916391539153914391339133912391139113910390F390F390E390D390D390C),
    .INIT_49(256'h39203920391F391E391E391D391C391C391B391B391A39193919391839173917),
    .INIT_4A(256'h392B392A39293929392839273927392639253925392439243923392239223921),
    .INIT_4B(256'h393539343933393339323932393139303930392F392E392E392D392D392C392B),
    .INIT_4C(256'h393F393E393D393D393C393C393B393A393A3939393839383937393739363935),
    .INIT_4D(256'h3A093A083A073A073A063A053A053A043A043A033A023A023A013A013A00393F),
    .INIT_4E(256'h3A123A123A113A103A103A0F3A0F3A0E3A0D3A0D3A0C3A0C3A0B3A0A3A0A3A09),
    .INIT_4F(256'h3A1C3A1B3A1B3A1A3A193A193A183A183A173A163A163A153A153A143A133A13),
    .INIT_50(256'h3A253A253A243A243A233A223A223A213A213A203A1F3A1F3A1E3A1E3A1D3A1C),
    .INIT_51(256'h3A2F3A2E3A2D3A2D3A2C3A2C3A2B3A2B3A2A3A293A293A283A283A273A263A26),
    .INIT_52(256'h3A383A373A373A363A363A353A343A343A333A333A323A323A313A303A303A2F),
    .INIT_53(256'h3B013B003B003A3F3A3F3A3E3A3E3A3D3A3C3A3C3A3B3A3B3A3A3A3A3A393A38),
    .INIT_54(256'h3B0A3B093B093B083B083B073B073B063B053B053B043B043B033B033B023B02),
    .INIT_55(256'h3B133B123B123B113B113B103B103B0F3B0E3B0E3B0D3B0D3B0C3B0C3B0B3B0B),
    .INIT_56(256'h3B1C3B1B3B1B3B1A3B193B193B183B183B173B173B163B163B153B143B143B13),
    .INIT_57(256'h3B243B243B233B233B223B223B213B213B203B1F3B1F3B1E3B1E3B1D3B1D3B1C),
    .INIT_58(256'h3B2D3B2C3B2C3B2B3B2B3B2A3B2A3B293B293B283B283B273B263B263B253B25),
    .INIT_59(256'h3B353B353B343B343B333B333B323B323B313B313B303B303B2F3B2E3B2E3B2D),
    .INIT_5A(256'h3B3E3B3D3B3D3B3C3B3C3B3B3B3B3B3A3B3A3B393B393B383B373B373B363B36),
    .INIT_5B(256'h3C063C063C053C043C043C033C033C023C023C013C013C003C003B3F3B3F3B3E),
    .INIT_5C(256'h3C0E3C0E3C0D3C0D3C0C3C0C3C0B3C0B3C0A3C0A3C093C093C083C083C073C07),
    .INIT_5D(256'h3C163C163C153C153C143C143C133C133C123C123C113C113C103C103C0F3C0F),
    .INIT_5E(256'h3C1E3C1E3C1D3C1D3C1C3C1C3C1B3C1B3C1A3C1A3C193C193C183C183C173C17),
    .INIT_5F(256'h3C263C263C253C253C243C243C233C233C223C223C213C213C203C203C1F3C1F),
    .INIT_60(256'h3C2E3C2E3C2D3C2D3C2C3C2C3C2B3C2B3C2A3C2A3C293C293C283C283C273C27),
    .INIT_61(256'h3C363C353C353C343C343C333C333C323C323C313C313C313C303C303C2F3C2F),
    .INIT_62(256'h3C3E3C3D3C3D3C3C3C3C3C3B3C3B3C3A3C3A3C393C393C383C383C373C373C36),
    .INIT_63(256'h3D053D053D043D043D033D033D023D023D013D013D003D003C3F3C3F3C3E3C3E),
    .INIT_64(256'h3D0D3D0C3D0C3D0B3D0B3D0A3D0A3D093D093D083D083D073D073D073D063D06),
    .INIT_65(256'h3D143D143D133D133D123D123D113D113D103D103D0F3D0F3D0F3D0E3D0E3D0D),
    .INIT_66(256'h3D1B3D1B3D1B3D1A3D1A3D193D193D183D183D173D173D163D163D153D153D15),
    .INIT_67(256'h3D233D223D223D213D213D203D203D203D1F3D1F3D1E3D1E3D1D3D1D3D1C3D1C),
    .INIT_68(256'h3D2A3D2A3D293D293D283D283D273D273D263D263D253D253D253D243D243D23),
    .INIT_69(256'h3D313D313D303D303D2F3D2F3D2E3D2E3D2E3D2D3D2D3D2C3D2C3D2B3D2B3D2A),
    .INIT_6A(256'h3D383D383D373D373D363D363D363D353D353D343D343D333D333D323D323D32),
    .INIT_6B(256'h3D3F3D3F3D3E3D3E3D3D3D3D3D3D3D3C3D3C3D3B3D3B3D3A3D3A3D3A3D393D39),
    .INIT_6C(256'h3E063E063E053E053E043E043E043E033E033E023E023E013E013E013E003E00),
    .INIT_6D(256'h3E0D3E0D3E0C3E0C3E0B3E0B3E0A3E0A3E0A3E093E093E083E083E073E073E07),
    .INIT_6E(256'h3E143E133E133E133E123E123E113E113E103E103E103E0F3E0F3E0E3E0E3E0D),
    .INIT_6F(256'h3E1B3E1A3E1A3E193E193E193E183E183E173E173E163E163E163E153E153E14),
    .INIT_70(256'h3E213E213E203E203E203E1F3E1F3E1E3E1E3E1E3E1D3E1D3E1C3E1C3E1B3E1B),
    .INIT_71(256'h3E283E283E273E273E263E263E253E253E253E243E243E233E233E233E223E22),
    .INIT_72(256'h3E2F3E2E3E2E3E2D3E2D3E2C3E2C3E2C3E2B3E2B3E2A3E2A3E2A3E293E293E28),
    .INIT_73(256'h3E353E353E343E343E333E333E333E323E323E313E313E313E303E303E2F3E2F),
    .INIT_74(256'h3E3B3E3B3E3B3E3A3E3A3E393E393E393E383E383E373E373E373E363E363E35),
    .INIT_75(256'h3F023F013F013F013F003F003E3F3E3F3E3F3E3E3E3E3E3D3E3D3E3D3E3C3E3C),
    .INIT_76(256'h3F083F083F073F073F073F063F063F053F053F053F043F043F033F033F033F02),
    .INIT_77(256'h3F0F3F0E3F0E3F0D3F0D3F0D3F0C3F0C3F0B3F0B3F0B3F0A3F0A3F093F093F09),
    .INIT_78(256'h3F153F143F143F143F133F133F123F123F123F113F113F103F103F103F0F3F0F),
    .INIT_79(256'h3F1B3F1B3F1A3F1A3F193F193F193F183F183F173F173F173F163F163F163F15),
    .INIT_7A(256'h3F213F213F203F203F203F1F3F1F3F1E3F1E3F1E3F1D3F1D3F1C3F1C3F1C3F1B),
    .INIT_7B(256'h3F273F273F263F263F263F253F253F253F243F243F233F233F233F223F223F21),
    .INIT_7C(256'h3F2D3F2D3F2C3F2C3F2C3F2B3F2B3F2B3F2A3F2A3F293F293F293F283F283F28),
    .INIT_7D(256'h3F333F333F323F323F323F313F313F313F303F303F2F3F2F3F2F3F2E3F2E3F2E),
    .INIT_7E(256'h3F393F393F383F383F383F373F373F373F363F363F353F353F353F343F343F34),
    .INIT_7F(256'h3F3F3F3F3F3E3F3E3F3E3F3D3F3D3F3C3F3C3F3C3F3B3F3B3F3B3F3A3F3A3F39),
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
module hlg1000_o2e_lut2_blk_mem_gen_top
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

  hlg1000_o2e_lut2_blk_mem_gen_generic_cstr \valid.cstr 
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
(* C_INITA_VAL = "0" *) (* C_INITB_VAL = "0" *) (* C_INIT_FILE = "hlg1000_o2e_lut2.mem" *) 
(* C_INIT_FILE_NAME = "hlg1000_o2e_lut2.mif" *) (* C_INTERFACE_TYPE = "0" *) (* C_LOAD_INIT_FILE = "1" *) 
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
module hlg1000_o2e_lut2_blk_mem_gen_v8_3_5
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
  hlg1000_o2e_lut2_blk_mem_gen_v8_3_5_synth inst_blk_mem_gen
       (.addra(addra),
        .clka(clka),
        .douta(douta),
        .ena(ena),
        .sleep(sleep));
endmodule

(* ORIG_REF_NAME = "blk_mem_gen_v8_3_5_synth" *) 
module hlg1000_o2e_lut2_blk_mem_gen_v8_3_5_synth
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

  hlg1000_o2e_lut2_blk_mem_gen_top \gnbram.gnativebmg.native_blk_mem_gen 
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
