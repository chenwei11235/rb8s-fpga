--Copyright 1986-2016 Xilinx, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2016.4 (win64) Build 1756540 Mon Jan 23 19:11:23 MST 2017
--Date        : Wed Apr 25 14:18:19 2018
--Host        : ZK-PC running 64-bit Service Pack 1  (build 7601)
--Command     : generate_target bd_efdb.bd
--Design      : bd_efdb
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity bd_efdb is
  port (
    areset : in STD_LOGIC;
    areset_coreclk : in STD_LOGIC;
    coreclk : in STD_LOGIC;
    dclk : in STD_LOGIC;
    gt_latclk : in STD_LOGIC;
    gtrxreset : in STD_LOGIC;
    gttxreset : in STD_LOGIC;
    m_axis_rx_tdata : out STD_LOGIC_VECTOR ( 63 downto 0 );
    m_axis_rx_tkeep : out STD_LOGIC_VECTOR ( 7 downto 0 );
    m_axis_rx_tlast : out STD_LOGIC;
    m_axis_rx_ts_tdata : out STD_LOGIC_VECTOR ( 127 downto 0 );
    m_axis_rx_ts_tvalid : out STD_LOGIC;
    m_axis_rx_tuser : out STD_LOGIC;
    m_axis_rx_tvalid : out STD_LOGIC;
    m_axis_tx_ts_tdata : out STD_LOGIC_VECTOR ( 127 downto 0 );
    m_axis_tx_ts_tvalid : out STD_LOGIC;
    pcspma_status : out STD_LOGIC_VECTOR ( 7 downto 0 );
    qpll0lock : in STD_LOGIC;
    qpll0outclk : in STD_LOGIC;
    qpll0outrefclk : in STD_LOGIC;
    qpll0reset : out STD_LOGIC;
    reset_counter_done : in STD_LOGIC;
    reset_tx_bufg_gt : out STD_LOGIC;
    rx_axis_aresetn : in STD_LOGIC;
    rx_resetdone : out STD_LOGIC;
    rx_statistics_valid : out STD_LOGIC;
    rx_statistics_vector : out STD_LOGIC_VECTOR ( 29 downto 0 );
    rxn : in STD_LOGIC;
    rxp : in STD_LOGIC;
    rxrecclk_out : out STD_LOGIC;
    s_axi_aclk : in STD_LOGIC;
    s_axi_araddr : in STD_LOGIC_VECTOR ( 10 downto 0 );
    s_axi_aresetn : in STD_LOGIC;
    s_axi_arready : out STD_LOGIC;
    s_axi_arvalid : in STD_LOGIC;
    s_axi_awaddr : in STD_LOGIC_VECTOR ( 10 downto 0 );
    s_axi_awready : out STD_LOGIC;
    s_axi_awvalid : in STD_LOGIC;
    s_axi_bready : in STD_LOGIC;
    s_axi_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_bvalid : out STD_LOGIC;
    s_axi_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_rready : in STD_LOGIC;
    s_axi_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_rvalid : out STD_LOGIC;
    s_axi_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_wready : out STD_LOGIC;
    s_axi_wvalid : in STD_LOGIC;
    s_axis_pause_tdata : in STD_LOGIC_VECTOR ( 15 downto 0 );
    s_axis_pause_tvalid : in STD_LOGIC;
    s_axis_tx_tdata : in STD_LOGIC_VECTOR ( 63 downto 0 );
    s_axis_tx_tkeep : in STD_LOGIC_VECTOR ( 7 downto 0 );
    s_axis_tx_tlast : in STD_LOGIC;
    s_axis_tx_tready : out STD_LOGIC;
    s_axis_tx_tuser : in STD_LOGIC_VECTOR ( 127 downto 0 );
    s_axis_tx_tvalid : in STD_LOGIC;
    signal_detect : in STD_LOGIC;
    sim_speedup_control : in STD_LOGIC;
    systemtimer_clk : in STD_LOGIC;
    systemtimer_ns_field : in STD_LOGIC_VECTOR ( 31 downto 0 );
    systemtimer_s_field : in STD_LOGIC_VECTOR ( 47 downto 0 );
    tx_axis_aresetn : in STD_LOGIC;
    tx_disable : out STD_LOGIC;
    tx_fault : in STD_LOGIC;
    tx_ifg_delay : in STD_LOGIC_VECTOR ( 7 downto 0 );
    tx_resetdone : out STD_LOGIC;
    tx_statistics_valid : out STD_LOGIC;
    tx_statistics_vector : out STD_LOGIC_VECTOR ( 25 downto 0 );
    txn : out STD_LOGIC;
    txoutclk : out STD_LOGIC;
    txp : out STD_LOGIC;
    txuserrdy : in STD_LOGIC;
    txusrclk : in STD_LOGIC;
    txusrclk2 : in STD_LOGIC;
    xgmacint : out STD_LOGIC
  );
  attribute CORE_GENERATION_INFO : string;
  attribute CORE_GENERATION_INFO of bd_efdb : entity is "bd_efdb,IP_Integrator,{x_ipVendor=xilinx.com,x_ipLibrary=BlockDiagram,x_ipName=bd_efdb,x_ipVersion=1.00.a,x_ipLanguage=VHDL,numBlks=7,numReposBlks=7,numNonXlnxBlks=0,numHierBlks=0,maxHierDepth=0,numSysgenBlks=0,numHlsBlks=0,numHdlrefBlks=0,numPkgbdBlks=0,bdsource=SBD,synth_mode=OOC_per_IP}";
  attribute HW_HANDOFF : string;
  attribute HW_HANDOFF of bd_efdb : entity is "axi_10g_ethernet_0.hwdef";
