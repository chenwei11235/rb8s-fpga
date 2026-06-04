--*******************************************************************************************************************
--  Description:
--         GTH Quad location: GTH 226: SDI 1/2/11/12
--                            GTH 227: SDI 3/4/5/6
--                            GTH 228: SDI 7/8/9/10
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/12  LIGX        First draft
--  1.2     2018/01/05  ZK          Update the interface of video_info
--  1.3     2018/01/18  ligx        generate gth227_common by generic gSDI_RX_EN and gSDI_TX_EN
--                                  fixed GTHE3_COMMON_QPLLxREFCLKSEL port default value of GTH226 and gth228
--  1.4     2018/01/25  ZK          Remove module video_info
--  1.5     2018/02/26  ZK          Add iDEBUG_IN/oDEBUG_OUT
--  1.6     2018/04/26  ZK          Connect iTX_VID_VPLD
--  1.7     2018/07/04  ZK          Add gSDI_TX_INFO_EN
--  1.8     2018/07/06  ZK          Support using CPLL for SDI 1&2 (GTH 226)
--  1.9     2018/08/15  ZK          Extend to 12 channels for RB8S 
--  1.10    2019/05/31  ligx        Support Level B dual link
--  1.11    2019/06/17  ligx        Set default value of generic gSDI_RX_DL_EN  to 0
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;
use work.GTHio_pkg.all;
use work.smpteHD3g_pkg.all;
use work.smpte_pkg_conv.all;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity xcku_sdi_rxtx_top is
generic (
    gSDI_MAX_NUM        : integer := 12;
    gUSE_CPLL           : std_logic_vector(11 downto 0)  := "000000000000";    -- only bit [1:0] could be set as 11b or 00b, all other configurations are forbidden
    gSDI_RX_EN          : std_logic_vector(11 downto 0)  := "000000000011";
    gSDI_RX_DL_EN       : std_logic_vector(11 downto 0)  := "000000000000";   
    gSDI_TX_EN          : std_logic_vector(11 downto 0)  := "000000000011";     
    gSDI_TX_INFO_EN     : std_logic_vector(11 downto 0)  := "000000000011"     -- insert VPLD/LN/CRC on SDI output 
);
port(    
    iCLK27M             : in    std_logic; 
    iSYS_RST            : in    std_logic; 
    
    -- Reference Clock
    iMGT_REFCLK0        : in    std_logic;  --must connect to IBUFDS_GTE3 ,source from lmh1983 148m5
    iMGT_REFCLK1        : in    std_logic;  --must connect to IBUFDS_GTE3 ,source from lmh1983 148m35
    
    -- GTH Ports;  gth226(0,1) gth227 gth228
    iMGT_RX_P           : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);  
    iMGT_RX_N           : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    oMGT_TX_P           : out   std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    oMGT_TX_N           : out   std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    -- GTH Channels power down 
    iMGT_PDN            : in    std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    -- SDI Rx Bus
    oRX_CLK             : out   tD1_x12;        -- 148MHz@SD/3G; 74MHz@HD
    oRX_CLK_EN          : out   tD1_x12;        -- 27M@SD; '1'@HD/3G
    oRX_DATA            : out   tD20_x12;  
    oRX_PRES            : out   tD1_x12;        -- presence
    oRX_VID_STD         : out   tD9_x12;
    oRX_LEVELB_DL       : out   tD1_x12;        -- dual link flag; '1':levle B dual link        
    oRX_VPLD            : out   tD32_x12;       -- video payload
    oRX_YnC             : out   tD2_x12; 
    oRX_TRS             : out   tD1_x12; 
    oRX_FVH             : out   tD3_x12; 
    oRX_PIC             : out   tD1_x12;     

    --SDI Tx Bus
    oTX_CLK             : out   tD1_x12;        -- 148MHz
    oTX_CLK_EN          : out   tD1_x12;        -- 27M@SD; 74M@HD; '1'@3G
    iTX_DATA            : in    tD20_x12;
    iTX_VID_STD         : in    tD9_x12;        -- video standard
    iTX_VID_VPLD        : in    tD32_x12;       -- video payload
    
    -- Others Status
    oGT_QPLL_LOCKED     : out   std_logic_vector(2 downto 0);    
    oGTH_STATUS         : out   std_logic_vector(31 downto 0);
    -- Debug Ports
    iDEBUG_IN           : in    std_logic_vector(31 downto 0);
    oDEBUG_OUT          : out   std_logic_vector(31 downto 0)
  );
end xcku_sdi_rxtx_top;

