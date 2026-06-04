--*******************************************************************************************************************
--  Description:
--      12G SDI Transceiver for RB8S
--      Only suitable for MGT226
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/24  ZK          First draft
--  1.2     2018/09/18  ZK          Remove unused package file
--  1.3     2019/05/31  ligx        Support level B dual link
--  1.4     2019/06/17  ligx        Set default value of generic gSDI_RX_DL_EN  to 0
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity xcku_sdi_rxtx_12g_top is
generic (
    gSDI_RX_EN          : std_logic_vector(3 downto 0)  := "1111";
    gSDI_RX_DL_EN       : std_logic_vector(3 downto 0)  := "0000";
    gSDI_TX_EN          : std_logic_vector(3 downto 0)  := "1111"    
);
port(    
    iCLK27M             : in    std_logic; 
    iSYS_RST            : in    std_logic; 
    
    -- Reference Clock
    iMGT227_REFCLK0     : in    std_logic;  --must connect to IBUFDS_GTE3 ,source from lmh1983 148m5
    iMGT227_REFCLK1     : in    std_logic;  --must connect to IBUFDS_GTE3 ,source from lmh1983 148m35
    
    -- GTH Ports
    iMGT226_RX_P        : in    std_logic_vector(3 downto 0);  
    iMGT226_RX_N        : in    std_logic_vector(3 downto 0);
    oMGT226_TX_P        : out   std_logic_vector(3 downto 0);
    oMGT226_TX_N        : out   std_logic_vector(3 downto 0);
    
    -- SDI Rx Bus
    oRX_CLK             : out   tD1_x4;         -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    oRX_CLK_EN          : out   tD1_x4;         -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;
    oRX_DATA            : out   tD80_x4;        -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G
    oRX_PRES            : out   tD1_x4;         -- video presence
    oRX_VID_STD         : out   tD9_x4;         -- video standard
    oRX_LEVELB_DL       : out   tD1_x4;         -- '1':level B dual link

    --SDI Tx Bus
    oTX_CLK             : out   tD1_x4;         -- 297M@12G; 148M@SD/3G/6G; 74M@HD
    oTX_CLK_EN          : out   tD1_x4;         -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;
    iTX_DATA            : in    tD80_x4;        -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G
    iTX_VID_STD         : in    tD9_x4;         -- video standard
    iTX_VID_VPLD        : in    tD32_x4;        -- video payload
    
    -- Others Status
    oGT_QPLL_LOCKED     : out   std_logic_vector(2 downto 0);    
    oGTH_STATUS         : out   std_logic_vector(31 downto 0);
    -- Debug Ports
    iDEBUG_IN           : in    std_logic_vector(31 downto 0);
    oDEBUG_OUT          : out   std_logic_vector(31 downto 0)
  );
end xcku_sdi_rxtx_12g_top;

architecture RTL of xcku_sdi_rxtx_12g_top is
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
    
    signal gt227refclk0             : std_logic_vector(0 downto 0);
    signal gt227refclk1             : std_logic_vector(0 downto 0);
    signal  gt226_qpll0_rst         : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_rst         : std_logic_vector(0 downto 0);    
    signal  gt226_qpll0_lock        : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_lock        : std_logic_vector(0 downto 0);
    signal  gt226_qpll0_clkout      : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_clkout      : std_logic_vector(0 downto 0);
    signal  gt226_qpll0_refclkout   : std_logic_vector(0 downto 0);
    signal  gt226_qpll1_refclkout   : std_logic_vector(0 downto 0);
    
    signal  gt_qll0_clk_in          : std_logic_vector(3 downto 0);
    signal  gt_qll0_refclk_in       : std_logic_vector(3 downto 0);
    signal  gt_qpll0_rst            : std_logic_vector(3 downto 0);
    signal  gt_qpll0_lock           : std_logic_vector(3 downto 0);
    signal  gt_qll1_clk_in          : std_logic_vector(3 downto 0);
    signal  gt_qll1_refclk_in       : std_logic_vector(3 downto 0);
    signal  gt_qpll1_rst            : std_logic_vector(3 downto 0);
    signal  gt_qpll1_lock           : std_logic_vector(3 downto 0);
    
