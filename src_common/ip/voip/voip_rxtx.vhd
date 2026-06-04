
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/26  ZK          First draft
--  1.2     2018/06/29  ZK          Add gSD_BUS_20b
--  1.3     2019/02/22  ZK          Support auto scan mechanism
--                                  Support status for stream active
--  1.4     2019/05/24  ZK          Trigger iSCAN_TRIGGER port of eth_rx_axis by stream_active(0) automatically
--  1.5     2019/05/28  ZK          Revise the generation method of Scan Trigger
--  1.6     2019/06/15  ZK          Support PIT detection
--  1.7     2019/08/07  ZK          Support ST2110-20/30
--  1.8     2019/08/09  ZK          Add ports for ST2110 A/V measurement
--  1.9     2019/09/30  ligx        Split iRTP_TS_VID over two independent port iRTP_TS_VID_2022 and iRTP_TS_VID_2110
--  1.10    2019/11/07  ligx        Support ETH RX buffered
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.array_data_pkg.all;
use work.ddr32_intf_pkg.all;

entity voip_rxtx is
generic(
    gRX_STRM_EN         : std_logic_vector(5 downto 0):="111111";
    gRX_BUFF_EN         : std_logic_vector(5 downto 0):="111111";
    gTX_STRM_EN         : std_logic_vector(5 downto 0):="111111";
    gSD_BUS_20b         : std_logic:='0'                    -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
    );
