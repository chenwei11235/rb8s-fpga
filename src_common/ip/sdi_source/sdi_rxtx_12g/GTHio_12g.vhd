--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/31  ZK          First draft
--  1.2     2018/09/07  ZK          Modify the module name to v_smpte_uhdsdi_0_rb8s
--  1.3     2018/09/19  ZK          Adopt sdi_tx_12g_top and support UHD-SDI on Tx
--  1.4     2018/09/24  ZK          Active mark_debug for signals gthrxdata_out and gthtxdata_in for clock timing constrains  
--  1.5     2018/10/12  ZK          Optimize detection scanning for UHD format
--  1.6     2019/05/31  ligx        Support Level B DL
--  1.7     2019/06/03  ligx        rx_ce_mux and rx_data_mux are put into sequential logic circuit
--  1.8     2020/12/09  ligx        Modified audio present bit in video payload byte 4
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.GTHio_12g_pkg.all;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
use work.array_data_pkg.all;

--***************************** Entity Declaration ****************************

entity GTHio_12g is
generic
(
    gRX_CH_EN       : std_logic_vector(3 downto 0):= "1111";
    gTX_CH_EN       : std_logic_vector(3 downto 0):= "1111";
    gRX_LEVELB_EN   : std_logic_vector(3 downto 0):= "1111"
);
port
(
    iCLK_27M        : in    std_logic;
    iSYS_RST        : in    std_logic;
    -- GTP IOs
    iQPLL0_CLK      : in    std_logic_vector(3 downto 0);      --from qpll0 clk_out on COMMON primitives;148.5M
    iQPLL0_REFCLK   : in    std_logic_vector(3 downto 0);      --from qpll0 refclk_out on COMMON primitives
    iQPLL0_RESET    : in    std_logic_vector(3 downto 0);
    iQPLL0_LOCK     : in    std_logic_vector(3 downto 0);      --from qpll0 lock on COMMON primitives
    iQPLL1_CLK      : in    std_logic_vector(3 downto 0);      --from qpll1 clk_out on COMMON primitives;148.35M
    iQPLL1_REFCLK   : in    std_logic_vector(3 downto 0);      --from qpll1 refclk_out on COMMON primitives
    iQPLL1_RESET    : in    std_logic_vector(3 downto 0);
    iQPLL1_LOCK     : in    std_logic_vector(3 downto 0);      --from qpll1 lock on COMMON primitives
    iGTH_RX_P       : in    std_logic_vector(3 downto 0);      
    iGTH_RX_N       : in    std_logic_vector(3 downto 0);
    oGTH_TX_P       : out   std_logic_vector(3 downto 0);
    oGTH_TX_N       : out   std_logic_vector(3 downto 0);
    iGTH_PDN        : in    std_logic_vector(3 downto 0);
    
    -- GTH Controls
    iGTH_LOOP_EN    : in    std_logic;                          -- force loop back
    
    -- Video Rx
    oRX_VID_CLK     : out   tD1_x4;                             -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    oRX_VID_CLK_EN  : out   tD1_x4;                             -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;
    oRX_VID_DATA    : out   tD80_x4;                            -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
    oRX_VID_PRES    : out   tD1_x4;
    oRX_VID_STD     : out   tD9_x4;
    oRX_LEVELB_DL   : out   tD1_x4;                             -- '1':level B dual link
    -- Video Tx
    oTX_VID_CLK     : out   tD1_x4;                             -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    oTX_VID_CLK_EN  : out   tD1_x4;                             -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;         
    iTX_VID_DATA    : in    tD80_x4;                            -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
    iTX_VID_STD     : in    tD9_x4;
    iTX_VID_VPLD    : in    tD32_x4;                            -- msb:lsb => byte 1:4
    
    -- Debug Ports
    iDEBUG_IN       : in    std_logic_vector(31 downto 0);
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end GTHio_12g;

architecture RTL of GTHio_12g is 

    signal clk_27m                  : std_logic_vector(0 downto 0);
    signal timer_1ms                : std_logic; 
    signal timer_1s                 : std_logic;
    signal timer_1ms_cnt            : std_logic_vector(9 downto 0);
    signal sys_rst                  : std_logic;
    signal sys_rst_cnt              : std_logic_vector(2 downto 0);
    signal loopback_in              : std_logic_vector(2 downto 0);
    
    signal vid_vpld                 : tD32_x4;
    signal std_uhd                  : tD1_x4;
    ---------------------------------------------------------------------------------------------
    -- GTH
    ---------------------------------------------------------------------------------------------
    signal gth_rx_pd                : tD2_x4;
    signal gth_rxpll_src_sel        : tD2_x4;
    signal gth_rxsys_src_sel        : tD2_x4;   
    signal gth_rxreset              : std_logic_vector(3 downto 0);
    signal gth_rxcdrhold            : std_logic_vector(3 downto 0);
    signal gth_rxrate_done          : std_logic_vector(3 downto 0); 
    signal rxresetdone_out          : std_logic_vector(3 downto 0);
    signal rxoutclk_out             : std_logic_vector(3 downto 0);     
    signal gthrxdata_out            : tD40_x4;

    signal gth_tx_pd                : tD2_x4;
    signal gth_txpll_src_sel        : tD2_x4;
    signal gth_txsys_src_sel        : tD2_x4;
    signal gth_txreset              : std_logic_vector(3 downto 0);
    signal gth_txreset_reg          : std_logic_vector(3 downto 0); ---
    signal txresetdone_out          : std_logic_vector(3 downto 0);
    signal gth_txrate               : tD3_x4;
    signal txoutclk_out             : std_logic_vector(3 downto 0);
    signal gthtxdata_in             : tD40_x4;
    
    signal gth_drp_addr             : tD9_x4;
    signal gth_drp_din              : tD16_x4;
    signal gth_drp_en               : std_logic_vector(3 downto 0);       
    signal gth_drp_wen              : std_logic_vector(3 downto 0);
    signal gth_drp_ready            : std_logic_vector(3 downto 0);
    signal gth_drp_dout             : tD16_x4;    
    signal dru_sd_data_out          : tD10_x4;  
    signal dru_sd_data_strb         : std_logic_vector(3 downto 0);
                            
    ---------------------------------------------------------------------------------------------
    -- Rx
    ---------------------------------------------------------------------------------------------
    signal sdi_rxreset              : std_logic_vector(3 downto 0);
    signal rx_scan_cnt              : tD4_x4;
    signal rx_mode                  : tD3_x4;
    signal rx_m_out                 : std_logic_vector(3 downto 0);   
    signal rx_data_in               : tD40_x4;   
    signal rx_sd_data_strb          : std_logic_vector(3 downto 0); 
    signal rx_bit_rate              : std_logic_vector(3 downto 0); 
    signal rx_mode_det              : tD5_x4; 
    signal rx_mode_locked           : std_logic_vector(3 downto 0); 
    signal rx_t_locked              : std_logic_vector(3 downto 0); 
    signal rx_t_family              : tD4_x4; 
    signal rx_t_rate                : tD4_x4; 
    signal rx_t_scan                : std_logic_vector(3 downto 0); 
    signal rx_t_level_b             : std_logic_vector(3 downto 0); 
    signal rx_ce_out                : std_logic_vector(3 downto 0); 
    signal rx_act_streams           : tD3_x4; 
    signal rx_ds1                   : tD10_x4; 
    signal rx_ds2                   : tD10_x4;
    signal rx_ds3                   : tD10_x4;
    signal rx_ds4                   : tD10_x4;
    signal rx_ds5                   : tD10_x4;
    signal rx_ds6                   : tD10_x4;
    signal rx_ds7                   : tD10_x4;
    signal rx_ds8                   : tD10_x4;
    signal rx_lvlb_ce               : std_logic_vector(3 downto 0);
    signal rx_lvlb_data             : tD20_x4;
    signal rx_vid_std               : tD9_x4;
    signal rx_vid_std_lvl_b         : tD9_x4;
    signal rx_vid_pres              : std_logic_vector(3 downto 0);
    signal rx_eav                   : std_logic_vector(3 downto 0);
    signal rx_trs                   : std_logic_vector(3 downto 0);
    signal rx_levelb_clken          : std_logic_vector(3 downto 0);
    signal rx_levelb_data           : tD20_x4;    
    signal rx_data_det              : tD20_x4;  
    signal rx_en_det                : std_logic_vector(3 downto 0);
    signal rx_3ga_clken             : std_logic_vector(3 downto 0);
    signal rx_3ga_data              : tD20_x4;   
    
    signal rx_ce_mux                : std_logic_vector(3 downto 0);
    signal rx_data_mux              : tD20_x4;          
    
    signal vid_info_fvh             : std_logic_vector(2 downto 0);
    signal vid_trs_h                : std_logic;  
    signal vid_trs_v                : std_logic;            
    ---------------------------------------------------------------------------------------------
    -- Tx
    ---------------------------------------------------------------------------------------------
    signal tx_fabric_rst            : std_logic_vector(3 downto 0);
    signal tx_m_in                  : std_logic_vector(3 downto 0);
    signal tx_mode                  : tD3_x4;
    signal tx_mux_pattern           : tD3_x4;
    signal tx_insert_sync_bit       : std_logic_vector(3 downto 0);
    signal tx_ce_mode               : tD2_x4;
    signal tx_clk_en                : std_logic_vector(3 downto 0);
    signal gth_tx_ce                : std_logic_vector(3 downto 0);
    signal gth_txdata               : tD80_x4;
    signal tx_ce                    : std_logic_vector(3 downto 0);
    signal tx_sd_ce                 : std_logic_vector(3 downto 0);
    signal tx_ds1                   : tD10_x4;
    signal tx_ds2                   : tD10_x4;
    signal tx_ds3                   : tD10_x4;
    signal tx_ds4                   : tD10_x4;
    signal tx_ds5                   : tD10_x4;
    signal tx_ds6                   : tD10_x4;
    signal tx_ds7                   : tD10_x4;
    signal tx_ds8                   : tD10_x4;
    
    ---------------------------------------------------------------------------------------------
    -- Debug
    ---------------------------------------------------------------------------------------------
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
--    attribute mark_debug of gthrxdata_out       : signal is "true";
--    attribute mark_debug of gthtxdata_in        : signal is "true";
    --********************************************************************
    
--    attribute mark_debug of gth_rxpll_src_sel   : signal is "true";
--    attribute mark_debug of gth_rxreset         : signal is "true";
--    attribute mark_debug of gth_rxcdrhold       : signal is "true";
--    attribute mark_debug of gth_rxrate_done     : signal is "true";
--    attribute mark_debug of rxresetdone_out     : signal is "true";
--    attribute mark_debug of gthrxdata_out       : signal is "true";
--    attribute mark_debug of rx_mode             : signal is "true";
--    attribute mark_debug of rx_mode_locked      : signal is "true";
--    attribute mark_debug of rx_m_out            : signal is "true";
--    attribute mark_debug of rx_data_in          : signal is "true";
--    attribute mark_debug of rx_sd_data_strb     : signal is "true";
--    attribute mark_debug of rx_mode_det         : signal is "true";
--    attribute mark_debug of rx_t_locked         : signal is "true";
--    attribute mark_debug of rx_t_family         : signal is "true";
--    attribute mark_debug of rx_t_rate           : signal is "true";
--    attribute mark_debug of rx_t_scan           : signal is "true";
--    attribute mark_debug of rx_ce_out           : signal is "true";
--    attribute mark_debug of rx_act_streams      : signal is "true";
--    attribute mark_debug of rx_ds1              : signal is "true";
--    attribute mark_debug of rx_ds2              : signal is "true";
--    attribute mark_debug of rx_ds3              : signal is "true";
--    attribute mark_debug of rx_ds4              : signal is "true";    
    
--    attribute mark_debug of rx_ce_mux               : signal is "true";
--    attribute mark_debug of rx_data_mux             : signal is "true";
--    attribute mark_debug of rx_levelb_data          : signal is "true";
--    attribute mark_debug of rx_levelb_clken         : signal is "true";
--    attribute mark_debug of vid_info_fvh            : signal is "true";
--    attribute mark_debug of ln_cnt                  : signal is "true";
--    attribute mark_debug of pix_cnt                 : signal is "true";
    
--    attribute mark_debug of trs_h_lb                  : signal is "true";
--    attribute mark_debug of trs_v_lb                  : signal is "true";
--    attribute mark_debug of ln_cnt_lb                  : signal is "true";
--    attribute mark_debug of pix_cnt_lb                 : signal is "true";
--   attribute mark_debug of rx_t_level_b              : signal is "true";
--    attribute mark_debug of rx_eav                  : signal is "true";
--    attribute mark_debug of rx_vid_pres              : signal is "true";
    
--    attribute mark_debug of rx_mode_det              : signal is "true";
--    attribute mark_debug of rx_t_family              : signal is "true";
--    attribute mark_debug of rx_t_rate              : signal is "true";
--    attribute mark_debug of rx_t_scan              : signal is "true";
--    attribute mark_debug of gth_txpll_src_sel   : signal is "true";
--    attribute mark_debug of gth_txreset         : signal is "true";
--    attribute mark_debug of txresetdone_out     : signal is "true";
--    attribute mark_debug of gth_txrate          : signal is "true";
--    attribute mark_debug of gthtxdata_in        : signal is "true";
--    attribute mark_debug of tx_fabric_rst       : signal is "true";
--    attribute mark_debug of tx_m_in             : signal is "true";
--    attribute mark_debug of tx_mode             : signal is "true";
--    attribute mark_debug of tx_clk_en           : signal is "true";
--    attribute mark_debug of gth_tx_ce           : signal is "true";
--    attribute mark_debug of gth_txdata          : signal is "true";
--    attribute mark_debug of tx_ce               : signal is "true";
--    attribute mark_debug of tx_sd_ce            : signal is "true";
--    attribute mark_debug of tx_ds1              : signal is "true";
--    attribute mark_debug of tx_ds2              : signal is "true";

--    attribute mark_debug of timer_1s_rx_up      : signal is "true";
--    attribute mark_debug of rx_det_cnt          : signal is "true";
--    attribute mark_debug of timer_1s_tx_up      : signal is "true"; 
--    attribute mark_debug of tx_det_cnt          : signal is "true";

begin
    
    clk_27m(0)   <= iCLK_27M;
    
    clock_timer_inst: entity work.clock_timer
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
    sys_rst     <= sys_rst_cnt(sys_rst_cnt'high);
    loopback_in <= "100" when iGTH_LOOP_EN='1' else "000";  -- 100: Far-End PMA Loopback  
    
    ---------------------------------------------------------------------------------------------
    -- GTH Channel
    ---------------------------------------------------------------------------------------------
    gth_group: for i in 0 to 3 generate
        gth_rx_pd(i)        <= ((not gRX_CH_EN(i)) & (not gRX_CH_EN(i))) when iGTH_PDN(i) = '0' else "11" ;
        gth_tx_pd(i)        <= ((not gTX_CH_EN(i)) & (not gTX_CH_EN(i))) when iGTH_PDN(i) = '0' else "11" ;        
        gth_txsys_src_sel(i)<= gth_txpll_src_sel(i)(1) & (not gth_txpll_src_sel(i)(0));        --00:cpll; 10: qpll0; 11:qpll1   
        
        gth_txreset_reg(i)  <=  (not iQPLL0_LOCK(i)) or (not iQPLL1_LOCK(i)) or gth_txreset(i); ---
        
        gth_channel: if(gTX_CH_EN(i)='1' or gRX_CH_EN(i)='1') generate
            -------------------------------------------------------
            -- GTH Primitive
            -------------------------------------------------------
            ultrascale_0_gthe3_channel_wrapper_inst : ultrascale_0_gthe3_channel_wrapper
            generic map
            (
                NUM_CHANNELS    => 1,
                USE_CPLL        => '0'
            )    
            PORT MAP (    
                gttxreset_in                => gth_txreset_reg(i downto i),
                gtrxreset_in                => gth_rxreset(i downto i),
               
                gthrxdata_out               => gthrxdata_out(i),
                gthtxdata_in                => gthtxdata_in(i),
                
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
                iGT_SOUTH_REFCLK0           => (others=>'0'),               -- reference clock input
                iGT_SOUTH_REFCLK1           => (others=>'0'),               -- reference clock input     
                iGT_CPLL_PD                 => (others=>'0'),               -- CPLL power down, used as reset port. It must be asserted every time iGT_CPLL_REFCLKSEL is changed
                iGT_CPLL_REFCLKSEL          => (others=>'0')                -- Input to dynamically select the input reference clock to the Channel PLL.101: GTSOUTHREFCLK0 selected;110: GTSOUTHREFCLK1 selected
            ); 
            gth_txrate(i)   <= "000";   
                -- This port dynamically controls the setting for the TX serial clock divider D (see Table 3-28), and it is used with the TXOUT_DIV attribute. 
                -- 3'b000: Use the TXOUT_DIV divider value (DRP would dynamically configure TXOUT_DIV based on video format)
                -- 3'b001: Set the D divider to 1
                -- 3'b010: Set the D divider to 2
                -- 3'b011: Set the D divider to 4 (this value is used for stamatic settings which only supports SD/HD/3G)
                -- 3'b100: Set the D divider to 8
                -- 3'b101: Set the D divider to 16
                                         
            -------------------------------------------------------
            -- DRP Interface
            -------------------------------------------------------
            kugth_uhdsdi_ctrl: kugth_uhdsdi_control
            generic map(
                TX_INPUT_SETTLE_BITWIDTH    => 7,           -- TX Settle Time MSB    
                TX_GT_RESET_TIMEOUT_MSB     => 10,          -- MSB of GT TX DRP timeout counter
                TX_RETRY_CNTR_MSB           => 8,           -- MSB of TX retry counter
                TXPLLCLKSEL_TX_M_0          => "11",        -- Value to output on TXPLLCLKSEL when tx_m is 0 (1/1.000 rate)
                TXPLLCLKSEL_TX_M_1          => "10",        -- Value to output on TXPLLCLKSEL when tx_m is 1 (1/1.001 rate)
                TX_M_0_QPLL                 => '1',         -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
                TX_M_1_QPLL                 => '1',         -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
                RX_FXDCLK_FREQ              => 27000000,    -- Frequency, in hertz, of fxdclk
                RX_INPUT_SETTLE_BITWIDTH    => 5,           -- RX Settle Time MSB
                RX_GT_RESET_TIMEOUT_MSB     => 10,          -- MSB of GTRX DRP timeout counter
                RX_RETRY_CNTR_MSB           => 8,           -- MSB of RX retry counter
                RXPLLCLKSEL_RX_M_0          => "11",        -- Value to output on RXPLLCLKSEL when rx_m is 0 (1/1.000 rate)
                RXPLLCLKSEL_RX_M_1          => "10",        -- Value to output on RXPLLCLKSEL when rx_m is 1 (1/1.001 rate)
                RX_M_0_QPLL                 => '1',         -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
                RX_M_1_QPLL                 => '1',         -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
                DRP_WR_VERIFY_BYPASS        => 1,            -- Bypass DRP write data verificaftion
                DRP_TIMEOUT_MSB             => 10,           -- MSB of DRP timeout counter
                DRP_RETRY_CNTR_MAX          => 8             -- If serial clock is from QPLL, set this parameter to 1, from CPLL, set to 0
            )
            port map(  
                -- TX related signals
                tx_rst_in               => sys_rst,                 -- sync reset for SDI TX data path
                tx_usrclk_in            => txoutclk_out(i),         -- Connect to same clock as drives GTH TXUSRCLK2
                tx_mode_in              => tx_mode(i),              -- 000 = HD, 001 = SD, 010 = 3G, 100 = 6G, 101 = 12G/1000, 110 = 12G/1001 (txusrclk)
                tx_m_in                 => tx_m_in(i),              -- TX bit rate select (0=1000/1000, 1=1000/1001)                (async)
                tx_fabric_rst_out       => tx_fabric_rst(i),        -- SDI TX fabric reset                                          (txusrclk)
                tx_resetdone_in         => txresetdone_out(i),      -- Connect to the TXRESETDONE port of the GTH                   (async)
                tx_pllclksel_out        => gth_txpll_src_sel(i),    -- Connect to TXPLLCLKSEL input of GTH                          (drpclk)
                tx_slew_out             => open,                    -- Slew rate control signal for SDI cable driver                (txusrclk)
                tx_change_done_out      => open,                    -- 1 when txrate or txpllclksel changes are complete            (drpclk)
                tx_change_fail_out      => open,                    -- 1 when txrate or txpllclksel changes fail                    (drpclk)
                tx_change_fail_code_out => open,                    -- TX change failure code
                gttxreset_out           => gth_txreset(i),          -- Connect to GTTXRESET input of GTH                            (drpclk)
                
                -- RX related signals
                rx_rst_in               => gth_rxreset(i),          -- sync reset for SDI RX data path
                rx_usrclk_in            => rxoutclk_out(i),         -- Connect to same clock as drives GTH RXUSRCLK2
                rx_fxdclk_in            => iCLK_27M,                -- Used for RX bit rate detection (usually same as drpclk)
                rx_mode_in              => rx_mode(i),              -- 000 = HD, 001 = SD, 010 = 3G, 100 = 6G, 101 = 12G/1000, 110 = 12G/1001 (rxusrclk)
                rx_m_out                => rx_m_out(i),             -- Indicates received bit rate: 1=/1.001 rate, 0 = /1 rate      (rxusrclk)
                rx_fabric_rst_out       => open,                    -- SDI RX fabric reset                                          (rxusrclk)
                rx_resetdone_in         => rxresetdone_out(i),      -- Connect to RXRESETDONE port of the GTH                       (async)
                rx_pllclksel_out        => open,                    -- Connect to RXPLLCLKSEL input of GTH                          (drpclk)
                rx_cdrhold_out          => gth_rxcdrhold(i),        -- Connect to RXCDRHOLD port of GTH                             (drpclk)
                rx_change_done_out      => open,                    -- 1 when rx_mode change has completed successfully             (drpclk)
                rx_change_fail_out      => open,                    -- 1 when rx_mode change failed                                 (drpclk)
                rx_change_fail_code_out => open,
                gtrxreset_out           => open,                    -- Connect to GTRXRESET input of GTH                            (drpclk)
                                            
                -- SD-SDI DRU signals
                dru_data_in             => gthrxdata_out(i)(19 downto 0),   -- 11X oversampled data input vector
                sd_data_out             => dru_sd_data_out(i),              -- Recovered SD-SDI data
                sd_data_strobe_out      => dru_sd_data_strb(i),             -- Asserted high when an output data word is ready
                recclk_txdata_out       => open,                            -- Optional output data for recovering a clock using transmitter
                
                -- DRP signals -- Used for updatating GT attributes         
                drpclk_in               => iCLK_27M,
                drprdy_in               => gth_drp_ready(i),
                drpaddr_out             => gth_drp_addr(i),
                drpdi_out               => gth_drp_din(i),
                drpdo_in                => gth_drp_dout(i),
                drpen_out               => gth_drp_en(i),
                drpwe_out               => gth_drp_wen(i),
                drp_fail_out            => open,
                drp_fail_cnt_out        => open
            );
            
            -------------------------------------------------------
            -- SDI Rx/Tx Primitive
            -------------------------------------------------------
            -- Note: on Tx path, the VPLD/CRC/LN are inserted in sdi_tx_top module
            process(rxoutclk_out(i))
            begin
                if (rxoutclk_out(i)'event and rxoutclk_out(i)='1') then
                    if (rx_mode(i)="001") then  -- SD format
                        rx_data_in(i)       <= conv_std_logic_vector(0,30) & dru_sd_data_out(i);
                        rx_sd_data_strb(i)  <= dru_sd_data_strb(i);
                    else
                        rx_data_in(i)       <= gthrxdata_out(i);
                        rx_sd_data_strb(i)  <= '0';
                    end if;
                end if;
            end process;
            
            -- In 12G-SDI mode, the LSB of rx_mode_out indicates the bit rate. Otherwise use the rx_bit_rate input.
            rx_bit_rate(i) <= (not rx_mode(i)(0)) when (rx_mode(i)="101" or rx_mode(i)="110") else rx_m_out(i);
            
            v_smpte_uhdsdi_inst: v_smpte_uhdsdi_0_rb8s 
            port map(
                -- rx
                rx_clk              => rxoutclk_out(i),                     -- Connect to global clock driving the rxusrclk port of the serial transceiver.
                rx_rst              => gth_rxreset(i),                      -- Synchronous reset input.
                rx_mode_detect_rst  => gth_rxreset(i),                      -- Synchronous reset that resets only the SDI mode detect search function.
                rx_data_in          => rx_data_in(i),                       -- Connect to serial transceiver RXDATA port. In SD mode, the NI-DRU data output bus must be connected to the lest significant 10 bits of this port (rx_data_in[9:0]).
                rx_sd_data_strobe   => rx_sd_data_strb(i),                  -- Connect to the data strobe output of the NI-DRU.
                rx_frame_en         => '1',                                 -- This input enables the SDI framer function.
                rx_bit_rate         => rx_bit_rate(i),                      -- This input port indicates which bit rate is being received and is only used to generate the value on the rx_t_rate output port.
                rx_mode_enable      => "111111",                           -- This port has unary bits to enable reception of each of the five SDI modes:
                rx_mode_detect_en   => '0',                                 -- This port enables the SDI mode detection feature when High.
                rx_forced_mode      => rx_mode(i),                          -- When the rx_mode_detect_en input is Low, the receiver operates in the SDI mode specified by the value on this port.
                rx_ready            => '1',                                 -- When the rx_ready input is Low, the SDI mode detection function is forced into the unlocked state until rx_ready goes High.
                rx_mode             => open,                                -- This output port indicates the current SDI mode of the receiver.
                rx_mode_hd          => rx_mode_det(i)(1),                   -- High when RX is locked in HD-SDI mode
                rx_mode_sd          => rx_mode_det(i)(0),                   -- High when RX is locked in SD-SDI mode
                rx_mode_3g          => rx_mode_det(i)(2),                   -- High when RX is locked in 3G-SDI mode
                rx_mode_6g          => rx_mode_det(i)(3),                   -- High when RX is locked in 6G-SDI mode
                rx_mode_12g         => rx_mode_det(i)(4),                   -- High when RX is locked in 12G-SDI mode (either bit rate)
                rx_mode_locked      => rx_mode_locked(i),                   -- When the SDI mode detect function is disabled (rx_mode_detect_en = Low), this output is always asserted High.
                rx_t_locked         => rx_t_locked(i),                      -- This output is High when the transport detection function in the receiver has identified the transport format of the SDI signal.
                rx_t_family         => rx_t_family(i),                      -- This output indicates which family of video signals is being used as the transport of the SDI interface.
                rx_t_rate           => rx_t_rate(i),                        -- This output indicates the frame rate of the transport.
                rx_t_scan           => rx_t_scan(i),                        -- This output indicates whether the transport is interlaced (Low) or progressive (High).
                rx_level_b_3g       => rx_t_level_b(i),                     -- IN 3G-SDI mode, this output is asserted High when the input signal is level B and Low when it is level A.
                rx_ce_out           => rx_ce_out(i downto i),               -- In SD mode, the CEs have a nominal 5/6/5/6 cadence. In HD and 3GA modes, the CEs are always High. In 3GB mode, the CEs have a 50% duty cycle. 
                                                                            -- In 6G and 12G, the duty cycle is 50%.
                rx_active_streams   => rx_act_streams(i),                   -- This port indicates the number of data streams that are active for the current video format being received.
                                                                            -- "000": 1 active stream (SD); "001": 2 active stream (HD/3GA); "011": 8 active stream (6G/12G); 
                rx_ln_ds1           => open,                                -- Captured line number from rx_ds1 is output here.
                rx_ln_ds2           => open,
                rx_ln_ds3           => open,
                rx_ln_ds4           => open,
                rx_ln_ds5           => open,
                rx_ln_ds6           => open,
                rx_ln_ds7           => open,
                rx_ln_ds8           => open,
                rx_st352_0          => open,                                -- The ST 352 payload ID packet data bytes captured from ds1 are output here.
                rx_st352_0_valid    => open,                                -- High when rx_st352_0 is valid.
                rx_st352_1          => open,
                rx_st352_1_valid    => open,
                rx_st352_2          => open,
                rx_st352_2_valid    => open,
                rx_st352_3          => open,
                rx_st352_3_valid    => open,
                rx_crc_err_ds1      => open,                                -- The CRC error indicator for each data stream output.
                rx_crc_err_ds2      => open,
                rx_crc_err_ds3      => open,
                rx_crc_err_ds4      => open,
                rx_crc_err_ds5      => open,
                rx_crc_err_ds6      => open,
                rx_crc_err_ds7      => open,
                rx_crc_err_ds8      => open,
                rx_ds1              => rx_ds1(i),                           -- Data stream 1 output. In SD mode this is interleaved Y/C. In HD and 3GA modes, this is the Y channel. In 6G and 12G modes, this is ds1.
                rx_ds2              => rx_ds2(i),                           -- Data stream 2 output. Not used in SD mode. In HD and 3GA modes, this is the C channel. In 6G and 12G modes, this is ds2.
                rx_ds3              => rx_ds3(i),                           -- Data stream 3 output. Not used in SD, HD, and 3GA modes.
                rx_ds4              => rx_ds4(i),                           -- Data stream 4 output. Not used in SD, HD, and 3GA modes.
                rx_ds5              => rx_ds5(i),                           -- Data stream 5 output. Not used in SD, HD, and 3G modes.
                rx_ds6              => rx_ds6(i),                           -- Data stream 6 output. Not used in SD, HD, and 3G modes.
                rx_ds7              => rx_ds7(i),                           -- Data stream 7 output. Not used in SD, HD, and 3G modes.
                rx_ds8              => rx_ds8(i),                           -- Data stream 8 output. Not used in SD, HD, and 3G modes.
                rx_eav              => open,                                -- This output is asserted High when the XYZ word of an EAV is present on the data stream output ports.
                rx_sav              => open,                                -- This output is asserted High when the XYZ word of a SAV is present on the data stream output ports.
                rx_trs              => rx_trs(i),                           -- This output is asserted High while the four consecutive words of any EAV or SAV are present on the data stream output ports, from the 3FF word through the XYZ word.
                rx_dl_framer_ce     => rx_lvlb_ce(i),
                rx_dl_framer_out    => rx_lvlb_data(i),
                -- tx
                tx_clk              => txoutclk_out(i),         -- This clock input clocks the SDI transmitter data path. It should be driven by the same clock that drives the txusrclk port of the serial transceiver.
                tx_ce               => tx_ce(i),                -- It must be High in SD, HD, and 3GA modes. In 6G and 12G modes, it must have a 50% duty cycle when 8 streams are interleaved.
                tx_sd_ce            => tx_sd_ce(i),             -- This is the clock enable for SD-SDI mode. It must have exactly a 5/6/5/6 cadence in SD-SDI mode and must be High in all other modes.
                tx_edh_ce           => tx_sd_ce(i),             -- This is the clock enable for the TX EDH processor. In SD-SDI mode, it must be exactly equal to the tx_sd_ce port with its 5/6/5/6 cadence. It must be phase aligned with tx_sd_ce.
                tx_rst              => tx_fabric_rst(i),        -- This is a synchronous reset input. In order to fully reset the transmitter, the tx_ce, tx_sd_ce, and tx_edh_ce inputs must be High when tx_rst is asserted.
                tx_mode             => tx_mode(i),              -- This input port is used to select the transmitter SDI mode.
                tx_insert_crc       => '0',                     -- Generates and inserts CRC values into the data streams for each video line in all modes except SD-SDI.
                tx_insert_ln        => '0',                     -- inserts line numbers into all active data streams after the EAV of each video line. The line numbers must be supplied on the tx_line_chn input ports of all active data stream pairs.
                tx_insert_st352     => '0',                     -- When this input is High, ST 352 packets are inserted into the data streams, otherwise the packets are not inserted.
                tx_overwrite_st352  => '0',                     -- If this input is High, ST 352 packets already present in the data streams are overwritten.
                tx_insert_edh       => '0',                     -- When this input is High, the transmitter generates and inserts EDH packets into every field in SD-SDI mode.
                tx_mux_pattern      => tx_mux_pattern(i),       -- This specifies the data stream interleaving pattern to be used. 000 = SD, HD, and 3G level A; 010 = 8 stream interleave in 6G and 12G modes.
                tx_insert_sync_bit  => tx_insert_sync_bit(i),   -- In 6G and 12G modes, when this port is High, the sync bit insertion function is enabled for run length mitigation.
                tx_sd_bitrep_bypass => '0',                     -- This input bypasses the 11X bit replicator used in SD-SDI mode when High. Should be tied low.
                tx_line_ch0         => (others=>'0'),           -- Line number input for ds1 and ds2.
                tx_line_ch1         => (others=>'0'),           -- Line number input for ds3 and ds4.
                tx_line_ch2         => (others=>'0'),           -- Line number input for ds5 and ds6.
                tx_line_ch3         => (others=>'0'),           -- Line number input for ds7 and ds8.
                tx_st352_line_f1    => (others=>'0'),           -- The ST 352 packets are inserted into the HANC space of the line number specified by this input port.
                tx_st352_line_f2    => (others=>'0'),           -- For interlace video, ST 352 packets are inserted on the line number in field 2 indicated by this value.
                tx_st352_f2_en      => '0',                     -- This input controls whether or not ST 352 packets are inserted on the line indicated by tx_vpid_line_f2.
                tx_st352_data_ch0   => (others=>'0'),           -- The four data bytes of the ST352 packet to be inserted into ds1. The data bytes are ordered like this: {byte4, byte3, byte2, byte1}.
                tx_st352_data_ch1   => (others=>'0'),           -- The four data bytes of the ST352 packet to be inserted into ds3 when tx_insert_st352 is High. In 3GA mode, this port specifies the data bytes that is inserted into the ST352 packet of ds2.
                tx_st352_data_ch2   => (others=>'0'),           -- The four data bytes of the ST352 packet to be inserted into ds5.
                tx_st352_data_ch3   => (others=>'0'),           -- The four data bytes of the ST352 packet to be inserted into ds7.
                tx_ds1_in           => tx_ds1(i),               -- Data stream 1 input: SD=Y/C, HD=Y, 3GA=DS1(Y), 6G/12G=DS1.
                tx_ds2_in           => tx_ds2(i),               -- Data stream 2 input: HD=C, 3GA=DS2(C), 6G/12G=DS2.
                tx_ds3_in           => tx_ds3(i),               -- Data stream 3 input: 6G/12G=DS3.
                tx_ds4_in           => tx_ds4(i),               -- Data stream 4 input: 6G/12G=DS4.
                tx_ds5_in           => tx_ds5(i),               -- Data stream 5 input: 6G/12G=DS5.
                tx_ds6_in           => tx_ds6(i),               -- Data stream 6 input: 6G/12G=DS6.
                tx_ds7_in           => tx_ds7(i),               -- Data stream 7 input: 6G/12G=DS7.
                tx_ds8_in           => tx_ds8(i),               -- Data stream 8 input: 6G/12G=DS8.
                tx_ds1_st352_out    => open,                    -- This is the DS1 output for ANC data insertion.
                tx_ds2_st352_out    => open,
                tx_ds3_st352_out    => open,
                tx_ds4_st352_out    => open,
                tx_ds5_st352_out    => open,
                tx_ds6_st352_out    => open,
                tx_ds7_st352_out    => open,
                tx_ds8_st352_out    => open,
                tx_ds1_anc_in       => (others=>'0'),           -- DS1 input after ANC packet insertion.
                tx_ds2_anc_in       => (others=>'0'),
                tx_ds3_anc_in       => (others=>'0'),
                tx_ds4_anc_in       => (others=>'0'),
                tx_ds5_anc_in       => (others=>'0'),
                tx_ds6_anc_in       => (others=>'0'),
                tx_ds7_anc_in       => (others=>'0'),
                tx_ds8_anc_in       => (others=>'0'),
                tx_use_anc_in       => '0',                     -- When Low, the data streams out of the ST352 packet insertion function are routed internally to the TX output channels.
                tx_txdata           => gthtxdata_in(i),         -- Connect to the TXDATA port of the serial transceiver. The width of this port is control by the DATA_WIDTH parameter and is either 20 or 40 bits.
                tx_ce_align_err     => open                     -- This output indicates problems with the 5/6/5/6 clock cycle cadence of the tx_sd_ce input in SD-SDI mode.
            );
            
        end generate gth_channel;           
    end generate gth_group;      
  
    ---------------------------------------------------------------------------------------------
    -- SDI Rx Path
    ---------------------------------------------------------------------------------------------
    sdi_rx_grp: for i in 0 to 3 generate
    sdi_rx_ch: if (gRX_CH_EN(i)='1') generate
    
        --   rx_mode: This output port indicates the current SDI mode of the receiver:
        --   000 = HD
        --   001 = SD
        --   010 = 3G
        --   100 = 6G
        --   101 = 12G 1000/1000
        --   110 = 12G 1000/1001
        
        -- pll0: 148.5MHz; pll1: 148.35MHz
        -- select pll0 for recovering 12G 1000/1000 rate, otherwise select pll1.
--        gth_rxpll_src_sel(i)    <= "11" when rx_mode(i)="101" else "10";                    --11:pll0; 10:pll1;
        gth_rxpll_src_sel(i)    <= "10" when rx_mode(i)="110" else "11";                    --11:pll0; 10:pll1;  
        gth_rxsys_src_sel(i)    <= gth_rxpll_src_sel(i)(1) & (not gth_rxpll_src_sel(i)(0));   --10:pll0; 11:pll1; 
        
        rx_mode(i)  <= "000" when rx_scan_cnt(i)="0000" else
                       "001" when rx_scan_cnt(i)="0001" else
                       "010" when rx_scan_cnt(i)="0010" else
                       "100" when rx_scan_cnt(i)="0011" or rx_scan_cnt(i)="0100" else
                       "101" when rx_scan_cnt(i)="0101" or rx_scan_cnt(i)="0110" else
                       "110" when rx_scan_cnt(i)="0111" or rx_scan_cnt(i)="1000" else
                       "000";
        
        -- automatic reset mechanism for receiver (scan every 128ms)
        -- rising edge of rx_rst will alter the mode detection among HD,3G and SD
        process(iCLK_27M)
        begin
            if (iCLK_27M'event and iCLK_27M='1') then
                if (sys_rst='1') then
                    gth_rxreset(i)      <= '1';
                    sdi_rxreset(i)      <= '1';
                    rx_scan_cnt(i)      <= "0000";
--                elsif (iDEBUG_IN(8)='1') then
--                    gth_rxreset(i)      <= iDEBUG_IN(5);
--                    sdi_rxreset(i)      <= iDEBUG_IN(4);
--                    rx_scan_cnt(i)      <= iDEBUG_IN(3 downto 0);
                elsif (timer_1ms='1') then
                    if (timer_1ms_cnt(6 downto 0)="0000100") then
                        gth_rxreset(i)      <= '0';
                        sdi_rxreset(i)      <= '0';
                    elsif (timer_1ms_cnt(6 downto 0)="1100000") then
                        if (rx_vid_pres(i)='0') then
                            gth_rxreset(i)      <= '1';
                            sdi_rxreset(i)      <= '1';
                            if (rx_scan_cnt(i)="1000") then
                                rx_scan_cnt(i)  <= "0000";
                            else
                                rx_scan_cnt(i)  <= rx_scan_cnt(i) + '1';
                            end if;
                        end if;
                    elsif (timer_1ms_cnt(6 downto 0)="1100001") then
                        gth_rxreset(i)      <= '0';
                        sdi_rxreset(i)      <= '0';
                    end if;
                end if;
            end if;
        end process;        

        rx_levelb_clken(i)  <= rx_lvlb_ce(i);
        rx_levelb_data(i)   <= rx_lvlb_data(i);        
        oRX_LEVELB_DL(i)    <= rx_t_level_b(i);
        
        process(rxoutclk_out(i))
        begin
            if (rxoutclk_out(i)'event and rxoutclk_out(i)='1') then
                if(rx_t_level_b(i) = '0' or gRX_LEVELB_EN(i) = '0') then
                    rx_data_det(i)      <= rx_ds1(i) & rx_ds2(i);
                    rx_en_det(i)        <= rx_ce_out(i);
                else
                    rx_data_det(i)      <= rx_levelb_data(i);
                    rx_en_det(i)        <= rx_levelb_clken(i);
                end if;
            end if;
        end process;
        
        -- video presence detection
        -- note: when rx_mode_detect_en is tied low, the module v_smpte_uhdsdi_0 fails to detect video presence automatically,
        --       therefore we have to adopt a proper module for the detection.
        vid_pres_det: entity work.viddet_ip
        generic map(
            gSD_RATE_27M    => TRUE                     -- set to TRUE if DinEn is 27M for SD 
            )
        port map( 
            Ref27M          => iCLK_27M,
            VidClk          => rxoutclk_out(i),
            Din             => rx_data_det(i), -- just use Y channel for detection
            DinEn           => rx_en_det(i),
            Dout            => open,
            Std             => open,
            EAV             => rx_eav(i),
            SAV             => open,
            Vbit            => open,
            Hbit            => open,
            Fbit            => open,
            DLvidCh         => open,
            RefClkSel       => open,
            vd_pres         => rx_vid_pres(i),
            Dbg             => open
        );   
       
        LEVELB_3G_DL: if(gRX_LEVELB_EN(i) = '1') generate
        --3G level B        
        threegb_test_inst : entity work.threegb_test
        generic map(
            pRX_LEVELB_EN   => '1'
        )
        port map(
            vid_clk         => rxoutclk_out(i),
            vid_rst         => gth_rxreset(i),
        
            rx_datain_valid => rx_levelb_clken(i),
            rx_datain       => rx_levelb_data(i),
            rx_datain_eav   => rx_eav(i),
            rx_std_phy      => rx_mode(i)(1 downto 0),
            rx_align_locked => rx_vid_pres(i),          
            rx_trs_locked   => '1',          
            
            iDL_SEL_MODE    => "10",
            vid_out         => rx_3ga_data(i), 
            vid_out_en      => rx_3ga_clken(i),
            
            rx_audio_data   => open,
            rx_audio_ce     => open,
            rx_level_b      => open
        ); 
        end generate LEVELB_3G_DL;
        
        process(rxoutclk_out(i))
        begin
            if (rxoutclk_out(i)'event and rxoutclk_out(i)='1') then
                if(rx_t_level_b(i) = '0' or gRX_LEVELB_EN(i) = '0') then       
                    rx_ce_mux(i)    <= rx_ce_out(i);
                    rx_data_mux(i)  <= rx_ds1(i) & rx_ds2(i);
                else
                    rx_ce_mux(i)    <= rx_3ga_clken(i);
                    rx_data_mux(i)  <= rx_3ga_data(i);
                end if;
            end if;
        end process;       
        
        -- Rx Data Recovery
        -- level B 1080p50: rx_mode_det="00100";rx_t_family="0000";rx_t_rate="0101";rx_t_scan="0"
        rx_vid_std_lvl_b(i) <= vidStd_1080p_60 when rx_t_rate(i) = "0111" else
                               vidStd_1080p_59 when rx_t_rate(i) = "0110" else
                               vidStd_1080p_50;
                               
        rx_vid_std(i)       <= std_conv_xilinx_to_4k(rx_mode_det(i),rx_t_family(i),rx_t_rate(i),rx_t_scan(i)) when rx_t_level_b(i) = '0' or gRX_LEVELB_EN(i) = '0' else
                               rx_vid_std_lvl_b(i);
        oRX_VID_CLK(i)      <= rxoutclk_out(i);
        oRX_VID_PRES(i)     <= rx_vid_pres(i);
        oRX_VID_STD(i)      <= rx_vid_std(i);
        
        process(rxoutclk_out(i))
        begin
            if (rxoutclk_out(i)'event and rxoutclk_out(i)='1') then
                oRX_VID_CLK_EN(i)   <= rx_ce_mux(i);
                if (rx_ce_mux(i)='1') then
                    if (vidStd_is_rate_SD(rx_vid_std(i))='1') then
                        oRX_VID_DATA(i) <= conv_std_logic_vector(0,60) & rx_ds1(i) & rx_ds1(i);
                    elsif (vidStd_is_rate_HD(rx_vid_std(i))='1' or vidStd_is_rate_3Gb(rx_vid_std(i))='1') then
                        oRX_VID_DATA(i) <= conv_std_logic_vector(0,60) & rx_data_mux(i);
                    else
                        oRX_VID_DATA(i) <= rx_ds7(i) & rx_ds8(i) & rx_ds5(i) &rx_ds6(i) & rx_ds3(i) & rx_ds4(i) & rx_ds1(i) & rx_ds2(i);
                    end if;
                end if;
            end if;
        end process;           
    end generate sdi_rx_ch;
    end generate sdi_rx_grp;          

    ---------------------------------------------------------------------------------------------
    -- SDI Tx
    ---------------------------------------------------------------------------------------------   
    sdi_tx_grp: for i in 0 to 3 generate    
    sdi_tx_ch: if (gTX_CH_EN(i)='1') generate
        std_uhd(i)     <= vidStd_is_rate_6Gb(iTX_VID_STD(i)) or vidStd_is_rate_12Gb(iTX_VID_STD(i));
        -- video payload follow st425
        -- link1 : audio present status bit set '1'
        -- link2/3/4: audio present status bit set '0'
        vid_vpld(i)(31 downto 3)    <= iTX_VID_VPLD(i)(31 downto 3);
        vid_vpld(i)(2)              <= '0';  
        vid_vpld(i)(1 downto 0)     <= iTX_VID_VPLD(i)(1 downto 0);        
        
        --      txoutclk_out    tx_clk_en   data rate
        -- SD       148.5MHz    27MHz       10b x 27MHz
        -- HD       74.xxMHz    '1'         20b x 74.xxMHz
        -- 3G       148.xxMHz   '1'         20b x 148.xxMHz
        -- 6G       148.xxMHz   74.xxMHz    80b x 74.xxMHz
        -- 12G      297.xxMHz   148.xxMHz   80b x 148.xxMHz
        oTX_VID_CLK(i)      <= txoutclk_out(i);
        oTX_VID_CLK_EN(i)   <= tx_clk_en(i);

        tx_m_in(i)  <= '0' when (vidStd_is_rate_SD(iTX_VID_STD(i)) or vidStd_is_framerate_whole(iTX_VID_STD(i)))='1' else  '1';     -- '1': TX bit rate is /1.001    148.35m 
        --   tx_mode: This output port indicates the current SDI mode of the receiver:
        --   000 = HD
        --   001 = SD
        --   010 = 3G
        --   100 = 6G
        --   101 = 12G 1000/1000
        tx_mode(i)  <= "001" when vidStd_is_rate_SD(iTX_VID_STD(i))='1'  else   -- SD
                       "010" when vidStd_is_rate_3Gb(iTX_VID_STD(i))='1' else   -- 3G
                       "100" when vidStd_is_rate_6Gb(iTX_VID_STD(i))='1' else   -- 6G
                       "101" when vidStd_is_rate_12Gb(iTX_VID_STD(i))='1' else   -- 12G
                       "000";    -- HD   
        tx_mux_pattern(i)       <= "000" when tx_mode(i)(2)='0' else "010"; -- This specifies the data stream interleaving pattern to be used. 000 = SD, HD, and 3G level A; 010 = 8 stream interleave in 6G and 12G modes.
        tx_insert_sync_bit(i)   <= '1';
        
        -- tx clock and enable
        tx_ce_mode(i)   <= "01" when tx_mode(i)="001" else                       -- SD
                           "00" when tx_mode(i)(2)='1' else                       -- 6G/12G, 50% duty cycle
                           "10" when tx_mode(i)="000" or tx_mode(i)="010" else  -- HD/3G, constant high
                           "00";
        tx_en_gen_inst: entity work.tx_en_gen
        generic map(
            gHD_CLK148M     => '1'              -- iVID_CLK=148MHz for HD
        )
        port map(
            iVID_CLK        => txoutclk_out(i),
            iVID_MODE       => tx_ce_mode(i),   -- "00":HD; "01":SD; "10":3G
            oVID_CLK_EN     => tx_clk_en(i)
        );           
        
        -- sdi_tx (individual tx core)
        sdi_tx_top_inst: entity work.sdi_tx_12g_top
        generic map(
            gEDH_EN     => '1',     -- only used for link 1
            gVPLD       => '1',     -- only used for link 1
            gLINE_NUM   => '1',     -- only used for link 1
            gVANC_COPY  => '1',     -- used for each link
            gCRC        => '1'      -- used for each link
        )
        port map(
            -- Video Interface
            iVID_STD    => iTX_VID_STD(i),
            iVID_VPLD   => vid_vpld(i),         -- msb:lsb => byte 1:4
            iVID_CLK    => txoutclk_out(i),     -- 297M@12G; 148M@SD/3G/6G; 74M@HD
            iVID_CLK_EN => tx_clk_en(i),        -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;              
            iVID_DATA   => iTX_VID_DATA(i),     -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
            oVID_CLK_EN => gth_tx_ce(i),
            oVID_DATA   => gth_txdata(i)
        );
        
        process(txoutclk_out(i))
        begin
            if (txoutclk_out(i)'event and txoutclk_out(i)='1') then
                if (vidStd_is_rate_SD(iTX_VID_STD(i))='1') then
                    tx_ce(i)    <= '1';
                    tx_sd_ce(i) <= gth_tx_ce(i);
                else
                    tx_ce(i)    <= gth_tx_ce(i);
                    tx_sd_ce(i) <= '1';
                end if;
                tx_ds1(i)   <= gth_txdata(i)(19 downto 10);         -- Data stream 1 input: SD=Y/C, HD=Y, 3GA=DS1(Y), 6G/12G=DS1.
                tx_ds2(i)   <= gth_txdata(i)(9 downto 0);           -- Data stream 2 input: HD=C, 3GA=DS2(C), 6G/12G=DS2
                tx_ds3(i)   <= gth_txdata(i)(39 downto 30);
                tx_ds4(i)   <= gth_txdata(i)(29 downto 20);
                tx_ds5(i)   <= gth_txdata(i)(59 downto 50); 
                tx_ds6(i)   <= gth_txdata(i)(49 downto 40); 
                tx_ds7(i)   <= gth_txdata(i)(79 downto 70); 
                tx_ds8(i)   <= gth_txdata(i)(69 downto 60); 
            end if;
        end process;
                      
    end generate sdi_tx_ch;
    end generate sdi_tx_grp;
    
    ---------------------------------------------------------
    -- clock debug
    ---------------------------------------------------------
    -- rxoutclk_out frequency detection
    process(rxoutclk_out(0))
    begin
        if (rxoutclk_out(0)'event and rxoutclk_out(0)='1') then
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

    -- txoutclk_out frequency detection
    process(txoutclk_out(0))
    begin
        if (txoutclk_out(0)'event and txoutclk_out(0)='1') then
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
                                
