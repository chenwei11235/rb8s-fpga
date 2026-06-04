
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

package GTHio_12g_pkg is

    -- rx_mode/tx_mode
    --  000 = HD
    --  001 = SD
    --  010 = 3G
    --  100 = 6G
    --  101 = 12G 1000/1000 (12G for tx_mode)
    --  110 = 12G 1000/1001 (not used for tx_mode)
    
    --  rx_t_family Transport Video Format  Active Pixels
    --  0000        SMPTE ST 274            1920 x 1080     (also for 6G-SDI/12G-SDI)
    --  0001        SMPTE ST 296            1280 x 720
    --  0010        SMPTE 2048-2            2048 x 1080
    --  0011        SMPTE 295               1920 x 1080
    --  1000        NTSC                    720 x 486
    --  1001        PAL                     720 x 576
    --  1111        Unknown
    --  Others      Reserved
    
    --  rx_t_rate   Frame Rate (Hz)
    --  0000        None
    --  0010        23.98
    --  0011        24
    --  0100        47.95
    --  0101        25
    --  0110        29.97
    --  0111        30
    --  1000        48
    --  1001        50
    --  1010        59.94
    --  1011        60
    --  Others      Reserved
 
    component kugth_uhdsdi_control
    generic(
        TX_INPUT_SETTLE_BITWIDTH    : integer:= 7;          -- TX Settle Time MSB    
        TX_GT_RESET_TIMEOUT_MSB     : integer:= 10;         -- MSB of GT TX DRP timeout counter
        TX_RETRY_CNTR_MSB           : integer:= 8;          -- MSB of TX retry counter
        TXPLLCLKSEL_TX_M_0          : std_logic_vector(1 downto 0):="00";   -- Value to output on TXPLLCLKSEL when tx_m is 0
        TXPLLCLKSEL_TX_M_1          : std_logic_vector(1 downto 0):="10";   -- Value to output on TXPLLCLKSEL when tx_m is 1
        TX_M_0_QPLL                 : std_logic:='1';       -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
        TX_M_1_QPLL                 : std_logic:='1';       -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
        RX_FXDCLK_FREQ              : integer := 27000000;    -- Frequency, in hertz, of fxdclk
        RX_INPUT_SETTLE_BITWIDTH    : integer := 5;           -- RX Settle Time MSB
        RX_GT_RESET_TIMEOUT_MSB     : integer := 10;          -- MSB of GTRX DRP timeout counter
        RX_RETRY_CNTR_MSB           : integer := 8;           -- MSB of RX retry counter
        RXPLLCLKSEL_RX_M_0          : std_logic_vector(1 downto 0):="10";   -- Value to output on RXPLLCLKSEL when rx_m is 0
        RXPLLCLKSEL_RX_M_1          : std_logic_vector(1 downto 0):="10";   -- Value to output on RXPLLCLKSEL when rx_m is 1
        RX_M_0_QPLL                 : std_logic:='1';         -- PLL clock source for tx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
        RX_M_1_QPLL                 : std_logic:='1';         -- PLL clock source for tx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
        DRP_WR_VERIFY_BYPASS        : integer := 1;            -- Bypass DRP write data verificaftion
        DRP_TIMEOUT_MSB             : integer := 10;           -- MSB of DRP timeout counter
        DRP_RETRY_CNTR_MAX          : integer := 8             -- If serial clock is from QPLL, set this parameter to 1, from CPLL, set to 0
    );
    port(
        -- TX related signals
        tx_rst_in               : in    std_logic;                          -- sync reset for SDI TX data path
        tx_usrclk_in            : in    std_logic;                          -- Connect to same clock as drives GTH TXUSRCLK2
        tx_mode_in              : in    std_logic_vector(2 downto 0);      -- 000 = HD, 001 = SD, 010 = 3G, 100 = 6G, 101 = 12G/1000, 110 = 12G/1001 (txusrclk)
        tx_m_in                 : in    std_logic;                          -- TX bit rate select (0=1000/1000, 1=1000/1001)                (async)
        tx_fabric_rst_out       : out   std_logic;                          -- SDI TX fabric reset                                          (txusrclk)
        tx_resetdone_in         : in    std_logic;                          -- Connect to the TXRESETDONE port of the GTH                   (async)
        tx_pllclksel_out        : out   std_logic_vector(1 downto 0);      -- Connect to TXPLLCLKSEL input of GTH                          (drpclk)
        tx_slew_out             : out   std_logic;                          -- Slew rate control signal for SDI cable driver                (txusrclk)
        tx_change_done_out      : out   std_logic;                          -- 1 when txrate or txpllclksel changes are complete            (drpclk)
        tx_change_fail_out      : out   std_logic;                          -- 1 when txrate or txpllclksel changes fail                    (drpclk)
        tx_change_fail_code_out : out   std_logic_vector(2 downto 0);      -- TX change failure code
        gttxreset_out           : out   std_logic;                          -- Connect to GTTXRESET input of GTH                            (drpclk)
        
        -- RX related signals
        rx_rst_in               : in    std_logic;                          -- sync reset for SDI RX data path
        rx_usrclk_in            : in    std_logic;                          -- Connect to same clock as drives GTH RXUSRCLK2
        rx_fxdclk_in            : in    std_logic;                          -- Used for RX bit rate detection (usually same as drpclk)
        rx_mode_in              : in    std_logic_vector(2 downto 0);      -- 000 = HD, 001 = SD, 010 = 3G, 100 = 6G, 101 = 12G/1000, 110 = 12G/1001 (rxusrclk)
        rx_m_out                : out   std_logic;                          -- Indicates received bit rate: 1=/1.001 rate, 0 = /1 rate      (rxusrclk)
        rx_fabric_rst_out       : out   std_logic;                          -- SDI RX fabric reset                                          (rxusrclk)
        rx_resetdone_in         : in    std_logic;                          -- Connect to RXRESETDONE port of the GTH                       (async)
        rx_pllclksel_out        : out   std_logic_vector(1 downto 0);      -- Connect to RXPLLCLKSEL input of GTH                          (drpclk)
        rx_cdrhold_out          : out   std_logic;                          -- Connect to RXCDRHOLD port of GTH                             (drpclk)
        rx_change_done_out      : out   std_logic;                          -- 1 when rx_mode change has completed successfully             (drpclk)
        rx_change_fail_out      : out   std_logic;                          -- 1 when rx_mode change failed                                 (drpclk)
        rx_change_fail_code_out : out   std_logic_vector(2 downto 0);      -- RX change failure code
        gtrxreset_out           : out   std_logic;                          -- Connect to GTRXRESET input of GTH                            (drpclk)
        
        -- SD-SDI DRU signals
        dru_data_in             : in    std_logic_vector(19 downto 0);      -- 11X oversampled data input vector
        sd_data_out             : out   std_logic_vector(9 downto 0);       -- Recovered SD-SDI data
        sd_data_strobe_out      : out   std_logic;                           -- Asserted high when an output data word is ready
        recclk_txdata_out       : out   std_logic_vector(19 downto 0);      -- Optional output data for recovering a clock using transmitter
        
        -- DRP signals -- Used for updatating GT attributes
        drpclk_in               : in    std_logic;                          -- Connect to GTH DRP clock
        drprdy_in               : in    std_logic;                          -- Connect to GTH DRPRDY port
        drpaddr_out             : out   std_logic_vector(8 downto 0);      -- Connect to GTH DRPADDR port
        drpdi_out               : out   std_logic_vector(15 downto 0);     -- Connect to GTH DRPDI port
        drpdo_in                : in    std_logic_vector(15 downto 0);     -- Connect to GTH DRPDO port
        drpen_out               : out   std_logic;                          -- Connect to GTH DRPEN port
        drpwe_out               : out   std_logic;                          -- Connect to GTH DRPWE port
        drp_fail_out            : out   std_logic;                          -- DRP Fail Indicator
        drp_fail_cnt_out        : out   std_logic_vector(7 downto 0)       -- DRP Fail Count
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
           
    component v_smpte_uhdsdi_0_rb8s 
    port (
        -- rx
        rx_clk              : in    std_logic;                      -- Connect to global clock driving the rxusrclk port of the serial transceiver.
        rx_rst              : in    std_logic;                      -- Synchronous reset input.
        rx_mode_detect_rst  : in    std_logic;                      -- Synchronous reset that resets only the SDI mode detect search function.
        rx_data_in          : in    std_logic_vector(39 downto 0); -- Connect to serial transceiver RXDATA port. In SD mode, the NI-DRU data output bus must be connected to the lest significant 10 bits of this port (rx_data_in[9:0]).
        rx_sd_data_strobe   : in    std_logic;                      -- Connect to the data strobe output of the NI-DRU.
        rx_frame_en         : in    std_logic;                      -- This input enables the SDI framer function.
        rx_bit_rate         : in    std_logic;                      -- This input port indicates which bit rate is being received and is only used to generate the value on the rx_t_rate output port.
        rx_mode_enable      : in    std_logic_vector(5 downto 0);  -- This port has unary bits to enable reception of each of the five SDI modes:
        rx_mode_detect_en   : in    std_logic;                      -- This port enables the SDI mode detection feature when High.
        rx_forced_mode      : in    std_logic_vector(2 downto 0);  -- When the rx_mode_detect_en input is Low, the receiver operates in the SDI mode specified by the value on this port.
        rx_ready            : in    std_logic;                      -- When the rx_ready input is Low, the SDI mode detection function is forced into the unlocked state until rx_ready goes High.
        rx_mode             : out   std_logic_vector(2 downto 0);  -- This output port indicates the current SDI mode of the receiver.
        rx_mode_hd          : out   std_logic;                      -- High when RX is locked in HD-SDI mode
        rx_mode_sd          : out   std_logic;                      -- High when RX is locked in SD-SDI mode
        rx_mode_3g          : out   std_logic;                      -- High when RX is locked in 3G-SDI mode
        rx_mode_6g          : out   std_logic;                      -- High when RX is locked in 6G-SDI mode
        rx_mode_12g         : out   std_logic;                      -- High when RX is locked in 12G-SDI mode (either bit rate)
        rx_mode_locked      : out   std_logic;                      -- When the SDI mode detect function is disabled (rx_mode_detect_en = Low), this output is always asserted High.
        rx_t_locked         : out   std_logic;                      -- This output is High when the transport detection function in the receiver has identified the transport format of the SDI signal.
        rx_t_family         : out   std_logic_vector(3 downto 0);  -- This output indicates which family of video signals is being used as the transport of the SDI interface.
        rx_t_rate           : out   std_logic_vector(3 downto 0);  -- This output indicates the frame rate of the transport.
        rx_t_scan           : out   std_logic;                      -- This output indicates whether the transport is interlaced (Low) or progressive (High).
        rx_level_b_3g       : out   std_logic;                      -- IN 3G-SDI mode, this output is asserted High when the input signal is level B and Low when it is level A.
        rx_ce_out           : out   std_logic_vector(0 downto 0);  -- In SD mode, the CEs have a nominal 5/6/5/6 cadence. In HD and 3GA modes, the CEs are always High. In 3GB mode, the CEs have a 50% duty cycle. 
                                                                      -- In 6G and 12G, the duty cycle is 50%.
        rx_active_streams   : out   std_logic_vector(2 downto 0);  -- This port indicates the number of data streams that are active for the current video format being received.
                                                                      -- "000": 1 active stream (SD); "001": 2 active stream (HD/3GA); "011": 8 active stream (6G/12G); 
        rx_ln_ds1           : out   std_logic_vector(10 downto 0); -- Captured line number from rx_ds1 is output here.
        rx_ln_ds2           : out   std_logic_vector(10 downto 0);
        rx_ln_ds3           : out   std_logic_vector(10 downto 0);
        rx_ln_ds4           : out   std_logic_vector(10 downto 0);
        rx_ln_ds5           : out   std_logic_vector(10 downto 0);
        rx_ln_ds6           : out   std_logic_vector(10 downto 0);
        rx_ln_ds7           : out   std_logic_vector(10 downto 0);
        rx_ln_ds8           : out   std_logic_vector(10 downto 0);
        rx_st352_0          : out   std_logic_vector(31 downto 0); -- The ST 352 payload ID packet data bytes captured from ds1 are output here.
        rx_st352_0_valid    : out   std_logic;                      -- High when rx_st352_0 is valid.
        rx_st352_1          : out   std_logic_vector(31 downto 0);
        rx_st352_1_valid    : out   std_logic;
        rx_st352_2          : out   std_logic_vector(31 downto 0);
        rx_st352_2_valid    : out   std_logic;
        rx_st352_3          : out   std_logic_vector(31 downto 0);
        rx_st352_3_valid    : out   std_logic;
        rx_crc_err_ds1      : out   std_logic;                      -- The CRC error indicator for each data stream output.
        rx_crc_err_ds2      : out   std_logic;
        rx_crc_err_ds3      : out   std_logic;
        rx_crc_err_ds4      : out   std_logic;
        rx_crc_err_ds5      : out   std_logic;
        rx_crc_err_ds6      : out   std_logic;
        rx_crc_err_ds7      : out   std_logic;
        rx_crc_err_ds8      : out   std_logic;
        rx_ds1              : out   std_logic_vector(9 downto 0);  -- Data stream 1 output. In SD mode this is interleaved Y/C. In HD and 3GA modes, this is the Y channel. In 6G and 12G modes, this is ds1.
        rx_ds2              : out   std_logic_vector(9 downto 0);  -- Data stream 2 output. Not used in SD mode. In HD and 3GA modes, this is the C channel. In 6G and 12G modes, this is ds2.
        rx_ds3              : out   std_logic_vector(9 downto 0);  -- Data stream 3 output. Not used in SD, HD, and 3GA modes.
        rx_ds4              : out   std_logic_vector(9 downto 0);  -- Data stream 4 output. Not used in SD, HD, and 3GA modes.
        rx_ds5              : out   std_logic_vector(9 downto 0);  -- Data stream 5 output. Not used in SD, HD, and 3G modes.
        rx_ds6              : out   std_logic_vector(9 downto 0);  -- Data stream 6 output. Not used in SD, HD, and 3G modes.
        rx_ds7              : out   std_logic_vector(9 downto 0);  -- Data stream 7 output. Not used in SD, HD, and 3G modes.
        rx_ds8              : out   std_logic_vector(9 downto 0);  -- Data stream 8 output. Not used in SD, HD, and 3G modes.
        rx_eav              : out   std_logic;                      -- This output is asserted High when the XYZ word of an EAV is present on the data stream output ports.
        rx_sav              : out   std_logic;                      -- This output is asserted High when the XYZ word of a SAV is present on the data stream output ports.
        rx_trs              : out   std_logic;                      -- This output is asserted High while the four consecutive words of any EAV or SAV are present on the data stream output ports, from the 3FF word through the XYZ word.
        rx_dl_framer_ce     : out   std_logic;
        rx_dl_framer_out    : out   std_logic_vector(19 downto 0);
        -- tx
        tx_clk              : in    std_logic;                      -- This clock input clocks the SDI transmitter data path. It should be driven by the same clock that drives the txusrclk port of the serial transceiver.
        tx_ce               : in    std_logic;                      -- It must be High in SD, HD, and 3GA modes. In 6G and 12G modes, it must have a 50% duty cycle when 8 streams are interleaved.
        tx_sd_ce            : in    std_logic;                      -- This is the clock enable for SD-SDI mode. It must have exactly a 5/6/5/6 cadence in SD-SDI mode and must be High in all other modes.
        tx_edh_ce           : in    std_logic;                      -- This is the clock enable for the TX EDH processor. In SD-SDI mode, it must be exactly equal to the tx_sd_ce port with its 5/6/5/6 cadence. It must be phase aligned with tx_sd_ce.
        tx_rst              : in    std_logic;                      -- This is a synchronous reset input. In order to fully reset the transmitter, the tx_ce, tx_sd_ce, and tx_edh_ce inputs must be High when tx_rst is asserted.
        tx_mode             : in    std_logic_vector(2 downto 0);  -- This input port is used to select the transmitter SDI mode.
        tx_insert_crc       : in    std_logic;                      -- Generates and inserts CRC values into the data streams for each video line in all modes except SD-SDI.
        tx_insert_ln        : in    std_logic;                      -- inserts line numbers into all active data streams after the EAV of each video line. The line numbers must be supplied on the tx_line_chn input ports of all active data stream pairs.
        tx_insert_st352     : in    std_logic;                      -- When this input is High, ST 352 packets are inserted into the data streams, otherwise the packets are not inserted.
        tx_overwrite_st352  : in    std_logic;                      -- If this input is High, ST 352 packets already present in the data streams are overwritten.
        tx_insert_edh       : in    std_logic;                      -- When this input is High, the transmitter generates and inserts EDH packets into every field in SD-SDI mode.
        tx_mux_pattern      : in    std_logic_vector(2 downto 0);  -- This specifies the data stream interleaving pattern to be used. 000 = SD, HD, and 3G level A; 010 = 8 stream interleave in 6G and 12G modes.
        tx_insert_sync_bit  : in    std_logic;                      -- In 6G and 12G modes, when this port is High, the sync bit insertion function is enabled for run length mitigation.
        tx_sd_bitrep_bypass : in    std_logic;                      -- This input bypasses the 11X bit replicator used in SD-SDI mode when High. Should be tied low.
        tx_line_ch0         : in    std_logic_vector(10 downto 0); -- Line number input for ds1 and ds2.
        tx_line_ch1         : in    std_logic_vector(10 downto 0); -- Line number input for ds3 and ds4.
        tx_line_ch2         : in    std_logic_vector(10 downto 0); -- Line number input for ds5 and ds6.
        tx_line_ch3         : in    std_logic_vector(10 downto 0); -- Line number input for ds7 and ds8.
        tx_st352_line_f1    : in    std_logic_vector(10 downto 0); -- The ST 352 packets are inserted into the HANC space of the line number specified by this input port.
        tx_st352_line_f2    : in    std_logic_vector(10 downto 0); -- For interlace video, ST 352 packets are inserted on the line number in field 2 indicated by this value.
        tx_st352_f2_en      : in    std_logic;                      -- This input controls whether or not ST 352 packets are inserted on the line indicated by tx_vpid_line_f2.
        tx_st352_data_ch0   : in    std_logic_vector(31 downto 0); -- The four data bytes of the ST352 packet to be inserted into ds1. The data bytes are ordered like this: {byte4, byte3, byte2, byte1}.
        tx_st352_data_ch1   : in    std_logic_vector(31 downto 0); -- The four data bytes of the ST352 packet to be inserted into ds3 when tx_insert_st352 is High. In 3GA mode, this port specifies the data bytes that is inserted into the ST352 packet of ds2.
        tx_st352_data_ch2   : in    std_logic_vector(31 downto 0); -- The four data bytes of the ST352 packet to be inserted into ds5.
        tx_st352_data_ch3   : in    std_logic_vector(31 downto 0); -- The four data bytes of the ST352 packet to be inserted into ds7.
        tx_ds1_in           : in    std_logic_vector(9 downto 0);  -- Data stream 1 input: SD=Y/C, HD=Y, 3GA=DS1(Y), 6G/12G=DS1.
        tx_ds2_in           : in    std_logic_vector(9 downto 0);  -- Data stream 2 input: HD=C, 3GA=DS2(C), 6G/12G=DS2.
        tx_ds3_in           : in    std_logic_vector(9 downto 0);  -- Data stream 3 input: 6G/12G=DS3.
        tx_ds4_in           : in    std_logic_vector(9 downto 0);  -- Data stream 4 input: 6G/12G=DS4.
        tx_ds5_in           : in    std_logic_vector(9 downto 0);  -- Data stream 5 input: 6G/12G=DS5.
        tx_ds6_in           : in    std_logic_vector(9 downto 0);  -- Data stream 6 input: 6G/12G=DS6.
        tx_ds7_in           : in    std_logic_vector(9 downto 0);  -- Data stream 7 input: 6G/12G=DS7.
        tx_ds8_in           : in    std_logic_vector(9 downto 0);  -- Data stream 8 input: 6G/12G=DS8.
        tx_ds1_st352_out    : out   std_logic_vector(9 downto 0);  -- This is the DS1 output for ANC data insertion.
        tx_ds2_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds3_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds4_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds5_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds6_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds7_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds8_st352_out    : out   std_logic_vector(9 downto 0);
        tx_ds1_anc_in       : in    std_logic_vector(9 downto 0); -- DS1 input after ANC packet insertion.
        tx_ds2_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds3_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds4_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds5_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds6_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds7_anc_in       : in    std_logic_vector(9 downto 0);
        tx_ds8_anc_in       : in    std_logic_vector(9 downto 0);
        tx_use_anc_in       : in    std_logic;                      -- When Low, the data streams out of the ST352 packet insertion function are routed internally to the TX output channels.
        tx_txdata           : out   std_logic_vector(39 downto 0); -- Connect to the TXDATA port of the serial transceiver. The width of this port is control by the DATA_WIDTH parameter and is either 20 or 40 bits.
        tx_ce_align_err     : out   std_logic                       -- This output indicates problems with the 5/6/5/6 clock cycle cadence of the tx_sd_ce input in SD-SDI mode.
    );
    end component;
    
end GTHio_12g_pkg;

