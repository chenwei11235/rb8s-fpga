--Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
--Date        : Tue Mar 09 11:45:35 2021
--Host        : DESKTOP-DF3SRO2 running 64-bit major release  (build 9200)
--Command     : generate_target HDMI_SS_wrapper.bd
--Design      : HDMI_SS_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity HDMI_SS_wrapper is
  port (
    M_AXI_REG_GRP_araddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_arprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    M_AXI_REG_GRP_arready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_arvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_awaddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_awprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    M_AXI_REG_GRP_awready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_awvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_bready : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_bresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    M_AXI_REG_GRP_bvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_rdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_rready : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_rresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    M_AXI_REG_GRP_rvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_wdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_wready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_wstrb : out STD_LOGIC_VECTOR ( 3 downto 0 );
    M_AXI_REG_GRP_wvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    RX_AUDIO_OUT_tdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    RX_AUDIO_OUT_tid : out STD_LOGIC_VECTOR ( 2 downto 0 );
    RX_AUDIO_OUT_tready : in STD_LOGIC;
    RX_AUDIO_OUT_tvalid : out STD_LOGIC;
    RX_VIDEO_OUT_tdata : out STD_LOGIC_VECTOR ( 71 downto 0 );
    RX_VIDEO_OUT_tlast : out STD_LOGIC_VECTOR ( 0 to 0 );
    RX_VIDEO_OUT_tready : in STD_LOGIC;
    RX_VIDEO_OUT_tuser : out STD_LOGIC_VECTOR ( 0 to 0 );
    RX_VIDEO_OUT_tvalid : out STD_LOGIC;
    TX_AUDIO_IN_tdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    TX_AUDIO_IN_tid : in STD_LOGIC_VECTOR ( 2 downto 0 );
    TX_AUDIO_IN_tready : out STD_LOGIC;
    TX_AUDIO_IN_tvalid : in STD_LOGIC;
    TX_VIDEO_IN_tdata : in STD_LOGIC_VECTOR ( 71 downto 0 );
    TX_VIDEO_IN_tlast : in STD_LOGIC_VECTOR ( 0 to 0 );
    TX_VIDEO_IN_tready : out STD_LOGIC;
    TX_VIDEO_IN_tuser : in STD_LOGIC_VECTOR ( 0 to 0 );
    TX_VIDEO_IN_tvalid : in STD_LOGIC;
    acr_cts : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_n : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_valid : in STD_LOGIC;
    dbg_uart_rxd : in STD_LOGIC;
    dbg_uart_txd : out STD_LOGIC;
    iCABLE_DET : in STD_LOGIC;
    iCLK_IN : in STD_LOGIC;
    iCPU_RST : in STD_LOGIC;
    iDCM_LOCKED : in STD_LOGIC;
    iDRU_CLK_IN_N : in STD_LOGIC;
    iDRU_CLK_IN_P : in STD_LOGIC;
    iREG_IRQ : in STD_LOGIC_VECTOR ( 0 to 0 );
    iRX_AUDIO_AXIS_CLK : in STD_LOGIC;
    iRX_AUDIO_AXIS_RSTN : in STD_LOGIC;
    iRX_MGTREFCLK0_N : in STD_LOGIC;
    iRX_MGTREFCLK0_P : in STD_LOGIC;
    iRX_TMDS_IN_N : in STD_LOGIC_VECTOR ( 2 downto 0 );
    iRX_TMDS_IN_P : in STD_LOGIC_VECTOR ( 2 downto 0 );
    iRX_VID_AXIS_CLK : in STD_LOGIC;
    iRX_VID_RST_N : in STD_LOGIC;
    iTX_AUDIO_AXIS_CLK : in STD_LOGIC;
    iTX_AUDIO_AXIS_RSTN : in STD_LOGIC;
    iTX_FID : in STD_LOGIC;
    iTX_HPD : in STD_LOGIC;
    iTX_MGTREFCLK1_N : in STD_LOGIC;
    iTX_MGTREFCLK1_P : in STD_LOGIC;
    iTX_REFCLK_RDY : in STD_LOGIC;
    iTX_VID_AXIS_CLK : in STD_LOGIC;
    iTX_VID_RST_N : in STD_LOGIC;
    iic_scl_io : inout STD_LOGIC;
    iic_sda_io : inout STD_LOGIC;
    oAXI_CLK_OUT : out STD_LOGIC;
    oRX_FID : out STD_LOGIC;
    oRX_HPD_OUT : out STD_LOGIC_VECTOR ( 0 to 0 );
    oRX_TMDS_CLK : out STD_LOGIC;
    oRX_TMDS_CLK_N : out STD_LOGIC;
    oRX_TMDS_CLK_P : out STD_LOGIC;
    oRX_VIDEO_CLK : out STD_LOGIC;
    oSI5324_RST_N : out STD_LOGIC_VECTOR ( 0 to 0 );
    oTX_SS_LOCKED : out STD_LOGIC;
    oTX_TMDS_CLK : out STD_LOGIC;
    oTX_TMDS_CLK_N : out STD_LOGIC;
    oTX_TMDS_CLK_P : out STD_LOGIC;
    oTX_TMDS_OUT_N : out STD_LOGIC_VECTOR ( 2 downto 0 );
    oTX_TMDS_OUT_P : out STD_LOGIC_VECTOR ( 2 downto 0 );
    oTX_VIDEO_CLK : out STD_LOGIC;
    
    rxpolarity_in : in STD_LOGIC_VECTOR ( 2 downto 0 );
    txpolarity_in : in STD_LOGIC_VECTOR ( 2 downto 0 );
    
    rx_ddc_scl_io : inout STD_LOGIC;
    rx_ddc_sda_io : inout STD_LOGIC;
    tx_ddc_scl_io : inout STD_LOGIC;
    tx_ddc_sda_io : inout STD_LOGIC
  );