end bd_efdb;

architecture STRUCTURE of bd_efdb is
  component bd_efdb_xmac_0 is
  port (
    tx_clk0 : in STD_LOGIC;
    reset : in STD_LOGIC;
    tx_axis_aresetn : in STD_LOGIC;
    tx_axis_tdata : in STD_LOGIC_VECTOR ( 63 downto 0 );
    tx_axis_tvalid : in STD_LOGIC;
    tx_axis_tlast : in STD_LOGIC;
    tx_axis_tuser : in STD_LOGIC_VECTOR ( 127 downto 0 );
    tx_ifg_delay : in STD_LOGIC_VECTOR ( 7 downto 0 );
    tx_axis_tkeep : in STD_LOGIC_VECTOR ( 7 downto 0 );
    tx_axis_tready : out STD_LOGIC;
    tx_ts_axis_tdata : out STD_LOGIC_VECTOR ( 127 downto 0 );
    tx_ts_axis_tvalid : out STD_LOGIC;
    tx_statistics_vector : out STD_LOGIC_VECTOR ( 25 downto 0 );
    tx_statistics_valid : out STD_LOGIC;
    rx_axis_aresetn : in STD_LOGIC;
    rx_axis_tdata : out STD_LOGIC_VECTOR ( 63 downto 0 );
    rx_axis_tvalid : out STD_LOGIC;
    rx_axis_tuser : out STD_LOGIC;
    rx_axis_tlast : out STD_LOGIC;
    rx_axis_tkeep : out STD_LOGIC_VECTOR ( 7 downto 0 );
    rx_ts_axis_tdata : out STD_LOGIC_VECTOR ( 127 downto 0 );
    rx_ts_axis_tvalid : out STD_LOGIC;
    rx_statistics_vector : out STD_LOGIC_VECTOR ( 29 downto 0 );
    rx_statistics_valid : out STD_LOGIC;
    pause_val : in STD_LOGIC_VECTOR ( 15 downto 0 );
    pause_req : in STD_LOGIC;
    s_axi_aclk : in STD_LOGIC;
    s_axi_aresetn : in STD_LOGIC;
    s_axi_awaddr : in STD_LOGIC_VECTOR ( 10 downto 0 );
    s_axi_awvalid : in STD_LOGIC;
    s_axi_awready : out STD_LOGIC;
    s_axi_wdata : in STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_wvalid : in STD_LOGIC;
    s_axi_wready : out STD_LOGIC;
    s_axi_bresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_bvalid : out STD_LOGIC;
    s_axi_bready : in STD_LOGIC;
    s_axi_araddr : in STD_LOGIC_VECTOR ( 10 downto 0 );
    s_axi_arvalid : in STD_LOGIC;
    s_axi_arready : out STD_LOGIC;
    s_axi_rdata : out STD_LOGIC_VECTOR ( 31 downto 0 );
    s_axi_rresp : out STD_LOGIC_VECTOR ( 1 downto 0 );
    s_axi_rvalid : out STD_LOGIC;
    s_axi_rready : in STD_LOGIC;
    xgmacint : out STD_LOGIC;
    systemtimer_s_field : in STD_LOGIC_VECTOR ( 47 downto 0 );
    systemtimer_ns_field : in STD_LOGIC_VECTOR ( 31 downto 0 );
    tx_dcm_locked : in STD_LOGIC;
    xgmii_txd : out STD_LOGIC_VECTOR ( 63 downto 0 );
    xgmii_txc : out STD_LOGIC_VECTOR ( 7 downto 0 );
    rx_clk0 : in STD_LOGIC;
    rx_dcm_locked : in STD_LOGIC;
    xgmii_rxd : in STD_LOGIC_VECTOR ( 63 downto 0 );
    xgmii_rxc : in STD_LOGIC_VECTOR ( 7 downto 0 );
    rxphy_s_field : in STD_LOGIC_VECTOR ( 47 downto 0 );
    rxphy_ns_field : in STD_LOGIC_VECTOR ( 35 downto 0 );
    txphy_async_gb_latency : in STD_LOGIC_VECTOR ( 15 downto 0 );
    rxphy_ts_align : in STD_LOGIC;
    mdc : out STD_LOGIC;
    mdio_in : in STD_LOGIC;
    mdio_out : out STD_LOGIC;
    mdio_tri : out STD_LOGIC
  );
  end component bd_efdb_xmac_0;
  component bd_efdb_xpcs_0 is
  port (
    gt_latclk : in STD_LOGIC;
    rxrecclk_out : out STD_LOGIC;
    coreclk : in STD_LOGIC;
    dclk : in STD_LOGIC;
    txusrclk : in STD_LOGIC;
    txusrclk2 : in STD_LOGIC;
    areset : in STD_LOGIC;
    txoutclk : out STD_LOGIC;
    areset_coreclk : in STD_LOGIC;
    gttxreset : in STD_LOGIC;
    gtrxreset : in STD_LOGIC;
    txuserrdy : in STD_LOGIC;
    qpll0lock : in STD_LOGIC;
    qpll0outclk : in STD_LOGIC;
    qpll0outrefclk : in STD_LOGIC;
    reset_counter_done : in STD_LOGIC;
    txp : out STD_LOGIC;
    txn : out STD_LOGIC;
    rxp : in STD_LOGIC;
    rxn : in STD_LOGIC;
    sim_speedup_control : in STD_LOGIC;
    reset_tx_bufg_gt : out STD_LOGIC;
    qpll0reset : out STD_LOGIC;
    xgmii_txd : in STD_LOGIC_VECTOR ( 63 downto 0 );
    xgmii_txc : in STD_LOGIC_VECTOR ( 7 downto 0 );
    xgmii_rxd : out STD_LOGIC_VECTOR ( 63 downto 0 );
    xgmii_rxc : out STD_LOGIC_VECTOR ( 7 downto 0 );
    mdc : in STD_LOGIC;
    mdio_in : in STD_LOGIC;
    mdio_out : out STD_LOGIC;
    mdio_tri : out STD_LOGIC;
    prtad : in STD_LOGIC_VECTOR ( 4 downto 0 );
    core_status : out STD_LOGIC_VECTOR ( 7 downto 0 );
    tx_resetdone : out STD_LOGIC;
    rx_resetdone : out STD_LOGIC;
    signal_detect : in STD_LOGIC;
    tx_fault : in STD_LOGIC;
    drp_req : out STD_LOGIC;
    drp_gnt : in STD_LOGIC;
    core_to_gt_drpen : out STD_LOGIC;
    core_to_gt_drpwe : out STD_LOGIC;
    core_to_gt_drpaddr : out STD_LOGIC_VECTOR ( 15 downto 0 );
    core_to_gt_drpdi : out STD_LOGIC_VECTOR ( 15 downto 0 );
    gt_drprdy : out STD_LOGIC;
    gt_drpdo : out STD_LOGIC_VECTOR ( 15 downto 0 );
    gt_drpen : in STD_LOGIC;
    gt_drpwe : in STD_LOGIC;
    gt_drpaddr : in STD_LOGIC_VECTOR ( 15 downto 0 );
    gt_drpdi : in STD_LOGIC_VECTOR ( 15 downto 0 );
    core_to_gt_drprdy : in STD_LOGIC;
    core_to_gt_drpdo : in STD_LOGIC_VECTOR ( 15 downto 0 );
    tx_disable : out STD_LOGIC;
    pma_pmd_type : in STD_LOGIC_VECTOR ( 2 downto 0 );
    systemtimer_s_field : in STD_LOGIC_VECTOR ( 47 downto 0 );
    systemtimer_ns_field : in STD_LOGIC_VECTOR ( 31 downto 0 );
    txphy_async_gb_latency : out STD_LOGIC_VECTOR ( 15 downto 0 );
    rxphy_s_field : out STD_LOGIC_VECTOR ( 47 downto 0 );
    rxphy_ns_field : out STD_LOGIC_VECTOR ( 35 downto 0 )
  );
  end component bd_efdb_xpcs_0;
  component bd_efdb_timer_sync_tx_0 is
  port (
    timer_clk : in STD_LOGIC;
    timer_nanosec : in STD_LOGIC_VECTOR ( 31 downto 0 );
    timer_sec : in STD_LOGIC_VECTOR ( 47 downto 0 );
    resync_clk : in STD_LOGIC;
    resync_nanosec : out STD_LOGIC_VECTOR ( 31 downto 0 );
    resync_sec : out STD_LOGIC_VECTOR ( 47 downto 0 );
    resync_clk_locked : in STD_LOGIC
  );
  end component bd_efdb_timer_sync_tx_0;
  component bd_efdb_timer_sync_rx_0 is
  port (
    timer_clk : in STD_LOGIC;
    timer_nanosec : in STD_LOGIC_VECTOR ( 31 downto 0 );
    timer_sec : in STD_LOGIC_VECTOR ( 47 downto 0 );
    resync_clk : in STD_LOGIC;
    resync_nanosec : out STD_LOGIC_VECTOR ( 31 downto 0 );
    resync_sec : out STD_LOGIC_VECTOR ( 47 downto 0 );
    resync_clk_locked : in STD_LOGIC
  );
  end component bd_efdb_timer_sync_rx_0;
  component bd_efdb_prtad_driver_0 is
  port (
    dout : out STD_LOGIC_VECTOR ( 4 downto 0 )
  );
  end component bd_efdb_prtad_driver_0;
  component bd_efdb_dcm_locked_driver_0 is
  port (
    dout : out STD_LOGIC_VECTOR ( 0 to 0 )
  );
  end component bd_efdb_dcm_locked_driver_0;
  component bd_efdb_pma_pmd_type_driver_0 is
  port (
    dout : out STD_LOGIC_VECTOR ( 2 downto 0 )
  );
  end component bd_efdb_pma_pmd_type_driver_0;
  signal areset_1 : STD_LOGIC;
  signal areset_coreclk_1 : STD_LOGIC;
  signal coreclk_1 : STD_LOGIC;
  signal dclk_1 : STD_LOGIC;
  signal dcm_locked_driver_dout : STD_LOGIC_VECTOR ( 0 to 0 );
  signal gt_latclk_1 : STD_LOGIC;
  signal gtrxreset_1 : STD_LOGIC;
  signal gttxreset_1 : STD_LOGIC;
  signal pma_pmd_type_driver_dout : STD_LOGIC_VECTOR ( 2 downto 0 );
  signal prtad_driver_dout : STD_LOGIC_VECTOR ( 4 downto 0 );
  signal qpll0lock_1 : STD_LOGIC;
  signal qpll0outclk_1 : STD_LOGIC;
  signal qpll0outrefclk_1 : STD_LOGIC;
  signal reset_counter_done_1 : STD_LOGIC;
  signal rx_axis_aresetn_1 : STD_LOGIC;
  signal rxn_1 : STD_LOGIC;
  signal rxp_1 : STD_LOGIC;
  signal s_axi_1_ARADDR : STD_LOGIC_VECTOR ( 10 downto 0 );
  signal s_axi_1_ARREADY : STD_LOGIC;
  signal s_axi_1_ARVALID : STD_LOGIC;
  signal s_axi_1_AWADDR : STD_LOGIC_VECTOR ( 10 downto 0 );
  signal s_axi_1_AWREADY : STD_LOGIC;
  signal s_axi_1_AWVALID : STD_LOGIC;
  signal s_axi_1_BREADY : STD_LOGIC;
  signal s_axi_1_BRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal s_axi_1_BVALID : STD_LOGIC;
  signal s_axi_1_RDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal s_axi_1_RREADY : STD_LOGIC;
  signal s_axi_1_RRESP : STD_LOGIC_VECTOR ( 1 downto 0 );
  signal s_axi_1_RVALID : STD_LOGIC;
  signal s_axi_1_WDATA : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal s_axi_1_WREADY : STD_LOGIC;
  signal s_axi_1_WVALID : STD_LOGIC;
  signal s_axi_aclk_1 : STD_LOGIC;
  signal s_axi_aresetn_1 : STD_LOGIC;
  signal s_axis_pause_1_TDATA : STD_LOGIC_VECTOR ( 15 downto 0 );
  signal s_axis_pause_1_TVALID : STD_LOGIC;
  signal s_axis_tx_1_TDATA : STD_LOGIC_VECTOR ( 63 downto 0 );
  signal s_axis_tx_1_TKEEP : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal s_axis_tx_1_TLAST : STD_LOGIC;
  signal s_axis_tx_1_TREADY : STD_LOGIC;
  signal s_axis_tx_1_TUSER : STD_LOGIC_VECTOR ( 127 downto 0 );
  signal s_axis_tx_1_TVALID : STD_LOGIC;
  signal signal_detect_1 : STD_LOGIC;
  signal sim_speedup_control_1 : STD_LOGIC;
  signal systemtimer_clk_1 : STD_LOGIC;
  signal systemtimer_ns_field_1 : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal systemtimer_s_field_1 : STD_LOGIC_VECTOR ( 47 downto 0 );
  signal timer_sync_rx_resync_nanosec : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal timer_sync_rx_resync_sec : STD_LOGIC_VECTOR ( 47 downto 0 );
  signal timer_sync_tx_resync_nanosec : STD_LOGIC_VECTOR ( 31 downto 0 );
  signal timer_sync_tx_resync_sec : STD_LOGIC_VECTOR ( 47 downto 0 );
  signal tx_axis_aresetn_1 : STD_LOGIC;
  signal tx_fault_1 : STD_LOGIC;
  signal tx_ifg_delay_1 : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal txuserrdy_1 : STD_LOGIC;
  signal txusrclk2_1 : STD_LOGIC;
  signal txusrclk_1 : STD_LOGIC;
  signal xmac_m_axis_rx_TDATA : STD_LOGIC_VECTOR ( 63 downto 0 );
  signal xmac_m_axis_rx_TKEEP : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal xmac_m_axis_rx_TLAST : STD_LOGIC;
  signal xmac_m_axis_rx_TUSER : STD_LOGIC;
  signal xmac_m_axis_rx_TVALID : STD_LOGIC;
  signal xmac_m_axis_rx_ts_TDATA : STD_LOGIC_VECTOR ( 127 downto 0 );
  signal xmac_m_axis_rx_ts_TVALID : STD_LOGIC;
  signal xmac_m_axis_tx_ts_TDATA : STD_LOGIC_VECTOR ( 127 downto 0 );
  signal xmac_m_axis_tx_ts_TVALID : STD_LOGIC;
  signal xmac_mdio_xgmac_MDC : STD_LOGIC;
  signal xmac_mdio_xgmac_MDIO_I : STD_LOGIC;
  signal xmac_mdio_xgmac_MDIO_O : STD_LOGIC;
  signal xmac_rx_statistics_valid : STD_LOGIC;
  signal xmac_rx_statistics_vector : STD_LOGIC_VECTOR ( 29 downto 0 );
  signal xmac_tx_statistics_valid : STD_LOGIC;
  signal xmac_tx_statistics_vector : STD_LOGIC_VECTOR ( 25 downto 0 );
  signal xmac_xgmacint : STD_LOGIC;
  signal xmac_xgmii_xgmac_RXC : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal xmac_xgmii_xgmac_RXD : STD_LOGIC_VECTOR ( 63 downto 0 );
  signal xmac_xgmii_xgmac_TXC : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal xmac_xgmii_xgmac_TXD : STD_LOGIC_VECTOR ( 63 downto 0 );
  signal xpcs_core_status : STD_LOGIC_VECTOR ( 7 downto 0 );
  signal xpcs_core_to_gt_drp_DADDR : STD_LOGIC_VECTOR ( 15 downto 0 );
  signal xpcs_core_to_gt_drp_DEN : STD_LOGIC;
  signal xpcs_core_to_gt_drp_DI : STD_LOGIC_VECTOR ( 15 downto 0 );
  signal xpcs_core_to_gt_drp_DO : STD_LOGIC_VECTOR ( 15 downto 0 );
  signal xpcs_core_to_gt_drp_DRDY : STD_LOGIC;
  signal xpcs_core_to_gt_drp_DWE : STD_LOGIC;
  signal xpcs_drp_req : STD_LOGIC;
  signal xpcs_qpll0reset : STD_LOGIC;
  signal xpcs_reset_tx_bufg_gt : STD_LOGIC;
  signal xpcs_rx_resetdone : STD_LOGIC;
  signal xpcs_rxphy_ns_field : STD_LOGIC_VECTOR ( 35 downto 0 );
  signal xpcs_rxphy_s_field : STD_LOGIC_VECTOR ( 47 downto 0 );
  signal xpcs_rxrecclk_out : STD_LOGIC;
  signal xpcs_tx_disable : STD_LOGIC;
  signal xpcs_tx_resetdone : STD_LOGIC;
  signal xpcs_txn : STD_LOGIC;
  signal xpcs_txoutclk : STD_LOGIC;
  signal xpcs_txp : STD_LOGIC;
  signal xpcs_txphy_async_gb_latency : STD_LOGIC_VECTOR ( 15 downto 0 );
  signal NLW_xmac_mdio_tri_UNCONNECTED : STD_LOGIC;
  signal NLW_xpcs_mdio_tri_UNCONNECTED : STD_LOGIC;