port (
    -- System Control and Clocks
    iSYS_RST            : in    std_logic;
    iREF_CLK27M         : in    std_logic;
    -- GTH Ports
    iMGTHRXP            : in    std_logic;
    iMGTHRXN            : in    std_logic;
    oMGTHTXP            : out   std_logic;
    oMGTHTXN            : out   std_logic;
    -- SFP+ Control Ports
    iSFP_LOSS           : in    std_logic;
    iSFP_MOD_ABSENT     : in    std_logic;
    iSFP_TX_FAULT       : in    std_logic;
    oSFP_TX_DISABLE     : out   std_logic;
    -- AXIS Status
    iAXIS_RX_PKT_NUM_CLR: in    std_logic;                          -- active high to clear oSFP_RX_PKT_NUM
    oAXIS_RX_PKT_NUM    : out   std_logic_vector(31 downto 0);      -- total packets received
    oAXIS_RX_BW         : out   std_logic_vector(13 downto 0);      -- rx bandwidth, active data counted within 10000 clocks (Mbps)
    oAXIS_RX_ACTIVE     : out   std_logic;                          -- indicate if there is active stream packet within 1s time window. 
    oAXIS_TX_BW         : out   std_logic_vector(13 downto 0);      -- tx bandwidth, active data counted within 10000 clocks (Mbps)
    oAXIS_TX_ACTIVE     : out   std_logic;                          -- indicate if there is active stream packet within 1s time window. 
    -- Interface to shared_clocking_wrapper
    iS_AXI_ACLK         : in    std_logic;              -- AXI Lite Clock, DRP clock etc, like 50MHz
    iCORECLK            : in    std_logic;
    iARESET_CORECLK     : in    std_logic;
    iGTTXRESET          : in    std_logic;
    iGTRXRESET          : in    std_logic;
    iTXUSERRDY          : in    std_logic;
    iTXUSRCLK           : in    std_logic;
    iTXUSRCLK2          : in    std_logic;
    iRESET_COUNTER_DONE : in    std_logic;
    iQPLL0LOCK          : in    std_logic;
    iQPLL0OUTCLK        : in    std_logic;
    iQPLL0OUTREFCLK     : in    std_logic;
    oQPLL0RESET         : out   std_logic;
    oRESET_TX_BUFG_GT   : out   std_logic;
    oTXOUTCLK           : out   std_logic;
    -- ETH core status
    oRX_RESETDONE       : out   std_logic;
    oTX_RESETDONE       : out   std_logic;
    -----------------------------------------------------
    -- Microblaze Interface
    -----------------------------------------------------
    iMC_CLK             : in    std_logic;
    -- Rx
    iMC_RX_RST          : in    std_logic;                          -- this reset should be controlled by MC, to clear the FIFO once oMC_RX_PKT_ERROR are asserted
    oMC_RX_PKT_REQ      : out   std_logic;                          -- active high indicates there is a pakcet available
    oMC_RX_PKT_LENGTH   : out   std_logic_vector(10 downto 0);     -- entire eth packet length counted in bytes
    iMC_RX_PKT_ACK      : in    std_logic;                          -- one-clock high to indicates reading is completed
    iMC_RX_PKT_REN      : in    std_logic;                          -- one-clock high
    oMC_RX_PKT_RDATA    : out   std_logic_vector(31 downto 0);     -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
    oMC_RX_PKT_ERROR    : out   std_logic_vector(3 downto 0);       -- b0: packet start flag error; b1: buffer full error
    -- Tx
    iMC_TX_RST          : in    std_logic;                          -- this reset should be controlled by MC, to clear the FIFO once oMC_TX_PKT_ERROR are asserted
    iMC_TX_PKT_REQ      : in    std_logic;                          -- low-to-high for a request
    iMC_TX_PKT_LENGTH   : in    std_logic_vector(10 downto 0);     -- counted in byte, should be integer of 4 and ready before iPKT_REQ is high
    iMC_TX_PKT_WEN      : in    std_logic; 
    iMC_TX_PKT_WDATA    : in    std_logic_vector(31 downto 0);
    oMC_TX_PKT_ERROR    : out   std_logic_vector(3 downto 0);
    -----------------------------------------------------
    -- Video Rx Stream (only array 0-5 are useful)
    -----------------------------------------------------
    -- Auto Scan Interface
    iSCAN_HOST_CLK      : in    std_logic;
    iSCAN_ENABLE        : in    std_logic;                      -- enable auto scan
    iSCAN_TRIGGER       : in    std_logic;                          -- low-to-high to trigger a scan
    oSCAN_RUNNING       : out   std_logic;                          -- high to indicate scan is running
    iSCAN_RAM_ADDR      : in    std_logic_vector(4 downto 0);       -- RAM read address
    oSCAN_RAM_DATA      : out   std_logic_vector(31 downto 0);      -- RAM read data
    -- filter control
    iRX_VID_STRM_MASK   : in    tD16_x8;                            -- eth filter mask enable bits
    iRX_VID_ETH_CFG     : in    tETH_PACKET_x8;                     -- eth configuration for filtering proper video stream packets
    iVID_CE             : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    -- video stream
    iRX_VID_CLK         : in    tD1_x8;
    oRX_VID_CE          : out   tD1_x8;
    oRX_VID_DATA        : out   tD20_x8;
    oRX_VID_PRES        : out   tD1_x8;     
    oRX_VID_STD         : out   tD9_x8;
    oRX_VID_BUFF_FULL   : out   tD1_x8;
    -- st2110 audio stream
    oRX_AUD_VALID       : out   tD1_x8;
    oRX_AUD_CHAN        : out   tD4_x8;
    oRX_AUD_DATA        : out   tD24_x8;
    oRX_AUD_PRES        : out   tD1_x8;
    oRX_A2V_STATUS      : out   tD32_x8;        -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done; 
    -- eth info
    oRX_RTP_SEQ_NUM     : out   tD16_x8;
    oRX_RTP_SEQ_NUM_ERR : out   tD8_x8;         -- Seq Num Error Counter, reset by iETH_PKT_NUM_CLR
    oRX_RTP_TIMESTAMP   : out   tD32_x8;
    iRX_VID_PKT_NUM_CLR : in    tD1_x8;
    oRX_VID_PKT_NUM     : out   tD16_x8;        -- Video packet number for each streaming
    oRX_VID_HBRMP_HD    : out   tHBRMP_HEADER_x8;-- Video HBRMP header info
    oPKT_IS_ST2110      : out   tD1_x8;
    -- PIT measurement
    oRX_PIT_MAX         : out   tD16_x8; 
    oRX_PIT_MIN         : out   tD16_x8; 
    oRX_PIT_MAX_US      : out   tD24_x8; 
    oRX_PIT_MIN_US      : out   tD8_x8; 
    -----------------------------------------------------
    -- Video Tx Stream (only array 0-5 are useful)
    -----------------------------------------------------
    -- timestamp (identical for all channels)
    iRTP_TS_VID_2022    : in    std_logic_vector(31 downto 0);  -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
    iRTP_TS_VID_2110    : in    std_logic_vector(31 downto 0); 
    iRTP_TS_AUD         : in    std_logic_vector(31 downto 0);  -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
    -- controls
    iTX_VID_STRM_EN     : in    tD1_x8;                             -- tx video streaming enable
    iTX_VID_STRM_2110   : in    tD1_x8;
    iTX_VID_ETH_CFG     : in    tETH_PACKET_x8;                     -- video packets header configurations
    -- video stream
    iTX_VID_CLK         : in    tD1_x8;     
    iTX_VID_CE          : in    tD1_x8;
    iTX_VID_DATA        : in    tD20_x8;
    iTX_VID_PRES        : in    tD1_x8;
    iTX_VID_STD         : in    tD9_x8;
    -- audio stream (for ST2110)
    iAUD_CLK48M         : in    tD1_x8;
    iAUD_VALID          : in    tD1_x8;
    iAUD_CHAN           : in    tD4_x8;
    iAUD_DATA           : in    tD24_x8;
    iAUD_CUVZ           : in    tD4_x8;
    
    -- ETH RX Buffer control
    iETH_RX_BUFF_EN     : in    tD1_x8;
    iETH_RX_BUFF_FRM    : in    tD8_x8;
    
    -- DDR32 APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   tARBITER32_CMD_GRP;
    iAPP_WR_ACK         : in    tARBITER32_CMD_GRP;
    oAPP_WR_ADDR        : out   tARBITER32_ADDR_GRP;
    oAPP_WR_DATA        : out   tARBITER32_DATA_GRP;
    oAPP_RD_REQ         : out   tARBITER32_CMD_GRP;
    iAPP_RD_ACK         : in    tARBITER32_CMD_GRP;
    oAPP_RD_ADDR        : out   tARBITER32_ADDR_GRP;
    iAppRdDataVal       : in    tARBITER32_CMD_GRP;
    iAPP_RD_DATA        : in    tARBITER32_DATA_GRP
);
end voip_rxtx;

