
--*******************************************************************************************************************
--  Description:
--
--      Note: SFP1 must be enabled when using SFP2
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/26  ZK          First draft
--  1.2     2018/06/29  ZK          Add gSD_BUS_20b
--  1.3     2018/06/29  ligx        update LAN_Proc module
--  1.4     2018/07/02  ZK          Connect registers between MC
--  1.5     2018/07/03  ligx        update member signal name of iLAN_PARA_IN 
--                                  Connect registers remote_tx_ip_addr
--  1.6     2018/07/11  ligx        Corrected remote_tx_ip_addr connect
--                                  Connect mc_pkt_para_in.local_rx_ip_addr and mc_pkt_para_in.remote_rx_ip_addr 
--  1.7     2018/07/27  ligx        route sfp_rx_vid_eth_cfg.eth_header.mac_dst between multicast and unicast
--                                  Connect register tx_stream_enable
--  1.8     2019/02/22  ZK          Support auto scan mechanism
--                                  Support status for stream active
--  1.9     2019/06/15  ZK          Support PIT detection
--  1.10    2019/08/07  ZK          Support ST2110-20/30
--  1.11    2019/08/09  ZK          Add ports for ST2110 A/V measurement
--  1.12    2019/09/30  ligx		Split iRTP_TS_VID over two independent port iRTP_TS_VID_2022 and iRTP_TS_VID_2110
--  1.13    2019/11/07  ligx        Support ETH RX buffered
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.smpte_4k_pkg.all;
use work.eth_packet_pkg.all;
use work.lan_proc_pkg.all;
use work.ddr32_intf_pkg.all;

entity dual_voip_top is
generic(
    gSFP1_ENABLE            : std_logic:='1';
    gSFP1_RX_STRM_EN        : std_logic_vector(5 downto 0):="111111";
    gSFP1_RX_BUFF_EN        : std_logic_vector(5 downto 0):="000000";
    gSFP1_TX_STRM_EN        : std_logic_vector(5 downto 0):="111111";
    gSFP2_ENABLE            : std_logic:='1';       -- note: for enable SFP2, SFP1 must be enabled
    gSFP2_RX_STRM_EN        : std_logic_vector(5 downto 0):="111111";
    gSFP2_RX_BUFF_EN        : std_logic_vector(5 downto 0):="000000";
    gSFP2_TX_STRM_EN        : std_logic_vector(5 downto 0):="111111";
    gSD_BUS_20b             : std_logic:='0'        -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
    );
