--*******************************************************************************************************************
--  Description:
--      For VOIP option, SDI 1&2 use CPLL. For other options, SDI 1&2 use QPLL. All other SDI ports use QPLL.
--      If SDI 1&2 uses CPLL, whenever the transmitter clock rate is changed (148.5 <-> 148.35), it will affects
--      the receiver instantly.
--      
--  Note:
--      gREFCLK0_N(i): '1' gREFCLK0 is 148M5 while gREFCLK1 is 148M35
--                     '0' gREFCLK0 is 148M35 while gREFCLK1 is 148M5
--      qpll0:148.5M; qpll1:148.35m
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.0     2017/12/08  ligx        first draft
--  1.1     2018/01/18  ligx        replace drp controller with kugth_uhdsdi_control
--  1.2     2018/01/23  ligx        txrate_in port of gth set "011" ,divide 4 generate 148M clk
--  1.3     2018/02/26  ZK          Add iDEBUG_IN port and use it to reset GTP or GTP Tx channel
--  1.4     2018/04/26  ZK          Add port iTX_VID_VPLD
--  1.5     2018/05/17  ligx        reset tx_gth after video standard changed
--  1.6     2018/05/19  ZK          Change the generation way of tx_std_x
--  1.7     2018/05/30  ZK          Extend tx_std_xcnt to wait 128ms
--  1.8     2018/06/13  ligx        replaced gtwizard_ultrascale_0 with ultrascale_0_gthe3_channel_wrapper
--  1.9     2018/06/21  ZK          Reset Tx GTH by tx_rate_x only
--  1.10    2018/07/05  ZK          Add gTX_INFO_EN
--                                  Add sys_rst to release reset after everything outside is stable 
--  1.11    2018/07/06  ZK			Support using CPLL for SDI 1&2 to support VOIP
--  1.12    2018/08/15  ZK          Extend to 12 channels for RB8S
--  1.13    2018/09/05  ZK          Change the DRP module to kugth_uhdsdi_control_3g
--                                  Change the data width to 40b in ultrascale_0_gthe3_channel_wrapper
--  1.14    2018/09/21  ZK          Active mark_debug for signals gth_rxdata and gth_txdata for clock timing constrains
--  1.15    2019/01/08  ZK          Disable EDH insertion on Tx path
--  1.16    2019/05/31  ligx        Support Level B dual link
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library UNISIM;
use UNISIM.VCOMPONENTS.ALL;

library work;
--use work.smpte_4k_pkg.all;
use work.smpteHD3g_pkg.all;
use work.GTHio_pkg.all;
use work.array_data_pkg.all;

--***************************** Entity Declaration ****************************

entity GTHio is
generic
(
    gSDI_MAX_NUM    : integer   := 12;  
    gREFCLK0_N      : std_logic_vector(2 downto 0) :="111";         -- 10channels bit0:1,2; bit1:3,4,5,6; bit2:7,8,9,10
    gUSE_CPLL       : std_logic_vector(11 downto 0):= X"000";       -- only bit [1:0] could be set as 11b or 00b, all other configurations are forbidden
    gRX_CH_EN       : std_logic_vector(11 downto 0):= X"00F";    
    gTX_CH_EN       : std_logic_vector(11 downto 0):= X"00F";
    gRX_CH_DL_EN    : std_logic_vector(11 downto 0):= X"00F";
    gTX_INFO_EN     : std_logic_vector(11 downto 0):= X"00F"        -- insert VPLD/LN/CRC on SDI output 
);
port
(
    iCLK_27M        : in    std_logic;
    iSYS_RST        : in    std_logic;
    -- GTP IOs
    iQPLL0_CLK      : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll0 clk_out on COMMON primitives;148.5M
    iQPLL1_CLK      : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll1 clk_out on COMMON primitives;148.35M
    iQPLL0_REFCLK   : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll0 refclk_out on COMMON primitives
    iQPLL1_REFCLK   : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll1 refclk_out on COMMON primitives
    iQPLL0_LOCK     : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll0 lock on COMMON primitives
    iQPLL1_LOCK     : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      --from qpll1 lock on COMMON primitives
    
    iGTH_RX_P       : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);      
    iGTH_RX_N       : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    oGTH_TX_P       : out   std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    oGTH_TX_N       : out   std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    iGTH_PDN        : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    -- port for using CPLL (current design only suitable for RB8 main-board)
    -- only bit [1:0] are useful 
    iGT_SOUTH_REFCLK0:in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);     -- reference clock input, 148.5MHz
    iGT_SOUTH_REFCLK1:in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);     -- reference clock input, 148.35MHz
    
    -- GTH Controls
    iGTH_LOOP_EN    : in    std_logic;                      -- force loop back
    
    -- Video Rx
    oRX_VID_CLK     : out   tD1_x12;                        -- 148MHz@SD/3G; 74MHz@HD
    oRX_VID_CLK_EN  : out   tD1_x12;                        -- 27M@SD; '1'@HD/3G
    oRX_VID_DATA    : out   tD20_x12;
    oRX_PRES        : out   tD1_x12;                        -- presence
    oRX_SMTEP_STD   : out   tD8_x12;
    oRX_LEVELB_DL   : out   tD1_x12;                        -- '1':levle B dual link       
    -- Video Tx
    oTX_VID_CLK     : out   tD1_x12;                        -- 148MHz
    oTX_VID_CLK_EN  : out   tD1_x12;                        -- 27M@SD; 74M@HD; '1'@3G           
    iTX_VID_DATA    : in    tD20_x12;
    iTX_VID_STD     : in    tD8_x12;
    iTX_VID_VPLD    : in    tD32_x12;                       -- msb:lsb => byte 1:4
    
    -- Debug Ports
    iDEBUG_IN       : in    std_logic_vector(31 downto 0);-- b0: reset all GTPs; b1: reset Tx channels of all GTPs
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end GTHio;