begin
  areset_1 <= areset;
  areset_coreclk_1 <= areset_coreclk;
  coreclk_1 <= coreclk;
  dclk_1 <= dclk;
  gt_latclk_1 <= gt_latclk;
  gtrxreset_1 <= gtrxreset;
  gttxreset_1 <= gttxreset;
  m_axis_rx_tdata(63 downto 0) <= xmac_m_axis_rx_TDATA(63 downto 0);
  m_axis_rx_tkeep(7 downto 0) <= xmac_m_axis_rx_TKEEP(7 downto 0);
  m_axis_rx_tlast <= xmac_m_axis_rx_TLAST;
  m_axis_rx_ts_tdata(127 downto 0) <= xmac_m_axis_rx_ts_TDATA(127 downto 0);
  m_axis_rx_ts_tvalid <= xmac_m_axis_rx_ts_TVALID;
  m_axis_rx_tuser <= xmac_m_axis_rx_TUSER;
  m_axis_rx_tvalid <= xmac_m_axis_rx_TVALID;
  m_axis_tx_ts_tdata(127 downto 0) <= xmac_m_axis_tx_ts_TDATA(127 downto 0);
  m_axis_tx_ts_tvalid <= xmac_m_axis_tx_ts_TVALID;
  pcspma_status(7 downto 0) <= xpcs_core_status(7 downto 0);
  qpll0lock_1 <= qpll0lock;
  qpll0outclk_1 <= qpll0outclk;
  qpll0outrefclk_1 <= qpll0outrefclk;
  qpll0reset <= xpcs_qpll0reset;
  reset_counter_done_1 <= reset_counter_done;
  reset_tx_bufg_gt <= xpcs_reset_tx_bufg_gt;
  rx_axis_aresetn_1 <= rx_axis_aresetn;
  rx_resetdone <= xpcs_rx_resetdone;
  rx_statistics_valid <= xmac_rx_statistics_valid;
  rx_statistics_vector(29 downto 0) <= xmac_rx_statistics_vector(29 downto 0);
  rxn_1 <= rxn;
  rxp_1 <= rxp;
  rxrecclk_out <= xpcs_rxrecclk_out;
  s_axi_1_ARADDR(10 downto 0) <= s_axi_araddr(10 downto 0);
  s_axi_1_ARVALID <= s_axi_arvalid;
  s_axi_1_AWADDR(10 downto 0) <= s_axi_awaddr(10 downto 0);
  s_axi_1_AWVALID <= s_axi_awvalid;
  s_axi_1_BREADY <= s_axi_bready;
  s_axi_1_RREADY <= s_axi_rready;
  s_axi_1_WDATA(31 downto 0) <= s_axi_wdata(31 downto 0);
  s_axi_1_WVALID <= s_axi_wvalid;
  s_axi_aclk_1 <= s_axi_aclk;
  s_axi_aresetn_1 <= s_axi_aresetn;
  s_axi_arready <= s_axi_1_ARREADY;
  s_axi_awready <= s_axi_1_AWREADY;
  s_axi_bresp(1 downto 0) <= s_axi_1_BRESP(1 downto 0);
  s_axi_bvalid <= s_axi_1_BVALID;
  s_axi_rdata(31 downto 0) <= s_axi_1_RDATA(31 downto 0);
  s_axi_rresp(1 downto 0) <= s_axi_1_RRESP(1 downto 0);
  s_axi_rvalid <= s_axi_1_RVALID;
  s_axi_wready <= s_axi_1_WREADY;
  s_axis_pause_1_TDATA(15 downto 0) <= s_axis_pause_tdata(15 downto 0);
  s_axis_pause_1_TVALID <= s_axis_pause_tvalid;
  s_axis_tx_1_TDATA(63 downto 0) <= s_axis_tx_tdata(63 downto 0);
  s_axis_tx_1_TKEEP(7 downto 0) <= s_axis_tx_tkeep(7 downto 0);
  s_axis_tx_1_TLAST <= s_axis_tx_tlast;
  s_axis_tx_1_TUSER(127 downto 0) <= s_axis_tx_tuser(127 downto 0);
  s_axis_tx_1_TVALID <= s_axis_tx_tvalid;
  s_axis_tx_tready <= s_axis_tx_1_TREADY;
  signal_detect_1 <= signal_detect;
  sim_speedup_control_1 <= sim_speedup_control;
  systemtimer_clk_1 <= systemtimer_clk;
  systemtimer_ns_field_1(31 downto 0) <= systemtimer_ns_field(31 downto 0);
  systemtimer_s_field_1(47 downto 0) <= systemtimer_s_field(47 downto 0);
  tx_axis_aresetn_1 <= tx_axis_aresetn;
  tx_disable <= xpcs_tx_disable;
  tx_fault_1 <= tx_fault;
  tx_ifg_delay_1(7 downto 0) <= tx_ifg_delay(7 downto 0);
  tx_resetdone <= xpcs_tx_resetdone;
  tx_statistics_valid <= xmac_tx_statistics_valid;
  tx_statistics_vector(25 downto 0) <= xmac_tx_statistics_vector(25 downto 0);
  txn <= xpcs_txn;
  txoutclk <= xpcs_txoutclk;
  txp <= xpcs_txp;
  txuserrdy_1 <= txuserrdy;
  txusrclk2_1 <= txusrclk2;
  txusrclk_1 <= txusrclk;
  xgmacint <= xmac_xgmacint;