port (
    -----------------------------------------------------
    -- General
    -----------------------------------------------------   
    iSYS_RST                : in    std_logic;
    iAXI_ACLK               : in    std_logic;                      -- AXI Lite Clock, DRP clock etc, like 50MHz  
    iREF_CLK27M             : in    std_logic;
    -- rtp timestamp
    iRTP_TS_CLK_VID         : in    std_logic;
    iRTP_TS_VALUE_VID_2022  : in    std_logic_vector(31 downto 0);
    iRTP_TS_VALUE_VID_2110  : in    std_logic_vector(31 downto 0);
    iRTP_TS_CLK_AUD         : in    std_logic;
    iRTP_TS_VALUE_AUD       : in    std_logic_vector(31 downto 0);
    -----------------------------------------------------
    -- Micro Controller
    -----------------------------------------------------  
    iMC_CLK                 : in    std_logic;                      -- Microblaze Clock, like 100MHz
    iMC_SER_RX              : in    std_logic;                      -- Microblaze debug serial port 
    oMC_SER_TX              : out   std_logic;                      -- Microblaze debug serial port
    oMC_VERSION             : out   std_logic_vector(31 downto 0);
    -----------------------------------------------------
    -- GTH Ports
    -----------------------------------------------------
    iMGTREFCLKP             : in    std_logic;
    iMGTREFCLKN             : in    std_logic;
    iSFP1_MGTHRXP           : in    std_logic;
    iSFP1_MGTHRXN           : in    std_logic;
    oSFP1_MGTHTXP           : out   std_logic;
    oSFP1_MGTHTXN           : out   std_logic;
    iSFP2_MGTHRXP           : in    std_logic;
    iSFP2_MGTHRXN           : in    std_logic;
    oSFP2_MGTHTXP           : out   std_logic;
    oSFP2_MGTHTXN           : out   std_logic;
    -- sfp receive buffer read timing
    iVID_CE                 : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    -----------------------------------------------------
    -- SFP1
    -----------------------------------------------------
    -- sfp ports
    iSFP1_LOSS              : in    std_logic;
    iSFP1_MOD_ABSENT        : in    std_logic;
    iSFP1_TX_FAULT          : in    std_logic;
    oSFP1_TX_DISABLE        : out   std_logic;
    -- axis status
    iSFP1_RX_PKT_NUM_CLR    : in    std_logic;                       -- active high to clear oSFP_RX_PKT_NUM
    oSFP1_RX_PKT_NUM        : out   std_logic_vector(31 downto 0);  -- total packets received
    oSFP1_RX_BANDWIDTH      : out   std_logic_vector(13 downto 0);  -- rx bandwidth, active data counted within 10000 clocks (Mbps)
    oSFP1_RX_ACTIVE         : out   std_logic;                      -- indicate if there is active stream packet within 1s time window.    
    oSFP1_TX_BANDWIDTH      : out   std_logic_vector(13 downto 0);  -- tx bandwidth, active data counted within 10000 clocks (Mbps)
    oSFP1_TX_ACTIVE         : out   std_logic;                      -- indicate if there is active stream packet within 1s time window.      
    -- Video Rx Stream (only array 0-5 are useful)
        -- Auto Scan Interface
    iSFP1_SCAN_HOST_CLK     : in    std_logic;  
    iSFP1_SCAN_ENABLE       : in    std_logic;                      -- enable auto scan
    iSFP1_SCAN_TRIGGER      : in    std_logic;                      -- low-to-high to trigger a scan
    oSFP1_SCAN_RUNNING      : out   std_logic;                      -- high to indicate scan is running
    iSFP1_SCAN_RAM_ADDR     : in    std_logic_vector(4 downto 0);   -- RAM read address
    oSFP1_SCAN_RAM_DATA     : out   std_logic_vector(31 downto 0);
        -- filter control
    iSFP1_RX_VID_STRM_MASK  : in    tD16_x8;                            -- eth filter mask enable bits
    iSFP1_RX_VID_ETH_CFG    : in    tETH_PACKET_x8;                     -- eth configuration for filtering proper video stream packets
        -- video stream
    iSFP1_RX_VID_CLK        : in    tD1_x8;
    oSFP1_RX_VID_CE         : out   tD1_x8;
    oSFP1_RX_VID_DATA       : out   tD20_x8;
    oSFP1_RX_VID_PRES       : out   tD1_x8;     
    oSFP1_RX_VID_STD        : out   tD9_x8;
    oSFP1_RX_VID_BUFF_FULL  : out   tD1_x8;
        -- st2110 audio stream
    oSFP1_RX_AUD_VALID      : out   tD1_x8;  
    oSFP1_RX_AUD_CHAN       : out   tD4_x8;  
    oSFP1_RX_AUD_DATA       : out   tD24_x8;
    oSFP1_RX_AUD_PRES       : out   tD1_x8; 
    oSFP1_RX_A2V_STATUS     : out   tD32_x8;        -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done;  
        -- eth info
    oSFP1_RX_RTP_SEQ_NUM    : out   tD16_x8;
    oSFP1_RX_RTP_SEQ_NUM_ERR: out   tD8_x8;                             -- Seq Num Error Counter, reset by iETH_PKT_NUM_CLR
    oSFP1_RX_RTP_TIMESTAMP  : out   tD32_x8;
    iSFP1_RX_VID_PKT_NUM_CLR: in    tD1_x8;
    oSFP1_RX_VID_PKT_NUM    : out   tD16_x8;                            -- Video packet number for each streaming
    oSFP1_RX_VID_HBRMP_HD   : out   tHBRMP_HEADER_x8;                   -- Video HBRMP header info
    oSFP1_RX_PKT_ST2110     : out   tD1_x8;  
        -- PIT
    oSFP1_RX_PIT_MAX        : out   tD16_x8;  
    oSFP1_RX_PIT_MIN        : out   tD16_x8;
    oSFP1_RX_PIT_MAX_US     : out   tD24_x8;  
    oSFP1_RX_PIT_MIN_US     : out   tD8_x8;
    -- Video Tx Stream (only array 0-5 are useful)
        -- controls
    iSFP1_TX_DST_MAC_SEL    : in    tD1_x8;                             -- select dst_mac's source, '0' set by MC; '1' set by register
    iSFP1_TX_VID_STRM_EN    : in    tD1_x8;                             -- tx video streaming enable
    iSFP1_TX_VID_STRM_2110  : in    tD1_x8;  
    iSFP1_TX_VID_ETH_CFG    : in    tETH_PACKET_x8;                     -- video packets header configurations
        -- video stream
    iSFP1_TX_VID_CLK        : in    tD1_x8;     
    iSFP1_TX_VID_CE         : in    tD1_x8;
    iSFP1_TX_VID_DATA       : in    tD20_x8;
    iSFP1_TX_VID_PRES       : in    tD1_x8;
    iSFP1_TX_VID_STD        : in    tD9_x8;
        -- audio stream (for ST2110)
    iSFP1_TX_AUD_CLK        : in    tD1_x8;  
    iSFP1_TX_AUD_VALID      : in    tD1_x8;  
    iSFP1_TX_AUD_CHAN       : in    tD4_x8;  
    iSFP1_TX_AUD_DATA       : in    tD24_x8;  
    iSFP1_TX_AUD_CUVZ       : in    tD4_x8;
    -----------------------------------------------------
    -- SFP2
    -----------------------------------------------------
    -- sfp ports
    iSFP2_LOSS              : in    std_logic;
    iSFP2_MOD_ABSENT        : in    std_logic;
    iSFP2_TX_FAULT          : in    std_logic;
    oSFP2_TX_DISABLE        : out   std_logic;
    -- axis status
    iSFP2_RX_PKT_NUM_CLR    : in    std_logic;                       -- active high to clear oSFP_RX_PKT_NUM
    oSFP2_RX_PKT_NUM        : out   std_logic_vector(31 downto 0);  -- total packets received
    oSFP2_RX_BANDWIDTH      : out   std_logic_vector(13 downto 0);  -- rx bandwidth, active data counted within 10000 clocks (Mbps)
    oSFP2_RX_ACTIVE         : out   std_logic;                      -- indicate if there is active stream packet within 1s time window.  
    oSFP2_TX_BANDWIDTH      : out   std_logic_vector(13 downto 0);  -- tx bandwidth, active data counted within 10000 clocks (Mbps)
    oSFP2_TX_ACTIVE         : out   std_logic;                      -- indicate if there is active stream packet within 1s time window.       
    -- Video Rx Stream (only array 0-5 are useful)
        -- Auto Scan Interface
    iSFP2_SCAN_HOST_CLK     : in    std_logic;
    iSFP2_SCAN_ENABLE       : in    std_logic;                      -- enable auto scan
    iSFP2_SCAN_TRIGGER      : in    std_logic;                      -- low-to-high to trigger a scan
    oSFP2_SCAN_RUNNING      : out   std_logic;                      -- high to indicate scan is running
    iSFP2_SCAN_RAM_ADDR     : in    std_logic_vector(4 downto 0);   -- RAM read address
    oSFP2_SCAN_RAM_DATA     : out   std_logic_vector(31 downto 0);
        -- filter control
    iSFP2_RX_VID_STRM_MASK  : in    tD16_x8;                            -- eth filter mask enable bits
    iSFP2_RX_VID_ETH_CFG    : in    tETH_PACKET_x8;                     -- eth configuration for filtering proper video stream packets
        -- video stream
    iSFP2_RX_VID_CLK        : in    tD1_x8;
    oSFP2_RX_VID_CE         : out   tD1_x8;
    oSFP2_RX_VID_DATA       : out   tD20_x8;
    oSFP2_RX_VID_PRES       : out   tD1_x8;     
    oSFP2_RX_VID_STD        : out   tD9_x8;
    oSFP2_RX_VID_BUFF_FULL  : out   tD1_x8;
        -- st2110 audio stream
    oSFP2_RX_AUD_VALID      : out   tD1_x8;  
    oSFP2_RX_AUD_CHAN       : out   tD4_x8;  
    oSFP2_RX_AUD_DATA       : out   tD24_x8;  
    oSFP2_RX_AUD_PRES       : out   tD1_x8; 
    oSFP2_RX_A2V_STATUS     : out   tD32_x8;        -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done; 
        -- eth info
    oSFP2_RX_RTP_SEQ_NUM    : out   tD16_x8;
    oSFP2_RX_RTP_SEQ_NUM_ERR: out   tD8_x8;                             -- active high to indicate sequency number error (hold 16 clocks)
    oSFP2_RX_RTP_TIMESTAMP  : out   tD32_x8;
    iSFP2_RX_VID_PKT_NUM_CLR: in    tD1_x8;
    oSFP2_RX_VID_PKT_NUM    : out   tD16_x8;                            -- Video packet number for each streaming
    oSFP2_RX_VID_HBRMP_HD   : out   tHBRMP_HEADER_x8;                   -- Video HBRMP header info
    oSFP2_RX_PKT_ST2110     : out   tD1_x8;  
        -- PIT
    oSFP2_RX_PIT_MAX        : out   tD16_x8;  
    oSFP2_RX_PIT_MIN        : out   tD16_x8;
    oSFP2_RX_PIT_MAX_US     : out   tD24_x8;  
    oSFP2_RX_PIT_MIN_US     : out   tD8_x8;
    -- Video Tx Stream (only array 0-5 are useful)
        -- controls
    iSFP2_TX_DST_MAC_SEL    : in    tD1_x8;                             -- select dst_mac's source, '0' set by MC; '1' set by register
    iSFP2_TX_VID_STRM_EN    : in    tD1_x8;                             -- tx video streaming enable
    iSFP2_TX_VID_STRM_2110  : in    tD1_x8;  
    iSFP2_TX_VID_ETH_CFG    : in    tETH_PACKET_x8;                     -- video packets header configurations
        -- video stream
    iSFP2_TX_VID_CLK        : in    tD1_x8;     
    iSFP2_TX_VID_CE         : in    tD1_x8;
    iSFP2_TX_VID_DATA       : in    tD20_x8;
    iSFP2_TX_VID_PRES       : in    tD1_x8;
    iSFP2_TX_VID_STD        : in    tD9_x8;
        -- audio stream (for ST2110)
    iSFP2_TX_AUD_CLK        : in    tD1_x8;  
    iSFP2_TX_AUD_VALID      : in    tD1_x8;  
    iSFP2_TX_AUD_CHAN       : in    tD4_x8;  
    iSFP2_TX_AUD_DATA       : in    tD24_x8;  
    iSFP2_TX_AUD_CUVZ       : in    tD4_x8;
    
    -- ETH RX Buffer control
    iSFP1_RX_BUFF_EN        : in    tD1_x8;
    iSFP1_RX_BUFF_FRM       : in    tD8_x8;
    iSFP2_RX_BUFF_EN        : in    tD1_x8;
    iSFP2_RX_BUFF_FRM       : in    tD8_x8;
    
    -- DDR32 APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   tARBITER32_CMD;
    iAPP_WR_ACK         : in    tARBITER32_CMD;
    oAPP_WR_ADDR        : out   tARBITER32_ADDR;
    oAPP_WR_DATA        : out   tARBITER32_DATA;
    oAPP_RD_REQ         : out   tARBITER32_CMD;
    iAPP_RD_ACK         : in    tARBITER32_CMD;
    oAPP_RD_ADDR        : out   tARBITER32_ADDR;
    iAppRdDataVal       : in    tARBITER32_CMD;
    iAPP_RD_DATA        : in    tARBITER32_DATA
);
end dual_voip_top;