architecture RTL of xcku_sdi_rxtx_top is
    component gtwizard_ultrascale_0_gthe3_common_wrapper 
    port(
    GTHE3_COMMON_GTGREFCLK0             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTGREFCLK1             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTNORTHREFCLK00        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTNORTHREFCLK01        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTNORTHREFCLK10        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTNORTHREFCLK11        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTREFCLK00             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTREFCLK01             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTREFCLK10             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTREFCLK11             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTSOUTHREFCLK00        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTSOUTHREFCLK01        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTSOUTHREFCLK10        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_GTSOUTHREFCLK11        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0CLKRSVD0          : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0CLKRSVD1          : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0LOCKDETCLK        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0LOCKEN            : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0PD                : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0REFCLKSEL         : in std_logic_vector(2 downto 0);
    GTHE3_COMMON_QPLL0RESET             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1CLKRSVD0          : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1CLKRSVD1          : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1LOCKDETCLK        : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1LOCKEN            : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1PD                : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1REFCLKSEL         : in std_logic_vector(2 downto 0);
    GTHE3_COMMON_QPLL1RESET             : in std_logic_vector(0 downto 0);
    GTHE3_COMMON_RCALENB                : in std_logic_vector(0 downto 0);
    
    GTHE3_COMMON_PMARSVDOUT0            : out std_logic_vector(7 downto 0);
    GTHE3_COMMON_PMARSVDOUT1            : out std_logic_vector(7 downto 0);
    GTHE3_COMMON_QPLL0FBCLKLOST         : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0LOCK              : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0OUTCLK            : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0OUTREFCLK         : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL0REFCLKLOST        : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1FBCLKLOST         : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1LOCK              : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1OUTCLK            : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1OUTREFCLK         : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLL1REFCLKLOST        : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_QPLLDMONITOR0          : out std_logic_vector(7 downto 0);
    GTHE3_COMMON_QPLLDMONITOR1          : out std_logic_vector(7 downto 0);
    GTHE3_COMMON_REFCLKOUTMONITOR0      : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_REFCLKOUTMONITOR1      : out std_logic_vector(0 downto 0);
    GTHE3_COMMON_RXRECCLK0_SEL          : out std_logic_vector(1 downto 0);
    GTHE3_COMMON_RXRECCLK1_SEL          : out std_logic_vector(1 downto 0)
    );
    end component;
    
    constant BIT0                   : std_logic_vector(0 downto 0)  := "0";
    constant BIT1                   : std_logic_vector(0 downto 0)  := "1";  
    
    signal  clk27m_gtp              : std_logic;
    signal  sys_rst                 : std_logic;    
    signal  pll_init_rst            : std_logic;
    
    signal  gt226_qpll0_rst         : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_rst         : std_logic_vector(0 downto 0);    
    signal  gt226_qpll0_lock        : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_lock        : std_logic_vector(0 downto 0);
    signal  gt226_qpll0_clkout      : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_clkout      : std_logic_vector(0 downto 0);
    signal  gt226_qpll0_refclkout   : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_refclkout   : std_logic_vector(0 downto 0);
    
    signal  gt227_qpll0_rst         : std_logic_vector(0 downto 0);
    signal  gt227_qpll1_rst         : std_logic_vector(0 downto 0);    
    signal  gt227_qpll0_lock        : std_logic_vector(0 downto 0);
    signal  gt227_qpll1_lock        : std_logic_vector(0 downto 0);
    signal  gt227refclk0            : std_logic_vector(0 downto 0);
    signal  gt227refclk1            : std_logic_vector(0 downto 0);
    signal  gt227_qpll0_clkout      : std_logic_vector(0 downto 0);
    signal  gt227_qpll1_clkout      : std_logic_vector(0 downto 0);
    signal  gt227_qpll0_refclkout   : std_logic_vector(0 downto 0);
    signal  gt227_qpll1_refclkout   : std_logic_vector(0 downto 0);
    
    signal  gt228_qpll0_rst         : std_logic_vector(0 downto 0);
    signal  gt228_qpll1_rst         : std_logic_vector(0 downto 0);    
    signal  gt228_qpll0_lock        : std_logic_vector(0 downto 0);
    signal  gt228_qpll1_lock        : std_logic_vector(0 downto 0);
    signal  gt228_qpll0_clkout      : std_logic_vector(0 downto 0);
    signal  gt228_qpll1_clkout      : std_logic_vector(0 downto 0);
    signal  gt228_qpll0_refclkout   : std_logic_vector(0 downto 0);
    signal  gt228_qpll1_refclkout   : std_logic_vector(0 downto 0);
    
    signal  gt_qll0_clk_in          : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal  gt_qll1_clk_in          : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal  gt_qll0_refclk_in       : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal  gt_qll1_refclk_in       : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal  gt_qpll0_lock           : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    signal  gt_qpll1_lock           : std_logic_vector(gSDI_MAX_NUM-1 downto 0);
    
    signal gth_rx_clk               : tD1_x12;
    signal gth_rx_clk_en            : tD1_x12;
    signal gth_rx_data              : tD20_x12;
    signal gth_rx_data_t            : tD20_x12;
    signal gth_tx_clk               : tD1_x12;
    signal gth_tx_clk_en            : tD1_x12; 
    signal gth_tx_data              : tD20_x12;
    signal gth_tx_std               : tD8_x12;
    
    signal std_sd                   : tD1_x12;
    signal rx_data                  : tD20_x12;
    signal rx_pres                  : tD1_x12;
    signal rx_smtep_std             : tD8_x12;
    signal rx_levelb_dl             : tD1_x12;
    signal rx_ync                   : tD2_x12;
    signal rx_trs                   : tD1_x12;
    signal rx_fvh                   : tD3_x12;
    signal rx_pic                   : tD1_x12;
    
    attribute mark_debug        : string;
    signal rx_clk_en_dbg        : std_logic;
    signal rx_data_dbg          : std_logic_vector(19 downto 0);
    signal rx_pres_dbg          : std_logic;