dcm_locked_driver: component bd_efdb_dcm_locked_driver_0
     port map (
      dout(0) => dcm_locked_driver_dout(0)
    );
pma_pmd_type_driver: component bd_efdb_pma_pmd_type_driver_0
     port map (
      dout(2 downto 0) => pma_pmd_type_driver_dout(2 downto 0)
    );
prtad_driver: component bd_efdb_prtad_driver_0
     port map (
      dout(4 downto 0) => prtad_driver_dout(4 downto 0)
    );
timer_sync_rx: component bd_efdb_timer_sync_rx_0
     port map (
      resync_clk => xpcs_rxrecclk_out,
      resync_clk_locked => dcm_locked_driver_dout(0),
      resync_nanosec(31 downto 0) => timer_sync_rx_resync_nanosec(31 downto 0),
      resync_sec(47 downto 0) => timer_sync_rx_resync_sec(47 downto 0),
      timer_clk => systemtimer_clk_1,
      timer_nanosec(31 downto 0) => systemtimer_ns_field_1(31 downto 0),
      timer_sec(47 downto 0) => systemtimer_s_field_1(47 downto 0)
    );
timer_sync_tx: component bd_efdb_timer_sync_tx_0
     port map (
      resync_clk => txusrclk2_1,
      resync_clk_locked => dcm_locked_driver_dout(0),
      resync_nanosec(31 downto 0) => timer_sync_tx_resync_nanosec(31 downto 0),
      resync_sec(47 downto 0) => timer_sync_tx_resync_sec(47 downto 0),
      timer_clk => systemtimer_clk_1,
      timer_nanosec(31 downto 0) => systemtimer_ns_field_1(31 downto 0),
      timer_sec(47 downto 0) => systemtimer_s_field_1(47 downto 0)
    );