architecture RTL of dual_voip_top is
    
    component axi_10g_ethernet_0_shared_clocking_wrapper
    port (
        reset               : in    std_logic;
        refclk_p            : in    std_logic;
        refclk_n            : in    std_logic;
        qpll0reset          : in    std_logic;
        dclk                : in    std_logic;
        txoutclk            : in    std_logic;
        txoutclk_out        : out   std_logic;
        coreclk             : out   std_logic;
        reset_tx_bufg_gt    : in    std_logic;
        areset_coreclk      : out   std_logic;
        areset_txusrclk2    : out   std_logic;
        gttxreset           : out   std_logic;
        gtrxreset           : out   std_logic;
        txuserrdy           : out   std_logic;
        txusrclk            : out   std_logic;
        txusrclk2           : out   std_logic;
        reset_counter_done  : out   std_logic;
        qpll0lock_out       : out   std_logic;
        qpll0outclk         : out   std_logic;
        qpll0outrefclk      : out   std_logic;
        --// DRP signals
        gt_common_drpaddr   : in    std_logic_vector(8 downto 0);
        gt_common_drpclk    : in    std_logic;
        gt_common_drpdi     : in    std_logic_vector(15 downto 0);
        gt_common_drpdo     : out   std_logic_vector(15 downto 0);
        gt_common_drpen     : in    std_logic;
        gt_common_drprdy    : out   std_logic;
        gt_common_drpwe     : in    std_logic
    );
    end component;
    signal coreclk              : std_logic;
    signal areset_coreclk       : std_logic;
    signal reset_counter_done   : std_logic;
    signal qpll0lock            : tD1_x2;
    signal qpll0outclk          : tD1_x2;
    signal qpll0outrefclk       : tD1_x2;
    signal qpll0reset           : tD1_x2;
    signal gtrxreset            : tD1_x2;
    signal gttxreset            : tD1_x2;
    signal txuserrdy            : tD1_x2;
    signal txusrclk             : tD1_x2;
    signal txusrclk2            : tD1_x2;
    signal txoutclk             : tD1_x2;
    signal reset_tx_bufg_gt     : tD1_x2;
    
    signal mc_rx_rst            : tD1_x2;
    signal mc_rx_pkt_req        : tD1_x2;
    signal mc_rx_pkt_length     : tD11_x2; 
    signal mc_rx_pkt_ack        : tD1_x2;
    signal mc_rx_pkt_ren        : tD1_x2;
    signal mc_rx_pkt_rdata      : tD32_x2;
    signal mc_rx_pkt_error      : tD4_x2;
    signal mc_tx_rst            : tD1_x2;
    signal mc_tx_pkt_req        : tD1_x2;
    signal mc_tx_pkt_length     : tD11_x2;  
    signal mc_tx_pkt_wen        : tD1_x2;
    signal mc_tx_pkt_wdata      : tD32_x2;
    signal mc_tx_pkt_error      : tD4_x2;
    
    signal rtp_ts_vid_a         : tD64_x2;
    signal rtp_ts_aud_a         : tD32_x2; 
    
    signal sfp1_tx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp2_tx_vid_eth_cfg  : tETH_PACKET_x8;
    
    signal sfp1_rx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp2_rx_vid_eth_cfg  : tETH_PACKET_x8;
    
    signal mc_pkt_para_in       : tLAN_PARA_IN_x2;
    signal mc_pkt_para_out      : tLAN_PARA_OUT_x2;    
    
    signal app_client_wr_req32_grp1    : tARBITER32_CMD_GRP;
    signal app_client_wr_ack32_grp1    : tARBITER32_CMD_GRP;
    signal app_client_wr_addr32_grp1   : tARBITER32_ADDR_GRP;
    signal app_client_wr_data32_grp1   : tARBITER32_DATA_GRP;
    signal app_client_rd_req32_grp1    : tARBITER32_CMD_GRP;
    signal app_client_rd_ack32_grp1    : tARBITER32_CMD_GRP;
    signal app_client_rd_addr32_grp1   : tARBITER32_ADDR_GRP; 
    signal app_client_rd_dvalid32_grp1 : tARBITER32_CMD_GRP;
    signal app_client_rd_data32_grp1   : tARBITER32_DATA_GRP;
    
    signal app_client_wr_req32_grp2    : tARBITER32_CMD_GRP;
    signal app_client_wr_ack32_grp2    : tARBITER32_CMD_GRP;
    signal app_client_wr_addr32_grp2   : tARBITER32_ADDR_GRP;
    signal app_client_wr_data32_grp2   : tARBITER32_DATA_GRP;
    signal app_client_rd_req32_grp2    : tARBITER32_CMD_GRP;
    signal app_client_rd_ack32_grp2    : tARBITER32_CMD_GRP;
    signal app_client_rd_addr32_grp2   : tARBITER32_ADDR_GRP; 
    signal app_client_rd_dvalid32_grp2 : tARBITER32_CMD_GRP;
    signal app_client_rd_data32_grp2   : tARBITER32_DATA_GRP;
    
--    signal tx_mac_addr_dbg1      : std_logic_vector(47 downto 0);
--    signal rx_mac_addr_dbg1      : std_logic_vector(47 downto 0);
--    signal tx_mac_addr_dbg2      : std_logic_vector(47 downto 0);
--    signal rx_mac_addr_dbg2      : std_logic_vector(47 downto 0);
--    attribute mark_debug        : string;
--    attribute mark_debug of tx_mac_addr_dbg1      : signal is "true";
--    attribute mark_debug of rx_mac_addr_dbg1      : signal is "true";
--    attribute mark_debug of tx_mac_addr_dbg2      : signal is "true";
--    attribute mark_debug of rx_mac_addr_dbg2      : signal is "true";
    