begin

    clk27m_gtp  <= iCLK27M;
    sys_rst     <= not(gt226_qpll1_lock(0) and gt226_qpll0_lock(0)); ---
  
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
    
    gt227refclk0(0) <= iMGT227_REFCLK0;
    gt227refclk1(0) <= iMGT227_REFCLK1;
     
    ----------------------------------------------------------
    --BASE BOARD SDI1,SDI2; GTH226 GENERATE
    ----------------------------------------------------------            
    base_common_gen: if (gSDI_RX_EN/="0000" or gSDI_TX_EN/="0000") generate 
               
        gt226_qpll0_rst(0)  <= pll_init_rst;
        gt226_qpll1_rst(0)  <= pll_init_rst;
        oGT_QPLL_LOCKED(0)  <= gt226_qpll1_lock(0) and gt226_qpll0_lock(0);  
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
         
    base_board_gtclk_gen: for i in 0 to 3 generate
        bs_gtclk_en:if(gSDI_RX_EN(i) = '1' or gSDI_TX_EN(i) = '1')  generate
            gt_qll0_clk_in(i)       <= gt226_qpll0_clkout(0);
            gt_qll0_refclk_in(i)    <= gt226_qpll0_refclkout(0);
            gt_qpll0_rst(i)         <= gt226_qpll0_rst(0);
            gt_qpll0_lock(i)        <= gt226_qpll0_lock(0);
            gt_qll1_clk_in(i)       <= gt226_qpll1_clkout(0);
            gt_qll1_refclk_in(i)    <= gt226_qpll1_refclkout(0);
            gt_qpll1_rst(i)         <= gt226_qpll1_rst(0);
            gt_qpll1_lock(i)        <= gt226_qpll1_lock(0);
        end generate bs_gtclk_en;
    end generate base_board_gtclk_gen;
    
    GTHio_12g_inst: entity work.GTHio_12g
    generic map(
        gRX_CH_EN       => gSDI_RX_EN,
        gTX_CH_EN       => gSDI_TX_EN,
        gRX_LEVELB_EN   => gSDI_RX_DL_EN
    )
    port map(
        iCLK_27M        => clk27m_gtp,
        iSYS_RST        => sys_rst,
        -- GTP IOs
        iQPLL0_CLK      => gt_qll0_clk_in,
        iQPLL0_REFCLK   => gt_qll0_refclk_in,
        iQPLL0_RESET    => gt_qpll0_rst,
        iQPLL0_LOCK     => gt_qpll0_lock,
        iQPLL1_CLK      => gt_qll1_clk_in,
        iQPLL1_REFCLK   => gt_qll1_refclk_in,
        iQPLL1_RESET    => gt_qpll1_rst,
        iQPLL1_LOCK     => gt_qpll1_lock,
        iGTH_RX_P       => iMGT226_RX_P,
        iGTH_RX_N       => iMGT226_RX_N,
        oGTH_TX_P       => oMGT226_TX_P,
        oGTH_TX_N       => oMGT226_TX_N,
        iGTH_PDN        => (others=>'0'),
        iGTH_LOOP_EN    => '0', 
                
        -- Video Rx
        oRX_VID_CLK     => oRX_CLK,
        oRX_VID_CLK_EN  => oRX_CLK_EN,
        oRX_VID_DATA    => oRX_DATA,
        oRX_VID_PRES    => oRX_PRES,
        oRX_VID_STD     => oRX_VID_STD,
        oRX_LEVELB_DL   => oRX_LEVELB_DL,
        -- Video Tx
        oTX_VID_CLK     => oTX_CLK,
        oTX_VID_CLK_EN  => oTX_CLK_EN,        
        iTX_VID_DATA    => iTX_DATA,
        iTX_VID_STD     => iTX_VID_STD,
        iTX_VID_VPLD    => iTX_VID_VPLD,
        
        -- Debug Ports
        iDEBUG_IN       => iDEBUG_IN,
        oDEBUG_OUT      => oDEBUG_OUT
    );
    
end RTL;