architecture RTL of voip_rxtx is

    signal sfp_signal_detect    : std_logic;

    signal tx_axis_aresetn      : std_logic;
    signal s_axis_tx_tdata      : std_logic_vector(63 DOWNTO 0);
    signal s_axis_tx_tkeep      : std_logic_vector(7 DOWNTO 0);
    signal s_axis_tx_tvalid     : std_logic;
    signal s_axis_tx_tuser      : std_logic_vector(127 DOWNTO 0);
    signal tx_ifg_delay         : std_logic_vector(7 DOWNTO 0);
    signal s_axis_tx_tlast      : std_logic;
    signal s_axis_tx_tready     : std_logic;
        
    signal rx_axis_aresetn      : std_logic;        
    signal m_axis_rx_tdata      : std_logic_vector(63 DOWNTO 0);
    signal m_axis_rx_tkeep      : std_logic_vector(7 DOWNTO 0);
    signal m_axis_rx_tvalid     : std_logic;
    signal m_axis_rx_tuser      : std_logic;
    signal m_axis_rx_tlast      : std_logic;
        
    signal pcspma_status        : std_logic_vector(7 DOWNTO 0);
    signal s_axi_aresetn        : std_logic;
    signal s_axi_awaddr         : std_logic_vector(10 DOWNTO 0);
    signal s_axi_awvalid        : std_logic;
    signal s_axi_awready        : std_logic;
    signal s_axi_wdata          : std_logic_vector(31 DOWNTO 0);
    signal s_axi_wvalid         : std_logic;
    signal s_axi_wready         : std_logic;
    signal s_axi_bresp          : std_logic_vector(1 DOWNTO 0);
    signal s_axi_bvalid         : std_logic;
    signal s_axi_bready         : std_logic;
    signal s_axi_araddr         : std_logic_vector(10 DOWNTO 0);
    signal s_axi_arvalid        : std_logic;
    signal s_axi_arready        : std_logic;
    signal s_axi_rdata          : std_logic_vector(31 DOWNTO 0);
    signal s_axi_rvalid         : std_logic;
    signal s_axi_rresp          : std_logic_vector(1 DOWNTO 0);
    signal s_axi_rready         : std_logic;
    
    signal tx_statistics_valid  : std_logic;
    signal tx_statistics_vector : std_logic_vector(25 DOWNTO 0);
    signal rx_statistics_valid  : std_logic;
    signal rx_statistics_vector : std_logic_vector(29 DOWNTO 0);
    
    signal timer_1s             : std_logic;
    signal stream_valid         : std_logic_vector(1 DOWNTO 0);
    signal stream_act_i         : std_logic_vector(1 DOWNTO 0);
    signal stream_active        : std_logic_vector(1 DOWNTO 0);
    
    signal scan_trigger_d1      : std_logic;
    signal scan_trigger_d2      : std_logic;
    signal scan_trigger_up      : std_logic;
    signal strm_rx_act_d1       : std_logic;
    signal strm_rx_act_d2       : std_logic;
    signal strm_rx_act_up       : std_logic;
    signal scan_trigger_all     : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of s_axis_tx_tdata     : signal is "true";