architecture RTL of GTHio is 
    
    constant cREFCLK0_N             : std_logic_vector(9 downto 0) :=  gREFCLK0_N(2) & gREFCLK0_N(2) & gREFCLK0_N(2) & gREFCLK0_N(2) &
                                                                        gREFCLK0_N(1) & gREFCLK0_N(1) & gREFCLK0_N(1) & gREFCLK0_N(1) &
                                                                        gREFCLK0_N(0) & gREFCLK0_N(0);

    signal clk_27m                  : std_logic_vector(0 downto 0);
    signal timer_1ms                : std_logic; 
    signal timer_1s                 : std_logic;
    signal timer_1ms_cnt            : std_logic_vector(9 downto 0);
    signal sys_rst                  : std_logic;
    signal sys_rst_cnt              : std_logic_vector(2 downto 0);
    signal loopback_in              : std_logic_vector(2 downto 0);
    ---------------------------------------------------------------------------------------------
    -- GTH
    ---------------------------------------------------------------------------------------------
    signal gth_reset_in             : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal gth_rx_pd                : tD2_x12;
    signal gth_tx_pd                : tD2_x12;
    signal gth_rxpll_src_sel        : tD2_x12;
    signal gth_rxsys_src_sel        : tD2_x12;
    signal gth_txpll_src_sel        : tD2_x12;
    signal gth_txsys_src_sel        : tD2_x12;
    signal gth_txcpll_src_sel       : tD3_x12;
    
    signal gth_qpll0_lock           : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll0_lock_d1        : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll0_lock_d2        : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll1_lock           : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll1_lock_d1        : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll1_lock_d2        : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_qpll_lock_fe         : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
        
    signal gth_rxreset              : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxreset_sync_d1      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxreset_sync_d2      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxreset_sync_d3      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxreset_sync_d4      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal gth_rx_datapath_reset    : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rx_resetdone         : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxcdrhold            : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_rxcdr_stable_out     : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gthrxdata_out            : tD40_x12;
    signal gth_rxdata               : tD20_x12;
    signal gth_rxrate               : tD3_x12;
    signal gth_rxrate_done          : std_logic_vector(gSDI_MAX_NUM-1 downto 0);        
    
    signal gth_rx_change_fail_out   : std_logic_vector(gSDI_MAX_NUM-1 downto 0);        --20220119 add this signal gth_rx_change_fail_out for debug
    signal gth_rx_change_done_out   : std_logic_vector(gSDI_MAX_NUM-1 downto 0);        --20220119 add this signal gth_rx_change_done_out for debug
    
    signal gth_tx_resetdone         : std_logic_vector(gSDI_MAX_NUM-1 downto 0);  
    signal gth_txreset              : std_logic_vector(gSDI_MAX_NUM-1 downto 0); 
    signal gth_txreset_sync_d1      : std_logic_vector(gSDI_MAX_NUM-1 downto 0); 
    signal gth_txreset_sync_d2      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_txreset_sync_d3      : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_txreset_sync_d4      : std_logic_vector(gSDI_MAX_NUM-1 downto 0); 
    
    signal gth_txdata_in            : tD40_x12;     
    signal gth_txdata               : tD20_x12;
    signal gth_txrate               : tD3_x12;
    
    --signal gth_drp_rst              : tD1_x12;
    signal gth_drp_addr             : tD9_x12;
    signal gth_drp_din              : tD16_x12;
    signal gth_drp_en               : std_logic_vector(gSDI_MAX_NUM-1 downto 0);        
    signal gth_drp_wen              : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_drp_ready            : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal gth_drp_dout             : tD16_x12;    
    
    signal rx_rst                   : tD1_x12;
    signal rx_mode_drp              : tD3_x12;
    signal rx_mode                  : tD2_x12;
    signal rx_clk_en                : tD1_x12;
    signal rx_data                  : tD20_x12;
    signal rx_pres                  : tD1_x12;
    signal rx_smpte_std             : tD8_x12;
    signal rx_levelb_dl             : tD1_x12;
    
    signal rx_clk                   : std_logic_vector(gSDI_MAX_NUM-1 downto 0);     
    signal rxoutclk_out             : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal tx_clk                   : std_logic_vector(gSDI_MAX_NUM-1 downto 0);   
    signal txoutclk_out             : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal tx_clk_en                : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal txresetdone_out          : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal rxresetdone_out          : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal tx_mode                  : tD2_x12;         
    signal tx_rate_d1               : tD1_x12;
    signal tx_rate_d2               : tD1_x12;
    signal tx_rate_d3               : tD1_x12;
    signal tx_rate_x                : tD1_x12;
    signal tx_rst_req               : tD1_x12;
    signal tx_rst_cnt_en            : tD1_x12;
    signal tx_rst_cnt               : tD6_x12;
                      
    signal tx_clk_cnt               : tD10_x12;
    signal tx_clk_cnt1              : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal tx_clk_cnt2              : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal tx_clk_cnt_x             : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal tx_clk_run               : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal tx_clk_stop              : std_logic_vector(gSDI_MAX_NUM-1 downto 0); 
    signal tx_rate                  : tD1_x12;
    
