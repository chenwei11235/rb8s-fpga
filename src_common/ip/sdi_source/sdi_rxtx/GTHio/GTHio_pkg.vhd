
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

package GTHio_pkg is
    
    --  rx_t_family Transport Video Format  Active Pixels
    --  0000        SMPTE ST 274            1920 x 1080
    --  0001        SMPTE ST 296            1280 x 720
    --  0010        SMPTE 2048-2            2048 x 1080
    --  0011        SMPTE 295               1920 x 1080
    --  1000        NTSC 720 x 486
    --  1001        PAL 720 x 576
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
    
   COMPONENT gtwizard_ultrascale_0
      PORT (
        gtwiz_userclk_tx_srcclk_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_tx_usrclk_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_tx_usrclk2_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_tx_active_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_rx_srcclk_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_rx_usrclk_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_rx_usrclk2_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userclk_rx_active_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_clk_freerun_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_all_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_tx_pll_and_datapath_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_tx_datapath_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_rx_pll_and_datapath_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_rx_datapath_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_qpll0lock_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_qpll1lock_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_rx_cdr_stable_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_tx_done_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_rx_done_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_reset_qpll0reset_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gtwiz_userdata_tx_in : IN STD_LOGIC_VECTOR(19 DOWNTO 0);
        gtwiz_userdata_rx_out : OUT STD_LOGIC_VECTOR(19 DOWNTO 0);
        drpaddr_in : IN STD_LOGIC_VECTOR(8 DOWNTO 0);
        drpclk_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        drpdi_in : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
        drpen_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        drpwe_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gthrxn_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        gthrxp_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        loopback_in : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
        qpll0clk_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        qpll0refclk_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        qpll1clk_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        qpll1refclk_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        rxcdrhold_in : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
        rxpd_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        rxpllclksel_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        rxrate_in : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
        rxsysclksel_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        txpd_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        txpllclksel_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        txrate_in : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
        txsysclksel_in : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        drpdo_out : OUT STD_LOGIC_VECTOR(15 DOWNTO 0);
        drprdy_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gthtxn_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        gthtxp_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        rxpmaresetdone_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        rxratedone_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        rxresetdone_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        txpmaresetdone_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0);
        txresetdone_out : OUT STD_LOGIC_VECTOR(0 DOWNTO 0)
      );
    END COMPONENT;
    
    component sdi_rx_top
    generic(
        gSD_RXCLK_148M  : std_logic:='1';   -- 148M clock or 74M clock for SD
        gRX_VPLD        : std_logic:='1'
        );
    port (
        -- System Clock
        iCLK27Mref      : in    std_logic;                      -- 27M Clock for video detection
        
        -- RX GTP transceiver ports
        iRX_CLK         : in    std_logic;
        iRX_DIN         : in    std_logic_vector(19 downto 0);
        
        -- Video Rate
        iSD_RATE        : in    std_logic;
        
        -- Outputs
        oRX_DATA_EN     : out   std_logic;                      -- 148M/74M/27M
        oRX_DATA        : out   std_logic_vector(19 downto 0);
        oRX_PRES        : out   std_logic;
        oRX_STD         : out   std_logic_vector(7 downto 0)
       );
    end component;
    
    component tx_en_gen
    generic(
        gHD_CLK148M : std_logic:='1'    -- iVID_CLK=148MHz for HD
    );
    port
    (
        iVID_CLK    : in    std_logic;
        iVID_MODE   : in    std_logic_vector(1 downto 0);   -- "00":HD; "01":SD; "10":3G
        oVID_CLK_EN : out   std_logic
    );
    end component;

    component sdi_tx_top
    generic(
        gEDH_EN     : std_logic:='1';
        gVPLD       : std_logic:='1';
        gLINE_NUM   : std_logic:='1';
        gCRC        : std_logic:='1';
        gSDI_PHY    : std_logic:='1'
    );
    port (
        -- Video Interface
        iVID_STD    : in    std_logic_vector(7 downto 0);
        iVID_VPLD   : in    std_logic_vector(31 downto 0);
        iVID_CLK    : in    std_logic;
        iVID_CLK_EN : in    std_logic;                      -- 148M/74M/27M
        iVID_DATA   : in    std_logic_vector(19 downto 0);  -- high 10b for SD
        oVID_CLK_EN : out   std_logic;
        oVID_DATA   : out   std_logic_vector(19 downto 0)   -- ultimate output
    );
    end component;
    
    component kugth_uhdsdi_rx_control 
    generic(
        RX_INPUT_SETTLE_BITWIDTH    : integer   :=5;                            -- RX Settle Time MSB
        RX_GT_RESET_TIMEOUT_MSB     : integer   := 10;                          -- MSB of GT RX DRP timeout counter
        RX_RETRY_CNTR_MSB           : integer   := 8;                           -- MSB of RX retry counter
        RXPLLCLKSEL_RX_M_0          : std_logic_vector(1 downto 0)   := "11"; -- Value to output on RXPLLCLKSEL when rx_m is 0
        RXPLLCLKSEL_RX_M_1          : std_logic_vector(1 downto 0)   := "10"; -- Value to output on RXPLLCLKSEL when rx_m is 1
        RX_M_0_QPLL                 : std_logic := '1';                         -- PLL clock source for rx_m=0 QPLL (1) or CPLL (0) -- Default to QPLL
        RX_M_1_QPLL                 : std_logic := '1'                          -- PLL clock source for rx_m=1 QPLL (1) or CPLL (0) -- Default to QPLL
    
    );                              
    port(
        rst_in                      : in    std_logic;                          -- Connect to same reset that drives RST_IN of inner GTH wrapper_gt (usually RX PLLRESET)
        drpclk_in                   : in    std_logic;                          -- DRP DCLK
                                                           
        --SDI Interface
        rxusrclk_in                 : in    std_logic;                          -- RXUSRCLK used for generation of rst output only
        rx_mode_in                  : in    std_logic_vector(2 downto 0);      -- RX mode select                                           
        rx_m_in                     : in    std_logic;                          -- RX_M select                                              
        rx_fabric_rst_out           : out  std_logic;                           -- SDI RX fabric reset
    
        --GT DRP Control Interface
        drp_done_in                 : in    std_logic;                          -- DRP CTRL done                                            
        drp_addr_out                : out   std_logic_vector(8 downto 0);      -- DRP address to access                                    
        drp_wr_data_out             : out   std_logic_vector(15 downto 0);     -- Write data                                               
        drp_wr_data_mask_out        : out   std_logic_vector(15 downto 0);     -- Mask to indicate bits to be written                      
        drp_wr_fail_in              : in    std_logic;                          -- DRP write fail                                           
        drp_change_req_out          : out    std_logic;                         -- DRP change request                                       
        drp_change_grant_in         : in    std_logic;                          -- DRP change grant                                         
        drp_change_req_done_out     : out    std_logic;                         -- DRP change done                                          
    
        --GT Interface
        gt_rx_pllclksel_out         : out    std_logic_vector(1 downto 0);           -- RXPLLCLKSEL output
        gt_rx_cdrhold_out           : out    std_logic;                         -- GTH RXCDRHOLD                                            
        gt_rx_datapath_reset_out    : out    std_logic;                         -- GT RX datapath reset output                              
        gt_rx_reset_done_in         : in    std_logic;                          -- GT RX reset done input                                   
        
        done_out            : out    std_logic;                         -- Sequence done output 
        fail_out            : out    std_logic;                      -- 1 = sequence failure
        fail_code_out       : out    std_logic_vector(2 downto 0)                 -- sequence failure code
    );
    end component;
    
    component drp_config
    port (
        -- Control Interface
        clk         : in    std_logic;
        PLLRx0Div2  : in    std_logic;
        PLLRx1Div2  : in    std_logic;
        Rx0Async    : in    std_logic;
        Rx1Async    : in    std_logic;

        -- DRP Interface
        DADDR       : out   std_logic_vector(7 downto 0);
        DEN         : out   std_logic;
        DWE         : out   std_logic;
        DI          : out   std_logic_vector(15 downto 0);
        DO          : in    std_logic_vector(15 downto 0);
        DRDY        : in    std_logic;
        DCLK        : out   std_logic
    );
    end component;
    
    component clock_timer
    port (
        iRESET          : in    std_logic;                      -- low-to-high to reset
        iREFCLK         : in    std_logic;
        iREFCLK_1M_DIV  : in    std_logic_vector(9 downto 0);   -- value to divide iREFCLK to 1MHz
        oTIMER_1US      : out   std_logic;                      -- one iREFCLK high
        oTIMER_1MS      : out   std_logic;                      -- one iREFCLK high
        oTIMER_1S       : out   std_logic                       -- one iREFCLK high
    );
    end component;
    
end GTHio_pkg;

