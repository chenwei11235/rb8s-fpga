--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Command: generate_target bd_afb3.bd
--Design : bd_afb3
--Purpose: IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity bd_afb3 is
  port (
    AUDIO_IN_tdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    AUDIO_IN_tid : in STD_LOGIC_VECTOR ( 7 downto 0 );
    AUDIO_IN_tready : out STD_LOGIC;
    AUDIO_IN_tvalid : in STD_LOGIC;
    DDC_OUT_scl_i : in STD_LOGIC;
    DDC_OUT_scl_o : out STD_LOGIC;
    DDC_OUT_scl_t : out STD_LOGIC;
    DDC_OUT_sda_i : in STD_LOGIC;
    DDC_OUT_sda_o : out STD_LOGIC;
    DDC_OUT_sda_t : out STD_LOGIC;
    LINK_DATA0_OUT_tdata : out STD_LOGIC_VECTOR ( 19 downto 0 );
    LINK_DATA0_OUT_tvalid : out STD_LOGIC;
    LINK_DATA1_OUT_tdata : out STD_LOGIC_VECTOR ( 19 downto 0 );
    LINK_DATA1_OUT_tvalid : out STD_LOGIC;
    LINK_DATA2_OUT_tdata : out STD_LOGIC_VECTOR ( 19 downto 0 );
    LINK_DATA2_OUT_tvalid : out STD_LOGIC;
    SB_STATUS_IN_tdata : in STD_LOGIC_VECTOR ( 1 downto 0 );
    SB_STATUS_IN_tvalid : in STD_LOGIC;
    S_AXI_CPU_IN_araddr : in STD_LOGIC_VECTOR ( 16 downto 0 );
    S_AXI_CPU_IN_arprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    S_AXI_CPU_IN_arready : out STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_arvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_awaddr : in STD_LOGIC_VECTOR ( 16 downto 0 );
    S_AXI_CPU_IN_awprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    S_AXI_CPU_IN_awready : out STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_awvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_bready : in STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    S_AXI_CPU_IN_bvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    S_AXI_CPU_IN_rready : in STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    S_AXI_CPU_IN_rvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    S_AXI_CPU_IN_wready : out STD_LOGIC_VECTOR ( 0 to 0 );
    S_AXI_CPU_IN_wstrb : in STD_LOGIC_VECTOR ( 3 downto 0 );
    S_AXI_CPU_IN_wvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    VIDEO_IN_tdata : in STD_LOGIC_VECTOR ( 71 downto 0 );
    VIDEO_IN_tlast : in STD_LOGIC;
    VIDEO_IN_tready : out STD_LOGIC;
    VIDEO_IN_tuser : in STD_LOGIC;
    VIDEO_IN_tvalid : in STD_LOGIC;
    acr_cts : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_n : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_valid : in STD_LOGIC;
    fid : in STD_LOGIC;
    hpd : in STD_LOGIC;
    irq : out STD_LOGIC;
    link_clk : in STD_LOGIC;
    locked : out STD_LOGIC;
    s_axi_cpu_aclk : in STD_LOGIC;
    s_axi_cpu_aresetn : in STD_LOGIC;
    s_axis_audio_aclk : in STD_LOGIC;
    s_axis_audio_aresetn : in STD_LOGIC;
    s_axis_video_aclk : in STD_LOGIC;
    s_axis_video_aresetn : in STD_LOGIC;
    video_clk : in STD_LOGIC
  );
  attribute CORE_GENERATION_INFO : string;
  attribute CORE_GENERATION_INFO of bd_afb3 : entity is "bd_afb3,IP_Integrator,{x_ipVendor=xilinx.com,x_ipLibrary=BlockDiagram,x_ipName=bd_afb3,x_ipVersion=1.00.a,x_ipLanguage=VHDL,numBlks=5,numReposBlks=5,numNonXlnxBlks=0,numHierBlks=0,maxHierDepth=0,numSysgenBlks=0,numHlsBlks=0,numHdlrefBlks=0,numPkgbdBlks=0,bdsource=SBD,synth_mode=OOC_per_IP}";
  attribute HW_HANDOFF : string;
  attribute HW_HANDOFF of bd_afb3 : entity is "HDMI_SS_v_hdmi_tx_ss_0_0.hwdef";
end bd_afb3;

