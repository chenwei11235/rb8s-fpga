-- (c) Copyright 1995-2018 Xilinx, Inc. All rights reserved.
-- 
-- This file contains confidential and proprietary information
-- of Xilinx, Inc. and is protected under U.S. and
-- international copyright and other intellectual property
-- laws.
-- 
-- DISCLAIMER
-- This disclaimer is not a license and does not grant any
-- rights to the materials distributed herewith. Except as
-- otherwise provided in a valid license issued to you by
-- Xilinx, and to the maximum extent permitted by applicable
-- law: (1) THESE MATERIALS ARE MADE AVAILABLE "AS IS" AND
-- WITH ALL FAULTS, AND XILINX HEREBY DISCLAIMS ALL WARRANTIES
-- AND CONDITIONS, EXPRESS, IMPLIED, OR STATUTORY, INCLUDING
-- BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY, NON-
-- INFRINGEMENT, OR FITNESS FOR ANY PARTICULAR PURPOSE; and
-- (2) Xilinx shall not be liable (whether in contract or tort,
-- including negligence, or under any other theory of
-- liability) for any loss or damage of any kind or nature
-- related to, arising under or in connection with these
-- materials, including for any direct, or any indirect,
-- special, incidental, or consequential loss or damage
-- (including loss of data, profits, goodwill, or any type of
-- loss or damage suffered as a result of any action brought
-- by a third party) even if such damage or loss was
-- reasonably foreseeable or Xilinx had been advised of the
-- possibility of the same.
-- 
-- CRITICAL APPLICATIONS
-- Xilinx products are not designed or intended to be fail-
-- safe, or for use in any application requiring fail-safe
-- performance, such as life-support or safety devices or
-- systems, Class III medical devices, nuclear facilities,
-- applications related to the deployment of airbags, or any
-- other applications that could lead to death, personal
-- injury, or severe property or environmental damage
-- (individually and collectively, "Critical
-- Applications"). Customer assumes the sole risk and
-- liability of any use of Xilinx products in Critical
-- Applications, subject only to applicable laws and
-- regulations governing limitations on product liability.
-- 
-- THIS COPYRIGHT NOTICE AND DISCLAIMER MUST BE RETAINED AS
-- PART OF THIS FILE AT ALL TIMES.
-- 
-- DO NOT MODIFY THIS FILE.

-- IP VLNV: xilinx.com:ip:axi_10g_ethernet:3.1
-- IP Revision: 3

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY axi_10g_ethernet_0 IS
  PORT (
    tx_axis_aresetn : IN STD_LOGIC;
    rx_axis_aresetn : IN STD_LOGIC;
    tx_ifg_delay : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
    dclk : IN STD_LOGIC;
    txp : OUT STD_LOGIC;
    txn : OUT STD_LOGIC;
    rxp : IN STD_LOGIC;
    rxn : IN STD_LOGIC;
    signal_detect : IN STD_LOGIC;
    tx_fault : IN STD_LOGIC;
    tx_disable : OUT STD_LOGIC;
    pcspma_status : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
    sim_speedup_control : IN STD_LOGIC;
    rxrecclk_out : OUT STD_LOGIC;
    s_axi_aclk : IN STD_LOGIC;
    s_axi_aresetn : IN STD_LOGIC;
    xgmacint : OUT STD_LOGIC;
    areset_coreclk : IN STD_LOGIC;
    txusrclk : IN STD_LOGIC;
    txusrclk2 : IN STD_LOGIC;
    txoutclk : OUT STD_LOGIC;
    txuserrdy : IN STD_LOGIC;
    tx_resetdone : OUT STD_LOGIC;
    rx_resetdone : OUT STD_LOGIC;
    coreclk : IN STD_LOGIC;
    areset : IN STD_LOGIC;
    gttxreset : IN STD_LOGIC;
    gtrxreset : IN STD_LOGIC;
    qpll0lock : IN STD_LOGIC;
    qpll0outclk : IN STD_LOGIC;
    qpll0outrefclk : IN STD_LOGIC;
    qpll0reset : OUT STD_LOGIC;
    reset_counter_done : IN STD_LOGIC;
    reset_tx_bufg_gt : OUT STD_LOGIC;
    systemtimer_clk : IN STD_LOGIC;
    systemtimer_s_field : IN STD_LOGIC_VECTOR(47 DOWNTO 0);
    systemtimer_ns_field : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    gt_latclk : IN STD_LOGIC;
    s_axi_araddr : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
    s_axi_arready : OUT STD_LOGIC;
    s_axi_arvalid : IN STD_LOGIC;
    s_axi_awaddr : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
    s_axi_awready : OUT STD_LOGIC;
    s_axi_awvalid : IN STD_LOGIC;
    s_axi_bready : IN STD_LOGIC;
    s_axi_bresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
    s_axi_bvalid : OUT STD_LOGIC;
    s_axi_rdata : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
    s_axi_rready : IN STD_LOGIC;
    s_axi_rresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
    s_axi_rvalid : OUT STD_LOGIC;
    s_axi_wdata : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    s_axi_wready : OUT STD_LOGIC;
    s_axi_wvalid : IN STD_LOGIC;
    s_axis_tx_tdata : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
    s_axis_tx_tkeep : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
    s_axis_tx_tlast : IN STD_LOGIC;
    s_axis_tx_tready : OUT STD_LOGIC;
    s_axis_tx_tuser : IN STD_LOGIC_VECTOR(127 DOWNTO 0);
    s_axis_tx_tvalid : IN STD_LOGIC;
    s_axis_pause_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
    s_axis_pause_tvalid : IN STD_LOGIC;
    m_axis_rx_tdata : OUT STD_LOGIC_VECTOR(63 DOWNTO 0);
    m_axis_rx_tkeep : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
    m_axis_rx_tlast : OUT STD_LOGIC;
    m_axis_rx_tuser : OUT STD_LOGIC;
    m_axis_rx_tvalid : OUT STD_LOGIC;
    m_axis_tx_ts_tdata : OUT STD_LOGIC_VECTOR(127 DOWNTO 0);
    m_axis_tx_ts_tvalid : OUT STD_LOGIC;
    m_axis_rx_ts_tdata : OUT STD_LOGIC_VECTOR(127 DOWNTO 0);
    m_axis_rx_ts_tvalid : OUT STD_LOGIC;
    tx_statistics_valid : OUT STD_LOGIC;
    tx_statistics_vector : OUT STD_LOGIC_VECTOR(25 DOWNTO 0);
    rx_statistics_valid : OUT STD_LOGIC;
    rx_statistics_vector : OUT STD_LOGIC_VECTOR(29 DOWNTO 0)
  );
END axi_10g_ethernet_0;

ARCHITECTURE axi_10g_ethernet_0_arch OF axi_10g_ethernet_0 IS
  ATTRIBUTE DowngradeIPIdentifiedWarnings : STRING;
  ATTRIBUTE DowngradeIPIdentifiedWarnings OF axi_10g_ethernet_0_arch: ARCHITECTURE IS "yes";
  COMPONENT bd_efdb IS
    PORT (
      tx_axis_aresetn : IN STD_LOGIC;
      rx_axis_aresetn : IN STD_LOGIC;
      tx_ifg_delay : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
      dclk : IN STD_LOGIC;
      txp : OUT STD_LOGIC;
      txn : OUT STD_LOGIC;
      rxp : IN STD_LOGIC;
      rxn : IN STD_LOGIC;
      signal_detect : IN STD_LOGIC;
      tx_fault : IN STD_LOGIC;
      tx_disable : OUT STD_LOGIC;
      pcspma_status : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
      sim_speedup_control : IN STD_LOGIC;
      rxrecclk_out : OUT STD_LOGIC;
      s_axi_aclk : IN STD_LOGIC;
      s_axi_aresetn : IN STD_LOGIC;
      xgmacint : OUT STD_LOGIC;
      areset_coreclk : IN STD_LOGIC;
      txusrclk : IN STD_LOGIC;
      txusrclk2 : IN STD_LOGIC;
      txoutclk : OUT STD_LOGIC;
      txuserrdy : IN STD_LOGIC;
      tx_resetdone : OUT STD_LOGIC;
      rx_resetdone : OUT STD_LOGIC;
      coreclk : IN STD_LOGIC;
      areset : IN STD_LOGIC;
      gttxreset : IN STD_LOGIC;
      gtrxreset : IN STD_LOGIC;
      qpll0lock : IN STD_LOGIC;
      qpll0outclk : IN STD_LOGIC;
      qpll0outrefclk : IN STD_LOGIC;
      qpll0reset : OUT STD_LOGIC;
      reset_counter_done : IN STD_LOGIC;
      reset_tx_bufg_gt : OUT STD_LOGIC;
      systemtimer_clk : IN STD_LOGIC;
      systemtimer_s_field : IN STD_LOGIC_VECTOR(47 DOWNTO 0);
      systemtimer_ns_field : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
      gt_latclk : IN STD_LOGIC;
      s_axi_araddr : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
      s_axi_arready : OUT STD_LOGIC;
      s_axi_arvalid : IN STD_LOGIC;
      s_axi_awaddr : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
      s_axi_awready : OUT STD_LOGIC;
      s_axi_awvalid : IN STD_LOGIC;
      s_axi_bready : IN STD_LOGIC;
      s_axi_bresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
      s_axi_bvalid : OUT STD_LOGIC;
      s_axi_rdata : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
      s_axi_rready : IN STD_LOGIC;
      s_axi_rresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
      s_axi_rvalid : OUT STD_LOGIC;
      s_axi_wdata : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
      s_axi_wready : OUT STD_LOGIC;
      s_axi_wvalid : IN STD_LOGIC;
      s_axis_tx_tdata : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
      s_axis_tx_tkeep : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
      s_axis_tx_tlast : IN STD_LOGIC;
      s_axis_tx_tready : OUT STD_LOGIC;
      s_axis_tx_tuser : IN STD_LOGIC_VECTOR(127 DOWNTO 0);
      s_axis_tx_tvalid : IN STD_LOGIC;
      s_axis_pause_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
      s_axis_pause_tvalid : IN STD_LOGIC;
      m_axis_rx_tdata : OUT STD_LOGIC_VECTOR(63 DOWNTO 0);
      m_axis_rx_tkeep : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
      m_axis_rx_tlast : OUT STD_LOGIC;
      m_axis_rx_tuser : OUT STD_LOGIC;
      m_axis_rx_tvalid : OUT STD_LOGIC;
      m_axis_tx_ts_tdata : OUT STD_LOGIC_VECTOR(127 DOWNTO 0);
      m_axis_tx_ts_tvalid : OUT STD_LOGIC;
      m_axis_rx_ts_tdata : OUT STD_LOGIC_VECTOR(127 DOWNTO 0);
      m_axis_rx_ts_tvalid : OUT STD_LOGIC;
      tx_statistics_valid : OUT STD_LOGIC;
      tx_statistics_vector : OUT STD_LOGIC_VECTOR(25 DOWNTO 0);
      rx_statistics_valid : OUT STD_LOGIC;
      rx_statistics_vector : OUT STD_LOGIC_VECTOR(29 DOWNTO 0)
    );
  END COMPONENT bd_efdb;
  ATTRIBUTE X_CORE_INFO : STRING;
  ATTRIBUTE X_CORE_INFO OF axi_10g_ethernet_0_arch: ARCHITECTURE IS "bd_efdb,Vivado 2016.4";
  ATTRIBUTE CHECK_LICENSE_TYPE : STRING;
  ATTRIBUTE CHECK_LICENSE_TYPE OF axi_10g_ethernet_0_arch : ARCHITECTURE IS "axi_10g_ethernet_0,bd_efdb,{ten_gig_eth_mac=bought,ten_gig_eth_pcs_pma_basekr=design_linking}";
  ATTRIBUTE CORE_GENERATION_INFO : STRING;
  ATTRIBUTE CORE_GENERATION_INFO OF axi_10g_ethernet_0_arch: ARCHITECTURE IS "axi_10g_ethernet_0,bd_efdb,{x_ipProduct=Vivado 2016.4,x_ipVendor=xilinx.com,x_ipLibrary=ip,x_ipName=axi_10g_ethernet,x_ipVersion=3.1,x_ipCoreRevision=3,x_ipLanguage=VHDL,x_ipSimLanguage=MIXED,x_ipLicense=ten_gig_eth_mac@2016.04(bought),x_ipLicense=ten_gig_eth_pcs_pma_basekr@2015.04(design_linking),Component_Name=axi_10g_ethernet_0,Management_Interface=true,Management_Frequency=50.00,base_kr=BASE-R,MAC_and_BASER_32=64bit,speed10_25=10Gig,no_ebuff=false,vu_gt_type=GTH,autonegotiation=false,fec=fal" & 
"se,IEEE_1588=2-Step,TIMER_CLK_PERIOD=5000,Timer_Format=Time_of_day,Statistics_Gathering=true,TransceiverControl=false,DRP=false,DClkRate=50.00,SupportLevel=0,Enable_Priority_Flow_Control=false,Locations=X0Y10,RefClkRate=156.25,RefClk=clk0}";
  ATTRIBUTE X_INTERFACE_INFO : STRING;
  ATTRIBUTE X_INTERFACE_INFO OF tx_axis_aresetn: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.tx_axis_aresetn RST";
  ATTRIBUTE X_INTERFACE_INFO OF rx_axis_aresetn: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.rx_axis_aresetn RST";
  ATTRIBUTE X_INTERFACE_INFO OF dclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.dclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF rxrecclk_out: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.rxrecclk_out CLK";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_aclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.s_axi_aclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_aresetn: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.s_axi_aresetn RST";
  ATTRIBUTE X_INTERFACE_INFO OF xgmacint: SIGNAL IS "xilinx.com:signal:interrupt:1.0 INTR.xgmacint INTERRUPT";
  ATTRIBUTE X_INTERFACE_INFO OF areset_coreclk: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.areset_coreclk RST";
  ATTRIBUTE X_INTERFACE_INFO OF txusrclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.txusrclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF txusrclk2: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.txusrclk2 CLK";
  ATTRIBUTE X_INTERFACE_INFO OF txoutclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.txoutclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF coreclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.coreclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF areset: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.areset RST";
  ATTRIBUTE X_INTERFACE_INFO OF gttxreset: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.gttxreset RST";
  ATTRIBUTE X_INTERFACE_INFO OF gtrxreset: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.gtrxreset RST";
  ATTRIBUTE X_INTERFACE_INFO OF qpll0outclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.qpll0outclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF qpll0outrefclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.qpll0outrefclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF reset_tx_bufg_gt: SIGNAL IS "xilinx.com:signal:reset:1.0 RST.reset_tx_bufg_gt RST";
  ATTRIBUTE X_INTERFACE_INFO OF systemtimer_clk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.systemtimer_clk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF gt_latclk: SIGNAL IS "xilinx.com:signal:clock:1.0 CLK.gt_latclk CLK";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_araddr: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi ARADDR";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_arready: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi ARREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_arvalid: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi ARVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_awaddr: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi AWADDR";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_awready: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi AWREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_awvalid: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi AWVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_bready: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi BREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_bresp: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi BRESP";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_bvalid: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi BVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_rdata: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi RDATA";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_rready: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi RREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_rresp: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi RRESP";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_rvalid: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi RVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_wdata: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi WDATA";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_wready: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi WREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axi_wvalid: SIGNAL IS "xilinx.com:interface:aximm:1.0 s_axi WVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tdata: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TDATA";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tkeep: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TKEEP";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tlast: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TLAST";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tready: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TREADY";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tuser: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TUSER";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_tx_tvalid: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_tx TVALID";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_pause_tdata: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_pause TDATA";
  ATTRIBUTE X_INTERFACE_INFO OF s_axis_pause_tvalid: SIGNAL IS "xilinx.com:interface:axis:1.0 s_axis_pause TVALID";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_tdata: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx TDATA";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_tkeep: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx TKEEP";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_tlast: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx TLAST";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_tuser: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx TUSER";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_tvalid: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx TVALID";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_tx_ts_tdata: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_tx_ts TDATA";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_tx_ts_tvalid: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_tx_ts TVALID";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_ts_tdata: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx_ts TDATA";
  ATTRIBUTE X_INTERFACE_INFO OF m_axis_rx_ts_tvalid: SIGNAL IS "xilinx.com:interface:axis:1.0 m_axis_rx_ts TVALID";
  ATTRIBUTE X_INTERFACE_INFO OF tx_statistics_valid: SIGNAL IS "xilinx.com:display_ten_gig_eth_mac:statistics:2.0 tx_statistics valid";
  ATTRIBUTE X_INTERFACE_INFO OF tx_statistics_vector: SIGNAL IS "xilinx.com:display_ten_gig_eth_mac:statistics:2.0 tx_statistics vector";
  ATTRIBUTE X_INTERFACE_INFO OF rx_statistics_valid: SIGNAL IS "xilinx.com:display_ten_gig_eth_mac:statistics:2.0 rx_statistics valid";
  ATTRIBUTE X_INTERFACE_INFO OF rx_statistics_vector: SIGNAL IS "xilinx.com:display_ten_gig_eth_mac:statistics:2.0 rx_statistics vector";
BEGIN
  U0 : bd_efdb
    PORT MAP (
      tx_axis_aresetn => tx_axis_aresetn,
      rx_axis_aresetn => rx_axis_aresetn,
      tx_ifg_delay => tx_ifg_delay,
      dclk => dclk,
      txp => txp,
      txn => txn,
      rxp => rxp,
      rxn => rxn,
      signal_detect => signal_detect,
      tx_fault => tx_fault,
      tx_disable => tx_disable,
      pcspma_status => pcspma_status,
      sim_speedup_control => sim_speedup_control,
      rxrecclk_out => rxrecclk_out,
      s_axi_aclk => s_axi_aclk,
      s_axi_aresetn => s_axi_aresetn,
      xgmacint => xgmacint,
      areset_coreclk => areset_coreclk,
      txusrclk => txusrclk,
      txusrclk2 => txusrclk2,
      txoutclk => txoutclk,
      txuserrdy => txuserrdy,
      tx_resetdone => tx_resetdone,
      rx_resetdone => rx_resetdone,
      coreclk => coreclk,
      areset => areset,
      gttxreset => gttxreset,
      gtrxreset => gtrxreset,
      qpll0lock => qpll0lock,
      qpll0outclk => qpll0outclk,
      qpll0outrefclk => qpll0outrefclk,
      qpll0reset => qpll0reset,
      reset_counter_done => reset_counter_done,
      reset_tx_bufg_gt => reset_tx_bufg_gt,
      systemtimer_clk => systemtimer_clk,
      systemtimer_s_field => systemtimer_s_field,
      systemtimer_ns_field => systemtimer_ns_field,
      gt_latclk => gt_latclk,
      s_axi_araddr => s_axi_araddr,
      s_axi_arready => s_axi_arready,
      s_axi_arvalid => s_axi_arvalid,
      s_axi_awaddr => s_axi_awaddr,
      s_axi_awready => s_axi_awready,
      s_axi_awvalid => s_axi_awvalid,
      s_axi_bready => s_axi_bready,
      s_axi_bresp => s_axi_bresp,
      s_axi_bvalid => s_axi_bvalid,
      s_axi_rdata => s_axi_rdata,
      s_axi_rready => s_axi_rready,
      s_axi_rresp => s_axi_rresp,
      s_axi_rvalid => s_axi_rvalid,
      s_axi_wdata => s_axi_wdata,
      s_axi_wready => s_axi_wready,
      s_axi_wvalid => s_axi_wvalid,
      s_axis_tx_tdata => s_axis_tx_tdata,
      s_axis_tx_tkeep => s_axis_tx_tkeep,
      s_axis_tx_tlast => s_axis_tx_tlast,
      s_axis_tx_tready => s_axis_tx_tready,
      s_axis_tx_tuser => s_axis_tx_tuser,
      s_axis_tx_tvalid => s_axis_tx_tvalid,
      s_axis_pause_tdata => s_axis_pause_tdata,
      s_axis_pause_tvalid => s_axis_pause_tvalid,
      m_axis_rx_tdata => m_axis_rx_tdata,
      m_axis_rx_tkeep => m_axis_rx_tkeep,
      m_axis_rx_tlast => m_axis_rx_tlast,
      m_axis_rx_tuser => m_axis_rx_tuser,
      m_axis_rx_tvalid => m_axis_rx_tvalid,
      m_axis_tx_ts_tdata => m_axis_tx_ts_tdata,
      m_axis_tx_ts_tvalid => m_axis_tx_ts_tvalid,
      m_axis_rx_ts_tdata => m_axis_rx_ts_tdata,
      m_axis_rx_ts_tvalid => m_axis_rx_ts_tvalid,
      tx_statistics_valid => tx_statistics_valid,
      tx_statistics_vector => tx_statistics_vector,
      rx_statistics_valid => rx_statistics_valid,
      rx_statistics_vector => rx_statistics_vector
    );
END axi_10g_ethernet_0_arch;