--    signal tx_std_d1                : tD8_x12;
--    signal tx_std_d2                : tD8_x12;
--    signal tx_std_xcnt              : tD9_x12;
--    signal tx_std_x                 : tD1_x12;
                      
    component kugth_uhdsdi_control_3g 
    generic( 	
    RX_FXDCLK_FREQ            : integer := 27000000;    -- Frequency, in hertz, of fxdclk
    RX_INPUT_SETTLE_BITWIDTH  : integer := 5;           -- RX Settle Time MSB
    RX_GT_RESET_TIMEOUT_MSB   : integer := 10;          -- MSB of GTRX DRP timeout counter
    RX_RETRY_CNTR_MSB         : integer := 8;           -- MSB of RX retry counter
    RX_M_0_QPLL               : std_logic:='1';         -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
    RX_M_1_QPLL               : std_logic:='1';         -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
    DRP_WR_VERIFY_BYPASS      : integer :=  1;          -- Bypass DRP write data verificaftion
    DRP_TIMEOUT_MSB           : integer :=  10;         -- MSB of DRP timeout counter
    DRP_RETRY_CNTR_MAX        : integer :=  8           -- If serial clock is from QPLL, set this parameter to 1, from CPLL, set to 0
	);
    port(
    -- RX related signals
    rx_rst_in           : in    std_logic;                          -- sync reset for SDI RX data path
    rx_usrclk_in        : in    std_logic;                          -- Connect to same clock as drives GTH RXUSRCLK2
    rx_fxdclk_in        : in    std_logic;                          -- Used for RX bit rate detection (usually same as drpclk)
    rx_mode_in          : in    std_logic_vector(2 downto 0);      -- 000 = HD, 001 = SD, 010 = 3G, 100 = 6G, 101 = 12G/1000, 110 = 12G/1001 (rxusrclk)
	rx_m_out            : out   std_logic;                          -- Indicates received bit rate: 1=/1.001 rate, 0 = /1 rate      (rxusrclk)
    rx_fabric_rst_out   : out   std_logic;                          -- SDI RX fabric reset                                          (rxusrclk)
    rx_resetdone_in     : in    std_logic;                          -- Connect to RXRESETDONE port of the GTH                       (async)
    rx_pllclksel_out    : out   std_logic_vector(1 downto 0);      -- Connect to RXPLLCLKSEL input of GTH                          (drpclk)
    rx_cdrhold_out      : out   std_logic;                          -- Connect to RXCDRHOLD port of GTH                             (drpclk)
    rx_change_done_out  : out   std_logic;                          -- 1 when rx_mode change has completed successfully             (drpclk)
    rx_change_fail_out  : out   std_logic;                          -- 1 when rx_mode change failed                                 (drpclk)
    rx_change_fail_code_out : out   std_logic_vector(2 downto 0);  -- RX change failure code
    gtrxreset_out       : out   std_logic;                          -- Connect to GTRXRESET input of GTH                            (drpclk)

    drpclk_in           : in    std_logic;                          -- Connect to GTH DRP clock
    drprdy_in           : in    std_logic;                          -- Connect to GTH DRPRDY port
    drpaddr_out         : out   std_logic_vector(8 downto 0);      -- Connect to GTH DRPADDR port
    drpdi_out           : out   std_logic_vector(15 downto 0);     -- Connect to GTH DRPDI port
	drpdo_in            : in    std_logic_vector(15 downto 0);	 -- Connect to GTH DRPDO port
    drpen_out           : out   std_logic;                          -- Connect to GTH DRPEN port
    drpwe_out           : out   std_logic;                          -- Connect to GTH DRPWE port
    drp_fail_out        : out   std_logic;                          -- DRP Fail Indicator
    drp_fail_cnt_out    : out   std_logic_vector(7 downto 0)       -- DRP Fail Count
    );
    end component;
    
    component ultrascale_0_gthe3_channel_wrapper
    generic
    (
        NUM_CHANNELS    : integer   := 1;
        USE_CPLL        : std_logic :='0'
    );  
    PORT ( 
        
    
        gttxreset_in                        : in    std_logic_vector(0 downto 0);
        gtrxreset_in                        : in    std_logic_vector(0 downto 0);
           
   
        gthrxdata_out                       : out   std_logic_vector(39 downto 0);
        gthtxdata_in                        : in    std_logic_vector(39 downto 0);
        
        rxoutclk_out                        : out   std_logic_vector(0 downto 0);
        txoutclk_out                        : out   std_logic_vector(0 downto 0);
        -----------------------drp port---------------------
        drpaddr_in                          : in    std_logic_vector(8 downto 0);
        drpclk_in                           : in    std_logic_vector(0 downto 0);
        drpdi_in                            : in    std_logic_vector(15 downto 0);
        drpen_in                            : in    std_logic_vector(0 downto 0);
        drpwe_in                            : in    std_logic_vector(0 downto 0);
        drpdo_out                           : out   std_logic_vector(15 downto 0);
        drprdy_out                          : out   std_logic_vector(0 downto 0);   
        ---------------------gth differtial pins---------------
        gthrxn_in                           : in    std_logic_vector(0 downto 0);
        gthrxp_in                           : in    std_logic_vector(0 downto 0);
        gthtxn_out                          : out   std_logic_vector(0 downto 0);
        gthtxp_out                          : out   std_logic_vector(0 downto 0);
        ------------------------QPLLX PORTS--------------------
        qpll0clk_in                         : in    std_logic_vector(0 downto 0);
        qpll0refclk_in                      : in    std_logic_vector(0 downto 0);
        qpll1clk_in                         : in    std_logic_vector(0 downto 0);
        qpll1refclk_in                      : in    std_logic_vector(0 downto 0);
        
        loopback_in                         : in    std_logic_vector(2 downto 0);
        ------------------------power down ports--------------------
        rxpd_in                             : in    std_logic_vector(1 downto 0);
        txpd_in                             : in    std_logic_vector(1 downto 0);
        ------------------------ pll clock select ports--------------------
        rxpllclksel_in                      : in    std_logic_vector(1 downto 0);        --drive rx_datapath
        rxsysclksel_in                      : in    std_logic_vector(1 downto 0);        --drive rx_clk_out
        txpllclksel_in                      : in    std_logic_vector(1 downto 0);        --drive tx datapath
        txsysclksel_in                      : in    std_logic_vector(1 downto 0);       --Connects to TXSYSCLKSEL on transceiver channel primitives
                                                                                    --drive the gtwiz_userclk_tx_usrclk_out;00:cpp;10:qpll0;11:qpll1
        ------------------------tx/rxrate ports--------------------
        txrate_in                           : in    std_logic_vector(2 downto 0);               --Connects to TXRATE on transceiver channel primitives
        rxrate_in                           : in    std_logic_vector(2 downto 0);
        rxratedone_out                      : out   std_logic_vector(0 downto 0);
        rxcdrhold_in                        : in    std_logic_vector(0 downto 0); 
        ------------------------clock out ports--------------------
        rxresetdone_out                     : out   std_logic_vector(0 downto 0);  --connect to RXRESETDONE on transceiver channel primitives
        txresetdone_out                     : out   std_logic_vector(0 downto 0);
        ------------------------CPLL ports--------------------
        -- port for using CPLL (current design only suitable for RB8 main-board)
        -- if USE_CPLL='0', the following ports would be ignored and could connect to any signal
        iGT_SOUTH_REFCLK0                   : in    std_logic_vector(0 downto 0);   -- reference clock input
        iGT_SOUTH_REFCLK1                   : in    std_logic_vector(0 downto 0);   -- reference clock input     
        iGT_CPLL_PD                         : in    std_logic_vector(0 downto 0);   -- CPLL power down, used as reset port. It must be asserted every time iGT_CPLL_REFCLKSEL is changed
        iGT_CPLL_REFCLKSEL                  : in    std_logic_vector(2 downto 0)    -- Input to dynamically select the input reference clock to the Channel PLL.101: GTSOUTHREFCLK0 selected;110: GTSOUTHREFCLK1 selected
    ); 
    end component;

    signal timer_1s_rx_d1           : std_logic;
    signal timer_1s_rx_d2           : std_logic;
    signal timer_1s_rx_up           : std_logic;
    signal rx_det_cnt               : std_logic_vector(31 downto 0);
    signal timer_1s_tx_d1           : std_logic;
    signal timer_1s_tx_d2           : std_logic;
    signal timer_1s_tx_up           : std_logic;
    signal tx_det_cnt               : std_logic_vector(31 downto 0);
    
    --********************************************************************
    -- keep the following info active, otherwise it may fails to find 
    -- the proper clock nets used for timing constrains on RB8S
    attribute mark_debug    : string;    
    attribute mark_debug of gth_rxdata      : signal is "true";
    attribute mark_debug of gth_txdata      : signal is "true";
    --********************************************************************
    