end HDMI_SS_wrapper;

architecture STRUCTURE of HDMI_SS_wrapper is
  component HDMI_SS is
  port (
    rxpolarity_in : in STD_LOGIC_VECTOR ( 2 downto 0 );
    txpolarity_in : in STD_LOGIC_VECTOR ( 2 downto 0 );
    
    TX_AUDIO_IN_tdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    TX_AUDIO_IN_tid : in STD_LOGIC_VECTOR ( 2 downto 0 );
    TX_AUDIO_IN_tready : out STD_LOGIC;
    TX_AUDIO_IN_tvalid : in STD_LOGIC;
    RX_AUDIO_OUT_tdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    RX_AUDIO_OUT_tid : out STD_LOGIC_VECTOR ( 2 downto 0 );
    RX_AUDIO_OUT_tready : in STD_LOGIC;
    RX_AUDIO_OUT_tvalid : out STD_LOGIC;
    RX_DDC_scl_i : in STD_LOGIC;
    RX_DDC_scl_o : out STD_LOGIC;
    RX_DDC_scl_t : out STD_LOGIC;
    RX_DDC_sda_i : in STD_LOGIC;
    RX_DDC_sda_o : out STD_LOGIC;   
    RX_DDC_sda_t : out STD_LOGIC;
    RX_VIDEO_OUT_tdata : out STD_LOGIC_VECTOR ( 71 downto 0 );
    RX_VIDEO_OUT_tlast : out STD_LOGIC_VECTOR ( 0 to 0 );
    RX_VIDEO_OUT_tready : in STD_LOGIC;
    RX_VIDEO_OUT_tuser : out STD_LOGIC_VECTOR ( 0 to 0 );
    RX_VIDEO_OUT_tvalid : out STD_LOGIC;
    TX_DDC_scl_i : in STD_LOGIC;
    TX_DDC_scl_o : out STD_LOGIC;
    TX_DDC_scl_t : out STD_LOGIC;
    TX_DDC_sda_i : in STD_LOGIC;
    TX_DDC_sda_o : out STD_LOGIC;
    TX_DDC_sda_t : out STD_LOGIC;
    TX_VIDEO_IN_tdata : in STD_LOGIC_VECTOR ( 71 downto 0 );
    TX_VIDEO_IN_tlast : in STD_LOGIC_VECTOR ( 0 to 0 );
    TX_VIDEO_IN_tready : out STD_LOGIC;
    TX_VIDEO_IN_tuser : in STD_LOGIC_VECTOR ( 0 to 0 );
    TX_VIDEO_IN_tvalid : in STD_LOGIC;
    oTX_TMDS_OUT_N : out STD_LOGIC_VECTOR ( 2 downto 0 );
    oTX_TMDS_CLK_P : out STD_LOGIC;
    iRX_TMDS_IN_N : in STD_LOGIC_VECTOR ( 2 downto 0 );
    oTX_TMDS_CLK_N : out STD_LOGIC;
    oTX_TMDS_OUT_P : out STD_LOGIC_VECTOR ( 2 downto 0 );
    iRX_TMDS_IN_P : in STD_LOGIC_VECTOR ( 2 downto 0 );
    oRX_VIDEO_CLK : out STD_LOGIC;
    oRX_HPD_OUT : out STD_LOGIC_VECTOR ( 0 to 0 );
    acr_cts : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_n : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_valid : in STD_LOGIC;
    iTX_HPD : in STD_LOGIC;
    iRX_VID_AXIS_CLK : in STD_LOGIC;
    iTX_REFCLK_RDY : in STD_LOGIC;
    oTX_VIDEO_CLK : out STD_LOGIC;
    oTX_SS_LOCKED : out STD_LOGIC;
    iCPU_RST : in STD_LOGIC;
    oSI5324_RST_N : out STD_LOGIC_VECTOR ( 0 to 0 );
    iCABLE_DET : in STD_LOGIC;
    iTX_FID : in STD_LOGIC;
    oRX_FID : out STD_LOGIC;
    iRX_VID_RST_N : in STD_LOGIC;
    iTX_VID_RST_N : in STD_LOGIC;
    iREG_IRQ : in STD_LOGIC_VECTOR ( 0 to 0 );
    iTX_VID_AXIS_CLK : in STD_LOGIC;
    iDRU_CLK_IN_P : in STD_LOGIC;
    iDRU_CLK_IN_N : in STD_LOGIC;
    iRX_MGTREFCLK0_P : in STD_LOGIC;
    iRX_MGTREFCLK0_N : in STD_LOGIC;
    iTX_MGTREFCLK1_P : in STD_LOGIC;
    iTX_MGTREFCLK1_N : in STD_LOGIC;
    oRX_TMDS_CLK_P : out STD_LOGIC;
    oRX_TMDS_CLK_N : out STD_LOGIC;
    oRX_TMDS_CLK : out STD_LOGIC;
    iTX_AUDIO_AXIS_CLK : in STD_LOGIC;
    iRX_AUDIO_AXIS_CLK : in STD_LOGIC;
    iTX_AUDIO_AXIS_RSTN : in STD_LOGIC;
    iRX_AUDIO_AXIS_RSTN : in STD_LOGIC;
    oTX_TMDS_CLK : out STD_LOGIC;
    oAXI_CLK_OUT : out STD_LOGIC;
    iCLK_IN : in STD_LOGIC;
    iDCM_LOCKED : in STD_LOGIC;
    IIC_scl_i : in STD_LOGIC;
    IIC_scl_o : out STD_LOGIC;
    IIC_scl_t : out STD_LOGIC;
    IIC_sda_i : in STD_LOGIC;
    IIC_sda_o : out STD_LOGIC;
    IIC_sda_t : out STD_LOGIC;
    dbg_uart_rxd : in STD_LOGIC;
    dbg_uart_txd : out STD_LOGIC;
    M_AXI_REG_GRP_awaddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_awprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    M_AXI_REG_GRP_awvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_awready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_wdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_wstrb : out STD_LOGIC_VECTOR ( 3 downto 0 );
    M_AXI_REG_GRP_wvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_wready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_bresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    M_AXI_REG_GRP_bvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_bready : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_araddr : out STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_arprot : out STD_LOGIC_VECTOR ( 2 downto 0 );
    M_AXI_REG_GRP_arvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_arready : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_rdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    M_AXI_REG_GRP_rresp : in STD_LOGIC_VECTOR ( 1 downto 0 );
    M_AXI_REG_GRP_rvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    M_AXI_REG_GRP_rready : out STD_LOGIC_VECTOR ( 0 to 0 )
  );
  end component HDMI_SS;
  component IOBUF is
  port (
    I : in STD_LOGIC;
    O : out STD_LOGIC;
    T : in STD_LOGIC;
    IO : inout STD_LOGIC
  );
  end component IOBUF;
  signal iic_scl_i : STD_LOGIC;
  signal iic_scl_o : STD_LOGIC;
  signal iic_scl_t : STD_LOGIC;
  signal iic_sda_i : STD_LOGIC;
  signal iic_sda_o : STD_LOGIC;
  signal iic_sda_t : STD_LOGIC;
  signal rx_ddc_scl_i : STD_LOGIC;
  signal rx_ddc_scl_o : STD_LOGIC;
  signal rx_ddc_scl_t : STD_LOGIC;
  signal rx_ddc_sda_i : STD_LOGIC;
  signal rx_ddc_sda_o : STD_LOGIC;
  signal rx_ddc_sda_t : STD_LOGIC;
  signal tx_ddc_scl_i : STD_LOGIC;
  signal tx_ddc_scl_o : STD_LOGIC;
  signal tx_ddc_scl_t : STD_LOGIC;
  signal tx_ddc_sda_i : STD_LOGIC;
  signal tx_ddc_sda_o : STD_LOGIC;
  signal tx_ddc_sda_t : STD_LOGIC;