xmac: component bd_efdb_xmac_0
     port map (
      mdc => xmac_mdio_xgmac_MDC,
      mdio_in => xmac_mdio_xgmac_MDIO_I,
      mdio_out => xmac_mdio_xgmac_MDIO_O,
      mdio_tri => NLW_xmac_mdio_tri_UNCONNECTED,
      pause_req => s_axis_pause_1_TVALID,
      pause_val(15 downto 0) => s_axis_pause_1_TDATA(15 downto 0),
      reset => areset_1,
      rx_axis_aresetn => rx_axis_aresetn_1,
      rx_axis_tdata(63 downto 0) => xmac_m_axis_rx_TDATA(63 downto 0),
      rx_axis_tkeep(7 downto 0) => xmac_m_axis_rx_TKEEP(7 downto 0),
      rx_axis_tlast => xmac_m_axis_rx_TLAST,
      rx_axis_tuser => xmac_m_axis_rx_TUSER,
      rx_axis_tvalid => xmac_m_axis_rx_TVALID,
      rx_clk0 => txusrclk2_1,
      rx_dcm_locked => dcm_locked_driver_dout(0),
      rx_statistics_valid => xmac_rx_statistics_valid,
      rx_statistics_vector(29 downto 0) => xmac_rx_statistics_vector(29 downto 0),
      rx_ts_axis_tdata(127 downto 0) => xmac_m_axis_rx_ts_TDATA(127 downto 0),
      rx_ts_axis_tvalid => xmac_m_axis_rx_ts_TVALID,
      rxphy_ns_field(35 downto 0) => xpcs_rxphy_ns_field(35 downto 0),
      rxphy_s_field(47 downto 0) => xpcs_rxphy_s_field(47 downto 0),
      rxphy_ts_align => '0',
      s_axi_aclk => s_axi_aclk_1,
      s_axi_araddr(10 downto 0) => s_axi_1_ARADDR(10 downto 0),
      s_axi_aresetn => s_axi_aresetn_1,
      s_axi_arready => s_axi_1_ARREADY,
      s_axi_arvalid => s_axi_1_ARVALID,
      s_axi_awaddr(10 downto 0) => s_axi_1_AWADDR(10 downto 0),
      s_axi_awready => s_axi_1_AWREADY,
      s_axi_awvalid => s_axi_1_AWVALID,
      s_axi_bready => s_axi_1_BREADY,
      s_axi_bresp(1 downto 0) => s_axi_1_BRESP(1 downto 0),
      s_axi_bvalid => s_axi_1_BVALID,
      s_axi_rdata(31 downto 0) => s_axi_1_RDATA(31 downto 0),
      s_axi_rready => s_axi_1_RREADY,
      s_axi_rresp(1 downto 0) => s_axi_1_RRESP(1 downto 0),
      s_axi_rvalid => s_axi_1_RVALID,
      s_axi_wdata(31 downto 0) => s_axi_1_WDATA(31 downto 0),
      s_axi_wready => s_axi_1_WREADY,
      s_axi_wvalid => s_axi_1_WVALID,
      systemtimer_ns_field(31 downto 0) => timer_sync_tx_resync_nanosec(31 downto 0),
      systemtimer_s_field(47 downto 0) => timer_sync_tx_resync_sec(47 downto 0),
      tx_axis_aresetn => tx_axis_aresetn_1,
      tx_axis_tdata(63 downto 0) => s_axis_tx_1_TDATA(63 downto 0),
      tx_axis_tkeep(7 downto 0) => s_axis_tx_1_TKEEP(7 downto 0),
      tx_axis_tlast => s_axis_tx_1_TLAST,
      tx_axis_tready => s_axis_tx_1_TREADY,
      tx_axis_tuser(127 downto 0) => s_axis_tx_1_TUSER(127 downto 0),
      tx_axis_tvalid => s_axis_tx_1_TVALID,
      tx_clk0 => txusrclk2_1,
      tx_dcm_locked => dcm_locked_driver_dout(0),
      tx_ifg_delay(7 downto 0) => tx_ifg_delay_1(7 downto 0),
      tx_statistics_valid => xmac_tx_statistics_valid,
      tx_statistics_vector(25 downto 0) => xmac_tx_statistics_vector(25 downto 0),
      tx_ts_axis_tdata(127 downto 0) => xmac_m_axis_tx_ts_TDATA(127 downto 0),
      tx_ts_axis_tvalid => xmac_m_axis_tx_ts_TVALID,
      txphy_async_gb_latency(15 downto 0) => xpcs_txphy_async_gb_latency(15 downto 0),
      xgmacint => xmac_xgmacint,
      xgmii_rxc(7 downto 0) => xmac_xgmii_xgmac_RXC(7 downto 0),
      xgmii_rxd(63 downto 0) => xmac_xgmii_xgmac_RXD(63 downto 0),
      xgmii_txc(7 downto 0) => xmac_xgmii_xgmac_TXC(7 downto 0),
      xgmii_txd(63 downto 0) => xmac_xgmii_xgmac_TXD(63 downto 0)
    );