--    attribute DONT_TOUCH        : string;
--    attribute DONT_TOUCH of gth_tx_std : signal is "TRUE";        
--    attribute mark_debug of iSYS_RST                    : signal is "true";
--    attribute mark_debug of gt227_qpll0_lock            : signal is "true";
--    attribute mark_debug of gt227_qpll1_lock            : signal is "true";
--    attribute mark_debug of gt226_qpll0_lock            : signal is "true";
--    attribute mark_debug of gt226_qpll1_lock            : signal is "true";
--    attribute mark_debug of rx_clk_en_dbg               : signal is "true";
--    attribute mark_debug of rx_data_dbg                 : signal is "true";
--    attribute mark_debug of rx_pres_dbg                     : signal is "true";
--    attribute mark_debug of rx_smtep_std                : signal is "true";
    
begin
    clk27m_gtp  <= iCLK27M;
--    rx_clk_en_dbg   <= gth_rx_clk_en(2);
--    rx_data_dbg     <= gth_rx_data(2);
--    rx_pres_dbg     <= rx_pres(2); 
    ---------------pll_rst generate------------
    process(clk27m_gtp) 
    begin
        if (clk27m_gtp'event and clk27m_gtp='1') then            
            if (iSYS_RST='1') then
                pll_init_rst    <= '1';
            else 
                pll_init_rst    <= '0';
            end if;
        end if;
    end process;
    gt227_qpll0_rst(0)   <= pll_init_rst;
    gt227_qpll1_rst(0)   <= pll_init_rst;
    
    gt227refclk0(0) <= iMGT_REFCLK0;
    gt227refclk1(0) <= iMGT_REFCLK1;
    
    ----------------------------------------------------------
    --basic common,
    --GTH227 should be instanted whether base board or sub sdi board are used
    ----------------------------------------------------------  
    gth227_common_gen: if(gSDI_RX_EN(2) = '1' or gSDI_RX_EN(3) = '1'or gSDI_RX_EN(4) = '1' or gSDI_RX_EN(5) = '1' or
                        gSDI_TX_EN(2) = '1' or gSDI_TX_EN(3) = '1'or gSDI_TX_EN(4) = '1' or gSDI_TX_EN(5) = '1') generate            
    GT227_gthe3_common_wrapper_inst:  gtwizard_ultrascale_0_gthe3_common_wrapper  
    port map(
           GTHE3_COMMON_GTGREFCLK0        => "0",
           GTHE3_COMMON_GTGREFCLK1        => "0",
           GTHE3_COMMON_GTNORTHREFCLK00   => "0",
           GTHE3_COMMON_GTNORTHREFCLK01   => "0",
           GTHE3_COMMON_GTNORTHREFCLK10   => "0",
           GTHE3_COMMON_GTNORTHREFCLK11   => "0",
           GTHE3_COMMON_GTREFCLK00        => gt227refclk0,
           GTHE3_COMMON_GTREFCLK01        => gt227refclk0,
           GTHE3_COMMON_GTREFCLK10        => gt227refclk1,
           GTHE3_COMMON_GTREFCLK11        => gt227refclk1,
           GTHE3_COMMON_GTSOUTHREFCLK00   => "0",
           GTHE3_COMMON_GTSOUTHREFCLK01   => "0",
           GTHE3_COMMON_GTSOUTHREFCLK10   => "0",
           GTHE3_COMMON_GTSOUTHREFCLK11   => "0",
           GTHE3_COMMON_QPLL0CLKRSVD0     => "0",
           GTHE3_COMMON_QPLL0CLKRSVD1     => "0",
           GTHE3_COMMON_QPLL0LOCKDETCLK   => "0",
           GTHE3_COMMON_QPLL0LOCKEN       => "1",
           GTHE3_COMMON_QPLL0PD           => "0",
           GTHE3_COMMON_QPLL0REFCLKSEL    => "001",
           GTHE3_COMMON_QPLL0RESET        => gt227_qpll0_rst,
           GTHE3_COMMON_QPLL1CLKRSVD0     => "0",
           GTHE3_COMMON_QPLL1CLKRSVD1     => "0",
           GTHE3_COMMON_QPLL1LOCKDETCLK   => "0",
           GTHE3_COMMON_QPLL1LOCKEN       => "1",
           GTHE3_COMMON_QPLL1PD           => "0",
           GTHE3_COMMON_QPLL1REFCLKSEL    => "010",
           GTHE3_COMMON_QPLL1RESET        => gt227_qpll1_rst,
           GTHE3_COMMON_RCALENB           => "1",
           
           ----------------output------------------
           GTHE3_COMMON_PMARSVDOUT0       => open,
           GTHE3_COMMON_PMARSVDOUT1       => open,
           GTHE3_COMMON_QPLL0FBCLKLOST    => open,
           GTHE3_COMMON_QPLL0LOCK         => gt227_qpll0_lock,
           GTHE3_COMMON_QPLL0OUTCLK       => gt227_qpll0_clkout,
           GTHE3_COMMON_QPLL0OUTREFCLK    => gt227_qpll0_refclkout,
           GTHE3_COMMON_QPLL0REFCLKLOST   => open,
           GTHE3_COMMON_QPLL1FBCLKLOST    => open,
           GTHE3_COMMON_QPLL1LOCK         => gt227_qpll1_lock,
           GTHE3_COMMON_QPLL1OUTCLK       => gt227_qpll1_clkout,
           GTHE3_COMMON_QPLL1OUTREFCLK    => gt227_qpll1_refclkout,
           GTHE3_COMMON_QPLL1REFCLKLOST   => open,
           GTHE3_COMMON_QPLLDMONITOR0     => open,
           GTHE3_COMMON_QPLLDMONITOR1     => open,
           GTHE3_COMMON_REFCLKOUTMONITOR0 => open,
           GTHE3_COMMON_REFCLKOUTMONITOR1 => open,
           GTHE3_COMMON_RXRECCLK0_SEL     => open,
           GTHE3_COMMON_RXRECCLK1_SEL     => open
         );
        oGT_QPLL_LOCKED(1)  <= gt227_qpll1_lock(0) and gt227_qpll0_lock(0);
        end generate gth227_common_gen;          
        ----------------------------------------------------------
        --BASE BOARD SDI1,SDI2; GTH226 GENERATE
        ----------------------------------------------------------            
        base_common_gen: if (gUSE_CPLL(1 downto 0)="00" and (gSDI_RX_EN(0) = '1' or gSDI_RX_EN(1) = '1' or gSDI_TX_EN(0) = '1' or gSDI_TX_EN(1) = '1' or 
                                                             gSDI_RX_EN(10) = '1' or gSDI_RX_EN(11) = '1'or gSDI_TX_EN(10) = '1' or gSDI_TX_EN(11) = '1')) generate         
        gt226_qpll0_rst(0)   <= pll_init_rst;
        gt226_qpll1_rst(0)   <= pll_init_rst;
        oGT_QPLL_LOCKED(0) <= gt226_qpll1_lock(0) and gt226_qpll0_lock(0);  
         GT226_gthe3_common_wrapper_inst:  gtwizard_ultrascale_0_gthe3_common_wrapper  
         port map(
                GTHE3_COMMON_GTGREFCLK0         => BIT0,--"0",
                GTHE3_COMMON_GTGREFCLK1         => BIT0,--"0",
                GTHE3_COMMON_GTNORTHREFCLK00    => BIT0,
                GTHE3_COMMON_GTNORTHREFCLK01    => BIT0,
                GTHE3_COMMON_GTNORTHREFCLK10    => BIT0,
                GTHE3_COMMON_GTNORTHREFCLK11    => BIT0,
                GTHE3_COMMON_GTREFCLK00         => BIT0,--"0",
                GTHE3_COMMON_GTREFCLK01         => BIT0,--"0",
                GTHE3_COMMON_GTREFCLK10         => BIT0,--"0",
                GTHE3_COMMON_GTREFCLK11         => BIT0,--"0",
                GTHE3_COMMON_GTSOUTHREFCLK00    => gt227refclk0,--"0",
                GTHE3_COMMON_GTSOUTHREFCLK01    => gt227refclk0,--"0",
                GTHE3_COMMON_GTSOUTHREFCLK10    => gt227refclk1,--"0",
                GTHE3_COMMON_GTSOUTHREFCLK11    => gt227refclk1,--"0",
                GTHE3_COMMON_QPLL0CLKRSVD0      => BIT0,--"0",
                GTHE3_COMMON_QPLL0CLKRSVD1      => BIT0,--"0",
                GTHE3_COMMON_QPLL0LOCKDETCLK    => BIT0,--"0",
                GTHE3_COMMON_QPLL0LOCKEN        => BIT1,--"1",
                GTHE3_COMMON_QPLL0PD            => BIT0,--"0",
                GTHE3_COMMON_QPLL0REFCLKSEL     => "101",  --GTSOUTHREFCLK00 selected
                GTHE3_COMMON_QPLL0RESET         => gt226_qpll0_rst,
                GTHE3_COMMON_QPLL1CLKRSVD0      => BIT0,--"0",
                GTHE3_COMMON_QPLL1CLKRSVD1      => BIT0,--"0",
                GTHE3_COMMON_QPLL1LOCKDETCLK    => BIT0,--"0",
                GTHE3_COMMON_QPLL1LOCKEN        => BIT1,--"1",
                GTHE3_COMMON_QPLL1PD            => BIT0,--"0",
                GTHE3_COMMON_QPLL1REFCLKSEL     => "110",  --GTSOUTHRREFCLK10 selected
                GTHE3_COMMON_QPLL1RESET         => gt226_qpll1_rst,
                GTHE3_COMMON_RCALENB            => BIT1,--"1",
                
                ----------------output------------------
                GTHE3_COMMON_PMARSVDOUT0       => open,
                GTHE3_COMMON_PMARSVDOUT1       => open,
                GTHE3_COMMON_QPLL0FBCLKLOST    => open,
                GTHE3_COMMON_QPLL0LOCK         => gt226_qpll0_lock,
                GTHE3_COMMON_QPLL0OUTCLK       => gt226_qpll0_clkout,
                GTHE3_COMMON_QPLL0OUTREFCLK    => gt226_qpll0_refclkout,
                GTHE3_COMMON_QPLL0REFCLKLOST   => open,
                GTHE3_COMMON_QPLL1FBCLKLOST    => open,
                GTHE3_COMMON_QPLL1LOCK         => gt226_qpll1_lock,
                GTHE3_COMMON_QPLL1OUTCLK       => gt226_qpll1_clkout,
                GTHE3_COMMON_QPLL1OUTREFCLK    => gt226_qpll1_refclkout,
                GTHE3_COMMON_QPLL1REFCLKLOST   => open,
                GTHE3_COMMON_QPLLDMONITOR0     => open,
                GTHE3_COMMON_QPLLDMONITOR1     => open,
                GTHE3_COMMON_REFCLKOUTMONITOR0 => open,
                GTHE3_COMMON_REFCLKOUTMONITOR1 => open,
                GTHE3_COMMON_RXRECCLK0_SEL     => open,
                GTHE3_COMMON_RXRECCLK1_SEL     => open
              );                           
         end generate base_common_gen;        
         
         ----------------------------------------------------------
         --sdi sub board, SDI6,SDI7;SDI8,SDI9 GTH226 GENERATE
         ----------------------------------------------------------  
         ext_common_gen: if(gSDI_RX_EN(6) = '1' or gSDI_RX_EN(7) = '1' or gSDI_RX_EN(8) = '1' or gSDI_RX_EN(9) = '1' or
                            gSDI_TX_EN(6) = '1' or gSDI_TX_EN(7) = '1' or gSDI_TX_EN(8) = '1' or gSDI_TX_EN(9) = '1') generate   
                                   
         gt228_qpll0_rst(0) <= pll_init_rst;
         gt228_qpll1_rst(0) <= pll_init_rst;
         oGT_QPLL_LOCKED(2) <= gt228_qpll1_lock(0) and gt228_qpll0_lock(0);
         
         GT228_gthe3_common_wrapper_inst:  gtwizard_ultrascale_0_gthe3_common_wrapper  
         port map(
                GTHE3_COMMON_GTGREFCLK0        => "0",
                GTHE3_COMMON_GTGREFCLK1        => "0",
                GTHE3_COMMON_GTNORTHREFCLK00   => gt227refclk0,--"0",
                GTHE3_COMMON_GTNORTHREFCLK01   => gt227refclk0,--"0",
                GTHE3_COMMON_GTNORTHREFCLK10   => gt227refclk1,--"0",
                GTHE3_COMMON_GTNORTHREFCLK11   => gt227refclk1,--"0",
                GTHE3_COMMON_GTREFCLK00        => "0",
                GTHE3_COMMON_GTREFCLK01        => "0",
                GTHE3_COMMON_GTREFCLK10        => "0",
                GTHE3_COMMON_GTREFCLK11        => "0",
                GTHE3_COMMON_GTSOUTHREFCLK00   => "0",
                GTHE3_COMMON_GTSOUTHREFCLK01   => "0",
                GTHE3_COMMON_GTSOUTHREFCLK10   => "0",
                GTHE3_COMMON_GTSOUTHREFCLK11   => "0",
                GTHE3_COMMON_QPLL0CLKRSVD0     => "0",
                GTHE3_COMMON_QPLL0CLKRSVD1     => "0",
                GTHE3_COMMON_QPLL0LOCKDETCLK   => "0",
                GTHE3_COMMON_QPLL0LOCKEN       => "1",
                GTHE3_COMMON_QPLL0PD           => "0",
                GTHE3_COMMON_QPLL0REFCLKSEL    => "011",--GTNORTHREFCLK00 selected
                GTHE3_COMMON_QPLL0RESET        => gt228_qpll0_rst,
                GTHE3_COMMON_QPLL1CLKRSVD0     => "0",
                GTHE3_COMMON_QPLL1CLKRSVD1     => "0",
                GTHE3_COMMON_QPLL1LOCKDETCLK   => "0",
                GTHE3_COMMON_QPLL1LOCKEN       => "1",
                GTHE3_COMMON_QPLL1PD           => "0",
                GTHE3_COMMON_QPLL1REFCLKSEL    => "100",--GTNORTHREFCLK10 selected
                GTHE3_COMMON_QPLL1RESET        => gt228_qpll1_rst,
                GTHE3_COMMON_RCALENB           => "1",
                
                ----------------output------------------
                GTHE3_COMMON_PMARSVDOUT0       => open,
                GTHE3_COMMON_PMARSVDOUT1       => open,
                GTHE3_COMMON_QPLL0FBCLKLOST    => open,
                GTHE3_COMMON_QPLL0LOCK         => gt228_qpll0_lock,
                GTHE3_COMMON_QPLL0OUTCLK       => gt228_qpll0_clkout,
                GTHE3_COMMON_QPLL0OUTREFCLK    => gt228_qpll0_refclkout,
                GTHE3_COMMON_QPLL0REFCLKLOST   => open,
                GTHE3_COMMON_QPLL1FBCLKLOST    => open,
                GTHE3_COMMON_QPLL1LOCK         => gt228_qpll1_lock,
                GTHE3_COMMON_QPLL1OUTCLK       => gt228_qpll1_clkout,
                GTHE3_COMMON_QPLL1OUTREFCLK    => gt228_qpll1_refclkout,
                GTHE3_COMMON_QPLL1REFCLKLOST   => open,
                GTHE3_COMMON_QPLLDMONITOR0     => open,
                GTHE3_COMMON_QPLLDMONITOR1     => open,
                GTHE3_COMMON_REFCLKOUTMONITOR0 => open,
                GTHE3_COMMON_REFCLKOUTMONITOR1 => open,
                GTHE3_COMMON_RXRECCLK0_SEL     => open,
                GTHE3_COMMON_RXRECCLK1_SEL     => open
              ); 
         end generate ext_common_gen;
        
        ----------------------------------------------------------------
        ----------------generate gt clk_in and refclk_in of gt channel--
        ----------------------------------------------------------------
        base_board_gtclk_gen: for i in 0 to 1 generate  --SDI1-SDI2
        bs_gtclk_en:if(gSDI_RX_EN(i) = '1' or gSDI_TX_EN(i) = '1')  generate
            gt_qll0_clk_in(i)       <= gt226_qpll0_clkout(0);
            gt_qll1_clk_in(i)       <= gt226_qpll1_clkout(0);
            gt_qll0_refclk_in(i)    <= gt226_qpll0_refclkout(0);
            gt_qll1_refclk_in(i)    <= gt226_qpll1_refclkout(0);
            gt_qpll0_lock(i)        <= gt226_qpll0_lock(0);
            gt_qpll1_lock(i)        <= gt226_qpll1_lock(0);
        end generate bs_gtclk_en;
        end generate base_board_gtclk_gen;
        
        ext_board_gt227clk: for i in 2 to 5 generate   --SDI3-SDI6
        ext_gt227clk_en:if(gSDI_RX_EN(i) = '1' or gSDI_TX_EN(i) = '1') generate         
            gt_qll0_clk_in(i)       <= gt227_qpll0_clkout(0);
            gt_qll1_clk_in(i)       <= gt227_qpll1_clkout(0);
            gt_qll0_refclk_in(i)    <= gt227_qpll0_refclkout(0);
            gt_qll1_refclk_in(i)    <= gt227_qpll1_refclkout(0);
            gt_qpll0_lock(i)        <= gt227_qpll0_lock(0);
            gt_qpll1_lock(i)        <= gt227_qpll1_lock(0);
        end generate ext_gt227clk_en;
        end generate ext_board_gt227clk;
        
        ext_board_gt228clk: for i in 6 to 9 generate   --SDI7-SDI10
        ext_gt228clk_en:if(gSDI_RX_EN(i) = '1' or gSDI_TX_EN(i) = '1') generate         
            gt_qll0_clk_in(i)       <= gt228_qpll0_clkout(0);
            gt_qll1_clk_in(i)       <= gt228_qpll1_clkout(0);
            gt_qll0_refclk_in(i)    <= gt228_qpll0_refclkout(0);
            gt_qll1_refclk_in(i)    <= gt228_qpll1_refclkout(0);
            gt_qpll0_lock(i)        <= gt228_qpll0_lock(0);
            gt_qpll1_lock(i)        <= gt228_qpll1_lock(0);
        end generate ext_gt228clk_en;
        end generate ext_board_gt228clk;
        
        base_board_gtclk_gen2: for i in 10 to 11 generate  --SDI11-SDI12
        bs_gtclk_en:if(gSDI_RX_EN(i) = '1' or gSDI_TX_EN(i) = '1')  generate
            gt_qll0_clk_in(i)       <= gt226_qpll0_clkout(0);
            gt_qll1_clk_in(i)       <= gt226_qpll1_clkout(0);
            gt_qll0_refclk_in(i)    <= gt226_qpll0_refclkout(0);
            gt_qll1_refclk_in(i)    <= gt226_qpll1_refclkout(0);
            gt_qpll0_lock(i)        <= gt226_qpll0_lock(0);
            gt_qpll1_lock(i)        <= gt226_qpll1_lock(0);
        end generate bs_gtclk_en;
        end generate base_board_gtclk_gen2;

        sys_rst <= not(gt227_qpll1_lock(0) and gt227_qpll0_lock(0) and  gt228_qpll1_lock(0) and gt228_qpll0_lock(0));    -- 20220117 MODIFY 
         
        GTHio_inst: entity work.GTHio
        generic map(
            --gREFCLK0_N      : std_logic_vector(3 downto 0) :="1111";
            gSDI_MAX_NUM    => gSDI_MAX_NUM,
            gREFCLK0_N      => "111",      -- 10channels bit0:1,2; bit1:3,4,5,6; bit2:7,8,9,10
            gUSE_CPLL       => gUSE_CPLL,   -- only bit [1:0] could be set as 11b or 00b, all other configurations are forbidden                  
            gRX_CH_EN       => gSDI_RX_EN,
            gRX_CH_DL_EN    => gSDI_RX_DL_EN,
            gTX_CH_EN       => gSDI_TX_EN,
            gTX_INFO_EN     => gSDI_TX_INFO_EN 
        )
        port map(
            iCLK_27M        => clk27m_gtp,
            iSYS_RST        => sys_rst, --pll_init_rst  20220117 MODIFY to sys_rst
            -- GTP IOs
            iQPLL0_CLK      => gt_qll0_clk_in,
            iQPLL1_CLK      => gt_qll1_clk_in,
            iQPLL0_REFCLK   => gt_qll0_refclk_in,
            iQPLL1_REFCLK   => gt_qll1_refclk_in,
            iQPLL0_LOCK     => gt_qpll0_lock,     --from qpll0 lock on COMMON primitives
            iQPLL1_LOCK     => gt_qpll1_lock,
            iGTH_RX_P       => iMGT_RX_P,
            iGTH_RX_N       => iMGT_RX_N,
            oGTH_TX_P       => oMGT_TX_P,
            oGTH_TX_N       => oMGT_TX_N,
            -- port for using CPLL (current design only suitable for RB8 main-board)
            -- only bit [1:0] are useful 
            iGT_SOUTH_REFCLK0=>(others=>gt227refclk0(0)),   -- reference clock input, 148.5MHz
            iGT_SOUTH_REFCLK1=>(others=>gt227refclk1(0)),   -- reference clock input, 148.35MHz
            -- GTH Controls
            iGTH_PDN        => iMGT_PDN,
            iGTH_LOOP_EN    => '0',                     -- force loop back
            --Video Rx
            oRX_VID_CLK     => gth_rx_clk,              -- 148MHz@SD/3G; 74MHz@HD
            oRX_VID_CLK_EN  => gth_rx_clk_en,           -- 27M@SD; '1'@HD/3G
            oRX_VID_DATA    => gth_rx_data,
            oRX_PRES        => rx_pres,                 -- presence
            oRX_SMTEP_STD   => rx_smtep_std,
            oRX_LEVELB_DL   => rx_levelb_dl,
            -- Video Tx
            oTX_VID_CLK     => gth_tx_clk,              -- 148MHz
            oTX_VID_CLK_EN  => gth_tx_clk_en,           -- 27M@SD; 74M@HD; '1'@3G           
            iTX_VID_DATA    => gth_tx_data,
            iTX_VID_STD     => gth_tx_std,
            iTX_VID_VPLD    => iTX_VID_VPLD,
           -- Debug Ports
            iDEBUG_IN       => iDEBUG_IN,
            oDEBUG_OUT      => oDEBUG_OUT
        );    
        
    -------------------------------------------------------------
    --  Rx
    -------------------------------------------------------------
    rx_bus: for i in 0 to gSDI_MAX_NUM-1 generate
    rx_bus_ch: if gSDI_RX_EN(i)='1' generate        
       --oRX_VPLD(i*32+31 downto i*32)   <= func_smpteStd_to_st352payload(rx_status(i).rx_smpte_std); 
       std_sd(i)   <= vidStd_is_rate_SD(rx_smtep_std(i));      
       process(gth_rx_clk(i))
       begin
           if (gth_rx_clk(i)'event and gth_rx_clk(i)='1') then
               if (gth_rx_clk_en(i) = '1') then
                   if (rx_pres(i) = '1') then
                       gth_rx_data_t(i)    <= gth_rx_data(i);
                   else
                       gth_rx_data_t(i)    <= (others=>'0');
                   end if;
               end if;
           end if;
       end process;
       
--        rx_vid_info: entity work.video_info
--        generic map(
--            gSD_BUS_20b => '0'
--        )
--        port map(
--            iCLK            => gth_rx_clk(i),
--            iCLK_EN         => gth_rx_clk_en(i),    -- 27M/74M/148M
--            iVID_IN         => gth_rx_data_t(i),    -- low 10b for SD
--            iALPHA_IN       => (others=>'0'),
--            oVID_OUT        => rx_data(i),
--            oALPHA_OUT      => open,
--            oVID_LNCNT      => open,
--            oVID_YnC        => rx_ync(i),
--            oVID_TRS        => rx_trs(i),
--            oVID_FVH        => rx_fvh(i),
--            oVID_PIC        => rx_pic(i)
--        );
        rx_data(i)      <= gth_rx_data_t(i);
        oRX_CLK(i)      <= gth_rx_clk(i);
        oRX_CLK_EN(i)   <= gth_rx_clk_en(i);
        oRX_PRES(i)     <= rx_pres(i);
        oRX_VID_STD(i)  <= std_conv_3g_to_4k(rx_smtep_std(i));
        oRX_LEVELB_DL(i)<= rx_levelb_dl(i);
        oRX_TRS(i)      <= rx_trs(i);
        oRX_PIC(i)      <= rx_pic(i);
        oRX_YnC(i)      <= rx_ync(i);
        oRX_DATA(i)     <= rx_data(i);
        
    end generate rx_bus_ch;
    end generate rx_bus;
    
    -------------------------------------------------------------
    --  Tx
    -------------------------------------------------------------
    tx_bus: for i in 0 to gSDI_MAX_NUM-1 generate
    tx_bus_ch: if gSDI_TX_EN(i)='1' generate
       
    oTX_CLK(i)      <= gth_tx_clk(i);
    oTX_CLK_EN(i)   <= gth_tx_clk_en(i);
    gth_tx_std(i)   <= std_conv_4k_to_3g(iTX_VID_STD(i));
    process(gth_tx_clk(i))
    begin
       if (gth_tx_clk(i)'event and gth_tx_clk(i)='1') then
           if (gth_tx_clk_en(i)='1') then
               gth_tx_data(i) <= iTX_DATA(i);
           end if;
       end if;
    end process;
       
    end generate tx_bus_ch;
    end generate tx_bus;
         
         
    
end RTL;