begin
HDMI_SS_i: component HDMI_SS
     port map (
      rxpolarity_in => rxpolarity_in,
      txpolarity_in => txpolarity_in,
      IIC_scl_i => iic_scl_i,
      IIC_scl_o => iic_scl_o,
      IIC_scl_t => iic_scl_t,
      IIC_sda_i => iic_sda_i,
      IIC_sda_o => iic_sda_o,
      IIC_sda_t => iic_sda_t,
      M_AXI_REG_GRP_araddr(31 downto 0) => M_AXI_REG_GRP_araddr(31 downto 0),
      M_AXI_REG_GRP_arprot(2 downto 0) => M_AXI_REG_GRP_arprot(2 downto 0),
      M_AXI_REG_GRP_arready(0) => M_AXI_REG_GRP_arready(0),
      M_AXI_REG_GRP_arvalid(0) => M_AXI_REG_GRP_arvalid(0),
      M_AXI_REG_GRP_awaddr(31 downto 0) => M_AXI_REG_GRP_awaddr(31 downto 0),
      M_AXI_REG_GRP_awprot(2 downto 0) => M_AXI_REG_GRP_awprot(2 downto 0),
      M_AXI_REG_GRP_awready(0) => M_AXI_REG_GRP_awready(0),
      M_AXI_REG_GRP_awvalid(0) => M_AXI_REG_GRP_awvalid(0),
      M_AXI_REG_GRP_bready(0) => M_AXI_REG_GRP_bready(0),
      M_AXI_REG_GRP_bresp(1 downto 0) => M_AXI_REG_GRP_bresp(1 downto 0),
      M_AXI_REG_GRP_bvalid(0) => M_AXI_REG_GRP_bvalid(0),
      M_AXI_REG_GRP_rdata(31 downto 0) => M_AXI_REG_GRP_rdata(31 downto 0),
      M_AXI_REG_GRP_rready(0) => M_AXI_REG_GRP_rready(0),
      M_AXI_REG_GRP_rresp(1 downto 0) => M_AXI_REG_GRP_rresp(1 downto 0),
      M_AXI_REG_GRP_rvalid(0) => M_AXI_REG_GRP_rvalid(0),
      M_AXI_REG_GRP_wdata(31 downto 0) => M_AXI_REG_GRP_wdata(31 downto 0),
      M_AXI_REG_GRP_wready(0) => M_AXI_REG_GRP_wready(0),
      M_AXI_REG_GRP_wstrb(3 downto 0) => M_AXI_REG_GRP_wstrb(3 downto 0),
      M_AXI_REG_GRP_wvalid(0) => M_AXI_REG_GRP_wvalid(0),
      RX_AUDIO_OUT_tdata(31 downto 0) => RX_AUDIO_OUT_tdata(31 downto 0),
      RX_AUDIO_OUT_tid(2 downto 0) => RX_AUDIO_OUT_tid(2 downto 0),
      RX_AUDIO_OUT_tready => RX_AUDIO_OUT_tready,
      RX_AUDIO_OUT_tvalid => RX_AUDIO_OUT_tvalid,
      RX_DDC_scl_i => rx_ddc_scl_i,
      RX_DDC_scl_o => rx_ddc_scl_o,
      RX_DDC_scl_t => rx_ddc_scl_t,
      RX_DDC_sda_i => rx_ddc_sda_i,
      RX_DDC_sda_o => rx_ddc_sda_o,
      RX_DDC_sda_t => rx_ddc_sda_t,
      RX_VIDEO_OUT_tdata(71 downto 0) => RX_VIDEO_OUT_tdata(71 downto 0),
      RX_VIDEO_OUT_tlast(0) => RX_VIDEO_OUT_tlast(0),
      RX_VIDEO_OUT_tready => RX_VIDEO_OUT_tready,
      RX_VIDEO_OUT_tuser(0) => RX_VIDEO_OUT_tuser(0),
      RX_VIDEO_OUT_tvalid => RX_VIDEO_OUT_tvalid,
      TX_AUDIO_IN_tdata(31 downto 0) => TX_AUDIO_IN_tdata(31 downto 0),
      TX_AUDIO_IN_tid(2 downto 0) => TX_AUDIO_IN_tid(2 downto 0),
      TX_AUDIO_IN_tready => TX_AUDIO_IN_tready,
      TX_AUDIO_IN_tvalid => TX_AUDIO_IN_tvalid,
      TX_DDC_scl_i => tx_ddc_scl_i,
      TX_DDC_scl_o => tx_ddc_scl_o,
      TX_DDC_scl_t => tx_ddc_scl_t,
      TX_DDC_sda_i => tx_ddc_sda_i,
      TX_DDC_sda_o => tx_ddc_sda_o,
      TX_DDC_sda_t => tx_ddc_sda_t,
      TX_VIDEO_IN_tdata(71 downto 0) => TX_VIDEO_IN_tdata(71 downto 0),
      TX_VIDEO_IN_tlast(0) => TX_VIDEO_IN_tlast(0),
      TX_VIDEO_IN_tready => TX_VIDEO_IN_tready,
      TX_VIDEO_IN_tuser(0) => TX_VIDEO_IN_tuser(0),
      TX_VIDEO_IN_tvalid => TX_VIDEO_IN_tvalid,
      acr_cts(19 downto 0) => acr_cts(19 downto 0),
      acr_n(19 downto 0) => acr_n(19 downto 0),
      acr_valid => acr_valid,
      dbg_uart_rxd => dbg_uart_rxd,
      dbg_uart_txd => dbg_uart_txd,
      iCABLE_DET => iCABLE_DET,
      iCLK_IN => iCLK_IN,
      iCPU_RST => iCPU_RST,
      iDCM_LOCKED => iDCM_LOCKED,
      iDRU_CLK_IN_N => iDRU_CLK_IN_N,
      iDRU_CLK_IN_P => iDRU_CLK_IN_P,
      iREG_IRQ(0) => iREG_IRQ(0),
      iRX_AUDIO_AXIS_CLK => iRX_AUDIO_AXIS_CLK,
      iRX_AUDIO_AXIS_RSTN => iRX_AUDIO_AXIS_RSTN,
      iRX_MGTREFCLK0_N => iRX_MGTREFCLK0_N,
      iRX_MGTREFCLK0_P => iRX_MGTREFCLK0_P,
      iRX_TMDS_IN_N(2 downto 0) => iRX_TMDS_IN_N(2 downto 0),
      iRX_TMDS_IN_P(2 downto 0) => iRX_TMDS_IN_P(2 downto 0),
      iRX_VID_AXIS_CLK => iRX_VID_AXIS_CLK,
      iRX_VID_RST_N => iRX_VID_RST_N,
      iTX_AUDIO_AXIS_CLK => iTX_AUDIO_AXIS_CLK,
      iTX_AUDIO_AXIS_RSTN => iTX_AUDIO_AXIS_RSTN,
      iTX_FID => iTX_FID,
      iTX_HPD => iTX_HPD,
      iTX_MGTREFCLK1_N => iTX_MGTREFCLK1_N,
      iTX_MGTREFCLK1_P => iTX_MGTREFCLK1_P,
      iTX_REFCLK_RDY => iTX_REFCLK_RDY,
      iTX_VID_AXIS_CLK => iTX_VID_AXIS_CLK,
      iTX_VID_RST_N => iTX_VID_RST_N,
      oAXI_CLK_OUT => oAXI_CLK_OUT,
      oRX_FID => oRX_FID,
      oRX_HPD_OUT(0) => oRX_HPD_OUT(0),
      oRX_TMDS_CLK => oRX_TMDS_CLK,
      oRX_TMDS_CLK_N => oRX_TMDS_CLK_N,
      oRX_TMDS_CLK_P => oRX_TMDS_CLK_P,
      oRX_VIDEO_CLK => oRX_VIDEO_CLK,
      oSI5324_RST_N(0) => oSI5324_RST_N(0),
      oTX_SS_LOCKED => oTX_SS_LOCKED,
      oTX_TMDS_CLK => oTX_TMDS_CLK,
      oTX_TMDS_CLK_N => oTX_TMDS_CLK_N,
      oTX_TMDS_CLK_P => oTX_TMDS_CLK_P,
      oTX_TMDS_OUT_N(2 downto 0) => oTX_TMDS_OUT_N(2 downto 0),
      oTX_TMDS_OUT_P(2 downto 0) => oTX_TMDS_OUT_P(2 downto 0),
      oTX_VIDEO_CLK => oTX_VIDEO_CLK
    );