--    attribute mark_debug of s_axis_tx_tkeep     : signal is "true";
--    attribute mark_debug of s_axis_tx_tvalid    : signal is "true";
--    attribute mark_debug of s_axis_tx_tlast     : signal is "true";
--    attribute mark_debug of s_axis_tx_tready    : signal is "true";
            
--    attribute mark_debug of m_axis_rx_tdata     : signal is "true";
--    attribute mark_debug of m_axis_rx_tkeep     : signal is "true";
--    attribute mark_debug of m_axis_rx_tvalid    : signal is "true";
--    attribute mark_debug of m_axis_rx_tlast     : signal is "true";
                      
begin
    
    ----------------------------------------------------------------------------------
    -- ETH GTH
    ----------------------------------------------------------------------------------    
    -- refer to the section "Port Description" in Chapter 2 of PG157
    -- refer to "Table 3-1: Transmit and Receive Clock Sources" of PG157
    sfp_signal_detect   <= not (iSFP_LOSS or iSFP_MOD_ABSENT);
    tx_axis_aresetn     <= not iSYS_RST;
    rx_axis_aresetn     <= not iSYS_RST;
    s_axi_aresetn       <= not iSYS_RST;
    
    s_axis_tx_tuser     <= (others=>'0');
    tx_ifg_delay        <= (others=>'0');
    axi_10g_ethernet_inst: entity work.axi_10g_ethernet_0
    port map (
        -- Serial Data Ports
        txp                 => oMGTHTXP,       -- : OUT std_logic;
        txn                 => oMGTHTXN,       -- : OUT std_logic;
        rxp                 => iMGTHRXP,       -- : IN std_logic;
        rxn                 => iMGTHRXN,       -- : IN std_logic;
            
        -- Optical Module Interface Ports
        signal_detect       => sfp_signal_detect,       -- : IN std_logic;
        tx_fault            => iSFP_TX_FAULT,           -- : IN std_logic;
        tx_disable          => oSFP_TX_DISABLE,         --: OUT std_logic;
        
        -- AXI4-Stream Transmit Interface (running at txusrclk2)
        tx_axis_aresetn     => tx_axis_aresetn,         -- : IN std_logic;
        s_axis_tx_tdata     => s_axis_tx_tdata,         -- : IN std_logic_vector(63 DOWNTO 0);
        s_axis_tx_tkeep     => s_axis_tx_tkeep,         -- : IN std_logic_vector(7 DOWNTO 0);
        s_axis_tx_tvalid    => s_axis_tx_tvalid,        -- : IN std_logic;
        s_axis_tx_tuser     => s_axis_tx_tuser,         -- : IN std_logic_vector(127 DOWNTO 0);
        tx_ifg_delay        => tx_ifg_delay,            -- : IN std_logic_vector(7 DOWNTO 0);-- Configures Interframe Gap adjustment between packets
        s_axis_tx_tlast     => s_axis_tx_tlast,         -- : IN std_logic;
        s_axis_tx_tready    => s_axis_tx_tready,        -- : OUT std_logic;
        
        -- AXI4-Stream Receive Interface (running at txusrclk2)
        rx_axis_aresetn     => rx_axis_aresetn,         -- : IN std_logic;        
        m_axis_rx_tdata     => m_axis_rx_tdata,         -- : OUT std_logic_vector(63 DOWNTO 0);
        m_axis_rx_tkeep     => m_axis_rx_tkeep,         -- : OUT std_logic_vector(7 DOWNTO 0);
        m_axis_rx_tvalid    => m_axis_rx_tvalid,        -- : OUT std_logic;
        m_axis_rx_tuser     => m_axis_rx_tuser,         -- : OUT std_logic;
        m_axis_rx_tlast     => m_axis_rx_tlast,         -- : OUT std_logic;
        
        -- Flow Control Interface (IEEE 802.3)
        s_axis_pause_tvalid => '0',                     -- : IN std_logic;        
        s_axis_pause_tdata  => (others=>'0'),           -- : IN std_logic_vector(15 DOWNTO 0);
        
        -- Clock and Reset Ports
        areset              => iSYS_RST,                -- : IN std_logic;
        dclk                => iS_AXI_ACLK,             -- : IN std_logic;
        coreclk             => iCORECLK,                -- : IN std_logic;
        areset_coreclk      => iARESET_CORECLK,         -- : IN std_logic;
        reset_counter_done  => iRESET_COUNTER_DONE,     -- : IN std_logic;
        qpll0lock           => iQPLL0LOCK,              -- : IN std_logic;
        qpll0outclk         => iQPLL0OUTCLK,            -- : IN std_logic;
        qpll0outrefclk      => iQPLL0OUTREFCLK,         -- : IN std_logic;
        qpll0reset          => oQPLL0RESET,             -- : OUT std_logic;
        gtrxreset           => iGTRXRESET,              -- : IN std_logic;
        txuserrdy           => iTXUSERRDY,              -- : IN std_logic;
        txusrclk            => iTXUSRCLK,               -- : IN std_logic;
        txusrclk2           => iTXUSRCLK2,              -- : IN std_logic;
        txoutclk            => oTXOUTCLK,               -- : OUT std_logic;
        tx_resetdone        => oTX_RESETDONE,           -- : OUT std_logic;
        reset_tx_bufg_gt    => oRESET_TX_BUFG_GT,       -- : OUT std_logic;
        gttxreset           => iGTTXRESET,              -- : IN std_logic;
        rxrecclk_out        => open,                    -- : OUT std_logic;
        rx_resetdone        => oRX_RESETDONE,           -- : OUT std_logic;
        gt_latclk           => iS_AXI_ACLK,             -- : IN std_logic;

        
        -- PCS/PMA Miscellaneous Ports
        pcspma_status       => pcspma_status,           -- : OUT std_logic_vector(7 DOWNTO 0);
        sim_speedup_control => '0',                     -- : IN std_logic;
        
        -- AXI4-Lite Management Interface Ports
        s_axi_aclk          => iS_AXI_ACLK,             -- : IN std_logic;
        s_axi_aresetn       => s_axi_aresetn,           -- : IN std_logic;
        s_axi_awaddr        => s_axi_awaddr,            -- : IN std_logic_vector(10 DOWNTO 0);
        s_axi_awvalid       => s_axi_awvalid,           -- : IN std_logic;
        s_axi_awready       => s_axi_awready,           -- : OUT std_logic;
        s_axi_wdata         => s_axi_wdata,             -- : IN std_logic_vector(31 DOWNTO 0);
        s_axi_wvalid        => s_axi_wvalid,            -- : IN std_logic;
        s_axi_wready        => s_axi_wready,            -- : OUT std_logic;
        s_axi_bresp         => s_axi_bresp,             -- : OUT std_logic_vector(1 DOWNTO 0);
        s_axi_bvalid        => s_axi_bvalid,            -- : OUT std_logic;
        s_axi_bready        => s_axi_bready,            -- : IN std_logic;
        s_axi_araddr        => s_axi_araddr,            -- : IN std_logic_vector(10 DOWNTO 0);
        s_axi_arvalid       => s_axi_arvalid,           -- : IN std_logic;
        s_axi_arready       => s_axi_arready,           -- : OUT std_logic;
        s_axi_rdata         => s_axi_rdata,             -- : OUT std_logic_vector(31 DOWNTO 0);
        s_axi_rvalid        => s_axi_rvalid,            -- : OUT std_logic;
        s_axi_rresp         => s_axi_rresp,             -- : OUT std_logic_vector(1 DOWNTO 0);
        s_axi_rready        => s_axi_rready,            -- : IN std_logic;
        
        -- Statistics Vector Signals (running at txusrclk2)
        tx_statistics_valid => tx_statistics_valid,  -- : OUT std_logic;
        tx_statistics_vector=> tx_statistics_vector, -- : OUT std_logic_vector(25 DOWNTO 0);
        rx_statistics_valid => rx_statistics_valid,  -- : OUT std_logic;
        rx_statistics_vector=> rx_statistics_vector, -- : OUT std_logic_vector(29 DOWNTO 0)
          
        -- IEEE 1588 Transmitted Timestamp Ports
        m_axis_tx_ts_tdata  => open,                -- : OUT std_logic_vector(127 DOWNTO 0);
        m_axis_tx_ts_tvalid => open,                -- : OUT std_logic;
        -- IEEE 1588 Received Timestamp Ports
        m_axis_rx_ts_tdata  => open,                -- : OUT std_logic_vector(127 DOWNTO 0);
        m_axis_rx_ts_tvalid => open,                -- : OUT std_logic;
        -- IEEE 1588 System Timer Ports
        systemtimer_clk     => '0',                 -- : IN std_logic;
        systemtimer_s_field => (others=>'0'),       -- : IN std_logic_vector(47 DOWNTO 0);
        systemtimer_ns_field=> (others=>'0'),       -- : IN std_logic_vector(31 DOWNTO 0);
                 
        -- Interrupt Signal
        xgmacint            => open                 -- : OUT std_logic;
    );
    
    ----------------------------------------------------------------------------------
    -- RX
    ---------------------------------------------------------------------------------- 
    eth_rx_axis_inst: entity work.eth_rx_axis
    generic map(
        gSTRM_VID_EN    => gRX_STRM_EN,
        gSTRM_BUFF_EN   => gRX_BUFF_EN,
        gSD_BUS_20b     => gSD_BUS_20b      -- configure oVID_DATA is 20b (13.5MHz) or 10b (27MHz) for SD format
        )
    port map(
        iSYS_RESET      => (not rx_axis_aresetn),
        -- ETH Packets
        iAXIS_CLK       => iTXUSRCLK2,
        iAXIS_RX_TVALID => m_axis_rx_tvalid,
        iAXIS_RX_DATA   => m_axis_rx_tdata,
        iAXIS_RX_TKEEP  => m_axis_rx_tkeep,
        iAXIS_RX_TLAST  => m_axis_rx_tlast,
        oAXIS_RX_BW     => oAXIS_RX_BW,
        -- ETH Packets Info
        iETH_PKT_NUM_CLR=> iAXIS_RX_PKT_NUM_CLR,        -- active high to clear oETH_PKT_NUM
        oETH_PKT_NUM    => oAXIS_RX_PKT_NUM,             -- total ETH packets received in this port
        -- MC Interface
        iMC_RST         => iMC_RX_RST,              -- this reset should be controlled by MC as well, to clear the FIFO once oMC_ethtx_mc_pkt_rstOR are asserted
        iMC_CLK         => iMC_CLK,
        oMC_PKT_READY   => oMC_RX_PKT_REQ,          --: out   std_logic;                      -- active high indicates there is a pakcet available
        oMC_PKT_LENGTH  => oMC_RX_PKT_LENGTH,       --: out: out   std_logic_vector(10 downto 0);  -- entire eth packet length counted in bytes
        iMC_PKT_ACK     => iMC_RX_PKT_ACK,          -- one-clock high to indicates reading is completed
        iMC_PKT_REN     => iMC_RX_PKT_REN,          -- one-clock high
        oMC_PKT_RDATA   => oMC_RX_PKT_RDATA,        --: out: out   std_logic_vector(31 downto 0);  -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
        oMC_PKT_ERROR   => oMC_RX_PKT_ERROR,        --: out: out   std_logic_vector(1 downto 0);   -- b0: packet start flag error; b1: buffer full error
        -- Auto Scan Interface
        iSCAN_HOST_CLK  => iSCAN_HOST_CLK,
        iSCAN_ENABLE    => iSCAN_ENABLE,            -- enable auto scan
        iSCAN_TRIGGER   => scan_trigger_all,        -- low-to-high to trigger a scan
        oSCAN_RUNNING   => oSCAN_RUNNING,           -- high to indicate scan is running
        iSCAN_RAM_ADDR  => iSCAN_RAM_ADDR,          -- RAM read address
        oSCAN_RAM_DATA  => oSCAN_RAM_DATA,          -- RAM read data
        -- Video Streaming Controls (b[5:0] for video streaming; b[7:6] unused)
        iVID_PA_MASK    => iRX_VID_STRM_MASK,
        iVID_PA_ETH     => iRX_VID_ETH_CFG,
        iVID_CE         => iVID_CE,
        -- Video Out
        iVID_CLK        => iRX_VID_CLK,
        oVID_CE         => oRX_VID_CE,
        oVID_DATA       => oRX_VID_DATA,
        oVID_PRES       => oRX_VID_PRES,
        oVID_STD        => oRX_VID_STD,
        oVID_BUFF_FULL  => oRX_VID_BUFF_FULL,
        -- ST2110 Audio Output
        iAUD_CLK48M     => iAUD_CLK48M,
        oAUD_VALID      => oRX_AUD_VALID,
        oAUD_CHAN       => oRX_AUD_CHAN,
        oAUD_DATA       => oRX_AUD_DATA,
        oAUD_PRES       => oRX_AUD_PRES,
        oA2V_STATUS     => oRX_A2V_STATUS,          -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done; 
        -- Info
        oRTP_SEQ_NUM    => oRX_RTP_SEQ_NUM,
        oRTP_SEQ_NUM_ERR=> oRX_RTP_SEQ_NUM_ERR,
        oRTP_TIMESTAMP  => oRX_RTP_TIMESTAMP,
        iVID_PKT_NUM_CLR=> iRX_VID_PKT_NUM_CLR,
        oVID_PKT_NUM    => oRX_VID_PKT_NUM,         -- Video packet number for each streaming
        oVID_HBRMP_HD   => oRX_VID_HBRMP_HD,        -- Video HBRMP header info
        oPKT_IS_ST2110  => oPKT_IS_ST2110,
        -- PIT Measurement
        iREF_CLK27M     => iREF_CLK27M,
        oPIT_MAX        => oRX_PIT_MAX,
        oPIT_MIN        => oRX_PIT_MIN,
        oPIT_MAX_US     => oRX_PIT_MAX_US,
        oPIT_MIN_US     => oRX_PIT_MIN_US,
        
        -- ETH RX Buffer control
        iETH_RX_BUFF_EN     => iETH_RX_BUFF_EN,
        iETH_RX_BUFF_FRM    => iETH_RX_BUFF_FRM,
        -- DDR32 APP Interface
        iAPP_CLK            => iAPP_CLK,
        oAPP_WR_REQ         => oAPP_WR_REQ,
        iAPP_WR_ACK         => iAPP_WR_ACK,
        oAPP_WR_ADDR        => oAPP_WR_ADDR,
        oAPP_WR_DATA        => oAPP_WR_DATA,
        oAPP_RD_REQ         => oAPP_RD_REQ,
        iAPP_RD_ACK         => iAPP_RD_ACK,
        oAPP_RD_ADDR        => oAPP_RD_ADDR,
        iAppRdDataVal       => iAppRdDataVal,
        iAPP_RD_DATA        => iAPP_RD_DATA
        
    );
    -- scan trigger control
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            scan_trigger_d1 <= iSCAN_TRIGGER;
            scan_trigger_d2 <= scan_trigger_d1;
            scan_trigger_up <= scan_trigger_d1 and (not scan_trigger_d2);
            strm_rx_act_d1  <= stream_active(0);
            strm_rx_act_d2  <= strm_rx_act_d1;
            strm_rx_act_up  <= strm_rx_act_d1 and (not strm_rx_act_d2);
            scan_trigger_all<= scan_trigger_up or strm_rx_act_up;
        end if;
    end process;
    
    ----------------------------------------------------------------------------------
    -- TX
    ----------------------------------------------------------------------------------     
    eth_tx_axis_inst: entity work.eth_tx_axis
    generic map(
        gSTRM_VID_EN    => gTX_STRM_EN,
        gSD_BUS_20b     => gSD_BUS_20b              -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
        )
    port map(
        -- General
        iSYS_RESET      => (not tx_axis_aresetn),
        iRTP_TS_VID_2022    => iRTP_TS_VID_2022,         -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
        iRTP_TS_VID_2110    => iRTP_TS_VID_2110,
        iRTP_TS_AUD     => iRTP_TS_AUD,         -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
        -- MC Pakcet Bus
        iMC_PKT_RST     => iMC_TX_RST,
        iMC_PKT_CLK     => iMC_CLK,     -- should be mc clock
        iMC_PKT_REQ     => iMC_TX_PKT_REQ,             -- low-to-high for a request
        iMC_PKT_LENGTH  => iMC_TX_PKT_LENGTH,   -- counted in byte, should be integer of 4 and ready before iPKT_REQ is high
        iMC_PKT_WEN     => iMC_TX_PKT_WEN,
        iMC_PKT_WDATA   => iMC_TX_PKT_WDATA,
        oMC_PKT_ERROR   => oMC_TX_PKT_ERROR,
        -- Video Streaming Controls
        iVID_STRM_EN    => iTX_VID_STRM_EN,      -- b[5:0] for video streaming client; b[7:6] unused
        iVID_STRM_2110  => iTX_VID_STRM_2110,
        iVID_ETH_CFG    => iTX_VID_ETH_CFG,      -- array [5:0] for video streaming client                    
        -- Video Bus (only bus 0-5 are useful)
        iVID_CLK        => iTX_VID_CLK,
        iVID_CE         => iTX_VID_CE,
        iVID_DATA       => iTX_VID_DATA,
        iVID_PRES       => iTX_VID_PRES,
        iVID_STD        => iTX_VID_STD,
        -- Audio Bus (for ST2110, only bus 0-5 are useful)
        iAUD_CLK48M     => iAUD_CLK48M,
        iAUD_VALID      => iAUD_VALID,
        iAUD_CHAN       => iAUD_CHAN,
        iAUD_DATA       => iAUD_DATA,
        iAUD_CUVZ       => iAUD_CUVZ,
        -- ETH Core AXIS Interface
        iAXIS_CLK       => iTXUSRCLK2,
        oAXIS_TX_TVALID => s_axis_tx_tvalid,
        oAXIS_TX_DATA   => s_axis_tx_tdata,
        oAXIS_TX_TKEEP  => s_axis_tx_tkeep,
        oAXIS_TX_TLAST  => s_axis_tx_tlast,
        iAXIS_TX_TREADY => s_axis_tx_tready,
        oAXIS_TX_BW     => oAXIS_TX_BW
    );

    ----------------------------------------------------------------------------------
    -- Stream Active Indicator
    ---------------------------------------------------------------------------------- 
    clock_timer_inst: entity work.clock_timer
    port map(
        iRESET          => '0',                      -- low-to-high to reset
        iREFCLK         => iTXUSRCLK2,
        iREFCLK_1M_DIV  => conv_std_logic_vector(156-1,10),  -- value to divide iREFCLK to 1MHz
        oTIMER_1US      => open,
        oTIMER_1MS      => open,
        oTIMER_1S       => timer_1s
    );
    stream_valid(0) <= m_axis_rx_tvalid;
    stream_valid(1) <= s_axis_tx_tvalid;
    oAXIS_RX_ACTIVE <= stream_active(0);
    oAXIS_TX_ACTIVE <= stream_active(1);
    stream_act_capt: for i in 0 to 1 generate
        process(iTXUSRCLK2)
        begin
            if (iTXUSRCLK2'event and iTXUSRCLK2='1') then
                if (timer_1s='1') then
                    stream_act_i(i) <= '0';
                    stream_active(i)<= stream_act_i(i);
                elsif (stream_valid(i)='1') then
                    stream_act_i(i) <= '1';
                end if;
            end if;
        end process;
    end generate stream_act_capt;
                
end RTL;