--    attribute mark_debug of gth_reset_in    : signal is "true";
--    attribute mark_debug of gth_txreset     : signal is "true";
--    attribute mark_debug of gth_rxreset     : signal is "true";

--    attribute mark_debug of rx_clk_en       : signal is "true";
--    attribute mark_debug of rx_data         : signal is "true";
--    attribute mark_debug of rx_pres         : signal is "true";
--    attribute mark_debug of rx_smpte_std    : signal is "true";

--    attribute mark_debug of timer_1s_rx_up      : signal is "true";
--    attribute mark_debug of rx_det_cnt          : signal is "true";
--    attribute mark_debug of timer_1s_tx_up      : signal is "true";
--    attribute mark_debug of tx_det_cnt          : signal is "true";

begin       
    clk_27m(0)  <= iCLK_27M;
    
    clock_timer_inst:clock_timer
    port map(
        iRESET          => '0',                     -- low-to-high to reset
        iREFCLK         => iCLK_27M,
        iREFCLK_1M_DIV  => conv_std_logic_vector(27-1,10),   -- value to divide iREFCLK to 1MHz
        oTIMER_1US      => open,                    -- one iREFCLK high
        oTIMER_1MS      => timer_1ms,               -- one iREFCLK high
        oTIMER_1S       => timer_1s                 -- one iREFCLK high
    );
    
    process(iCLK_27M) 
    begin
        if (iCLK_27M'event and iCLK_27M='1') then
            if (iSYS_RST='1') then
                timer_1ms_cnt   <= (others=>'0');
            elsif (timer_1ms='1') then
                timer_1ms_cnt   <= timer_1ms_cnt + '1';
            end if;
        end if;
    end process;
    
    -- release sys_rst 4 seconds after iSYS_RST is cleared
    -- this is to wait everything outside is stable (like reference clock etc)
    process(iCLK_27M) 
    begin
        if (iCLK_27M'event and iCLK_27M='1') then
            if (iSYS_RST='1') then
                sys_rst_cnt <= (others=>'1');
            elsif (sys_rst='1' and timer_1s='1') then
                sys_rst_cnt <= sys_rst_cnt - '1';
            end if;
        end if;
    end process;
    sys_rst <= sys_rst_cnt(sys_rst_cnt'high);
    
    ---------------------------------------------------------------------------------------------
    -- GTH power down
    ---------------------------------------------------------------------------------------------
    power_down_ctrl: for i in 0 to gSDI_MAX_NUM - 1 generate
        gth_rx_pd(i)    <= ((not gRX_CH_EN(i)) & (not gRX_CH_EN(i))) when iGTH_PDN(i) = '0' else "11" ;
        gth_tx_pd(i)    <= ((not gTX_CH_EN(i)) & (not gTX_CH_EN(i))) when iGTH_PDN(i) = '0' else "11" ;        
        gth_reset_in(i) <= sys_rst or iDEBUG_IN(0);        
    end generate power_down_ctrl;   
    
    -------------------------------------------------------------
    loopback_in     <= "100" when iGTH_LOOP_EN='1' else "000";  -- 100: Far-End PMA Loopback   
    
    ---------------------------------------------------------------------------------------------
    -- SDI Rx
    ---------------------------------------------------------------------------------------------
    sdi_rx_grp: for i in 0 to gSDI_MAX_NUM-1 generate
    sdi_rx_ch: if (gRX_CH_EN(i)='1') generate
    
        gth_rxpll_src_sel(i)    <= "11";--cREFCLK0_N(i) & cREFCLK0_N(i);        -- use 148M5 constantly  10:pll1 148.35m; 11:pll0 148.5m
        gth_rxsys_src_sel(i)    <= "10";--cREFCLK0_N(i) & not cREFCLK0_N(i);    --11:pll1; 10:pll0
        
        -- automatic reset mechanism for receiver (scan every 128ms)
        -- rising edge of rx_rst will alter the mode detection among HD,3G and SD
        process(iCLK_27M)
        begin
            if (iCLK_27M'event and iCLK_27M='1') then
                if (sys_rst='1') then
                    gth_rxreset(i)      <= '1';
                    rx_mode(i)          <= "00";
                elsif (timer_1ms='1') then
                    if (timer_1ms_cnt(6 downto 0)="0000100") then
                        gth_rxreset(i)      <= '0';
                    elsif (timer_1ms_cnt(6 downto 0)="1100000") then
                        if (rx_pres(i)='0') then
                            gth_rxreset(i)      <= '1';  --gth reset
                            if (rx_mode(i)="10") then    --rx_mode 00=HD, 01=SD, 10=3G
                                rx_mode(i)  <= "00";
                            else
                                rx_mode(i)  <= rx_mode(i) + '1';
                            end if;
                        end if;
                    elsif (timer_1ms_cnt(6 downto 0)="1100001") then      
                        gth_rxreset(i)      <= '0';  --drp configration reset
                    end if;
                end if;
            end if;
        end process;
    
        rx_mode_drp(i)  <= '0' & rx_mode(i);
            
        --------------------------------------------------------------------------------
        -- This module generates the GTRXRESET signals to the GTH. It
        -- also controls the RXCDRHOLD to place the CDR into lock to reference mode
        -- during SD-SDI mode. It also generates the RXRATE and TXRATE signals appropriately
        -- based on which SDI mode the RX and TX are in. Finally, it has a RX bit rate
        -- detection module that determines which bit rate is being received by the RX.
        kugth_uhdsdi_ctrl :kugth_uhdsdi_control_3g
            generic map(	
            RX_FXDCLK_FREQ            => 27000000,           
            RX_INPUT_SETTLE_BITWIDTH  => 5,
            RX_GT_RESET_TIMEOUT_MSB   => 10,
            RX_RETRY_CNTR_MSB         => 8,
            RX_M_0_QPLL               => (not gUSE_CPLL(i)),     -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
            RX_M_1_QPLL               => (not gUSE_CPLL(i)),     -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
            DRP_WR_VERIFY_BYPASS      => 1,
            DRP_TIMEOUT_MSB           => 10,
            DRP_RETRY_CNTR_MAX        => 8
            )	
            port map(
            rx_rst_in                 => gth_rxreset(i),   
--            rx_rst_in                 => iSYS_RST, --20220118 modify
            rx_usrclk_in              => rx_clk(i),
            rx_fxdclk_in              => iCLK_27M,
            rx_mode_in                => rx_mode_drp(i),
            rx_m_out                  => open,
            rx_fabric_rst_out         => open,
            rx_resetdone_in           => rxresetdone_out(i),
            rx_pllclksel_out          => open,
            rx_cdrhold_out            => gth_rxcdrhold(i),
            rx_change_done_out        => gth_rx_change_done_out(i),    --open, --20220119  add gth_rx_change_done_out for debug
            rx_change_fail_out        => gth_rx_change_fail_out(i),    --open, --20220119  add gth_rx_change_fail_out for debug
            rx_change_fail_code_out   => open, 
            gtrxreset_out             => open,--gth_rxreset(i),
--            gtrxreset_out             => gth_rxreset(i),    --20220118  modify
            
            drpclk_in                 => iCLK_27M,
            drprdy_in                 => gth_drp_ready(i),
            drpaddr_out               => gth_drp_addr(i),
            drpdi_out                 => gth_drp_din(i),
            drpdo_in                  => gth_drp_dout(i),
            drpen_out                 => gth_drp_en(i),
            drpwe_out                 => gth_drp_wen(i),
            drp_fail_out              => open,
            drp_fail_cnt_out          => open
        );
         
        rx_clk(i)   <= rxoutclk_out(i);
        -- Rx Data Recovery
        sdi_rx_top_inst: entity work.sdi_rx_top
        generic map(
             pRX_LEVELB_EN   => gRX_CH_DL_EN(i)
        )
        port map(
            -- System Clock
            iCLK27Mref      => iCLK_27M,            -- 27M Clock for video detection
            
            -- RX GTP transceiver ports
            iRX_CLK         => rx_clk(i),
--            iRX_RST         => gth_rxreset(i),
            iRX_RST         => gth_rxreset_sync_d4(i), --20220110 modify           
            iRX_DIN         => gth_rxdata(i),     
            iRX_MODE        => rx_mode(i),
            -- Video Rate
--            iSD_RATE        => gth_rxcdrhold(i),   -- 00=HD, 01=SD, 10=3G
            iSD_RATE        => rx_mode(i)(0),   -- 00=HD, 01=SD, 10=3G   20220120 modify to rx_mode(i)(0)
            
            -- Outputs
            oRX_DATA_EN     => rx_clk_en(i),        -- 148M/74M/27M
            oRX_DATA        => rx_data(i),
            oRX_PRES        => rx_pres(i),
            oRX_STD         => rx_smpte_std(i),
            oRX_LEVELB_DL   => rx_levelb_dl(i)
        );
        
        oRX_VID_CLK(i)      <= rx_clk(i);        
        oRX_VID_CLK_EN(i)   <= rx_clk_en(i);
        oRX_VID_DATA(i)     <= rx_data(i);
        oRX_PRES(i)         <= rx_pres(i);
        oRX_SMTEP_STD(i)    <= rx_smpte_std(i);  
        oRX_LEVELB_DL(i)    <= rx_levelb_dl(i);    
    end generate sdi_rx_ch;
    end generate sdi_rx_grp;   
    
    ---------------------------------------------------------------------------------------------
    -- SDI Tx
    ---------------------------------------------------------------------------------------------   
    sdi_tx_grp: for i in 0 to gSDI_MAX_NUM-1 generate    
    sdi_tx_ch: if (gTX_CH_EN(i)='1') generate 
        tx_clk(i)   <= txoutclk_out(i);
        -- tx info/control        
        tx_rate(i)  <= '0' when (vidStd_is_rate_SD(iTX_VID_STD(i)) or vidStd_is_framerate_whole(iTX_VID_STD(i)))='1' else
                       '1';     -- '1': TX bit rate is /1.001    148.35m 
		gth_txsys_src_sel(i)    <= '1' & tx_rate(i);        --00:cpll; 10: qpll0; 11:qpll1   
        gth_txpll_src_sel(i)    <= '1' & (not tx_rate(i));  -- Tx Clock Selection  
                                                            --00:cpll; 10: qpll1; 11:qpll0
        gth_txcpll_src_sel(i)   <= "101" when tx_rate(i)='0' else "110";
         
       -- free tx_clk counter
        process(tx_clk(i))
        begin
            if (tx_clk(i)'event and tx_clk(i)='1') then
                tx_clk_cnt(i)   <= tx_clk_cnt(i) + '1';
            end if;
        end process;
        
        process(iCLK_27M)
        begin
          if (iCLK_27M'event and iCLK_27M='1') then
              -------- detect whether tx_clk is running -------
              tx_clk_cnt1(i)  <= tx_clk_cnt(i)(tx_clk_cnt(i)'high);
              tx_clk_cnt2(i)  <= tx_clk_cnt1(i);
              tx_clk_cnt_x(i) <= tx_clk_cnt1(i) xor tx_clk_cnt2(i);
              if (timer_1ms='1') then
                  tx_clk_run(i)   <= '0';
                  tx_clk_stop(i)  <= not tx_clk_run(i);
              elsif (tx_clk_cnt_x(i)='1') then
                  tx_clk_run(i)   <= '1';
              else
                  tx_clk_stop(i)  <= '0';     -- tx_clk_stop is only one clock high
              end if;
              -------------- detect pll lock status ------------
              gth_qpll0_lock(i)     <= iQPLL0_LOCK(i);
              gth_qpll0_lock_d1(i)  <= gth_qpll0_lock(i);
              gth_qpll0_lock_d2(i)  <= gth_qpll0_lock_d1(i);
              gth_qpll1_lock(i)     <= iQPLL1_LOCK(i);
              gth_qpll1_lock_d1(i)  <= gth_qpll1_lock(i);
              gth_qpll1_lock_d2(i)  <= gth_qpll1_lock_d1(i);
              gth_qpll_lock_fe(i)   <= (not gth_qpll0_lock_d1(i) and gth_qpll0_lock_d2(i)) or
                                       (not gth_qpll1_lock_d1(i) and gth_qpll1_lock_d2(i));
              ---------detect video standard--------                        
              tx_rate_d1(i)       <= tx_rate(i);
              tx_rate_d2(i)       <= tx_rate_d1(i);
              tx_rate_x(i)        <= tx_rate_d1(i) xor tx_rate_d2(i);
              
--              -- whenever standard is changed, assert reset
--              tx_std_d1(i)        <= iTX_VID_STD(i);
--              tx_std_d2(i)        <= tx_std_d1(i);
--              if (tx_std_d1(i)/=tx_std_d2(i)) then
--                  tx_std_xcnt(i)  <= (others=>'1');
--              elsif (tx_std_xcnt(i)(8)='1' and timer_1ms='1') then
--                  tx_std_xcnt(i)  <= tx_std_xcnt(i)  - '1';
--              end if;
--              if (tx_std_xcnt(i)(7 downto 0)=x"00" and timer_1ms='1') then
--                  tx_std_x(i)     <= '1';
--              else
--                  tx_std_x(i)     <= '0';
--              end if;
            end if;
        end process;

        process(iCLK_27M)
        begin
          if (iCLK_27M'event and iCLK_27M='1') then              
--              tx_rst_req(i)       <= tx_std_x(i) or gth_qpll_lock_fe(i) or tx_clk_stop(i);
              tx_rst_req(i)       <= tx_rate_x(i) or gth_qpll_lock_fe(i) or tx_clk_stop(i);
              if (tx_rst_req(i)='1' and tx_rst_cnt_en(i)='0') then
                  tx_rst_cnt(i)   <= (others=>'1');
              elsif (tx_rst_cnt_en(i)='1') then
                  tx_rst_cnt(i)   <= tx_rst_cnt(i) - '1';
              end if;
          end if;
        end process;
        tx_rst_cnt_en(i)    <= '0' when tx_rst_cnt(i)="000000" else '1';
        
        gth_txreset(i)      <= sys_rst or tx_rst_cnt_en(i) or iDEBUG_IN(1) or 
                              ((not gUSE_CPLL(i)) and ((not gth_qpll0_lock_d2(i)) or (not gth_qpll1_lock_d2(i))));  -- if gUSE_CPLL='1', ignore lock status of QPLL  
         
        -- Tx video mode
        tx_mode(i)  <= "01" when vidStd_is_rate_SD(iTX_VID_STD(i))='1'  else   -- SD
                       "10" when vidStd_is_rate_3Gb(iTX_VID_STD(i))='1' else   -- 3G
                       "00";    -- HD  
        -- tx clock and enable     
        tx_en_gen_inst: entity work.tx_en_gen
        generic map(
            gHD_CLK148M     => '1'              -- iVID_CLK=148MHz for HD
        )
        port map(
            iVID_CLK        => tx_clk(i),
            iVID_MODE       => tx_mode(i),      -- "00":HD; "01":SD; "10":3G
            oVID_CLK_EN     => tx_clk_en(i)
        );
        oTX_VID_CLK(i)      <= tx_clk(i);
        oTX_VID_CLK_EN(i)   <= tx_clk_en(i);
        
        -- sdi_tx (individual tx core)
        sdi_tx_top_inst: entity work.sdi_tx_top
        generic map(
            gEDH_EN     => '0', --gTX_INFO_EN(i),
            gVPLD       => gTX_INFO_EN(i),
            gLINE_NUM   => gTX_INFO_EN(i),
            gCRC        => gTX_INFO_EN(i),
            gSDI_PHY    => '1'
        )
        port map(
            -- Video Interface
            iVID_STD    => iTX_VID_STD(i),
            iVID_VPLD   => iTX_VID_VPLD(i), -- msb:lsb => byte 1:4
            iVID_CLK    => tx_clk(i),
            iVID_CLK_EN => tx_clk_en(i),    -- 148M/74M/27M
            iVID_DATA   => iTX_VID_DATA(i), -- high 10b for SD
            oVID_CLK_EN => open,
            oVID_DATA   => gth_txdata(i)
        );
        
        gth_txrate(i)       <= "011" when gUSE_CPLL(i)='0' else "010";   
                                        -- This port dynamically controls the setting for the TX serial clock divider D (see Table 3-28), and it is used with the TXOUT_DIV attribute. 
                                        -- 3'b000: Use the TXOUT_DIV divider value
                                        -- 3'b001: Set the D divider to 1
                                        -- 3'b010: Set the D divider to 2
                                        -- 3'b011: Set the D divider to 4
                                        -- 3'b100: Set the D divider to 8
                                        -- 3'b101: Set the D divider to 16
    end generate sdi_tx_ch;
    end generate sdi_tx_grp; 
       
    sdi_gth_inst:for i in 0 to gSDI_MAX_NUM - 1 generate 
    
    process(iCLK_27M)
    begin
        if(iCLK_27M'event and iCLK_27M = '1') then
            gth_txreset_sync_d1(i)  <= gth_txreset(i);
            gth_txreset_sync_d2(i)  <= gth_txreset_sync_d1(i);
            gth_txreset_sync_d3(i)  <= gth_txreset_sync_d2(i);
            gth_txreset_sync_d4(i)  <= gth_txreset_sync_d3(i);
            
            gth_rxreset_sync_d1(i)  <= gth_rxreset(i) or iDEBUG_IN(2);  --20220110 add "or iDEBUG_IN(2)"
            gth_rxreset_sync_d2(i)  <= gth_rxreset_sync_d1(i);
            gth_rxreset_sync_d3(i)  <= gth_rxreset_sync_d2(i);
            gth_rxreset_sync_d4(i)  <= gth_rxreset_sync_d3(i);
        end if;
    end process;
      
    gth_channel_gen: if(gTX_CH_EN(i)='1' or gRX_CH_EN(i)='1') generate
    --gtwizard_ultrascale_0_inst :gtwizard_ultrascale_0
    gth_rxdata(i)   <= gthrxdata_out(i)(19 downto 0);
    gth_txdata_in(i)<= conv_std_logic_vector(0,20) & gth_txdata(i);
    ultrascale_0_gthe3_channel_wrapper_inst : ultrascale_0_gthe3_channel_wrapper
    generic map
    (
        NUM_CHANNELS    => 1,
        USE_CPLL        => gUSE_CPLL(i)
    )    
    PORT MAP (    
        gttxreset_in                => gth_txreset_sync_d4(i downto i),
        gtrxreset_in                => gth_rxreset_sync_d4(i downto i),
       
        gthrxdata_out               => gthrxdata_out(i),
        gthtxdata_in                => gth_txdata_in(i),
        
        rxoutclk_out                => rxoutclk_out(i downto i),
        txoutclk_out                => txoutclk_out(i downto i),    
        -----------------------drp port---------------------
        drpaddr_in                  => gth_drp_addr(i),
        drpclk_in                   => clk_27m,
        drpdi_in                    => gth_drp_din(i),
        drpen_in                    => gth_drp_en(i downto i),
        drpwe_in                    => gth_drp_wen(i downto i),
        drpdo_out                   => gth_drp_dout(i),
        drprdy_out                  => gth_drp_ready(i downto i),    
        ---------------------gth differtial pins---------------
        gthrxn_in                   => iGTH_RX_N(i downto i),
        gthrxp_in                   => iGTH_RX_P(i downto i),
        gthtxn_out                  => oGTH_TX_N(i downto i),
        gthtxp_out                  => oGTH_TX_P(i downto i),
        ------------------------QPLLX PORTS--------------------
        qpll0clk_in                 => iQPLL0_CLK(i downto i),
        qpll0refclk_in              => iQPLL0_REFCLK(i downto i),
        qpll1clk_in                 => iQPLL1_CLK(i downto i),
        qpll1refclk_in              => iQPLL1_REFCLK(i downto i),
        
        loopback_in                 => loopback_in,
        ------------------------power down ports--------------------
        rxpd_in                     => gth_rx_pd(i),
        txpd_in                     => gth_tx_pd(i),
        ------------------------ pll clock select ports--------------------
        rxpllclksel_in              => gth_rxpll_src_sel(i),        --drive rx_datapath
        rxsysclksel_in              => gth_rxsys_src_sel(i),        --drive rx_clk_out
        txpllclksel_in              => gth_txpll_src_sel(i),        --drive tx datapath
        txsysclksel_in              => gth_txsys_src_sel(i),        --Connects to TXSYSCLKSEL on transceiver channel primitives
                                                                                    --drive the gtwiz_userclk_tx_usrclk_out;00:cpp;10:qpll0;11:qpll1
        ------------------------tx/rxrate ports--------------------
        txrate_in                   => gth_txrate(i),               --Connects to TXRATE on transceiver channel primitives
        rxrate_in                   => "000",
        rxratedone_out              => gth_rxrate_done(i downto i),
        rxcdrhold_in                => gth_rxcdrhold(i downto i),  
        ------------------------clock out ports--------------------
        rxresetdone_out             => rxresetdone_out(i downto i),  --connect to RXRESETDONE on transceiver channel primitives
        txresetdone_out             => txresetdone_out(i downto i),
        ------------------------CPLL ports--------------------
        -- port for using CPLL (current design only suitable for RB8 main-board)
        -- if USE_CPLL='0', the following ports would be ignored and could connect to any signal
        iGT_SOUTH_REFCLK0           => iGT_SOUTH_REFCLK0(i downto i),       -- reference clock input
        iGT_SOUTH_REFCLK1           => iGT_SOUTH_REFCLK1(i downto i),       -- reference clock input     
        iGT_CPLL_PD                 => gth_txreset_sync_d4(i downto i),     -- CPLL power down, used as reset port. It must be asserted every time iGT_CPLL_REFCLKSEL is changed
        iGT_CPLL_REFCLKSEL          => gth_txcpll_src_sel(i)                -- Input to dynamically select the input reference clock to the Channel PLL.101: GTSOUTHREFCLK0 selected;110: GTSOUTHREFCLK1 selected
    ); 
    end generate gth_channel_gen;   
    end generate sdi_gth_inst;    

--    oDEBUG_OUT(0)       <= rxresetdone_out(0);
--    oDEBUG_OUT(1)       <= txresetdone_out(0);
    oDEBUG_OUT(gSDI_MAX_NUM-1 downto 0)       <= gth_rx_change_done_out(gSDI_MAX_NUM-1 downto 0);         --20220119 CHENWEI MODIFY
    oDEBUG_OUT((gSDI_MAX_NUM-1+16) downto 16)       <= gth_rx_change_fail_out(gSDI_MAX_NUM-1 downto 0) ;        --20220119 CHENWEI MODIFY
 
    
    
    ---------------------------------------------------------
    -- clock debug
    ---------------------------------------------------------
    -- rx_clk frequency detection
    process(rx_clk(0))
    begin
        if (rx_clk(0)'event and rx_clk(0)='1') then
            timer_1s_rx_d1  <= timer_1s;
            timer_1s_rx_d2  <= timer_1s_rx_d1;
            timer_1s_rx_up  <= timer_1s_rx_d1 and (not timer_1s_rx_d2);
            if (timer_1s_rx_up='1') then
                rx_det_cnt  <= (others=>'0');
            else
                rx_det_cnt  <= rx_det_cnt + '1';
            end if;
        end if;
    end process;

    -- tx_clk frequency detection
    process(tx_clk(0))
    begin
        if (tx_clk(0)'event and tx_clk(0)='1') then
            timer_1s_tx_d1  <= timer_1s;
            timer_1s_tx_d2  <= timer_1s_tx_d1;
            timer_1s_tx_up  <= timer_1s_tx_d1 and (not timer_1s_tx_d2);
            if (timer_1s_tx_up='1') then
                tx_det_cnt  <= (others=>'0');
            else
                tx_det_cnt  <= tx_det_cnt + '1';
            end if;
        end if;
    end process;
        
end RTL;
                                