begin
    
    ----------------------------------------------------------------------------------
    -- GTH Shared Clock
    ----------------------------------------------------------------------------------
    eth_shared_clocking: if gSFP1_ENABLE='1' generate
        axi_10g_ethernet_0_shared_clocking_wrapper_inst:axi_10g_ethernet_0_shared_clocking_wrapper
        port map(
            reset               => iSYS_RST,
            refclk_p            => iMGTREFCLKP,
            refclk_n            => iMGTREFCLKN,
            qpll0reset          => qpll0reset(0),
            dclk                => iAXI_ACLK,
            txoutclk            => txoutclk(0),
            txoutclk_out        => open,
            coreclk             => coreclk,
            reset_tx_bufg_gt    => reset_tx_bufg_gt(0),
            areset_coreclk      => areset_coreclk,
            areset_txusrclk2    => open,
            gttxreset           => gttxreset(0),
            gtrxreset           => gtrxreset(0),
            txuserrdy           => txuserrdy(0),
            txusrclk            => txusrclk(0),
            txusrclk2           => txusrclk2(0),
            reset_counter_done  => reset_counter_done,
            qpll0lock_out       => qpll0lock(0),
            qpll0outclk         => qpll0outclk(0),
            qpll0outrefclk      => qpll0outrefclk(0),
            --// DRP signals
            gt_common_drpaddr   => (others=>'0'),
            gt_common_drpclk    => '0',
            gt_common_drpdi     => (others=>'0'),
            gt_common_drpdo     => open,
            gt_common_drpen     => '0',
            gt_common_drprdy    => open,
            gt_common_drpwe     => '0'
        );
    end generate eth_shared_clocking;
    
    gtrxreset(1)        <= gtrxreset(0);
    txuserrdy(1)        <= txuserrdy(0);
    txusrclk(1)         <= txusrclk(0);
    txusrclk2(1)        <= txusrclk2(0);
    gttxreset(1)        <= gttxreset(0);
    qpll0lock(1)        <= qpll0lock(0);
    qpll0outclk(1)      <= qpll0outclk(0);
    qpll0outrefclk(1)   <= qpll0outrefclk(0);
            
    ----------------------------------------------------------------------------------
    -- SFP1 Rx/Tx Module
    ----------------------------------------------------------------------------------
    sfp1_voip: if gSFP1_ENABLE='1' generate
        sfp1_voip_rxtx:entity work.voip_rxtx
        generic map(
            gRX_STRM_EN         => gSFP1_RX_STRM_EN,
            gRX_BUFF_EN         => gSFP1_RX_BUFF_EN,
            gTX_STRM_EN         => gSFP1_TX_STRM_EN,
            gSD_BUS_20b         => gSD_BUS_20b  -- configure oVID_DATA is 20b (13.5MHz) or 10b (27MHz) for SD format
            )
        port map(
            -- System Control and Clocks
            iSYS_RST            => iSYS_RST,
            iREF_CLK27M         => iREF_CLK27M,
            -- GTH Ports
            iMGTHRXP            => iSFP1_MGTHRXP,
            iMGTHRXN            => iSFP1_MGTHRXN,
            oMGTHTXP            => oSFP1_MGTHTXP,
            oMGTHTXN            => oSFP1_MGTHTXN,
            -- SFP+ Control Ports
            iSFP_LOSS           => iSFP1_LOSS,
            iSFP_MOD_ABSENT     => iSFP1_MOD_ABSENT,
            iSFP_TX_FAULT       => iSFP1_TX_FAULT,
            oSFP_TX_DISABLE     => oSFP1_TX_DISABLE,
            -- AXIS Status
            iAXIS_RX_PKT_NUM_CLR=> iSFP1_RX_PKT_NUM_CLR,    -- active high to clear oSFP_RX_PKT_NUM
            oAXIS_RX_PKT_NUM    => oSFP1_RX_PKT_NUM,        -- total packets received
            oAXIS_RX_BW         => oSFP1_RX_BANDWIDTH,      -- rx bandwidth, active data counted within 10000 clocks (Mbps)
            oAXIS_RX_ACTIVE     => oSFP1_RX_ACTIVE,         -- indicate if there is active stream packet within 1s time window.    
            oAXIS_TX_BW         => oSFP1_TX_BANDWIDTH,      -- tx bandwidth, active data counted within 10000 clocks (Mbps)
            oAXIS_TX_ACTIVE     => oSFP1_TX_ACTIVE,         -- indicate if there is active stream packet within 1s time window.   
            -- Interface to shared_clocking_wrapper
            iS_AXI_ACLK         => iAXI_ACLK,               -- AXI Lite Clock, DRP clock etc, like 50MHz
            iCORECLK            => coreclk,
            iARESET_CORECLK     => areset_coreclk,
            iGTTXRESET          => gttxreset(0),
            iGTRXRESET          => gtrxreset(0),
            iTXUSERRDY          => txuserrdy(0),
            iTXUSRCLK           => txusrclk(0),
            iTXUSRCLK2          => txusrclk2(0),
            iRESET_COUNTER_DONE => reset_counter_done,
            iQPLL0LOCK          => qpll0lock(0),
            iQPLL0OUTCLK        => qpll0outclk(0),
            iQPLL0OUTREFCLK     => qpll0outrefclk(0),
            oQPLL0RESET         => qpll0reset(0),
            oRESET_TX_BUFG_GT   => reset_tx_bufg_gt(0),
            oTXOUTCLK           => txoutclk(0),
            -- ETH core status
            oRX_RESETDONE       => open,
            oTX_RESETDONE       => open,
            -----------------------------------------------------
            -- Microblaze Interface
            -----------------------------------------------------
            iMC_CLK             => iMC_CLK,
            -- Rx
            iMC_RX_RST          => mc_rx_rst(0),                -- this reset should be controlled by MC, to clear the FIFO once oMC_RX_PKT_ERROR are asserted
            oMC_RX_PKT_REQ      => mc_rx_pkt_req(0),            -- active high indicates there is a pakcet available
            oMC_RX_PKT_LENGTH   => mc_rx_pkt_length(0),         -- entire eth packet length counted in bytes
            iMC_RX_PKT_ACK      => mc_rx_pkt_ack(0),            -- one-clock high to indicates reading is completed
            iMC_RX_PKT_REN      => mc_rx_pkt_ren(0),            -- one-clock high
            oMC_RX_PKT_RDATA    => mc_rx_pkt_rdata(0),          -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
            oMC_RX_PKT_ERROR    => mc_rx_pkt_error(0),          -- b0: packet start flag error; b1: buffer full error
            -- Tx
            iMC_TX_RST          => mc_tx_rst(0),                -- this reset should be controlled by MC, to clear the FIFO once oMC_TX_PKT_ERROR are asserted
            iMC_TX_PKT_REQ      => mc_tx_pkt_req(0),            -- low-to-high for a request
            iMC_TX_PKT_LENGTH   => mc_tx_pkt_length(0),         -- counted in byte, should be integer of 4 and ready before iPKT_REQ is high
            iMC_TX_PKT_WEN      => mc_tx_pkt_wen(0),
            iMC_TX_PKT_WDATA    => mc_tx_pkt_wdata(0),
            oMC_TX_PKT_ERROR    => mc_tx_pkt_error(0),
            -----------------------------------------------------
            -- Video Rx Stream (only array 0-5 are useful)
            -----------------------------------------------------
            -- Auto Scan Interface
            iSCAN_HOST_CLK      => iSFP1_SCAN_HOST_CLK,
            iSCAN_ENABLE        => iSFP1_SCAN_ENABLE,           -- enable auto scan
            iSCAN_TRIGGER       => iSFP1_SCAN_TRIGGER,          -- low-to-high to trigger a scan
            oSCAN_RUNNING       => oSFP1_SCAN_RUNNING,          -- high to indicate scan is running
            iSCAN_RAM_ADDR      => iSFP1_SCAN_RAM_ADDR,         -- RAM read address
            oSCAN_RAM_DATA      => oSFP1_SCAN_RAM_DATA,         -- RAM read data
            -- filter control
            iRX_VID_STRM_MASK   => iSFP1_RX_VID_STRM_MASK,      -- eth filter mask enable bits
            iRX_VID_ETH_CFG     => sfp1_rx_vid_eth_cfg,         -- eth configuration for filtering proper video stream packets
            iVID_CE             => iVID_CE,
            -- video stream
            iRX_VID_CLK         => iSFP1_RX_VID_CLK,
            oRX_VID_CE          => oSFP1_RX_VID_CE,
            oRX_VID_DATA        => oSFP1_RX_VID_DATA,
            oRX_VID_PRES        => oSFP1_RX_VID_PRES,
            oRX_VID_STD         => oSFP1_RX_VID_STD,
            oRX_VID_BUFF_FULL   => oSFP1_RX_VID_BUFF_FULL,
            -- st2110 audio stream
            oRX_AUD_VALID       => oSFP1_RX_AUD_VALID,
            oRX_AUD_CHAN        => oSFP1_RX_AUD_CHAN,
            oRX_AUD_DATA        => oSFP1_RX_AUD_DATA,
            oRX_AUD_PRES        => oSFP1_RX_AUD_PRES,
            oRX_A2V_STATUS      => oSFP1_RX_A2V_STATUS,         -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done;
            -- eth info
            oRX_RTP_SEQ_NUM     => oSFP1_RX_RTP_SEQ_NUM,
            oRX_RTP_SEQ_NUM_ERR => oSFP1_RX_RTP_SEQ_NUM_ERR,    -- Seq Num Error Counter, reset by iETH_PKT_NUM_CLR
            oRX_RTP_TIMESTAMP   => oSFP1_RX_RTP_TIMESTAMP,
            iRX_VID_PKT_NUM_CLR => iSFP1_RX_VID_PKT_NUM_CLR,
            oRX_VID_PKT_NUM     => oSFP1_RX_VID_PKT_NUM,        -- Video packet number for each streaming
            oRX_VID_HBRMP_HD    => oSFP1_RX_VID_HBRMP_HD,       -- Video HBRMP header info
            oPKT_IS_ST2110      => oSFP1_RX_PKT_ST2110,
            -- PIT measurement
            oRX_PIT_MAX         => oSFP1_RX_PIT_MAX,
            oRX_PIT_MIN         => oSFP1_RX_PIT_MIN,
            oRX_PIT_MAX_US      => oSFP1_RX_PIT_MAX_US,
            oRX_PIT_MIN_US      => oSFP1_RX_PIT_MIN_US,
            -----------------------------------------------------
            -- Video Tx Stream (only array 0-5 are useful)
            -----------------------------------------------------
            -- timestamp (identical for all channels)
            iRTP_TS_VID_2022    => rtp_ts_vid_a(0)(63 downto 32),         -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
            iRTP_TS_VID_2110    => rtp_ts_vid_a(0)(31 downto 0),
            iRTP_TS_AUD         => rtp_ts_aud_a(0),         -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
            -- controls
            iTX_VID_STRM_EN     => iSFP1_TX_VID_STRM_EN,        -- tx video streaming enable
            iTX_VID_STRM_2110   => iSFP1_TX_VID_STRM_2110,
            iTX_VID_ETH_CFG     => sfp1_tx_vid_eth_cfg,         -- video packets header configurations
            -- video stream
            iTX_VID_CLK         => iSFP1_TX_VID_CLK,
            iTX_VID_CE          => iSFP1_TX_VID_CE,
            iTX_VID_DATA        => iSFP1_TX_VID_DATA,
            iTX_VID_PRES        => iSFP1_TX_VID_PRES,
            iTX_VID_STD         => iSFP1_TX_VID_STD,
            -- audio stream (for ST2110)
            iAUD_CLK48M         => iSFP1_TX_AUD_CLK,
            iAUD_VALID          => iSFP1_TX_AUD_VALID,
            iAUD_CHAN           => iSFP1_TX_AUD_CHAN,
            iAUD_DATA           => iSFP1_TX_AUD_DATA,
            iAUD_CUVZ           => iSFP1_TX_AUD_CUVZ,
            
            -- ETH RX Buffer control
            iETH_RX_BUFF_EN     => iSFP1_RX_BUFF_EN,
            iETH_RX_BUFF_FRM    => iSFP1_RX_BUFF_FRM,
            
            -- DDR32 APP Interface
            iAPP_CLK            => iAPP_CLK,
            oAPP_WR_REQ         => app_client_wr_req32_grp1,
            iAPP_WR_ACK         => app_client_wr_ack32_grp1,
            oAPP_WR_ADDR        => app_client_wr_addr32_grp1,
            oAPP_WR_DATA        => app_client_wr_data32_grp1,
            oAPP_RD_REQ         => app_client_rd_req32_grp1,
            iAPP_RD_ACK         => app_client_rd_ack32_grp1,
            oAPP_RD_ADDR        => app_client_rd_addr32_grp1,
            iAppRdDataVal       => app_client_rd_dvalid32_grp1,
            iAPP_RD_DATA        => app_client_rd_data32_grp1            
        );
        
        ddr32_app_grp1_ch: for i in 0 to 5 generate        
            app_client_wr_ack32_grp1(i) <= iAPP_WR_ACK(i);
            oAPP_WR_REQ(i)  <= app_client_wr_req32_grp1(i);            
            oAPP_WR_ADDR(i) <= app_client_wr_addr32_grp1(i);
            oAPP_WR_DATA(i) <= app_client_wr_data32_grp1(i);
            
            oAPP_RD_REQ(i)                  <= app_client_rd_req32_grp1(i);
            oAPP_RD_ADDR(i)                 <= app_client_rd_addr32_grp1(i);
            app_client_rd_ack32_grp1(i)     <= iAPP_RD_ACK(i);
            app_client_rd_dvalid32_grp1(i)  <= iAppRdDataVal(i);
            app_client_rd_data32_grp1(i)    <= iAPP_RD_DATA(i);
        end generate ddr32_app_grp1_ch;
        
        -- clock domain transfer
        rtp_ts_vid_xfer: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => 64
            )
        port map(
            iRX_CLK     => iRTP_TS_CLK_VID,
            iRX_CLK_EN  => '1',
            iRX_DATA    => iRTP_TS_VALUE_VID_2022 & iRTP_TS_VALUE_VID_2110,
            iRX_PRES    => (not iSYS_RST),
            
            iCLK150M    => txusrclk2(0),
            oXFER_CLK_EN=> open,
            oXFER_DATA  => rtp_ts_vid_a(0)
        );
        rtp_ts_aud_xfer: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => 32
            )
        port map(
            iRX_CLK     => iRTP_TS_CLK_AUD,
            iRX_CLK_EN  => '1',
            iRX_DATA    => iRTP_TS_VALUE_AUD,
            iRX_PRES    => (not iSYS_RST),
            
            iCLK150M    => txusrclk2(0),
            oXFER_CLK_EN=> open,
            oXFER_DATA  => rtp_ts_aud_a(0)
        );
    end generate sfp1_voip;
    
    ----------------------------------------------------------------------------------
    -- SFP2 Rx/Tx Module
    ----------------------------------------------------------------------------------
    sfp2_voip: if gSFP2_ENABLE='1' generate
        sfp2_voip_rxtx:entity work.voip_rxtx
        generic map(
            gRX_STRM_EN         => gSFP2_RX_STRM_EN,
            gRX_BUFF_EN         => gSFP2_RX_BUFF_EN,
            gTX_STRM_EN         => gSFP2_TX_STRM_EN,
            gSD_BUS_20b         => gSD_BUS_20b                  -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
            )
        port map(
            -- System Control and Clocks
            iSYS_RST            => iSYS_RST,
            iREF_CLK27M         => iREF_CLK27M,
            -- GTH Ports
            iMGTHRXP            => iSFP2_MGTHRXP,
            iMGTHRXN            => iSFP2_MGTHRXN,
            oMGTHTXP            => oSFP2_MGTHTXP,
            oMGTHTXN            => oSFP2_MGTHTXN,
            -- SFP+ Control Ports
            iSFP_LOSS           => iSFP2_LOSS,
            iSFP_MOD_ABSENT     => iSFP2_MOD_ABSENT,
            iSFP_TX_FAULT       => iSFP2_TX_FAULT,
            oSFP_TX_DISABLE     => oSFP2_TX_DISABLE,
            -- AXIS Status
            iAXIS_RX_PKT_NUM_CLR=> iSFP2_RX_PKT_NUM_CLR,    -- active high to clear oSFP_RX_PKT_NUM
            oAXIS_RX_PKT_NUM    => oSFP2_RX_PKT_NUM,        -- total packets received
            oAXIS_RX_BW         => oSFP2_RX_BANDWIDTH,      -- rx bandwidth, active data counted within 10000 clocks (Mbps)
            oAXIS_RX_ACTIVE     => oSFP2_RX_ACTIVE,         -- indicate if there is active stream packet within 1s time window.   
            oAXIS_TX_BW         => oSFP2_TX_BANDWIDTH,      -- tx bandwidth, active data counted within 10000 clocks (Mbps)
            oAXIS_TX_ACTIVE     => oSFP2_TX_ACTIVE,         -- indicate if there is active stream packet within 1s time window.   
            -- Interface to shared_clocking_wrapper
            iS_AXI_ACLK         => iAXI_ACLK,               -- AXI Lite Clock, DRP clock etc, like 50MHz
            iCORECLK            => coreclk,
            iARESET_CORECLK     => areset_coreclk,
            iGTTXRESET          => gttxreset(1),
            iGTRXRESET          => gtrxreset(1),
            iTXUSERRDY          => txuserrdy(1),
            iTXUSRCLK           => txusrclk(1),
            iTXUSRCLK2          => txusrclk2(1),
            iRESET_COUNTER_DONE => reset_counter_done,
            iQPLL0LOCK          => qpll0lock(1),
            iQPLL0OUTCLK        => qpll0outclk(1),
            iQPLL0OUTREFCLK     => qpll0outrefclk(1),
            oQPLL0RESET         => qpll0reset(1),
            oRESET_TX_BUFG_GT   => reset_tx_bufg_gt(1),
            oTXOUTCLK           => txoutclk(1),
            -- ETH core status
            oRX_RESETDONE       => open,
            oTX_RESETDONE       => open,
            -----------------------------------------------------
            -- Microblaze Interface
            -----------------------------------------------------
            iMC_CLK             => iMC_CLK,
            -- Rx
            iMC_RX_RST          => mc_rx_rst(1),                -- this reset should be controlled by MC, to clear the FIFO once oMC_RX_PKT_ERROR are asserted
            oMC_RX_PKT_REQ      => mc_rx_pkt_req(1),            -- active high indicates there is a pakcet available
            oMC_RX_PKT_LENGTH   => mc_rx_pkt_length(1),         -- entire eth packet length counted in bytes
            iMC_RX_PKT_ACK      => mc_rx_pkt_ack(1),            -- one-clock high to indicates reading is completed
            iMC_RX_PKT_REN      => mc_rx_pkt_ren(1),            -- one-clock high
            oMC_RX_PKT_RDATA    => mc_rx_pkt_rdata(1),          -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
            oMC_RX_PKT_ERROR    => mc_rx_pkt_error(1),          -- b0: packet start flag error; b1: buffer full error
            -- Tx
            iMC_TX_RST          => mc_tx_rst(1),                -- this reset should be controlled by MC, to clear the FIFO once oMC_TX_PKT_ERROR are asserted
            iMC_TX_PKT_REQ      => mc_tx_pkt_req(1),            -- low-to-high for a request
            iMC_TX_PKT_LENGTH   => mc_tx_pkt_length(1),         -- counted in byte, should be integer of 4 and ready before iPKT_REQ is high
            iMC_TX_PKT_WEN      => mc_tx_pkt_wen(1),
            iMC_TX_PKT_WDATA    => mc_tx_pkt_wdata(1),
            oMC_TX_PKT_ERROR    => mc_tx_pkt_error(1),
            -----------------------------------------------------
            -- Video Rx Stream (only array 0-5 are useful)
            -----------------------------------------------------
            -- Auto Scan Interface
            iSCAN_HOST_CLK      => iSFP2_SCAN_HOST_CLK,
            iSCAN_ENABLE        => iSFP2_SCAN_ENABLE,           -- enable auto scan
            iSCAN_TRIGGER       => iSFP2_SCAN_TRIGGER,          -- low-to-high to trigger a scan
            oSCAN_RUNNING       => oSFP2_SCAN_RUNNING,          -- high to indicate scan is running
            iSCAN_RAM_ADDR      => iSFP2_SCAN_RAM_ADDR,         -- RAM read address
            oSCAN_RAM_DATA      => oSFP2_SCAN_RAM_DATA,         -- RAM read data
            -- filter control
            iRX_VID_STRM_MASK   => iSFP2_RX_VID_STRM_MASK,      -- eth filter mask enable bits
            iRX_VID_ETH_CFG     => sfp2_rx_vid_eth_cfg,         -- eth configuration for filtering proper video stream packets
            iVID_CE             => iVID_CE,
            -- video stream
            iRX_VID_CLK         => iSFP2_RX_VID_CLK,
            oRX_VID_CE          => oSFP2_RX_VID_CE,
            oRX_VID_DATA        => oSFP2_RX_VID_DATA,
            oRX_VID_PRES        => oSFP2_RX_VID_PRES,
            oRX_VID_STD         => oSFP2_RX_VID_STD,
            oRX_VID_BUFF_FULL   => oSFP2_RX_VID_BUFF_FULL,
            -- st2110 audio stream
            oRX_AUD_VALID       => oSFP2_RX_AUD_VALID,
            oRX_AUD_CHAN        => oSFP2_RX_AUD_CHAN,
            oRX_AUD_DATA        => oSFP2_RX_AUD_DATA,
            oRX_AUD_PRES        => oSFP2_RX_AUD_PRES,
            oRX_A2V_STATUS      => oSFP2_RX_A2V_STATUS,         -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done;
            -- eth info
            oRX_RTP_SEQ_NUM     => oSFP2_RX_RTP_SEQ_NUM,
            oRX_RTP_SEQ_NUM_ERR => oSFP2_RX_RTP_SEQ_NUM_ERR,       -- active high to indicate sequency number error (hold 16 clocks)
            oRX_RTP_TIMESTAMP   => oSFP2_RX_RTP_TIMESTAMP,
            iRX_VID_PKT_NUM_CLR => iSFP2_RX_VID_PKT_NUM_CLR,
            oRX_VID_PKT_NUM     => oSFP2_RX_VID_PKT_NUM,        -- Video packet number for each streaming
            oRX_VID_HBRMP_HD    => oSFP2_RX_VID_HBRMP_HD,       -- Video HBRMP header info
            oPKT_IS_ST2110      => oSFP2_RX_PKT_ST2110,
            -- PIT measurement
            oRX_PIT_MAX         => oSFP2_RX_PIT_MAX,
            oRX_PIT_MIN         => oSFP2_RX_PIT_MIN,
            oRX_PIT_MAX_US      => oSFP2_RX_PIT_MAX_US,
            oRX_PIT_MIN_US      => oSFP2_RX_PIT_MIN_US,
            -----------------------------------------------------
            -- Video Tx Stream (only array 0-5 are useful)
            -----------------------------------------------------
            -- timestamp (identical for all channels)
            iRTP_TS_VID_2022    => rtp_ts_vid_a(1)(63 downto 32),         -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
            iRTP_TS_VID_2110    => rtp_ts_vid_a(1)(31 downto 0),
            iRTP_TS_AUD         => rtp_ts_aud_a(1),         -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
            -- controls
            iTX_VID_STRM_EN     => iSFP2_TX_VID_STRM_EN,        -- tx video streaming enable
            iTX_VID_STRM_2110   => iSFP2_TX_VID_STRM_2110,
            iTX_VID_ETH_CFG     => sfp2_tx_vid_eth_cfg,         -- video packets header configurations
            -- video stream
            iTX_VID_CLK         => iSFP2_TX_VID_CLK,
            iTX_VID_CE          => iSFP2_TX_VID_CE,
            iTX_VID_DATA        => iSFP2_TX_VID_DATA,
            iTX_VID_PRES        => iSFP2_TX_VID_PRES,
            iTX_VID_STD         => iSFP2_TX_VID_STD,
            -- audio stream (for ST2110)
            iAUD_CLK48M         => iSFP2_TX_AUD_CLK,
            iAUD_VALID          => iSFP2_TX_AUD_VALID,
            iAUD_CHAN           => iSFP2_TX_AUD_CHAN,
            iAUD_DATA           => iSFP2_TX_AUD_DATA,
            iAUD_CUVZ           => iSFP2_TX_AUD_CUVZ,
            
            -- ETH RX Buffer control
            iETH_RX_BUFF_EN     => iSFP2_RX_BUFF_EN,
            iETH_RX_BUFF_FRM    => iSFP2_RX_BUFF_FRM,
            
            -- DDR32 APP Interface
            iAPP_CLK            => iAPP_CLK,
            oAPP_WR_REQ         => app_client_wr_req32_grp2,
            iAPP_WR_ACK         => app_client_wr_ack32_grp2,
            oAPP_WR_ADDR        => app_client_wr_addr32_grp2,
            oAPP_WR_DATA        => app_client_wr_data32_grp2,
            oAPP_RD_REQ         => app_client_rd_req32_grp2,
            iAPP_RD_ACK         => app_client_rd_ack32_grp2,
            oAPP_RD_ADDR        => app_client_rd_addr32_grp2,
            iAppRdDataVal       => app_client_rd_dvalid32_grp2,
            iAPP_RD_DATA        => app_client_rd_data32_grp2          
        );
        
        ddr32_app_grp2_ch: for i in 0 to 5 generate        
            app_client_wr_ack32_grp2(i) <= iAPP_WR_ACK(i+6);
            oAPP_WR_REQ(i+6)  <= app_client_wr_req32_grp2(i);            
            oAPP_WR_ADDR(i+6) <= app_client_wr_addr32_grp2(i);
            oAPP_WR_DATA(i+6) <= app_client_wr_data32_grp2(i);
            
            oAPP_RD_REQ(i+6)                  <= app_client_rd_req32_grp2(i);
            oAPP_RD_ADDR(i+6)                 <= app_client_rd_addr32_grp2(i);
            app_client_rd_ack32_grp2(i)     <= iAPP_RD_ACK(i+6);
            app_client_rd_dvalid32_grp2(i)  <= iAppRdDataVal(i+6);
            app_client_rd_data32_grp2(i)    <= iAPP_RD_DATA(i+6);
        end generate ddr32_app_grp2_ch;
        
        -- clock domain transfer
        rtp_ts_vid_xfer: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => 64
            )
        port map(
            iRX_CLK     => iRTP_TS_CLK_VID,
            iRX_CLK_EN  => '1',
            iRX_DATA    => iRTP_TS_VALUE_VID_2022 & iRTP_TS_VALUE_VID_2110,
            iRX_PRES    => (not iSYS_RST),
            
            iCLK150M    => txusrclk2(1),
            oXFER_CLK_EN=> open,
            oXFER_DATA  => rtp_ts_vid_a(1)
        );
        rtp_ts_aud_xfer: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => 32
            )
        port map(
            iRX_CLK     => iRTP_TS_CLK_AUD,
            iRX_CLK_EN  => '1',
            iRX_DATA    => iRTP_TS_VALUE_AUD,
            iRX_PRES    => (not iSYS_RST),
            
            iCLK150M    => txusrclk2(1),
            oXFER_CLK_EN=> open,
            oXFER_DATA  => rtp_ts_aud_a(1)
        );
    end generate sfp2_voip;
        
    ----------------------------------------------------------------------------------
    -- Microblaze
    ----------------------------------------------------------------------------------
    -- note: SFP1 must be enabled if using SFP2
    mc_voip: if gSFP1_ENABLE='1' generate
      
        LAN_Proc_inst : entity work.LAN_Proc
        generic map(
            gSFP_ENABLE     => gSFP2_ENABLE & gSFP1_ENABLE
        )
        port map(  
            iSYS_CLK        => iMC_CLK,         -- microblaze clock,only 100m
            iRESET          => iSYS_RST,        -- active high 
                   
            oMB_VERSION     => oMC_VERSION,
            iLAN_PARA_IN    => mc_pkt_para_in,
            oLAN_PARA_OUT   => mc_pkt_para_out,
                                   
            -------------lan data rx/tx fifo-----------
            iRD_REQ         => mc_rx_pkt_req,
            iRD_ERR_STAT    => mc_rx_pkt_error,
            oRD_RST         => mc_rx_rst,
            oRD_ACK         => mc_rx_pkt_ack,
            oRD_EN          => mc_rx_pkt_ren,
            iRD_DATA        => mc_rx_pkt_rdata,
            iRD_LENGTH      => mc_rx_pkt_length,  --indicate length received package(32bit) 
            
            oWR_REQ         => mc_tx_pkt_req,
            iWR_ERR_STAT    => mc_tx_pkt_error,
            oWR_RST         => mc_tx_rst,
            oWR_EN          => mc_tx_pkt_wen,
            oWR_DATA        => mc_tx_pkt_wdata,         
            oWR_LENGTH      => mc_tx_pkt_length,
            
            iUART_RX        => iMC_SER_RX,
            oUART_TX        => oMC_SER_TX
        );
    end generate mc_voip;
    
    -- for a single SFP, all the streams share same MAC address (Rx's Dst MAC, Tx's Src MAC)
    mc_pkt_para_in(0).local_mac_addr    <= iSFP1_TX_VID_ETH_CFG(0).eth_header.mac_src;
    sfp1_mc_reg_assign: for i in 0 to 5 generate
        mc_pkt_para_in(0).local_tx_ip_addr(i)  <= iSFP1_TX_VID_ETH_CFG(i).ip_header.src_ip_addr;
        mc_pkt_para_in(0).remote_tx_ip_addr(i) <= iSFP1_TX_VID_ETH_CFG(i).ip_header.dst_ip_addr;
        mc_pkt_para_in(0).remote_rx_ip_addr(i) <= iSFP1_RX_VID_ETH_CFG(i).ip_header.src_ip_addr;
        mc_pkt_para_in(0).local_rx_ip_addr(i)  <= iSFP1_RX_VID_ETH_CFG(i).ip_header.dst_ip_addr;
        mc_pkt_para_in(0).tx_stream_enable(i)  <= iSFP1_TX_VID_STRM_EN(i);
        process(txusrclk2(0))
        begin
            if (txusrclk2(0)'event and txusrclk2(0)='1') then
                sfp1_tx_vid_eth_cfg(i)  <= iSFP1_TX_VID_ETH_CFG(i);
                if (iSFP1_TX_DST_MAC_SEL(i)='0') then
                    sfp1_tx_vid_eth_cfg(i).eth_header.mac_dst <= mc_pkt_para_out(0).remote_tx_mac_addr(i);
                else
                    sfp1_tx_vid_eth_cfg(i).eth_header.mac_dst  <= iSFP1_TX_VID_ETH_CFG(i).eth_header.mac_dst;
                end if;
            end if;
        end process;
        
        
        process(txusrclk2(0))
        begin
            if (txusrclk2(0)'event and txusrclk2(0)='1') then
                sfp1_rx_vid_eth_cfg(i)      <= iSFP1_RX_VID_ETH_CFG(i);
                if (mc_pkt_para_out(0).remote_rx_mac_addr(i) /= x"000000000000") then   --multicast address
                    sfp1_rx_vid_eth_cfg(i).eth_header.mac_dst <= mc_pkt_para_out(0).remote_rx_mac_addr(i);
                else  --unicast address
                    sfp1_rx_vid_eth_cfg(i).eth_header.mac_dst  <= iSFP1_RX_VID_ETH_CFG(i).eth_header.mac_dst;
                end if;
            end if;
        end process;
    end generate sfp1_mc_reg_assign;  

    -- for a single SFP, all the streams share same MAC address (Rx's Dst MAC, Tx's Src MAC)
    mc_pkt_para_in(1).local_mac_addr    <= iSFP2_TX_VID_ETH_CFG(0).eth_header.mac_src;
    sfp2_mc_reg_assign: for i in 0 to 5 generate
        mc_pkt_para_in(1).local_tx_ip_addr(i)  <= iSFP2_TX_VID_ETH_CFG(i).ip_header.src_ip_addr;
        mc_pkt_para_in(1).remote_tx_ip_addr(i) <= iSFP2_TX_VID_ETH_CFG(i).ip_header.dst_ip_addr;
        mc_pkt_para_in(1).remote_rx_ip_addr(i) <= iSFP2_RX_VID_ETH_CFG(i).ip_header.src_ip_addr;
        mc_pkt_para_in(1).local_rx_ip_addr(i)  <= iSFP2_RX_VID_ETH_CFG(i).ip_header.dst_ip_addr;
        mc_pkt_para_in(1).tx_stream_enable(i)  <= iSFP2_TX_VID_STRM_EN(i);
        process(txusrclk2(1))
        begin
            if (txusrclk2(1)'event and txusrclk2(1)='1') then
                sfp2_tx_vid_eth_cfg(i)  <= iSFP2_TX_VID_ETH_CFG(i);
                if (iSFP2_TX_DST_MAC_SEL(i)='0') then
                    sfp2_tx_vid_eth_cfg(i).eth_header.mac_dst   <= mc_pkt_para_out(1).remote_tx_mac_addr(i);
                else
                    sfp2_tx_vid_eth_cfg(i).eth_header.mac_dst   <= iSFP2_TX_VID_ETH_CFG(i).eth_header.mac_dst;
                end if;
            end if;
        end process;
        
        process(txusrclk2(1))
        begin
            if (txusrclk2(1)'event and txusrclk2(1)='1') then
                sfp2_rx_vid_eth_cfg(i)  <= iSFP2_RX_VID_ETH_CFG(i);
                if (mc_pkt_para_out(1).remote_rx_mac_addr(i) /= x"000000000000") then  --multicast address
                    sfp2_rx_vid_eth_cfg(i).eth_header.mac_dst <= mc_pkt_para_out(1).remote_rx_mac_addr(i);
                else  --unicast address
                    sfp2_rx_vid_eth_cfg(i).eth_header.mac_dst  <= iSFP2_RX_VID_ETH_CFG(i).eth_header.mac_dst;
                end if;
            end if;
        end process;
    end generate sfp2_mc_reg_assign;
    
    -------------debug------------
--    process(txusrclk2(0))
--    begin
--       if (txusrclk2(0)'event and txusrclk2(0)='1') then
--            tx_mac_addr_dbg1 <= sfp1_tx_vid_eth_cfg(0).eth_header.mac_dst;
--            rx_mac_addr_dbg1 <= sfp1_rx_vid_eth_cfg(0).eth_header.mac_dst;
--       end if;
--    end process;
    
--     process(txusrclk2(1))
--       begin
--          if (txusrclk2(1)'event and txusrclk2(1)='1') then
--               tx_mac_addr_dbg2 <= sfp2_tx_vid_eth_cfg(0).eth_header.mac_dst;
--               rx_mac_addr_dbg2 <= sfp2_rx_vid_eth_cfg(0).eth_header.mac_dst;
--          end if;
--       end process;
      
end RTL;