architecture STRUCTURE of bd_afb3 is
  component bd_afb3_v_hdmi_tx_0 is
  port (
    s_axi_aclk : in STD_LOGIC;
    s_axi_aresetn : in STD_LOGIC;
    s_axis_video_aclk : in STD_LOGIC;
    s_axis_video_aresetn_in : in STD_LOGIC;
    s_axi_awaddr : in STD_LOGIC_VECTOR ( 8 downto 0 );
    s_axi_awprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    s_axi_awvalid : in STD_LOGIC;
    s_axi_awready : out STD_LOGIC;
    s_axi_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_wstrb : in STD_LOGIC_VECTOR ( 3 downto 0 );
    s_axi_wvalid : in STD_LOGIC;
    s_axi_wready : out STD_LOGIC;
    s_axi_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_bvalid : out STD_LOGIC;
    s_axi_bready : in STD_LOGIC;
    s_axi_araddr : in STD_LOGIC_VECTOR ( 8 downto 0 );
    s_axi_arprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    s_axi_arvalid : in STD_LOGIC;
    s_axi_arready : out STD_LOGIC;
    s_axi_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_rvalid : out STD_LOGIC;
    s_axi_rready : in STD_LOGIC;
    video_clk : in STD_LOGIC;
    link_clk : in STD_LOGIC;
    video_vs : in STD_LOGIC;
    video_hs : in STD_LOGIC;
    video_data : in STD_LOGIC_VECTOR ( 71 downto 0 );
    video_de : in STD_LOGIC;
    video_vs_arb : in STD_LOGIC_VECTOR ( 1 downto 0 );
    video_hs_arb : in STD_LOGIC_VECTOR ( 1 downto 0 );
    video_de_arb : in STD_LOGIC_VECTOR ( 1 downto 0 );
    video_data_arb : in STD_LOGIC_VECTOR ( 71 downto 0 );
    s_axis_audio_aresetn : in STD_LOGIC;
    s_axis_audio_aclk : in STD_LOGIC;
    s_axis_audio_tready : out STD_LOGIC;
    s_axis_audio_tid : in STD_LOGIC_VECTOR ( 7 downto 0 );
    s_axis_audio_tdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axis_audio_tvalid : in STD_LOGIC;
    acr_cts : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_n : in STD_LOGIC_VECTOR ( 19 downto 0 );
    acr_valid : in STD_LOGIC;
    link_data0 : out STD_LOGIC_VECTOR ( 19 downto 0 );
    link_data1 : out STD_LOGIC_VECTOR ( 19 downto 0 );
    link_data2 : out STD_LOGIC_VECTOR ( 19 downto 0 );
    link_valid0 : out STD_LOGIC;
    link_valid1 : out STD_LOGIC;
    link_valid2 : out STD_LOGIC;
    hpd : in STD_LOGIC;
    bridge_locked : in STD_LOGIC;
    bridge_overflow : in STD_LOGIC;
    bridge_underflow : in STD_LOGIC;
    s_axis_video_aresetn_out : out STD_LOGIC;
    video_reset : out STD_LOGIC;
    sb_status_data : in STD_LOGIC_VECTOR ( 1 downto 0 );
    sb_status_valid : in STD_LOGIC;
    m_axis_hdcp_aresetn : out STD_LOGIC;
    m_axis_hdcp_aclk : out STD_LOGIC;
    m_axis_hdcp_aclken : out STD_LOGIC;
    m_axis_hdcp_tid : out STD_LOGIC;
    m_axis_hdcp_tuser : out STD_LOGIC_VECTOR ( 31 downto 0 );
    m_axis_hdcp_tdata : out STD_LOGIC_VECTOR ( 95 downto 0 );
    m_axis_hdcp_tstrb : out STD_LOGIC_VECTOR ( 3 downto 0 );
    m_axis_hdcp_tvalid : out STD_LOGIC;
    m_axis_hdcp_tlast : out STD_LOGIC;
    m_axis_hdcp_tready : in STD_LOGIC;
    s_axis_hdcp_tid : in STD_LOGIC;
    s_axis_hdcp_tuser : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axis_hdcp_tdata : in STD_LOGIC_VECTOR ( 95 downto 0 );
    s_axis_hdcp_tstrb : in STD_LOGIC_VECTOR ( 3 downto 0 );
    s_axis_hdcp_tvalid : in STD_LOGIC;
    s_axis_hdcp_tlast : in STD_LOGIC;
    s_axis_hdcp_tready : out STD_LOGIC;
    ddc_scl_i : in STD_LOGIC;
    ddc_scl_o : out STD_LOGIC;
    ddc_scl_t : out STD_LOGIC;
    ddc_sda_i : in STD_LOGIC;
    ddc_sda_o : out STD_LOGIC;
    ddc_sda_t : out STD_LOGIC;
    irq : out STD_LOGIC;
    vid_format_out : out STD_LOGIC_VECTOR ( 1 downto 0 );
    bridge_yuv420 : out STD_LOGIC;
    bridge_pixel_repeat : out STD_LOGIC
  );
  end component bd_afb3_v_hdmi_tx_0;
  component bd_afb3_v_tc_0 is
  port (
    clk : in STD_LOGIC;
    clken : in STD_LOGIC;
    s_axi_aclk : in STD_LOGIC;
    s_axi_aclken : in STD_LOGIC;
    gen_clken : in STD_LOGIC;
    sof_state : in STD_LOGIC;
    field_id_out : out STD_LOGIC;
    hsync_out : out STD_LOGIC;
    hblank_out : out STD_LOGIC;
    vsync_out : out STD_LOGIC;
    vblank_out : out STD_LOGIC;
    active_video_out : out STD_LOGIC;
    resetn : in STD_LOGIC;
    s_axi_aresetn : in STD_LOGIC;
    s_axi_awaddr : in STD_LOGIC_VECTOR ( 8 downto 0 );
    s_axi_awvalid : in STD_LOGIC;
    s_axi_awready : out STD_LOGIC;
    s_axi_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_wstrb : in STD_LOGIC_VECTOR ( 3 downto 0 );
    s_axi_wvalid : in STD_LOGIC;
    s_axi_wready : out STD_LOGIC;
    s_axi_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_bvalid : out STD_LOGIC;
    s_axi_bready : in STD_LOGIC;
    s_axi_araddr : in STD_LOGIC_VECTOR ( 8 downto 0 );
    s_axi_arvalid : in STD_LOGIC;
    s_axi_arready : out STD_LOGIC;
    s_axi_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_rvalid : out STD_LOGIC;
    s_axi_rready : in STD_LOGIC;
    irq : out STD_LOGIC;
    fsync_in : in STD_LOGIC;
    fsync_out : out STD_LOGIC_VECTOR ( 0 to 0 )
  );
  end component bd_afb3_v_tc_0;
  component bd_afb3_v_axi4s_vid_out_0 is
  port (
    aclk : in STD_LOGIC;
    aclken : in STD_LOGIC;
    aresetn : in STD_LOGIC;
    s_axis_video_tdata : in STD_LOGIC_VECTOR ( 71 downto 0 );
    s_axis_video_tvalid : in STD_LOGIC;
    s_axis_video_tready : out STD_LOGIC;
    s_axis_video_tuser : in STD_LOGIC;
    s_axis_video_tlast : in STD_LOGIC;
    fid : in STD_LOGIC;
    vid_io_out_clk : in STD_LOGIC;
    vid_io_out_ce : in STD_LOGIC;
    vid_io_out_reset : in STD_LOGIC;
    vid_active_video : out STD_LOGIC;
    vid_vsync : out STD_LOGIC;
    vid_hsync : out STD_LOGIC;
    vid_vblank : out STD_LOGIC;
    vid_hblank : out STD_LOGIC;
    vid_field_id : out STD_LOGIC;
    vid_data : out STD_LOGIC_VECTOR ( 71 downto 0 );
    vtg_vsync : in STD_LOGIC;
    vtg_hsync : in STD_LOGIC;
    vtg_vblank : in STD_LOGIC;
    vtg_hblank : in STD_LOGIC;
    vtg_active_video : in STD_LOGIC;
    vtg_field_id : in STD_LOGIC;
    vtg_ce : out STD_LOGIC;
    video_format : in STD_LOGIC_VECTOR ( 1 downto 0 );
    locked : out STD_LOGIC;
    overflow : out STD_LOGIC;
    underflow : out STD_LOGIC;
    fifo_read_level : out STD_LOGIC_VECTOR ( 10 downto 0 );
    status : out STD_LOGIC_VECTOR ( 31 downto 0 );
    sof_state_out : out STD_LOGIC;
    repeat_en : in STD_LOGIC
  );
  end component bd_afb3_v_axi4s_vid_out_0;
  component bd_afb3_util_vector_logic_0_0 is
  port (
    Op1 : in STD_LOGIC_VECTOR ( 0 to 0 );
    Res : out STD_LOGIC_VECTOR ( 0 to 0 )
  );
  end component bd_afb3_util_vector_logic_0_0;
  component bd_afb3_axi_crossbar_0 is
  port (
    aclk : in STD_LOGIC;
    aresetn : in STD_LOGIC;
    s_axi_awaddr : in STD_LOGIC_VECTOR ( 16 downto 0 );
    s_axi_awprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    s_axi_awvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_awready : out STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_wstrb : in STD_LOGIC_VECTOR ( 3 downto 0 );
    s_axi_wvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_wready : out STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_bvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_bready : in STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_araddr : in STD_LOGIC_VECTOR ( 16 downto 0 );
    s_axi_arprot : in STD_LOGIC_VECTOR ( 2 downto 0 );
    s_axi_arvalid : in STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_arready : out STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_rvalid : out STD_LOGIC_VECTOR ( 0 to 0 );
    s_axi_rready : in STD_LOGIC_VECTOR ( 0 to 0 );
    m_axi_awaddr : out STD_LOGIC_VECTOR ( 33 downto 0 );
    m_axi_awprot : out STD_LOGIC_VECTOR ( 5 downto 0 );
    m_axi_awvalid : out STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_awready : in STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_wdata : out STD_LOGIC_VECTOR ( 63 downto 0 );
    m_axi_wstrb : out STD_LOGIC_VECTOR ( 7 downto 0 );
    m_axi_wvalid : out STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_wready : in STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_bresp : in STD_LOGIC_VECTOR ( 3 downto 0 );
    m_axi_bvalid : in STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_bready : out STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_araddr : out STD_LOGIC_VECTOR ( 33 downto 0 );
    m_axi_arprot : out STD_LOGIC_VECTOR ( 5 downto 0 );
    m_axi_arvalid : out STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_arready : in STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_rdata : in STD_LOGIC_VECTOR ( 63 downto 0 );
    m_axi_rresp : in STD_LOGIC_VECTOR ( 3 downto 0 );
    m_axi_rvalid : in STD_LOGIC_VECTOR ( 1 downto 0 );
    m_axi_rready : out STD_LOGIC_VECTOR ( 1 downto 0 )
  );
  end component bd_afb3_axi_crossbar_0;
  signal intf_net_axi_crossbar_M00_AXI_ARADDR : STD_LOGIC_VECTOR ( 16 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_ARPROT : STD_LOGIC_VECTOR ( 2 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_ARREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M00_AXI_ARVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_axi_crossbar_M00_AXI_AWADDR : STD_LOGIC_VECTOR ( 16 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_AWPROT : STD_LOGIC_VECTOR ( 2 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_AWREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M00_AXI_AWVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_axi_crossbar_M00_AXI_BREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_axi_crossbar_M00_AXI_BRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_BVALID : STD_LOGIC;
  signal intf_net_axi_crossbar_M00_AXI_RDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_RREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_axi_crossbar_M00_AXI_RRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_RVALID : STD_LOGIC;
  signal intf_net_axi_crossbar_M00_AXI_WDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_WREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M00_AXI_WSTRB : STD_LOGIC_VECTOR ( 3 downto 0 );
  signal intf_net_axi_crossbar_M00_AXI_WVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_axi_crossbar_M01_AXI_ARADDR : STD_LOGIC_VECTOR ( 33 downto 17 );
  signal intf_net_axi_crossbar_M01_AXI_ARREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M01_AXI_ARVALID : STD_LOGIC_VECTOR ( 1 to 1 );
  signal intf_net_axi_crossbar_M01_AXI_AWADDR : STD_LOGIC_VECTOR ( 33 downto 17 );
  signal intf_net_axi_crossbar_M01_AXI_AWREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M01_AXI_AWVALID : STD_LOGIC_VECTOR ( 1 to 1 );
  signal intf_net_axi_crossbar_M01_AXI_BREADY : STD_LOGIC_VECTOR ( 1 to 1 );
  signal intf_net_axi_crossbar_M01_AXI_BRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_axi_crossbar_M01_AXI_BVALID : STD_LOGIC;
  signal intf_net_axi_crossbar_M01_AXI_RDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_axi_crossbar_M01_AXI_RREADY : STD_LOGIC_VECTOR ( 1 to 1 );
  signal intf_net_axi_crossbar_M01_AXI_RRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_axi_crossbar_M01_AXI_RVALID : STD_LOGIC;
  signal intf_net_axi_crossbar_M01_AXI_WDATA : STD_LOGIC_VECTOR ( 63 downto 32 );
  signal intf_net_axi_crossbar_M01_AXI_WREADY : STD_LOGIC;
  signal intf_net_axi_crossbar_M01_AXI_WSTRB : STD_LOGIC_VECTOR ( 7 downto 4 );
  signal intf_net_axi_crossbar_M01_AXI_WVALID : STD_LOGIC_VECTOR ( 1 to 1 );
  signal intf_net_bdry_in_AUDIO_IN_TDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_bdry_in_AUDIO_IN_TID : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal intf_net_bdry_in_AUDIO_IN_TREADY : STD_LOGIC;
  signal intf_net_bdry_in_AUDIO_IN_TVALID : STD_LOGIC;
  signal intf_net_bdry_in_SB_STATUS_IN_TDATA : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_bdry_in_SB_STATUS_IN_TVALID : STD_LOGIC;
  signal intf_net_bdry_in_S_AXI_CPU_IN_ARADDR : STD_LOGIC_VECTOR ( 16 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_ARPROT : STD_LOGIC_VECTOR ( 2 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_ARREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_ARVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_AWADDR : STD_LOGIC_VECTOR ( 16 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_AWPROT : STD_LOGIC_VECTOR ( 2 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_AWREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_AWVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_BREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_BRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_BVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_RDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_RREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_RRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_RVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_WDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_WREADY : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_WSTRB : STD_LOGIC_VECTOR ( 3 downto 0 );
  signal intf_net_bdry_in_S_AXI_CPU_IN_WVALID : STD_LOGIC_VECTOR ( 0 to 0 );
  signal intf_net_bdry_in_VIDEO_IN_TDATA : STD_LOGIC_VECTOR ( 71 downto 0 );
  signal intf_net_bdry_in_VIDEO_IN_TLAST : STD_LOGIC;
  signal intf_net_bdry_in_VIDEO_IN_TREADY : STD_LOGIC;
  signal intf_net_bdry_in_VIDEO_IN_TUSER : STD_LOGIC;
  signal intf_net_bdry_in_VIDEO_IN_TVALID : STD_LOGIC;
  signal intf_net_v_axi4s_vid_out_vid_io_out_ACTIVE_VIDEO : STD_LOGIC;
  signal intf_net_v_axi4s_vid_out_vid_io_out_DATA : STD_LOGIC_VECTOR ( 71 downto 0 );
  signal intf_net_v_axi4s_vid_out_vid_io_out_HSYNC : STD_LOGIC;
  signal intf_net_v_axi4s_vid_out_vid_io_out_VSYNC : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SCL_I : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SCL_O : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SCL_T : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SDA_I : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SDA_O : STD_LOGIC;
  signal intf_net_v_hdmi_tx_DDC_OUT_SDA_T : STD_LOGIC;
  signal intf_net_v_hdmi_tx_LINK_DATA0_OUT_TDATA : STD_LOGIC_VECTOR ( 19 downto 0 );
  signal intf_net_v_hdmi_tx_LINK_DATA0_OUT_TVALID : STD_LOGIC;
  signal intf_net_v_hdmi_tx_LINK_DATA1_OUT_TDATA : STD_LOGIC_VECTOR ( 19 downto 0 );
  signal intf_net_v_hdmi_tx_LINK_DATA1_OUT_TVALID : STD_LOGIC;
  signal intf_net_v_hdmi_tx_LINK_DATA2_OUT_TDATA : STD_LOGIC_VECTOR ( 19 downto 0 );
  signal intf_net_v_hdmi_tx_LINK_DATA2_OUT_TVALID : STD_LOGIC;
  signal intf_net_v_hdmi_tx_hdcp_out_TDATA : STD_LOGIC_VECTOR ( 95 downto 0 );
  signal intf_net_v_hdmi_tx_hdcp_out_TID : STD_LOGIC;
  signal intf_net_v_hdmi_tx_hdcp_out_TLAST : STD_LOGIC;
  signal intf_net_v_hdmi_tx_hdcp_out_TREADY : STD_LOGIC;
  signal intf_net_v_hdmi_tx_hdcp_out_TSTRB : STD_LOGIC_VECTOR ( 3 downto 0 );
  signal intf_net_v_hdmi_tx_hdcp_out_TUSER : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal intf_net_v_hdmi_tx_hdcp_out_TVALID : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_ACTIVE_VIDEO : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_FIELD : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_HBLANK : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_HSYNC : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_VBLANK : STD_LOGIC;
  signal intf_net_v_tc_vtiming_out_VSYNC : STD_LOGIC;
  signal net_bdry_in_acr_cts : STD_LOGIC_VECTOR ( 19 downto 0 );
  signal net_bdry_in_acr_n : STD_LOGIC_VECTOR ( 19 downto 0 );
  signal net_bdry_in_acr_valid : STD_LOGIC;
  signal net_bdry_in_fid : STD_LOGIC;
  signal net_bdry_in_hpd : STD_LOGIC;
  signal net_bdry_in_link_clk : STD_LOGIC;
  signal net_bdry_in_s_axi_cpu_aclk : STD_LOGIC;
  signal net_bdry_in_s_axi_cpu_aresetn : STD_LOGIC;
  signal net_bdry_in_s_axis_audio_aclk : STD_LOGIC;
  signal net_bdry_in_s_axis_audio_aresetn : STD_LOGIC;
  signal net_bdry_in_s_axis_video_aclk : STD_LOGIC;
  signal net_bdry_in_s_axis_video_aresetn : STD_LOGIC;
  signal net_bdry_in_video_clk : STD_LOGIC;
  signal net_util_vector_logic_0_Res : STD_LOGIC_VECTOR ( 0 to 0 );
  signal net_v_axi4s_vid_out_locked : STD_LOGIC;
  signal net_v_axi4s_vid_out_overflow : STD_LOGIC;
  signal net_v_axi4s_vid_out_underflow : STD_LOGIC;
  signal net_v_axi4s_vid_out_vtg_ce : STD_LOGIC;
  signal net_v_hdmi_tx_bridge_pixel_repeat : STD_LOGIC;
  signal net_v_hdmi_tx_irq : STD_LOGIC;
  signal net_v_hdmi_tx_s_axis_video_aresetn_out : STD_LOGIC;
  signal net_v_hdmi_tx_vid_format_out : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal net_v_hdmi_tx_video_reset : STD_LOGIC;
  signal NLW_axi_crossbar_m_axi_arprot_UNCONNECTED : STD_LOGIC_VECTOR ( 5 downto 3 );
  signal NLW_axi_crossbar_m_axi_awprot_UNCONNECTED : STD_LOGIC_VECTOR ( 5 downto 3 );
  signal NLW_v_axi4s_vid_out_sof_state_out_UNCONNECTED : STD_LOGIC;
  signal NLW_v_axi4s_vid_out_vid_field_id_UNCONNECTED : STD_LOGIC;
  signal NLW_v_axi4s_vid_out_vid_hblank_UNCONNECTED : STD_LOGIC;
  signal NLW_v_axi4s_vid_out_vid_vblank_UNCONNECTED : STD_LOGIC;
  signal NLW_v_axi4s_vid_out_fifo_read_level_UNCONNECTED : STD_LOGIC_VECTOR ( 10 downto 0 );
  signal NLW_v_axi4s_vid_out_status_UNCONNECTED : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal NLW_v_hdmi_tx_bridge_yuv420_UNCONNECTED : STD_LOGIC;
  signal NLW_v_hdmi_tx_m_axis_hdcp_aclk_UNCONNECTED : STD_LOGIC;
  signal NLW_v_hdmi_tx_m_axis_hdcp_aclken_UNCONNECTED : STD_LOGIC;
  signal NLW_v_hdmi_tx_m_axis_hdcp_aresetn_UNCONNECTED : STD_LOGIC;
  signal NLW_v_tc_irq_UNCONNECTED : STD_LOGIC;
  signal NLW_v_tc_fsync_out_UNCONNECTED : STD_LOGIC_VECTOR ( 0 to 0 );
  attribute X_INTERFACE_INFO : string;
  attribute X_INTERFACE_INFO of AUDIO_IN_tready : signal is "xilinx.com:interface:axis:1.0 AUDIO_IN TREADY";
  attribute X_INTERFACE_INFO of AUDIO_IN_tvalid : signal is "xilinx.com:interface:axis:1.0 AUDIO_IN TVALID";
  attribute X_INTERFACE_INFO of DDC_OUT_scl_i : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SCL_I";
  attribute X_INTERFACE_INFO of DDC_OUT_scl_o : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SCL_O";
  attribute X_INTERFACE_INFO of DDC_OUT_scl_t : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SCL_T";
  attribute X_INTERFACE_INFO of DDC_OUT_sda_i : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SDA_I";
  attribute X_INTERFACE_INFO of DDC_OUT_sda_o : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SDA_O";
  attribute X_INTERFACE_INFO of DDC_OUT_sda_t : signal is "xilinx.com:interface:iic:1.0 DDC_OUT SDA_T";
  attribute X_INTERFACE_INFO of LINK_DATA0_OUT_tvalid : signal is "xilinx.com:interface:axis:1.0 LINK_DATA0_OUT TVALID";
  attribute X_INTERFACE_INFO of LINK_DATA1_OUT_tvalid : signal is "xilinx.com:interface:axis:1.0 LINK_DATA1_OUT TVALID";
  attribute X_INTERFACE_INFO of LINK_DATA2_OUT_tvalid : signal is "xilinx.com:interface:axis:1.0 LINK_DATA2_OUT TVALID";
  attribute X_INTERFACE_INFO of SB_STATUS_IN_tvalid : signal is "xilinx.com:interface:axis:1.0 SB_STATUS_IN TVALID";
  attribute X_INTERFACE_INFO of VIDEO_IN_tlast : signal is "xilinx.com:interface:axis:1.0 VIDEO_IN TLAST";
  attribute X_INTERFACE_INFO of VIDEO_IN_tready : signal is "xilinx.com:interface:axis:1.0 VIDEO_IN TREADY";
  attribute X_INTERFACE_INFO of VIDEO_IN_tuser : signal is "xilinx.com:interface:axis:1.0 VIDEO_IN TUSER";
  attribute X_INTERFACE_INFO of VIDEO_IN_tvalid : signal is "xilinx.com:interface:axis:1.0 VIDEO_IN TVALID";
  attribute X_INTERFACE_INFO of irq : signal is "xilinx.com:signal:interrupt:1.0 INTR.IRQ INTERRUPT";
  attribute X_INTERFACE_PARAMETER : string;
  attribute X_INTERFACE_PARAMETER of irq : signal is "XIL_INTERFACENAME INTR.IRQ, PortWidth 1, SENSITIVITY LEVEL_HIGH";
  attribute X_INTERFACE_INFO of link_clk : signal is "xilinx.com:signal:clock:1.0 CLK.LINK_CLK CLK";
  attribute X_INTERFACE_PARAMETER of link_clk : signal is "XIL_INTERFACENAME CLK.LINK_CLK, ASSOCIATED_BUSIF LINK_DATA0_OUT:LINK_DATA1_OUT:LINK_DATA2_OUT, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_txoutclk, FREQ_HZ 148500000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.0";
  attribute X_INTERFACE_INFO of s_axi_cpu_aclk : signal is "xilinx.com:signal:clock:1.0 CLK.S_AXI_CPU_ACLK CLK";
  attribute X_INTERFACE_PARAMETER of s_axi_cpu_aclk : signal is "XIL_INTERFACENAME CLK.S_AXI_CPU_ACLK, ASSOCIATED_BUSIF SB_STATUS_IN:S_AXI_CPU_IN, ASSOCIATED_CLKEN s_axi_aclken, ASSOCIATED_RESET s_axi_cpu_aresetn, CLK_DOMAIN HDMI_SS_iCPU_CLK_IN, FREQ_HZ 100000000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.000";
  attribute X_INTERFACE_INFO of s_axi_cpu_aresetn : signal is "xilinx.com:signal:reset:1.0 RST.S_AXI_CPU_ARESETN RST";
  attribute X_INTERFACE_PARAMETER of s_axi_cpu_aresetn : signal is "XIL_INTERFACENAME RST.S_AXI_CPU_ARESETN, INSERT_VIP 0, POLARITY ACTIVE_LOW, TYPE INTERCONNECT";
  attribute X_INTERFACE_INFO of s_axis_audio_aclk : signal is "xilinx.com:signal:clock:1.0 CLK.S_AXIS_AUDIO_ACLK CLK";
  attribute X_INTERFACE_PARAMETER of s_axis_audio_aclk : signal is "XIL_INTERFACENAME CLK.S_AXIS_AUDIO_ACLK, ASSOCIATED_BUSIF AUDIO_IN, ASSOCIATED_RESET s_axis_audio_aresetn, CLK_DOMAIN HDMI_SS_iAUDIO_ACLK_IN, FREQ_HZ 49152000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.000";
  attribute X_INTERFACE_INFO of s_axis_audio_aresetn : signal is "xilinx.com:signal:reset:1.0 RST.S_AXIS_AUDIO_ARESETN RST";
  attribute X_INTERFACE_PARAMETER of s_axis_audio_aresetn : signal is "XIL_INTERFACENAME RST.S_AXIS_AUDIO_ARESETN, INSERT_VIP 0, POLARITY ACTIVE_LOW";
  attribute X_INTERFACE_INFO of s_axis_video_aclk : signal is "xilinx.com:signal:clock:1.0 CLK.S_AXIS_VIDEO_ACLK CLK";
  attribute X_INTERFACE_PARAMETER of s_axis_video_aclk : signal is "XIL_INTERFACENAME CLK.S_AXIS_VIDEO_ACLK, ASSOCIATED_BUSIF VIDEO_IN, ASSOCIATED_RESET s_axis_video_aresetn, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_tx_video_clk, FREQ_HZ 297000000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.000";
  attribute X_INTERFACE_INFO of s_axis_video_aresetn : signal is "xilinx.com:signal:reset:1.0 RST.S_AXIS_VIDEO_ARESETN RST";
  attribute X_INTERFACE_PARAMETER of s_axis_video_aresetn : signal is "XIL_INTERFACENAME RST.S_AXIS_VIDEO_ARESETN, INSERT_VIP 0, POLARITY ACTIVE_LOW";
  attribute X_INTERFACE_INFO of video_clk : signal is "xilinx.com:signal:clock:1.0 CLK.VIDEO_CLK CLK";
  attribute X_INTERFACE_PARAMETER of video_clk : signal is "XIL_INTERFACENAME CLK.VIDEO_CLK, ASSOCIATED_CLKEN clken, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_tx_video_clk, FREQ_HZ 297000000, FREQ_TOLERANCE_HZ 0, INSERT_VIP 0, PHASE 0.0";
  attribute X_INTERFACE_INFO of AUDIO_IN_tdata : signal is "xilinx.com:interface:axis:1.0 AUDIO_IN TDATA";
  attribute X_INTERFACE_PARAMETER of AUDIO_IN_tdata : signal is "XIL_INTERFACENAME AUDIO_IN, CLK_DOMAIN HDMI_SS_iAUDIO_ACLK_IN, FREQ_HZ 49152000, HAS_TKEEP 0, HAS_TLAST 0, HAS_TREADY 1, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.000, TDATA_NUM_BYTES 4, TDEST_WIDTH 0, TID_WIDTH 8, TUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of AUDIO_IN_tid : signal is "xilinx.com:interface:axis:1.0 AUDIO_IN TID";
  attribute X_INTERFACE_INFO of LINK_DATA0_OUT_tdata : signal is "xilinx.com:interface:axis:1.0 LINK_DATA0_OUT TDATA";
  attribute X_INTERFACE_PARAMETER of LINK_DATA0_OUT_tdata : signal is "XIL_INTERFACENAME LINK_DATA0_OUT, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_txoutclk, FREQ_HZ 148500000, HAS_TKEEP 0, HAS_TLAST 0, HAS_TREADY 0, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.0, TDATA_NUM_BYTES 2, TDEST_WIDTH 0, TID_WIDTH 0, TUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of LINK_DATA1_OUT_tdata : signal is "xilinx.com:interface:axis:1.0 LINK_DATA1_OUT TDATA";
  attribute X_INTERFACE_PARAMETER of LINK_DATA1_OUT_tdata : signal is "XIL_INTERFACENAME LINK_DATA1_OUT, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_txoutclk, FREQ_HZ 148500000, HAS_TKEEP 0, HAS_TLAST 0, HAS_TREADY 0, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.0, TDATA_NUM_BYTES 2, TDEST_WIDTH 0, TID_WIDTH 0, TUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of LINK_DATA2_OUT_tdata : signal is "xilinx.com:interface:axis:1.0 LINK_DATA2_OUT TDATA";
  attribute X_INTERFACE_PARAMETER of LINK_DATA2_OUT_tdata : signal is "XIL_INTERFACENAME LINK_DATA2_OUT, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_txoutclk, FREQ_HZ 148500000, HAS_TKEEP 0, HAS_TLAST 0, HAS_TREADY 0, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.0, TDATA_NUM_BYTES 2, TDEST_WIDTH 0, TID_WIDTH 0, TUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of SB_STATUS_IN_tdata : signal is "xilinx.com:interface:axis:1.0 SB_STATUS_IN TDATA";
  attribute X_INTERFACE_PARAMETER of SB_STATUS_IN_tdata : signal is "XIL_INTERFACENAME SB_STATUS_IN, CLK_DOMAIN HDMI_SS_iCPU_CLK_IN, FREQ_HZ 100000000, HAS_TKEEP 0, HAS_TLAST 0, HAS_TREADY 0, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.000, TDATA_NUM_BYTES 0, TDEST_WIDTH 0, TID_WIDTH 0, TUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_araddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN ARADDR";
  attribute X_INTERFACE_PARAMETER of S_AXI_CPU_IN_araddr : signal is "XIL_INTERFACENAME S_AXI_CPU_IN, ADDR_WIDTH 17, ARUSER_WIDTH 0, AWUSER_WIDTH 0, BUSER_WIDTH 0, CLK_DOMAIN HDMI_SS_iCPU_CLK_IN, DATA_WIDTH 32, FREQ_HZ 100000000, HAS_BRESP 1, HAS_BURST 0, HAS_CACHE 0, HAS_LOCK 0, HAS_PROT 1, HAS_QOS 0, HAS_REGION 0, HAS_RRESP 1, HAS_WSTRB 1, ID_WIDTH 0, INSERT_VIP 0, MAX_BURST_LENGTH 1, NUM_READ_OUTSTANDING 2, NUM_READ_THREADS 1, NUM_WRITE_OUTSTANDING 2, NUM_WRITE_THREADS 1, PHASE 0.000, PROTOCOL AXI4LITE, READ_WRITE_MODE READ_WRITE, RUSER_BITS_PER_BYTE 0, RUSER_WIDTH 0, SUPPORTS_NARROW_BURST 0, WUSER_BITS_PER_BYTE 0, WUSER_WIDTH 0";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_arprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN ARPROT";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_arready : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN ARREADY";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_arvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN ARVALID";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_awaddr : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN AWADDR";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_awprot : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN AWPROT";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_awready : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN AWREADY";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_awvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN AWVALID";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_bready : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN BREADY";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_bresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN BRESP";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_bvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN BVALID";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_rdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN RDATA";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_rready : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN RREADY";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_rresp : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN RRESP";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_rvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN RVALID";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_wdata : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN WDATA";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_wready : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN WREADY";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_wstrb : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN WSTRB";
  attribute X_INTERFACE_INFO of S_AXI_CPU_IN_wvalid : signal is "xilinx.com:interface:aximm:1.0 S_AXI_CPU_IN WVALID";
  attribute X_INTERFACE_INFO of VIDEO_IN_tdata : signal is "xilinx.com:interface:axis:1.0 VIDEO_IN TDATA";
  attribute X_INTERFACE_PARAMETER of VIDEO_IN_tdata : signal is "XIL_INTERFACENAME VIDEO_IN, CLK_DOMAIN HDMI_SS_vid_phy_controller_0_0_tx_video_clk, FREQ_HZ 297000000, HAS_TKEEP 0, HAS_TLAST 1, HAS_TREADY 1, HAS_TSTRB 0, INSERT_VIP 0, LAYERED_METADATA undef, PHASE 0.000, TDATA_NUM_BYTES 9, TDEST_WIDTH 0, TID_WIDTH 0, TUSER_WIDTH 1";
begin
  AUDIO_IN_tready <= intf_net_bdry_in_AUDIO_IN_TREADY;
  DDC_OUT_scl_o <= intf_net_v_hdmi_tx_DDC_OUT_SCL_O;
  DDC_OUT_scl_t <= intf_net_v_hdmi_tx_DDC_OUT_SCL_T;
  DDC_OUT_sda_o <= intf_net_v_hdmi_tx_DDC_OUT_SDA_O;
  DDC_OUT_sda_t <= intf_net_v_hdmi_tx_DDC_OUT_SDA_T;
  LINK_DATA0_OUT_tdata(19 downto 0) <= intf_net_v_hdmi_tx_LINK_DATA0_OUT_TDATA(19 downto 0);
  LINK_DATA0_OUT_tvalid <= intf_net_v_hdmi_tx_LINK_DATA0_OUT_TVALID;
  LINK_DATA1_OUT_tdata(19 downto 0) <= intf_net_v_hdmi_tx_LINK_DATA1_OUT_TDATA(19 downto 0);
  LINK_DATA1_OUT_tvalid <= intf_net_v_hdmi_tx_LINK_DATA1_OUT_TVALID;
  LINK_DATA2_OUT_tdata(19 downto 0) <= intf_net_v_hdmi_tx_LINK_DATA2_OUT_TDATA(19 downto 0);
  LINK_DATA2_OUT_tvalid <= intf_net_v_hdmi_tx_LINK_DATA2_OUT_TVALID;
  S_AXI_CPU_IN_arready(0) <= intf_net_bdry_in_S_AXI_CPU_IN_ARREADY(0);
  S_AXI_CPU_IN_awready(0) <= intf_net_bdry_in_S_AXI_CPU_IN_AWREADY(0);
  S_AXI_CPU_IN_bresp(1 downto 0) <= intf_net_bdry_in_S_AXI_CPU_IN_BRESP(1 downto 0);
  S_AXI_CPU_IN_bvalid(0) <= intf_net_bdry_in_S_AXI_CPU_IN_BVALID(0);
  S_AXI_CPU_IN_rdata(31 downto 0) <= intf_net_bdry_in_S_AXI_CPU_IN_RDATA(31 downto 0);
  S_AXI_CPU_IN_rresp(1 downto 0) <= intf_net_bdry_in_S_AXI_CPU_IN_RRESP(1 downto 0);
  S_AXI_CPU_IN_rvalid(0) <= intf_net_bdry_in_S_AXI_CPU_IN_RVALID(0);
  S_AXI_CPU_IN_wready(0) <= intf_net_bdry_in_S_AXI_CPU_IN_WREADY(0);
  VIDEO_IN_tready <= intf_net_bdry_in_VIDEO_IN_TREADY;
  intf_net_bdry_in_AUDIO_IN_TDATA(31 downto 0) <= AUDIO_IN_tdata(31 downto 0);
  intf_net_bdry_in_AUDIO_IN_TID(7 downto 0) <= AUDIO_IN_tid(7 downto 0);
  intf_net_bdry_in_AUDIO_IN_TVALID <= AUDIO_IN_tvalid;
  intf_net_bdry_in_SB_STATUS_IN_TDATA(1 downto 0) <= SB_STATUS_IN_tdata(1 downto 0);
  intf_net_bdry_in_SB_STATUS_IN_TVALID <= SB_STATUS_IN_tvalid;
  intf_net_bdry_in_S_AXI_CPU_IN_ARADDR(16 downto 0) <= S_AXI_CPU_IN_araddr(16 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_ARPROT(2 downto 0) <= S_AXI_CPU_IN_arprot(2 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_ARVALID(0) <= S_AXI_CPU_IN_arvalid(0);
  intf_net_bdry_in_S_AXI_CPU_IN_AWADDR(16 downto 0) <= S_AXI_CPU_IN_awaddr(16 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_AWPROT(2 downto 0) <= S_AXI_CPU_IN_awprot(2 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_AWVALID(0) <= S_AXI_CPU_IN_awvalid(0);
  intf_net_bdry_in_S_AXI_CPU_IN_BREADY(0) <= S_AXI_CPU_IN_bready(0);
  intf_net_bdry_in_S_AXI_CPU_IN_RREADY(0) <= S_AXI_CPU_IN_rready(0);
  intf_net_bdry_in_S_AXI_CPU_IN_WDATA(31 downto 0) <= S_AXI_CPU_IN_wdata(31 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_WSTRB(3 downto 0) <= S_AXI_CPU_IN_wstrb(3 downto 0);
  intf_net_bdry_in_S_AXI_CPU_IN_WVALID(0) <= S_AXI_CPU_IN_wvalid(0);
  intf_net_bdry_in_VIDEO_IN_TDATA(71 downto 0) <= VIDEO_IN_tdata(71 downto 0);
  intf_net_bdry_in_VIDEO_IN_TLAST <= VIDEO_IN_tlast;
  intf_net_bdry_in_VIDEO_IN_TUSER <= VIDEO_IN_tuser;
  intf_net_bdry_in_VIDEO_IN_TVALID <= VIDEO_IN_tvalid;
  intf_net_v_hdmi_tx_DDC_OUT_SCL_I <= DDC_OUT_scl_i;
  intf_net_v_hdmi_tx_DDC_OUT_SDA_I <= DDC_OUT_sda_i;
  irq <= net_v_hdmi_tx_irq;
  locked <= net_v_axi4s_vid_out_locked;
  net_bdry_in_acr_cts(19 downto 0) <= acr_cts(19 downto 0);
  net_bdry_in_acr_n(19 downto 0) <= acr_n(19 downto 0);
  net_bdry_in_acr_valid <= acr_valid;
  net_bdry_in_fid <= fid;
  net_bdry_in_hpd <= hpd;
  net_bdry_in_link_clk <= link_clk;
  net_bdry_in_s_axi_cpu_aclk <= s_axi_cpu_aclk;
  net_bdry_in_s_axi_cpu_aresetn <= s_axi_cpu_aresetn;
  net_bdry_in_s_axis_audio_aclk <= s_axis_audio_aclk;
  net_bdry_in_s_axis_audio_aresetn <= s_axis_audio_aresetn;
  net_bdry_in_s_axis_video_aclk <= s_axis_video_aclk;
  net_bdry_in_s_axis_video_aresetn <= s_axis_video_aresetn;
  net_bdry_in_video_clk <= video_clk;
axi_crossbar: component bd_afb3_axi_crossbar_0
     port map (
      aclk => net_bdry_in_s_axi_cpu_aclk,
      aresetn => net_bdry_in_s_axi_cpu_aresetn,
      m_axi_araddr(33 downto 17) => intf_net_axi_crossbar_M01_AXI_ARADDR(33 downto 17),
      m_axi_araddr(16 downto 0) => intf_net_axi_crossbar_M00_AXI_ARADDR(16 downto 0),
      m_axi_arprot(5 downto 3) => NLW_axi_crossbar_m_axi_arprot_UNCONNECTED(5 downto 3),
      m_axi_arprot(2 downto 0) => intf_net_axi_crossbar_M00_AXI_ARPROT(2 downto 0),
      m_axi_arready(1) => intf_net_axi_crossbar_M01_AXI_ARREADY,
      m_axi_arready(0) => intf_net_axi_crossbar_M00_AXI_ARREADY,
      m_axi_arvalid(1) => intf_net_axi_crossbar_M01_AXI_ARVALID(1),
      m_axi_arvalid(0) => intf_net_axi_crossbar_M00_AXI_ARVALID(0),
      m_axi_awaddr(33 downto 17) => intf_net_axi_crossbar_M01_AXI_AWADDR(33 downto 17),
      m_axi_awaddr(16 downto 0) => intf_net_axi_crossbar_M00_AXI_AWADDR(16 downto 0),
      m_axi_awprot(5 downto 3) => NLW_axi_crossbar_m_axi_awprot_UNCONNECTED(5 downto 3),
      m_axi_awprot(2 downto 0) => intf_net_axi_crossbar_M00_AXI_AWPROT(2 downto 0),
      m_axi_awready(1) => intf_net_axi_crossbar_M01_AXI_AWREADY,
      m_axi_awready(0) => intf_net_axi_crossbar_M00_AXI_AWREADY,
      m_axi_awvalid(1) => intf_net_axi_crossbar_M01_AXI_AWVALID(1),
      m_axi_awvalid(0) => intf_net_axi_crossbar_M00_AXI_AWVALID(0),
      m_axi_bready(1) => intf_net_axi_crossbar_M01_AXI_BREADY(1),
      m_axi_bready(0) => intf_net_axi_crossbar_M00_AXI_BREADY(0),
      m_axi_bresp(3 downto 2) => intf_net_axi_crossbar_M01_AXI_BRESP(1 downto 0),
      m_axi_bresp(1 downto 0) => intf_net_axi_crossbar_M00_AXI_BRESP(1 downto 0),
      m_axi_bvalid(1) => intf_net_axi_crossbar_M01_AXI_BVALID,
      m_axi_bvalid(0) => intf_net_axi_crossbar_M00_AXI_BVALID,
      m_axi_rdata(63 downto 32) => intf_net_axi_crossbar_M01_AXI_RDATA(31 downto 0),
      m_axi_rdata(31 downto 0) => intf_net_axi_crossbar_M00_AXI_RDATA(31 downto 0),
      m_axi_rready(1) => intf_net_axi_crossbar_M01_AXI_RREADY(1),
      m_axi_rready(0) => intf_net_axi_crossbar_M00_AXI_RREADY(0),
      m_axi_rresp(3 downto 2) => intf_net_axi_crossbar_M01_AXI_RRESP(1 downto 0),
      m_axi_rresp(1 downto 0) => intf_net_axi_crossbar_M00_AXI_RRESP(1 downto 0),
      m_axi_rvalid(1) => intf_net_axi_crossbar_M01_AXI_RVALID,
      m_axi_rvalid(0) => intf_net_axi_crossbar_M00_AXI_RVALID,
      m_axi_wdata(63 downto 32) => intf_net_axi_crossbar_M01_AXI_WDATA(63 downto 32),
      m_axi_wdata(31 downto 0) => intf_net_axi_crossbar_M00_AXI_WDATA(31 downto 0),
      m_axi_wready(1) => intf_net_axi_crossbar_M01_AXI_WREADY,
      m_axi_wready(0) => intf_net_axi_crossbar_M00_AXI_WREADY,
      m_axi_wstrb(7 downto 4) => intf_net_axi_crossbar_M01_AXI_WSTRB(7 downto 4),
      m_axi_wstrb(3 downto 0) => intf_net_axi_crossbar_M00_AXI_WSTRB(3 downto 0),
      m_axi_wvalid(1) => intf_net_axi_crossbar_M01_AXI_WVALID(1),
      m_axi_wvalid(0) => intf_net_axi_crossbar_M00_AXI_WVALID(0),
      s_axi_araddr(16 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_ARADDR(16 downto 0),
      s_axi_arprot(2 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_ARPROT(2 downto 0),
      s_axi_arready(0) => intf_net_bdry_in_S_AXI_CPU_IN_ARREADY(0),
      s_axi_arvalid(0) => intf_net_bdry_in_S_AXI_CPU_IN_ARVALID(0),
      s_axi_awaddr(16 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_AWADDR(16 downto 0),
      s_axi_awprot(2 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_AWPROT(2 downto 0),
      s_axi_awready(0) => intf_net_bdry_in_S_AXI_CPU_IN_AWREADY(0),
      s_axi_awvalid(0) => intf_net_bdry_in_S_AXI_CPU_IN_AWVALID(0),
      s_axi_bready(0) => intf_net_bdry_in_S_AXI_CPU_IN_BREADY(0),
      s_axi_bresp(1 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_BRESP(1 downto 0),
      s_axi_bvalid(0) => intf_net_bdry_in_S_AXI_CPU_IN_BVALID(0),
      s_axi_rdata(31 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_RDATA(31 downto 0),
      s_axi_rready(0) => intf_net_bdry_in_S_AXI_CPU_IN_RREADY(0),
      s_axi_rresp(1 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_RRESP(1 downto 0),
      s_axi_rvalid(0) => intf_net_bdry_in_S_AXI_CPU_IN_RVALID(0),
      s_axi_wdata(31 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_WDATA(31 downto 0),
      s_axi_wready(0) => intf_net_bdry_in_S_AXI_CPU_IN_WREADY(0),
      s_axi_wstrb(3 downto 0) => intf_net_bdry_in_S_AXI_CPU_IN_WSTRB(3 downto 0),
      s_axi_wvalid(0) => intf_net_bdry_in_S_AXI_CPU_IN_WVALID(0)
    );
util_vector_logic_0: component bd_afb3_util_vector_logic_0_0
     port map (
      Op1(0) => net_v_hdmi_tx_video_reset,
      Res(0) => net_util_vector_logic_0_Res(0)
    );
v_axi4s_vid_out: component bd_afb3_v_axi4s_vid_out_0
     port map (
      aclk => net_bdry_in_s_axis_video_aclk,
      aclken => '1',
      aresetn => net_v_hdmi_tx_s_axis_video_aresetn_out,
      fid => net_bdry_in_fid,
      fifo_read_level(10 downto 0) => NLW_v_axi4s_vid_out_fifo_read_level_UNCONNECTED(10 downto 0),
      locked => net_v_axi4s_vid_out_locked,
      overflow => net_v_axi4s_vid_out_overflow,
      repeat_en => net_v_hdmi_tx_bridge_pixel_repeat,
      s_axis_video_tdata(71 downto 0) => intf_net_bdry_in_VIDEO_IN_TDATA(71 downto 0),
      s_axis_video_tlast => intf_net_bdry_in_VIDEO_IN_TLAST,
      s_axis_video_tready => intf_net_bdry_in_VIDEO_IN_TREADY,
      s_axis_video_tuser => intf_net_bdry_in_VIDEO_IN_TUSER,
      s_axis_video_tvalid => intf_net_bdry_in_VIDEO_IN_TVALID,
      sof_state_out => NLW_v_axi4s_vid_out_sof_state_out_UNCONNECTED,
      status(31 downto 0) => NLW_v_axi4s_vid_out_status_UNCONNECTED(31 downto 0),
      underflow => net_v_axi4s_vid_out_underflow,
      vid_active_video => intf_net_v_axi4s_vid_out_vid_io_out_ACTIVE_VIDEO,
      vid_data(71 downto 0) => intf_net_v_axi4s_vid_out_vid_io_out_DATA(71 downto 0),
      vid_field_id => NLW_v_axi4s_vid_out_vid_field_id_UNCONNECTED,
      vid_hblank => NLW_v_axi4s_vid_out_vid_hblank_UNCONNECTED,
      vid_hsync => intf_net_v_axi4s_vid_out_vid_io_out_HSYNC,
      vid_io_out_ce => '1',
      vid_io_out_clk => net_bdry_in_video_clk,
      vid_io_out_reset => net_v_hdmi_tx_video_reset,
      vid_vblank => NLW_v_axi4s_vid_out_vid_vblank_UNCONNECTED,
      vid_vsync => intf_net_v_axi4s_vid_out_vid_io_out_VSYNC,
      video_format(1 downto 0) => net_v_hdmi_tx_vid_format_out(1 downto 0),
      vtg_active_video => intf_net_v_tc_vtiming_out_ACTIVE_VIDEO,
      vtg_ce => net_v_axi4s_vid_out_vtg_ce,
      vtg_field_id => intf_net_v_tc_vtiming_out_FIELD,
      vtg_hblank => intf_net_v_tc_vtiming_out_HBLANK,
      vtg_hsync => intf_net_v_tc_vtiming_out_HSYNC,
      vtg_vblank => intf_net_v_tc_vtiming_out_VBLANK,
      vtg_vsync => intf_net_v_tc_vtiming_out_VSYNC
    );
v_hdmi_tx: component bd_afb3_v_hdmi_tx_0
     port map (
      acr_cts(19 downto 0) => net_bdry_in_acr_cts(19 downto 0),
      acr_n(19 downto 0) => net_bdry_in_acr_n(19 downto 0),
      acr_valid => net_bdry_in_acr_valid,
      bridge_locked => net_v_axi4s_vid_out_locked,
      bridge_overflow => net_v_axi4s_vid_out_overflow,
      bridge_pixel_repeat => net_v_hdmi_tx_bridge_pixel_repeat,
      bridge_underflow => net_v_axi4s_vid_out_underflow,
      bridge_yuv420 => NLW_v_hdmi_tx_bridge_yuv420_UNCONNECTED,
      ddc_scl_i => intf_net_v_hdmi_tx_DDC_OUT_SCL_I,
      ddc_scl_o => intf_net_v_hdmi_tx_DDC_OUT_SCL_O,
      ddc_scl_t => intf_net_v_hdmi_tx_DDC_OUT_SCL_T,
      ddc_sda_i => intf_net_v_hdmi_tx_DDC_OUT_SDA_I,
      ddc_sda_o => intf_net_v_hdmi_tx_DDC_OUT_SDA_O,
      ddc_sda_t => intf_net_v_hdmi_tx_DDC_OUT_SDA_T,
      hpd => net_bdry_in_hpd,
      irq => net_v_hdmi_tx_irq,
      link_clk => net_bdry_in_link_clk,
      link_data0(19 downto 0) => intf_net_v_hdmi_tx_LINK_DATA0_OUT_TDATA(19 downto 0),
      link_data1(19 downto 0) => intf_net_v_hdmi_tx_LINK_DATA1_OUT_TDATA(19 downto 0),
      link_data2(19 downto 0) => intf_net_v_hdmi_tx_LINK_DATA2_OUT_TDATA(19 downto 0),
      link_valid0 => intf_net_v_hdmi_tx_LINK_DATA0_OUT_TVALID,
      link_valid1 => intf_net_v_hdmi_tx_LINK_DATA1_OUT_TVALID,
      link_valid2 => intf_net_v_hdmi_tx_LINK_DATA2_OUT_TVALID,
      m_axis_hdcp_aclk => NLW_v_hdmi_tx_m_axis_hdcp_aclk_UNCONNECTED,
      m_axis_hdcp_aclken => NLW_v_hdmi_tx_m_axis_hdcp_aclken_UNCONNECTED,
      m_axis_hdcp_aresetn => NLW_v_hdmi_tx_m_axis_hdcp_aresetn_UNCONNECTED,
      m_axis_hdcp_tdata(95 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TDATA(95 downto 0),
      m_axis_hdcp_tid => intf_net_v_hdmi_tx_hdcp_out_TID,
      m_axis_hdcp_tlast => intf_net_v_hdmi_tx_hdcp_out_TLAST,
      m_axis_hdcp_tready => intf_net_v_hdmi_tx_hdcp_out_TREADY,
      m_axis_hdcp_tstrb(3 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TSTRB(3 downto 0),
      m_axis_hdcp_tuser(31 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TUSER(31 downto 0),
      m_axis_hdcp_tvalid => intf_net_v_hdmi_tx_hdcp_out_TVALID,
      s_axi_aclk => net_bdry_in_s_axi_cpu_aclk,
      s_axi_araddr(8 downto 0) => intf_net_axi_crossbar_M00_AXI_ARADDR(8 downto 0),
      s_axi_aresetn => net_bdry_in_s_axi_cpu_aresetn,
      s_axi_arprot(2 downto 0) => intf_net_axi_crossbar_M00_AXI_ARPROT(2 downto 0),
      s_axi_arready => intf_net_axi_crossbar_M00_AXI_ARREADY,
      s_axi_arvalid => intf_net_axi_crossbar_M00_AXI_ARVALID(0),
      s_axi_awaddr(8 downto 0) => intf_net_axi_crossbar_M00_AXI_AWADDR(8 downto 0),
      s_axi_awprot(2 downto 0) => intf_net_axi_crossbar_M00_AXI_AWPROT(2 downto 0),
      s_axi_awready => intf_net_axi_crossbar_M00_AXI_AWREADY,
      s_axi_awvalid => intf_net_axi_crossbar_M00_AXI_AWVALID(0),
      s_axi_bready => intf_net_axi_crossbar_M00_AXI_BREADY(0),
      s_axi_bresp(1 downto 0) => intf_net_axi_crossbar_M00_AXI_BRESP(1 downto 0),
      s_axi_bvalid => intf_net_axi_crossbar_M00_AXI_BVALID,
      s_axi_rdata(31 downto 0) => intf_net_axi_crossbar_M00_AXI_RDATA(31 downto 0),
      s_axi_rready => intf_net_axi_crossbar_M00_AXI_RREADY(0),
      s_axi_rresp(1 downto 0) => intf_net_axi_crossbar_M00_AXI_RRESP(1 downto 0),
      s_axi_rvalid => intf_net_axi_crossbar_M00_AXI_RVALID,
      s_axi_wdata(31 downto 0) => intf_net_axi_crossbar_M00_AXI_WDATA(31 downto 0),
      s_axi_wready => intf_net_axi_crossbar_M00_AXI_WREADY,
      s_axi_wstrb(3 downto 0) => intf_net_axi_crossbar_M00_AXI_WSTRB(3 downto 0),
      s_axi_wvalid => intf_net_axi_crossbar_M00_AXI_WVALID(0),
      s_axis_audio_aclk => net_bdry_in_s_axis_audio_aclk,
      s_axis_audio_aresetn => net_bdry_in_s_axis_audio_aresetn,
      s_axis_audio_tdata(31 downto 0) => intf_net_bdry_in_AUDIO_IN_TDATA(31 downto 0),
      s_axis_audio_tid(7 downto 0) => intf_net_bdry_in_AUDIO_IN_TID(7 downto 0),
      s_axis_audio_tready => intf_net_bdry_in_AUDIO_IN_TREADY,
      s_axis_audio_tvalid => intf_net_bdry_in_AUDIO_IN_TVALID,
      s_axis_hdcp_tdata(95 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TDATA(95 downto 0),
      s_axis_hdcp_tid => intf_net_v_hdmi_tx_hdcp_out_TID,
      s_axis_hdcp_tlast => intf_net_v_hdmi_tx_hdcp_out_TLAST,
      s_axis_hdcp_tready => intf_net_v_hdmi_tx_hdcp_out_TREADY,
      s_axis_hdcp_tstrb(3 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TSTRB(3 downto 0),
      s_axis_hdcp_tuser(31 downto 0) => intf_net_v_hdmi_tx_hdcp_out_TUSER(31 downto 0),
      s_axis_hdcp_tvalid => intf_net_v_hdmi_tx_hdcp_out_TVALID,
      s_axis_video_aclk => net_bdry_in_s_axis_video_aclk,
      s_axis_video_aresetn_in => net_bdry_in_s_axis_video_aresetn,
      s_axis_video_aresetn_out => net_v_hdmi_tx_s_axis_video_aresetn_out,
      sb_status_data(1 downto 0) => intf_net_bdry_in_SB_STATUS_IN_TDATA(1 downto 0),
      sb_status_valid => intf_net_bdry_in_SB_STATUS_IN_TVALID,
      vid_format_out(1 downto 0) => net_v_hdmi_tx_vid_format_out(1 downto 0),
      video_clk => net_bdry_in_video_clk,
      video_data(71 downto 0) => intf_net_v_axi4s_vid_out_vid_io_out_DATA(71 downto 0),
      video_data_arb(71 downto 0) => B"000000000000000000000000000000000000000000000000000000000000000000000000",
      video_de => intf_net_v_axi4s_vid_out_vid_io_out_ACTIVE_VIDEO,
      video_de_arb(1 downto 0) => B"00",
      video_hs => intf_net_v_axi4s_vid_out_vid_io_out_HSYNC,
      video_hs_arb(1 downto 0) => B"00",
      video_reset => net_v_hdmi_tx_video_reset,
      video_vs => intf_net_v_axi4s_vid_out_vid_io_out_VSYNC,
      video_vs_arb(1 downto 0) => B"00"
    );
v_tc: component bd_afb3_v_tc_0
     port map (
      active_video_out => intf_net_v_tc_vtiming_out_ACTIVE_VIDEO,
      clk => net_bdry_in_video_clk,
      clken => '1',
      field_id_out => intf_net_v_tc_vtiming_out_FIELD,
      fsync_in => '0',
      fsync_out(0) => NLW_v_tc_fsync_out_UNCONNECTED(0),
      gen_clken => net_v_axi4s_vid_out_vtg_ce,
      hblank_out => intf_net_v_tc_vtiming_out_HBLANK,
      hsync_out => intf_net_v_tc_vtiming_out_HSYNC,
      irq => NLW_v_tc_irq_UNCONNECTED,
      resetn => net_util_vector_logic_0_Res(0),
      s_axi_aclk => net_bdry_in_s_axi_cpu_aclk,
      s_axi_aclken => '1',
      s_axi_araddr(8 downto 0) => intf_net_axi_crossbar_M01_AXI_ARADDR(25 downto 17),
      s_axi_aresetn => net_bdry_in_s_axi_cpu_aresetn,
      s_axi_arready => intf_net_axi_crossbar_M01_AXI_ARREADY,
      s_axi_arvalid => intf_net_axi_crossbar_M01_AXI_ARVALID(1),
      s_axi_awaddr(8 downto 0) => intf_net_axi_crossbar_M01_AXI_AWADDR(25 downto 17),
      s_axi_awready => intf_net_axi_crossbar_M01_AXI_AWREADY,
      s_axi_awvalid => intf_net_axi_crossbar_M01_AXI_AWVALID(1),
      s_axi_bready => intf_net_axi_crossbar_M01_AXI_BREADY(1),
      s_axi_bresp(1 downto 0) => intf_net_axi_crossbar_M01_AXI_BRESP(1 downto 0),
      s_axi_bvalid => intf_net_axi_crossbar_M01_AXI_BVALID,
      s_axi_rdata(31 downto 0) => intf_net_axi_crossbar_M01_AXI_RDATA(31 downto 0),
      s_axi_rready => intf_net_axi_crossbar_M01_AXI_RREADY(1),
      s_axi_rresp(1 downto 0) => intf_net_axi_crossbar_M01_AXI_RRESP(1 downto 0),
      s_axi_rvalid => intf_net_axi_crossbar_M01_AXI_RVALID,
      s_axi_wdata(31 downto 0) => intf_net_axi_crossbar_M01_AXI_WDATA(63 downto 32),
      s_axi_wready => intf_net_axi_crossbar_M01_AXI_WREADY,
      s_axi_wstrb(3 downto 0) => intf_net_axi_crossbar_M01_AXI_WSTRB(7 downto 4),
      s_axi_wvalid => intf_net_axi_crossbar_M01_AXI_WVALID(1),
      sof_state => '0',
      vblank_out => intf_net_v_tc_vtiming_out_VBLANK,
      vsync_out => intf_net_v_tc_vtiming_out_VSYNC
    );
end STRUCTURE;