xpcs: component bd_efdb_xpcs_0
     port map (
      areset => areset_1,
      areset_coreclk => areset_coreclk_1,
      core_status(7 downto 0) => xpcs_core_status(7 downto 0),
      core_to_gt_drpaddr(15 downto 0) => xpcs_core_to_gt_drp_DADDR(15 downto 0),
      core_to_gt_drpdi(15 downto 0) => xpcs_core_to_gt_drp_DI(15 downto 0),
      core_to_gt_drpdo(15 downto 0) => xpcs_core_to_gt_drp_DO(15 downto 0),
      core_to_gt_drpen => xpcs_core_to_gt_drp_DEN,
      core_to_gt_drprdy => xpcs_core_to_gt_drp_DRDY,
      core_to_gt_drpwe => xpcs_core_to_gt_drp_DWE,
      coreclk => coreclk_1,
      dclk => dclk_1,
      drp_gnt => xpcs_drp_req,
      drp_req => xpcs_drp_req,
      gt_drpaddr(15 downto 0) => xpcs_core_to_gt_drp_DADDR(15 downto 0),
      gt_drpdi(15 downto 0) => xpcs_core_to_gt_drp_DI(15 downto 0),
      gt_drpdo(15 downto 0) => xpcs_core_to_gt_drp_DO(15 downto 0),
      gt_drpen => xpcs_core_to_gt_drp_DEN,
      gt_drprdy => xpcs_core_to_gt_drp_DRDY,
      gt_drpwe => xpcs_core_to_gt_drp_DWE,
      gt_latclk => gt_latclk_1,
      gtrxreset => gtrxreset_1,
      gttxreset => gttxreset_1,
      mdc => xmac_mdio_xgmac_MDC,
      mdio_in => xmac_mdio_xgmac_MDIO_O,
      mdio_out => xmac_mdio_xgmac_MDIO_I,
      mdio_tri => NLW_xpcs_mdio_tri_UNCONNECTED,
      pma_pmd_type(2 downto 0) => pma_pmd_type_driver_dout(2 downto 0),
      prtad(4 downto 0) => prtad_driver_dout(4 downto 0),
      qpll0lock => qpll0lock_1,
      qpll0outclk => qpll0outclk_1,
      qpll0outrefclk => qpll0outrefclk_1,
      qpll0reset => xpcs_qpll0reset,
      reset_counter_done => reset_counter_done_1,
      reset_tx_bufg_gt => xpcs_reset_tx_bufg_gt,
      rx_resetdone => xpcs_rx_resetdone,
      rxn => rxn_1,
      rxp => rxp_1,
      rxphy_ns_field(35 downto 0) => xpcs_rxphy_ns_field(35 downto 0),
      rxphy_s_field(47 downto 0) => xpcs_rxphy_s_field(47 downto 0),
      rxrecclk_out => xpcs_rxrecclk_out,
      signal_detect => signal_detect_1,
      sim_speedup_control => sim_speedup_control_1,
      systemtimer_ns_field(31 downto 0) => timer_sync_rx_resync_nanosec(31 downto 0),
      systemtimer_s_field(47 downto 0) => timer_sync_rx_resync_sec(47 downto 0),
      tx_disable => xpcs_tx_disable,
      tx_fault => tx_fault_1,
      tx_resetdone => xpcs_tx_resetdone,
      txn => xpcs_txn,
      txoutclk => xpcs_txoutclk,
      txp => xpcs_txp,
      txphy_async_gb_latency(15 downto 0) => xpcs_txphy_async_gb_latency(15 downto 0),
      txuserrdy => txuserrdy_1,
      txusrclk => txusrclk_1,
      txusrclk2 => txusrclk2_1,
      xgmii_rxc(7 downto 0) => xmac_xgmii_xgmac_RXC(7 downto 0),
      xgmii_rxd(63 downto 0) => xmac_xgmii_xgmac_RXD(63 downto 0),
      xgmii_txc(7 downto 0) => xmac_xgmii_xgmac_TXC(7 downto 0),
      xgmii_txd(63 downto 0) => xmac_xgmii_xgmac_TXD(63 downto 0)
    );
end STRUCTURE;