iic_scl_iobuf: component IOBUF
     port map (
      I => iic_scl_o,
      IO => iic_scl_io,
      O => iic_scl_i,
      T => iic_scl_t
    );
iic_sda_iobuf: component IOBUF
     port map (
      I => iic_sda_o,
      IO => iic_sda_io,
      O => iic_sda_i,
      T => iic_sda_t
    );
rx_ddc_scl_iobuf: component IOBUF
     port map (
      I => rx_ddc_scl_o,
      IO => rx_ddc_scl_io,
      O => rx_ddc_scl_i,
      T => rx_ddc_scl_t
    );
rx_ddc_sda_iobuf: component IOBUF
     port map (
      I => rx_ddc_sda_o,
      IO => rx_ddc_sda_io,
      O => rx_ddc_sda_i,
      T => rx_ddc_sda_t
    );
tx_ddc_scl_iobuf: component IOBUF
     port map (
      I => tx_ddc_scl_o,
      IO => tx_ddc_scl_io,
      O => tx_ddc_scl_i,
      T => tx_ddc_scl_t
    );
tx_ddc_sda_iobuf: component IOBUF
     port map (
      I => tx_ddc_sda_o,
      IO => tx_ddc_sda_io,
      O => tx_ddc_sda_i,
      T => tx_ddc_sda_t
    );
end STRUCTURE;
