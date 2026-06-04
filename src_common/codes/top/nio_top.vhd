-----------------------------------------------------------------------------------------
-- Description
--          the top file
--          NOTE: the description of the product revision is moved to "prod_def_pkg" file
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/09/29  Initial Draft
-- 1.8  ZK      2017/12/19  Modify the oLED assignment
-- 1.9  ZK      2017/12/26  Add vam proc modules
--                          Add ports oSI5338_REF100M_P/N and modify the port iCLK_64_150M_P/N
-- 1.10 ZK      2018/01/03  Associate h2c/c2h reset with ddr64b_init_done
--                          Modify the pcie user interrupt assignment
-- 1.11 ZK      2018/01/10  Add signals for LMH1983 locking
--                          Connect registers of product_type
--                          Add debug codes for hdmi20 signals
-- 1.12 ZK      2018/01/16  Support serial port selection by the jumper
-- 1.13 ZK      2018/01/22  Add module spi_flash_rw
-- 1.14 ZK      2018/01/25  Correct product_type assignment for sub-board
--                          Modify the buffer depth of spi_flash_rw to 11 (2048B)
-- 1.15 ZK      2018/02/01  Add gPROC_OUT_4K_EN in vam_proc_top
-- 1.16 ZK      2018/02/05  Give exp_oHDMI_TX_EN a low reset to fix HDMI Tx unrecognized after cold boot up
-- 1.17 ZK      2018/02/26  Re-organize the card edge LED status
--                          Connect dbg_reg_ctrl2 to GTP debug ports
--                          Update I2C bus connection to support control the EEPROM via HDMI_TOP core
-- 1.18 ZK      2018/03/01  Connect iAUD_CLK49M152 in vam_proc_top
-- 1.19 ZK      2018/03/07  Add the connection for STARTUP primitive for spi flash control
-- 1.20 ZK      2018/03/15  Add primitive STARTUPE3 in this file
--                          Connect pps ports between nio_clock_manager_top and vam_proc_top
-- 1.21 ZK      2018/03/20  Add generic parameters and ports in vam_proc_top
-- 1.22 ZK      2018/03/22  Add Headphone ports and connection
--                          Connect hdmi20_rx_vid_pres
-- 1.23 ZK      2018/03/27  Connect HDMI 1.3 sub board feedback (product_type)
-- 1.24 ZK      2018/04/04  Add HDMI 1.3 related ports and modules
-- 1.25	ligx	2018/04/04  Add I2S/AES output 
--							rename ana_signal to i2s_signal
-- 1.26 ZK      2018/04/12  Connect alarms
-- 1.27 ligx    2018/04/12  Add Audio of Hdmi1.3 and Hdmi2.0
-- 1.28 ZK      2018/04/14  Remove the debug selection for interrupt_assert
-- 1.29 ZK      2018/04/19  Update ports for i2c_config_top
--                          Extend tally ports to 16 bits and support main board type feedback
-- 1.30 ZK      2018/04/27  Correct led_clk_freq_ok
--                          Support slew rate control for SDI out 1 following PCB rev 2
-- 1.31 ZK      2018/05/01  Change oAppRdData_128b and oAppRdData_MCnt_128b to array type
-- 1.32 ligx    2018/05/23  Connected hdmi13_rx_aud_pres and hdmi20_rx_aud_pres
-- 1.33 WYK     2018/05/23  Add the signal flash_cmd_done_clr to clear the flash_cmd_done
-- 1.34 ZK      2018/06/06  Support DDR client for Proc Chan 13/14
--                          Add polarity ports in HDMI_TOP module
-- 1.35 ZK      2018/06/11  Modify the card edge LED(5)(6) definition
--                          Add feedback for sub-board HDMI20_SDI4X and SDI8X
-- 1.36 ZK      2018/06/21  Optimize alarms generation based on proper settings
-- 1.37 ZK      2018/06/27  Add module dual_voip_top for SFP streaming
-- 1.38 ZK      2018/06/29  Add generic parameter gSD_BUS_20b in dual_voip_top 
-- 1.39 ZK      2018/07/02  Add connection for tx_dst_mac_sel
-- 1.40 ZK      2018/07/06  Add gUSE_CPLL in xcku_sdi_rxtx_top
-- 1.41 ZK      2018/07/10  Hold reset for VOIP module until 156.25M clock is stable otherwise the ETH core can't work after cold reboot
-- 1.42 ZK      2018/07/11  Connect the alarms for SFP Loss
-- 1.43 ZK      2018/07/15  Add gADV_PROC_EN in registers_top
-- 1.44 ZK      2018/07/19  Auto config hdmi20_polarity based on sub-board type
-- 1.45 ligx	2018/07/19	Connect mb_watchdog_disable register
--							Connect iLM0397_MODE port with HDMI20_TOP
-- 1.46 ligx    2018/08/02  Add Ports for VAOP
--                          Connect I2C control bus for VAOP
-- 1.47 ZK      2018/08/13  Remove generic parameter gCMPST_EN
-- 1.48 ZK      2018/08/15  Update some connections to be suitable for RB8S
-- 1.49 ZK      2018/08/21  Add port oAUD_LINEOUT_MUTE
--                          Include audio SRC, i2c_adv7391_ctrl,i2c_adv7281_ctrl etc for VAOP board
-- 1.50 ligx    2018/08/31  Connect port_io_ctrl.ana_rx_conv_en and port_io_ctrl.ana_tx_conv_en
-- 1.51 ligx    2018/09/10  Corrected port_io_status.cmpst_rx_fmt_n0p1 generation logic
-- 1.52 ligx    2018/09/17  Connected aes_rx_pres¡¢oVAOP_LTC_AES_OUT_S¡¢oVAOP_LTC_AES_IN_S¡¢oVAOP_HP_LINE_OUT_S
-- 1.53 ZK      2018/09/20  Update ports for vam_proc_top which are used for RB8S
-- 1.54 ZK      2018/10/18  Enable audio Line Out (oAUD_LINEOUT_MUTE assigned to 1)
--                          Connect gUHD2HD_EN
-- 1.55 ligx    2018/11/28  replaced J15 pin name for support Analog audio card
--							Add micphone controller
-- 1.56 ZK      2018/12/14  Add ports oAppActvState and oAppIdleState in ddr_mig_top
--                          Add iScanMode in ddr_mig_top, add gPROC_IN_ALPHA_EN in vam_proc_top
-- 1.57 ZK      2018/12/15  Add connections for global timestamp and rx ltc
--                          Add connection for tsg_rx_force_blk
--                          Change pcie_irq_req to two bits and add ref_interrupt
-- 1.58 ZK      2019/01/14  Add iTIMER_1MS port in i2c_config_top
-- 1.59 ZK      2019/01/31  Support metadata on HDMI 2.0 Rx and Tx
-- 1.60 ligx    2019/02/13  HDMI2.0 rx support RGB Format
-- 1.61 ZK      2019/02/22  Support VOIP auto scan mechanism
--                          Support VOIP status for stream active
-- 1.62 ZK      2019/04/15  Merge updates for IPG project but not used in RB8 
-- 1.63 WYK     2019/09/30  Add the signal encryption check
-- 1.64 WYK     2019/10/06  Add module rtp_timestamp_gen
-- 1.65	WYK   	2019/10/08	Add the signal ipg_flag
-- 1.66 ligx    2019/11/20  Support costumer ANC
-- 1.67 ligx    2019/11/22  Synchronize with SVN 
-- 1.68 xxxx    2020/10/14  Synchronize with lastest SVN :
--                          Support ATC;LTC Latch on genlock;Support frame interrupt
-- 1.69 xxxx    2020/12/12  Fixed hdmi2.0 cannot receive pc display card audio 
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;

library UNISIM;
use UNISIM.vcomponents.all;

library work;
use work.prod_def_pkg.all;  -- differnt package file based on product type
use work.nio_top_pkg.all;
use work.array_data_pkg.all;
use work.ddr_intf_pkg.all;
use work.ddr32_intf_pkg.all;
use work.board_config_cap_pkg.all;
use work.port_io_cap_pkg.all;
use work.vam_proc_pkg.all;
use work.adv_proc_pkg.all;
use work.alarm_debug_cap_pkg.all;
use work.hdmi20_pkg.all;
use work.smpte_4k_pkg.all;
use work.eth_packet_pkg.all;
use work.voip_cap_pkg.all;

entity nio_top is
port( 
    -- 100MHz in   
    iCLK_100MHz         : in    std_logic;
    -- SI5338 REF Clock Out
    oSI5338_REF100M_P   : out   std_logic;
    oSI5338_REF100M_N   : out   std_logic;
    -- LMH1983
    iLMH1983_CLK27M_P   : in    std_logic;
    iLMH1983_CLK27M_N   : in    std_logic;
    iLMH1983_CLK49M152_P: in    std_logic;
    iLMH1983_CLK49M152_N: in    std_logic;
    iLMH1983_CLK148M5_P : in    std_logic;
    iLMH1983_CLK148M5_N : in    std_logic;
    iLMH1983_CLK148M35_P: in    std_logic;
    iLMH1983_CLK148M35_N: in    std_logic;
    oLMH1983_F          : out   std_logic;
    oLMH1983_V          : out   std_logic;
    oLMH1983_H          : out   std_logic;
    -- VCO27M
    iVCO_CLK27M         : in    std_logic;
    oVCO_27M_PU         : out   std_logic;
    oVCO_27M_PD         : out   std_logic;
    -- LMH1981
    iLMH1981_OE         : in    std_logic;
    iLMH1981_VS         : in    std_logic;
    iLMH1981_HS         : in    std_logic;
    
    -- MGTH 226
    iMGTREFCLKP_226     : in    std_logic_vector(1 downto 0);   -- CLK0: 156.25MHz, used as dru clk for HDMI 2.0 Rx; CLK1: 125MHz, used as Ethernet clock
    iMGTREFCLKN_226     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_226        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_226        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_226        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_226        : out   std_logic_vector(3 downto 0);
    -- MGTH 227
    iMGTREFCLKP_227     : in    std_logic_vector(1 downto 0);   -- CLK0: LMH1983 148M5; CLK1: LMH1983 148M35
    iMGTREFCLKN_227     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_227        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_227        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_227        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_227        : out   std_logic_vector(3 downto 0);
    -- MGTH 228
    iMGTREFCLKP_228     : in    std_logic_vector(1 downto 0);   -- CLK0: HDMI Rx TMDS CLK; CLK1: HDMI Tx Ref Clk (SI5324 output)
    iMGTREFCLKN_228     : in    std_logic_vector(1 downto 0);
    iMGTHRXP_228        : in    std_logic_vector(3 downto 0);
    iMGTHRXN_228        : in    std_logic_vector(3 downto 0);
    oMGTHTXP_228        : out   std_logic_vector(3 downto 0);
    oMGTHTXN_228        : out   std_logic_vector(3 downto 0);
           
    -- PCIe
    iPCIe_RSTn          : in    std_logic;
    iPCIe_REFCLK_p      : in    std_logic;
    iPCIe_REFCLK_n      : in    std_logic;
    oPCIe_TX_p          : out   std_logic_vector(7 downto 0);
    oPCIe_TX_n          : out   std_logic_vector(7 downto 0);
    iPCIe_RX_p          : in    std_logic_vector(7 downto 0);
    iPCIe_RX_n          : in    std_logic_vector(7 downto 0);
    -- PCIe Unused Ref Clock
    iMGTREFCLK1P_225    : in    std_logic;                      -- Not Connected
    iMGTREFCLK1N_225    : in    std_logic;                      -- Not Connected
    iMGTREFCLKP_224     : in    std_logic_vector(1 downto 0);   -- Not Connected
    iMGTREFCLKN_224     : in    std_logic_vector(1 downto 0);   -- Not Connected
    
    -- DDR Clock
    iCLK_64_150M_P      : in    std_logic;
    iCLK_64_150M_N      : in    std_logic;
    -- DDR4
    ioDDR4_64_DQ        : inout std_logic_vector(63 downto 0);   
    ioDDR4_64_DQS_T     : inout std_logic_vector(7 downto 0);
    ioDDR4_64_DQS_C     : inout std_logic_vector(7 downto 0);
    ioDDR4_64_DM        : inout std_logic_vector(7 downto 0);
    oDDR4_64_ADDR       : out   std_logic_vector(16 downto 0);
    oDDR4_64_BA         : out   std_logic_vector(1 downto 0);
    oDDR4_64_BG         : out   std_logic_vector(0 downto 0);
    oDDR4_64_RESET_B    : out   std_logic;      
    oDDR4_64_CS_B       : out   std_logic_vector(0 downto 0);
    oDDR4_64_ODT        : out   std_logic_vector(0 downto 0);
    oDDR4_64_CKE        : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_T       : out   std_logic_vector(0 downto 0);
    oDDR4_64_CK_C       : out   std_logic_vector(0 downto 0);
    oDDR4_64_ACT_B      : out   std_logic;               
    iDDR4_64_ALERT_B    : in    std_logic;
    oDDR4_64_TEN        : out   std_logic;
    oDDR4_64_PAR        : out   std_logic;
    
    -- DDR 32b set
    iCLK_32_150M_P      : in    std_logic;
    iCLK_32_150M_N      : in    std_logic;
    
    -- J10 SIL9136 (HDMI 1.3 Tx)
    oHDMI13_TX_VCLK     : out   std_logic;       
    oHDMI13_TX_HS       : out   std_logic;
    oHDMI13_TX_VS       : out   std_logic;
    oHDMI13_TX_DE       : out   std_logic;    
    oHDMI13_TX_B_CB     : out   std_logic_vector(7 downto 0);
    oHDMI13_TX_G_Y      : out   std_logic_vector(7 downto 0);
    oHDMI13_TX_R_CR     : out   std_logic_vector(7 downto 0);
    oHDMI13_TX_I2S_MCLK : out   std_logic;
    oHDMI13_TX_I2S_SCLK : out   std_logic; 
    oHDMI13_TX_I2S_LRCLK: out   std_logic;  
    oHDMI13_TX_I2S_DATA : out   std_logic_vector(3 downto 0);   --0:ch12,1:ch34,2:ch56,3:ch78
    oHDMI13_TX_RSTn     : out   std_logic;    
    iHDMI13_TX_INT      : in    std_logic;
    iHDMI13_TX_HPD      : in    std_logic;
    -- J11  ADV7619 (HDMI 1.3 Rx)
    iHDMI13_RX_VCLK     : in    std_logic;
    iHDMI13_RX_FS       : in    std_logic;
    iHDMI13_RX_VS       : in    std_logic;
    iHDMI13_RX_HS       : in    std_logic;
    iHDMI13_RX_DATA     : in    std_logic_vector(23 downto 0);
    iHDMI13_RX_I2S_MCLK : in    std_logic;
    iHDMI13_RX_I2S_SCLK : in    std_logic;
    iHDMI13_RX_I2S_LRCLK: in    std_logic;
    iHDMI13_RX_I2S_DATA : in    std_logic_vector(3 downto 0);
    iHDMI13_RX_GPIO     : in    std_logic;
    iHDMI13_RX_INT      : in    std_logic;
    oHDMI13_RX_RSTn     : out   std_logic;
    
    -- Audio Headphone Output
    oAUD_HP_MCLK        : out   std_logic;      -- Master Clock, 12.288MHz
    oAUD_HP_BCLK        : out   std_logic;      -- Bit Clock, 3.072MHz
    oAUD_HP_WCLK        : out   std_logic;      -- LR Clock
    oAUD_HP_SDATA       : out   std_logic;      -- Serial Data
    oAUD_HP_RSTn        : out   std_logic;      -- Active Low for Reset
    oAUD_LINEOUT_MUTE   : out   std_logic;      -- mute line out
    -- J14 IOs
    ioJ14_P32           : inout std_logic;      -- TX DDC SDA for HDMI20_SUB
    ioJ14_P33           : inout std_logic;      -- TX DDC SCL for HDMI20_SUB
    ioJ14_P35           : inout std_logic;      -- I2C SDA for HDMI20_SUB and SDI_SUB
    ioJ14_P36           : inout std_logic;      -- I2C SCL for HDMI20_SUB and SDI_SUB
    ioJ14_P38           : inout std_logic;
    ioJ14_P39           : inout std_logic;
    ioJ14_P72           : inout std_logic;      -- RX DDC SDA for HDMI20_SUB
    ioJ14_P73           : inout std_logic;      -- RX DDC SCL for HDMI20_SUB
    ioJ14_P78           : inout std_logic;
    ioJ14_P79           : inout std_logic;    
    oJ14_P29_LVDS_P     : out   std_logic;      -- HDMI Tx TDMS Clock
    oJ14_P30_LVDS_N     : out   std_logic;      -- HDMI Tx TDMS Clock
    oJ14_P69_LVDS_P     : out   std_logic;      -- HDMI Tx SI5324 Ref Clock
    oJ14_P70_LVDS_N     : out   std_logic;      -- HDMI Tx SI5324 Ref Clock
    -- I2C IO
    oI2C_EXP_RSTn       : out   std_logic;      -- I2C Expander reset, active low
    oSCL_I2C_EXP        : out   std_logic;
    ioSDA_I2C_EXP       : inout std_logic; 
    oSCL_IO_EXP         : out   std_logic;
    ioSDA_IO_EXP        : inout std_logic;
    -- Fan
    iFAN_PWM_STATUS     : in    std_logic;      -- FAN_OUT net on pcb layout
    oFAN_PWM_CTRL       : out   std_logic;      -- FAN_IN net on pcb layout
    -- Serial Port Debug
    iSER_RX             : in    std_logic;      -- UART_TX net on pcb layout
    oSER_TX             : out   std_logic;      -- UART_RX net on pcb layout
    -- LEDs   
    oLED                : out   std_logic_vector(9 downto 0);   -- Left-to-right on pcb layout
    -- Jumper
    iJUMPER             : in    std_logic_vector(3 downto 0);   -- Top-to-bottom on pcb layout
    -- Loop Pins
    oLOOP_OUT0          : out   std_logic;      
    iLOOP_IN0           : in    std_logic;      -- positive loop back
    oLOOP_OUT1          : out   std_logic;      
    iLOOP_IN1           : in    std_logic;       -- negitive loop back    
    
    --VAOP/Analog Audio multiplex on J15
    --                                         vaop         / analog audio          / direction
    ioJ15_P1            : inout std_logic;  --ALRCLK        / LRCK_OUT(CS4385)DA    / OUT
    ioJ15_P4            : inout std_logic;  --ABCLK         / MCLK_OUT(CS4385)      / OUT
    ioJ15_P5            : inout std_logic;  --ASDATA_IN1    / SDOUT3(CS5368)AD      / IN
    ioJ15_P7            : inout std_logic;  --ASDATA_IN3    / SDOUT2(CS5368)        / IN
    ioJ15_P8            : inout std_logic;  --ADDATA_IN2    / SDOUT4                / IN
    ioJ15_P9            : inout std_logic;  --DLRCLK        / LRCK_IN(CS5368)       / OUT
    ioJ15_P10           : inout std_logic;  --ASDATA_IN4    / SDOUT1(CS5368)        / OUT
    ioJ15_P12           : inout std_logic;  --DBCLK         / MCLK_IN(CS5368)12.288M/ OUT
    ioJ15_P13           : inout std_logic;  --DSDATA_OUT1   / SCLK_IN(CS5368)       / OUT
    ioJ15_P16           : inout std_logic;  --DSDATA_OUT2   / SDIN1(CS4385)         / OUT
    ioJ15_P17           : inout std_logic;  --DSDATA_OUT3   / SDIN2                 / OUT
    ioJ15_P18           : inout std_logic;  --DSDATA_OUT4   / RST                   / OUT
    ioJ15_P20           : inout std_logic;  --MCLKI         / SDIN3                 / OUT
    ioJ15_P21           : inout std_logic;  --NC
    ioJ15_P24           : inout std_logic;  --RST_N_AUD     / SCLK_OUT(CS4385)      / OUT
    ioJ15_P25           : inout std_logic;  --NC(OEOUT_1981)
    ioJ15_P28           : inout std_logic;  --NC(HSOUT_1981)
    ioJ15_P29           : inout std_logic;  --NC(VSOUT_1981)    
    ioJ15_P36           : inout std_logic;  --AES_OUT5/6_C  / SDI(PGA2505)          / OUT
    ioJ15_P37           : inout std_logic;  --AES_OUT7/8_C  / SDIN4(CS4385)         / OUT
    ioJ15_P40           : inout std_logic;  --AES_OUT1/2_C  / SCLK(PGA2505)         / OUT
    ioJ15_P41           : inout std_logic;  --AES_OUT3/4_C  / /CS2(PGA2505)         / OUT
    ioJ15_P44           : inout std_logic;  --AES_IN7/8_C   / NC                    / IN
    ioJ15_P45           : inout std_logic;  --AES_IN1/2_C   / NC                    / IN
    ioJ15_P47           : inout std_logic;  --ONE_WIRE      / /CS1(PGA2505)         / OUT
    ioJ15_P48           : inout std_logic;  --AES_IN3/4_C   / NC                    / IN
    ioJ15_P49           : inout std_logic;   --AES_IN5/6_C   / NC                    / IN
    
    --J16 only for VAOP pins
    -- Analog video out; ADV7391
	oVAOP_VID_RST_N     : out   std_logic;      --J16.32;active low;reset ADV7281 and ADV7391
    oVAOP_ENC_CLK_OUT   : out   std_logic;      --J16.36;adv7391 pixel clock in, 27M in SD
    oVAOP_ENC_Y_OUT     : out   std_logic_vector(7 downto 0);  --J16;8-Bit Pixel Out Port
    -- Analog video in; ADV7281
    iVAOP_7281_INTRQ_N  : in    std_logic;      --J16.28;Interrupt Request Output. An interrupt occurs when certain signals are detected on the input video.
    iVAOP_DEC_CLK       : in    std_logic;      --J16.29;ADV7281 Line-Locked Output Clock for Output Pixel Data;
    iVAOP_DEC_Y_IN      : in    std_logic_vector(7 downto 0);  --J16;8-Bit Pixel In Port  
    
    -- LTC IN
    iVAOP_LTC_IN        : in    std_logic;      --J16.5
    -- LTC OUT
    oVAOP_LTC_OUT       : out   std_logic;      --J16.1
    -- AES78 / LTC Select
    oVAOP_LTC_AES_OUT_S : out   std_logic;      --J16.8;'0':select AES 7/8 out ; '1':select LTC out
    oVAOP_LTC_AES_IN_S  : out   std_logic;      --J16.9;'0':select AES 7/8 in ; '1':select LTC in   
    --Headphone & Line-out select
    oVAOP_HP_LINE_OUT_S : out   std_logic      --J16.4; select between HP and line-out on VA OP. when '0', select Line; when '1', select HP
);
end nio_top;

architecture Behavioral of nio_top is

    signal manufacture_encpy_en : std_logic;    
    ----------------------------------------------------------------------------------
    -- clock & other IOs
    ----------------------------------------------------------------------------------
    signal sys_clk50m           : std_logic;
    signal sys_reset            : std_logic;
    signal sys_timer_1us        : std_logic;
    signal sys_timer_1ms        : std_logic;
    signal sys_timer_1s         : std_logic;
    signal lmh1983_clk27m       : std_logic;
    signal lmh1983_clk49m152    : std_logic;
    signal lmh1983_clk148m5     : std_logic;
    signal lmh1983_clk148m35    : std_logic;
    signal lmh1983_muxclk_sel   : std_logic_vector(15 downto 0);
    signal lmh1983_muxclk148m   : std_logic_vector(15 downto 0);
    signal vco_clk27m           : std_logic;
    signal clkd_freq_ok         : std_logic_vector(15 downto 0);
    signal clkd_flag            : std_logic_vector(15 downto 0);
    signal sys_startup_done     : std_logic;
    signal vid_pps              : std_logic_vector(1 downto 0);
    signal timestamp_cnt        : std_logic_vector(31 downto 0);
    signal ref_interrupt        : std_logic;
    signal global_ts_pps        : std_logic;
    signal ltc_sync_ref_en      : std_logic;
    signal sys_frm_interrupt    : std_logic_vector(7 downto 0); 
    
    signal led_shift            : std_logic_vector(9 downto 0);
    signal led_status           : std_logic_vector(9 downto 0);
    signal led_clk_freq_ok      : std_logic;
    signal led_pcie_link        : std_logic_vector(1 downto 0);
    signal led_sub_board        : std_logic_vector(1 downto 0);
    signal jumper_level         : std_logic_vector(3 downto 0);
                
    ----------------------------------------------------------------------------------
    -- infrastructure
    ----------------------------------------------------------------------------------
    
    ----------------------------------------------------------------------------------
    -- i2c
    ----------------------------------------------------------------------------------
    signal i2c_rdata            : std_logic_vector(7 downto 0);
    signal i2c_bus_busy         : std_logic;
    signal i2c_init_done        : std_logic;
    
    signal exp_iSFP1_LOS        : std_logic;
    signal exp_iSFP1_MOD_ABSENT : std_logic;
    signal exp_iSFP1_TX_FAULT   : std_logic;
    signal exp_iSFP2_LOS        : std_logic;    
    signal exp_iSFP2_MOD_ABSENT : std_logic; 
    signal exp_iSFP2_TX_FAULT   : std_logic; 
    signal exp_iLMH1983_NO_LOCK : std_logic; 
    signal exp_iLMH1983_NO_REF  : std_logic; 
    signal exp_iCD1_LOS_INTn    : std_logic; 
    signal exp_iCD1_CDR_LOCKn   : std_logic; 
    signal exp_iEQ1_IN_PRESn    : std_logic; 
    signal exp_iEQ2_IN_PRESn    : std_logic; 
    signal exp_oSFP1_TX_DISABLE : std_logic;
    signal exp_oSFP2_TX_DISABLE : std_logic;
    signal exp_oLMH1983_RST     : std_logic;
    signal exp_oCD1_SLEW_SD1_HD0: std_logic;
    signal exp_oCD2_SLEW_SD1_HD0: std_logic;
    
    signal exp_TALLY_IN1_OUT0   : std_logic_vector(15 downto 0);
    signal exp_iTALLY_INPUT     : std_logic_vector(15 downto 0);
    signal exp_oTALLY_OUTPUT    : std_logic_vector(15 downto 0);
    
    signal exp_iHDMI13_PCB_VER  : std_logic_vector(1 downto 0);
    signal exp_iHDMI13_BRD_TYPE : std_logic_vector(2 downto 0); 
    
    signal exp_iSI5324_INT_C1B  : std_logic;     
    signal exp_iSI5324_LOL      : std_logic;
    signal exp_iHDMI_TX_HPD_SRC : std_logic;
    signal exp_iHDMI_RX_SRC_DETn: std_logic;
    signal exp_iHDMI20_PCB_VER  : std_logic_vector(1 downto 0);
    signal exp_iHDMI20_BRD_TYPE : std_logic_vector(2 downto 0);
    signal exp_oSI5324_RST      : std_logic;
    signal exp_oHDMI_RX_I2C_EN  : std_logic;
    signal exp_oHDMI_TX_EN      : std_logic;
    
    signal exp_iLMH0397_LOCKn   : std_logic_vector(7 downto 0);
    signal exp_iSDI_SUB_PCB_VER : std_logic_vector(1 downto 0);
    signal exp_iSDI_SUB_BRD_TYPE: std_logic_vector(2 downto 0);
    
    signal main_board_type      : std_logic_vector(1 downto 0);
    signal main_board_hw_ver    : std_logic_vector(1 downto 0);
    signal sdi_sub_eq0cd1       : std_logic_vector(11 downto 0);
    
    signal sSCL_SDI_SUB         : std_logic;
    signal sSDA_RB8S_SDI        : std_logic;
    
    ----------------------------------------------------------------------------------        
    -- SPI Flash
    ----------------------------------------------------------------------------------
    signal spi_flash_clk        : std_logic;
    signal spi_flash_cs_n       : std_logic;
    signal spi_flash_dts        : std_logic_vector(3 downto 0);
    signal spi_flash_mosi       : std_logic_vector(3 downto 0);
    signal spi_flash_miso       : std_logic_vector(3 downto 0);
                        
    ----------------------------------------------------------------------------------        
    -- PCIe
    ----------------------------------------------------------------------------------
    signal axi_aclk             : std_logic;
    signal axi_aresetn          : std_logic;
    signal pcie_link_up         : std_logic;
    signal pcie_nego_width      : std_logic_vector(3 downto 0);
    signal pcie_curr_speed      : std_logic_vector(2 downto 0);
    signal pcie_irq_req         : std_logic_vector(1 downto 0);
    signal h2c_brdg_rst         : std_logic;
    signal c2h_brdg_rst         : std_logic;
                 
    signal reg_waddr            : std_logic_vector(31 downto 0);
    signal reg_wen              : std_logic;
    signal reg_wen_be           : std_logic_vector(3 downto 0);
    signal reg_wdata            : std_logic_vector(31 downto 0);
    signal reg_ren              : std_logic;
    signal reg_ren_32b          : std_logic;
    signal reg_raddr            : std_logic_vector(31 downto 0);
    signal reg_rdata            : std_logic_vector(31 downto 0);
    
    constant cPROC_CH_EN        : std_logic_vector(15 downto 0):= ((gPROC_IN_CH_EN(15) or gPROC_OUT_CH_EN(15)) & (gPROC_IN_CH_EN(14) or gPROC_OUT_CH_EN(14)) & 
                                                                      (gPROC_IN_CH_EN(13) or gPROC_OUT_CH_EN(13)) & (gPROC_IN_CH_EN(12) or gPROC_OUT_CH_EN(12)) & 
                                                                      (gPROC_IN_CH_EN(11) or gPROC_OUT_CH_EN(11)) & (gPROC_IN_CH_EN(10) or gPROC_OUT_CH_EN(10)) & 
                                                                      (gPROC_IN_CH_EN(9)  or gPROC_OUT_CH_EN(9))  & (gPROC_IN_CH_EN(8)  or gPROC_OUT_CH_EN(8)) & 
                                                                      (gPROC_IN_CH_EN(7)  or gPROC_OUT_CH_EN(7))  & (gPROC_IN_CH_EN(6)  or gPROC_OUT_CH_EN(6)) & 
                                                                      (gPROC_IN_CH_EN(5)  or gPROC_OUT_CH_EN(5))  & (gPROC_IN_CH_EN(4)  or gPROC_OUT_CH_EN(4)) & 
                                                                      (gPROC_IN_CH_EN(3)  or gPROC_OUT_CH_EN(3))  & (gPROC_IN_CH_EN(2)  or gPROC_OUT_CH_EN(2)) & 
                                                                      (gPROC_IN_CH_EN(1)  or gPROC_OUT_CH_EN(1))  & (gPROC_IN_CH_EN(0)  or gPROC_OUT_CH_EN(0)));
    ----------------------------------------------------------------------------------
    --MIG Signals
    ----------------------------------------------------------------------------------
    signal app_clk              : std_logic;
    signal app_client_wr_req    : tARBITER_CMD;
    signal app_client_wr_ack    : tARBITER_CMD;
    signal app_client_wr_addr   : tARBITER_ADDR;
    signal app_client_wr_data   : tARBITER_DATA;
    signal app_client_rd_req    : tARBITER_CMD;
    signal app_client_rd_ack    : tARBITER_CMD;
    signal app_client_rd_addr   : tARBITER_ADDR; 
    signal app_client_rd_dvalid : tARBITER_CMD;
    signal app_client_rd_data   : tARBITER_DATA;
    signal app_rd_dvalid_128b   : tARBITER_CMD;   
    signal app_rd_data_128b     : tARBITER_DATA_128b;
    signal app_rd_data_mcnt_128b: tARBITER_DATA_MCNT;
    
    ----------------------------------------------------------------------------------
    --MIG Signals for DDR32
    ----------------------------------------------------------------------------------
    signal app_clk_32             : std_logic;
    signal app_client_wr_req32    : tARBITER32_CMD;
    signal app_client_wr_ack32    : tARBITER32_CMD;
    signal app_client_wr_addr32   : tARBITER32_ADDR;
    signal app_client_wr_data32   : tARBITER32_DATA;
    signal app_client_rd_req32    : tARBITER32_CMD;
    signal app_client_rd_ack32    : tARBITER32_CMD;
    signal app_client_rd_addr32   : tARBITER32_ADDR; 
    signal app_client_rd_dvalid32 : tARBITER32_CMD;
    signal app_client_rd_data32   : tARBITER32_DATA;
    
    signal ddr_mig_rst          : std_logic;
    signal ddr64b_refclk_ok     : std_logic;
    signal ddr64b_refclk_150m   : std_logic;
    signal ddr64b_clk50m        : std_logic;
    signal ddr64b_clk100m       : std_logic;
    signal ddr64b_clk150m       : std_logic;
    signal ddr64b_clk300m       : std_logic;
    signal ddr64b_init_done     : std_logic;
    
    signal ddr32b_refclk_150m   : std_logic;
    
    ----------------------------------------------------------------------------------
    -- AXI Lite Register
    ----------------------------------------------------------------------------------    
    signal board_cfg_ctrl       : tBOARD_CFG_CTRL;
    signal board_cfg_status     : tBOARD_CFG_STATUS;
    signal port_io_ctrl         : tPORT_IO_CTRL;
    signal port_io_status       : tPORT_IO_STATUS;
    signal proc_in_ctrl_x16     : tPROC_IN_CTRL_x16;
    signal proc_in_status_x16   : tPROC_IN_STATUS_x16;
    signal proc_out_ctrl_x16    : tPROC_OUT_CTRL_x16;
    signal proc_out_status_x16  : tPROC_OUT_STATUS_x16;
    signal proc_buff_ctrl_x16   : tPROC_BUFF_CTRL_x16;
    signal proc_buff_status_x16 : tPROC_BUFF_STATUS_x16;
    signal adv_proc_ctrl        : tADV_PROC_CTRL;
    signal adv_proc_status      : tADV_PROC_STATUS;
    signal sfp1_voip_ctrl       : tVOIP_CTRL;
    signal sfp1_voip_status     : tVOIP_STATUS;
    signal sfp2_voip_ctrl       : tVOIP_CTRL;
    signal sfp2_voip_status     : tVOIP_STATUS;
    signal alarm_debug_ctrl     : tALARM_DEBUG_CTRL;
    signal alarm_debug_status   : tALARM_DEBUG_STATUS;
    signal reg_dbg_ser_tx       : std_logic;
        
    ----------------------------------------------------------------------------------
    -- VAM Proc Center
    ----------------------------------------------------------------------------------        
    signal vid_proc_clk150m     : std_logic;
    signal vid_ce_clk150m       : std_logic_vector(7 downto 0);
    signal tsg_rx_clk           : std_logic;
    signal tsg_rx_std           : std_logic_vector(8 downto 0);
    signal tsg_rx_type          : std_logic_vector(3 downto 0);
    signal tsg_rx_force_blk     : std_logic;
    
    signal proc_in_fvh          : tD3_x16;
    signal proc_in_pres         : tD1_x16;
    signal proc_in_std          : tD9_x16;
    
    signal i2s_mclk_24m576      : std_logic;
    signal aes_out              : tD1_x8;
    signal i2s_mclk             : tD1_x16;
    signal i2s_bclk             : tD1_x16;
    signal i2s_lrclk            : tD1_x16;
    signal i2s_sdata            : tD1_x16;

    signal aes_rx_in            : tD1_x8;
    signal aes_rx_pres          : std_logic_vector(7 downto 0);
    signal ana_rx_i2s_bclk      : std_logic;
    signal ana_rx_i2s_lrclk     : std_logic;
    signal ana_rx_i2s_data      : tD1_x8;
                
    signal app_wr_req_vamproc       : tD1_x16;
    signal app_wr_ack_vamproc       : tD1_x16;
    signal app_wr_addr_vamproc      : tD28_x16;
    signal app_wr_data_vamproc      : tD512_x16;
    signal app_rd_req_vamproc       : tD1_x16;
    signal app_rd_ack_vamproc       : tD1_x16;
    signal app_rd_addr_vamproc      : tD28_x16;
    signal app_rd_valid_128b_vamproc: tD1_x16;
    signal app_rd_data_128b_vamproc : tD128_x16;
    signal app_rd_mcnt_128b_vamproc : tD2_x16; 
        
    ----------------------------------------------------------------------------------
    -- MGT Buffer IO
    ---------------------------------------------------------------------------------- 
    signal mgtrefclko_224       : std_logic_vector(1 downto 0);
    signal mgtrefclko_225       : std_logic_vector(1 downto 0);
    signal mgtrefclko_226       : std_logic_vector(1 downto 0);
    signal mgtrefclko_227       : std_logic_vector(1 downto 0);
    signal mgtrefclko_228       : std_logic_vector(1 downto 0);
    
    ----------------------------------------------------------------------------------
    -- SDI Cores
    ---------------------------------------------------------------------------------- 
    signal sdi_refclk148m5      : std_logic;
    signal sdi_refclk148m35     : std_logic;
    signal sdi_rx_p             : std_logic_vector(11 downto 0);
    signal sdi_rx_n             : std_logic_vector(11 downto 0);
    signal sdi_tx_p             : std_logic_vector(11 downto 0);
    signal sdi_tx_n             : std_logic_vector(11 downto 0);  
    signal mgt_power_down       : std_logic_vector(11 downto 0);      
  
    signal sdi_rx_clk           : tD1_x12;
    signal sdi_rx_clk_en        : tD1_x12;
    signal sdi_rx_data          : tD20_x12;
    signal sdi_rx_pres          : tD1_x12;
    signal sdi_rx_vid_std       : tD9_x12;
    signal sdi_rx_vpld          : tD32_x12;
    signal sdi_rx_y0c1          : tD2_x12; 
    signal sdi_rx_trs           : tD1_x12;
    signal sdi_rx_fvh           : tD3_x12;
    signal sdi_rx_pic           : tD1_x12;
    
    signal sdi_tx_clk           : tD1_x12;
    signal sdi_tx_clk_en        : tD1_x12;
    signal sdi_tx_vid_std       : tD9_x12;
    signal sdi_tx_data          : tD20_x12;
    signal sdi_tx_vpld          : tD32_x12;
                
    signal gt_qpll_locked       : std_logic_vector(2 downto 0);
    signal gth_status           : std_logic_vector(31 downto 0);
    
    signal sdi12g_rx_p          : std_logic_vector(3 downto 0);
    signal sdi12g_rx_n          : std_logic_vector(3 downto 0);
    signal sdi12g_rx_clk        : tD1_x4;
    signal sdi12g_rx_clk_en     : tD1_x4;
    signal sdi12g_rx_data       : tD80_x4;
    signal sdi12g_rx_pres       : tD1_x4;
    signal sdi12g_rx_vid_std    : tD9_x4;
    
    signal sdi12g_tx_p          : std_logic_vector(3 downto 0);
    signal sdi12g_tx_n          : std_logic_vector(3 downto 0);
    signal sdi12g_tx_mode       : tD1_x4;
    signal sdi12g_tx_clk        : tD1_x4;
    signal sdi12g_tx_clk_en     : tD1_x4;
    signal sdi12g_tx_vid_std    : tD9_x4;
    signal sdi12g_tx_data       : tD80_x4;
    signal sdi12g_tx_vpld       : tD32_x4;
    
    ----------------------------------------------------------------------------------
    -- HI3531 Interface
    ----------------------------------------------------------------------------------
    signal hi3531_vi_clk        : tD1_x4;
    signal hi3531_vi_ce         : tD1_x4;
    signal hi3531_vi_data       : tD20_x4;
    signal hi3531_vi_std        : tD9_x4;
    signal hi3531_vi_mode       : tD2_x4;
    signal hi3531_vo_clk        : std_logic;
    signal hi3531_vo_data       : std_logic_vector(19 downto 0);
    signal hi3531_vo_pres       : std_logic;
    signal hi3531_vo_std        : std_logic_vector(8 downto 0);
    signal hi3531_ai_sdata      : std_logic_vector(7 downto 0);
    
    ----------------------------------------------------------------------------------
    -- HDMI 1.3 Rx and Tx
    ----------------------------------------------------------------------------------
    signal hdmi13_rx_clk        : std_logic;
    signal hdmi13_rx_ce         : std_logic;
    signal hdmi13_rx_data       : std_logic_vector(19 downto 0);
    signal hdmi13_rx_fvh        : std_logic_vector(2 downto 0);
    signal hdmi13_rx_std        : std_logic_vector(8 downto 0);
    signal hdmi13_rx_pres       : std_logic;
        
    signal hdmi13_tx_clk        : std_logic;
    signal hdmi13_tx_ce         : std_logic;
    signal hdmi13_tx_data       : std_logic_vector(19 downto 0);
    signal hdmi13_tx_std        : std_logic_vector(8 downto 0);
    
    signal ipg_flag             : std_logic;
    signal hdmi13_rx_aud_valid  : std_logic;
    signal hdmi13_rx_aud_chan   : std_logic_vector(3 downto 0);
    signal hdmi13_rx_aud_data   : std_logic_vector(27 downto 0);
    signal hdmi13_rx_aud_pres   : std_logic_vector(3 downto 0);
            
    ----------------------------------------------------------------------------------
    -- HDMI 2.0 Rx and Tx
    ----------------------------------------------------------------------------------
    signal sTX_TMDS_CLK_P       : std_logic;
    signal sTX_TMDS_CLK_N       : std_logic;
    
    signal hdmi20_src_sel       : std_logic_vector(3 downto 0);
    signal hdmi20_polarity      : std_logic_vector(2 downto 0);
    signal hdmi20_sys_rst       : std_logic;
    signal hdmi20_mc_version    : std_logic_vector(31 downto 0);
    signal hdmi20_ctrl          : tHDMI20_ctrl;
    
    signal hdmi20_tx_vid_ce     : std_logic;
    signal hdmi20_tx_vid_data   : std_logic_vector(95 downto 0);
    signal hdmi20_tx_vid_fvh    : std_logic_vector(2 downto 0);
    signal hdmi20_tx_vid_std    : std_logic_vector(8 downto 0);
    signal hdmi20_tx_aud_valid  : std_logic;
    signal hdmi20_tx_aud_chan   : std_logic_vector(3 downto 0);
    signal hdmi20_tx_aud_data   : std_logic_vector(27 downto 0);
    signal hdmi20_tx_vid_data_Y : std_logic_vector(9 downto 0);
    signal hdmi20_tx_vid_data_C : std_logic_vector(9 downto 0);
    
    signal hdmi20_rx_vid_ce     : std_logic;
    signal hdmi20_rx_vid_data   : std_logic_vector(95 downto 0);
    signal hdmi20_rx_vid_fvh    : std_logic_vector(2 downto 0);
    signal hdmi20_rx_vid_sof    : std_logic;
    signal hdmi20_rx_vid_eof    : std_logic;
    signal hdmi20_rx_vid_sol    : std_logic;
    signal hdmi20_rx_vid_eol    : std_logic;
    signal hdmi20_rx_vid_pres   : std_logic;
    signal hdmi20_rx_vid_std    : std_logic_vector(8 downto 0);
    signal hdmi20_rx_color_info : std_logic_vector(3 downto 0);
    signal hdmi20_rx_vid_4k     : std_logic;
    signal hdmi20_rx_aud_valid  : std_logic;
    signal hdmi20_rx_aud_chan   : std_logic_vector(3 downto 0);
    signal hdmi20_rx_aud_data   : std_logic_vector(27 downto 0);
    signal hdmi20_rx_aud_pres   : std_logic_vector(3 downto 0);
                      
    signal hdmi20_tx_tmds_clk   : std_logic;
    signal hdmi20_tx_hpd        : std_logic;
    signal hdmi20_tx_cec        : std_logic;
    signal hdmi20_rx_tmds_clk   : std_logic;         
    signal hdmi20_rx_hpd        : std_logic;
    signal hdmi20_rx_cec        : std_logic;
    signal hdmi20_dbg_ser_tx    : std_logic;
    
    signal hdmi20_i2c_bus_ctrl  : std_logic_vector(31 downto 0);
    signal hdmi20_i2c_bus_rdata : std_logic_vector(7 downto 0);
    signal hdmi20_i2c_bus_busy  : std_logic;

    ----------------------------------------------------------------------------------
    -- SFP (VOIP)
    ----------------------------------------------------------------------------------
    signal voip_rst_cnt         : std_logic_vector(2 downto 0);
    signal voip_sys_rst         : std_logic;
    signal voip_dbg_ser_tx      : std_logic;
    signal voip_mc_version      : std_logic_vector(31 downto 0);
    
    signal rtp_ts_clk_vid       : std_logic;
    signal rtp_ts_value_vid_2022: std_logic_vector(31 downto 0);
    signal rtp_ts_value_vid_2110: std_logic_vector(31 downto 0);
    signal rtp_ts_value_vid     : std_logic_vector(31 downto 0);
    signal rtp_ts_clk_aud       : std_logic;
    signal rtp_ts_value_aud     : std_logic_vector(31 downto 0);    
    
    signal sfp1_rx_pkt_num_clr  : std_logic;
    signal sfp1_rx_pkt_num      : std_logic_vector(31 downto 0);
    signal sfp1_rx_bandwidth    : std_logic_vector(13 downto 0);
    signal sfp1_rx_active       : std_logic;
    signal sfp1_tx_bandwidth    : std_logic_vector(13 downto 0);
    signal sfp1_tx_active       : std_logic;
    signal sfp1_rx_vid_strm_mask: tD16_x8;
    signal sfp1_rx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp1_rx_clk_en       : tD1_x8;
    signal sfp1_rx_data         : tD20_x8;
    signal sfp1_rx_pres         : tD1_x8;     
    signal sfp1_rx_vid_std      : tD9_x8;
    signal sfp1_rx_rtp_seq_num  : tD16_x8;
    signal sfp1_rx_rtp_seq_num_err:tD8_x8;
    signal sfp1_rx_rtp_timestamp: tD32_x8;
    signal sfp1_rx_vid_pkt_num_clr:tD1_x8;
    signal sfp1_rx_vid_pkt_num  : tD16_x8;
    signal sfp1_rx_vid_hbrmp_hd : tHBRMP_HEADER_x8;
    signal sfp1_tx_rtp_ts_clk   : std_logic;
    signal sfp1_tx_rtp_timestamp: std_logic_vector(31 downto 0);
    signal sfp1_tx_dst_mac_sel  : tD1_x8;
    signal sfp1_tx_vid_strm_en  : tD1_x8;
    signal sfp1_tx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp1_tx_src          : tD5_x8;
    signal sfp1_tx_clk          : tD1_x8;
    signal sfp1_tx_clk_en       : tD1_x8;
    signal sfp1_tx_data         : tD20_x8;
    signal sfp1_tx_vid_std      : tD9_x8; 

    signal sfp2_rx_pkt_num_clr  : std_logic;
    signal sfp2_rx_pkt_num      : std_logic_vector(31 downto 0);
    signal sfp2_rx_bandwidth    : std_logic_vector(13 downto 0);
    signal sfp2_rx_active       : std_logic;
    signal sfp2_tx_bandwidth    : std_logic_vector(13 downto 0);
    signal sfp2_tx_active       : std_logic;
    signal sfp2_rx_vid_strm_mask: tD16_x8;
    signal sfp2_rx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp2_rx_clk_en       : tD1_x8;
    signal sfp2_rx_data         : tD20_x8;
    signal sfp2_rx_pres         : tD1_x8;     
    signal sfp2_rx_vid_std      : tD9_x8;
    signal sfp2_rx_rtp_seq_num  : tD16_x8;
    signal sfp2_rx_rtp_seq_num_err:tD8_x8;
    signal sfp2_rx_rtp_timestamp: tD32_x8;
    signal sfp2_rx_vid_pkt_num_clr:tD1_x8;
    signal sfp2_rx_vid_pkt_num  : tD16_x8;
    signal sfp2_rx_vid_hbrmp_hd : tHBRMP_HEADER_x8;
    signal sfp2_tx_rtp_ts_clk   : std_logic;
    signal sfp2_tx_rtp_timestamp: std_logic_vector(31 downto 0);
    signal sfp2_tx_dst_mac_sel  : tD1_x8;
    signal sfp2_tx_vid_strm_en  : tD1_x8;
    signal sfp2_tx_vid_eth_cfg  : tETH_PACKET_x8;
    signal sfp2_tx_src          : tD5_x8;
    signal sfp2_tx_clk          : tD1_x8;
    signal sfp2_tx_clk_en       : tD1_x8;
    signal sfp2_tx_data         : tD20_x8;
    signal sfp2_tx_vid_std      : tD9_x8;
    
    ----------------------------------------------------------------------------------
    -- CMPST RX/TX
    ----------------------------------------------------------------------------------
    signal cmpst_tx_clk         : std_logic;
    signal cmpst_tx_data        : std_logic_vector(9 downto 0);
    signal cmpst_tx_fvh         : std_logic_vector(2 downto 0);
    signal cmpst_tx_std         : std_logic_vector(8 downto 0);
    
    signal cmpst_rx_clk         : std_logic;
    signal cmpst_rx_data        : std_logic_vector(9 downto 0);
    signal cmpst_rx_pres        : std_logic;
    signal cmpst_rx_std         : std_logic_vector(8 downto 0);
    signal cmpst_rx_fvh         : std_logic_vector(2 downto 0);
    
    --Analog Audio 
    signal pga2505_sck          : std_logic;
    signal pga2505_cs1          : std_logic;
    signal pga2505_cs2          : std_logic;   
    signal pga2505_da           : std_logic;           
    -------------------------------------------------------
    -- Debug Only
    -------------------------------------------------------
    attribute mark_debug        : string;
    
--    attribute mark_debug of app_addr                : signal is "true";
--    attribute mark_debug of app_cmd                 : signal is "true";
--    attribute mark_debug of app_en                  : signal is "true";
--    attribute mark_debug of app_rdy                 : signal is "true";
--    attribute mark_debug of app_wdf_data            : signal is "true";
--    attribute mark_debug of app_wdf_end             : signal is "true";
--    attribute mark_debug of app_wdf_wren            : signal is "true";
--    attribute mark_debug of app_wdf_rdy             : signal is "true";
--    attribute mark_debug of app_rd_data             : signal is "true";
--    attribute mark_debug of app_rd_data_end         : signal is "true";
--    attribute mark_debug of app_rd_data_valid       : signal is "true";
            
--    attribute mark_debug of app_client_wr_req       : signal is "true";
--    attribute mark_debug of app_client_wr_ack       : signal is "true";
--    attribute mark_debug of app_client_rd_req       : signal is "true";
--    attribute mark_debug of app_client_rd_ack       : signal is "true";
--    attribute mark_debug of app_client_rd_dvalid    : signal is "true";

--    attribute mark_debug of hdmi20_tx_vid_ce        : signal is "true";
--    attribute mark_debug of hdmi20_tx_vid_data      : signal is "true";
--    attribute mark_debug of hdmi20_tx_vid_data_Y    : signal is "true";
--    attribute mark_debug of hdmi20_tx_vid_data_C    : signal is "true";
--    attribute mark_debug of hdmi20_tx_vid_fvh       : signal is "true";
--    attribute mark_debug of hdmi20_tx_vid_std       : signal is "true";

--    attribute mark_debug of sdi_tx_ce1              : signal is "true";
--    attribute mark_debug of sdi_tx_std1             : signal is "true";
--    attribute mark_debug of sdi_tx_dataY1           : signal is "true";
--    attribute mark_debug of sdi_tx_dataC1           : signal is "true";
--    attribute mark_debug of timer_1ms_up            : signal is "true";
--    attribute mark_debug of sdi_tx_clk_cnt          : signal is "true";
      
begin
            
    ----------------------------------------------------------------------------------
    -- LEDs & Debugs & Other IOs
    ----------------------------------------------------------------------------------
    -- Jumper: short=Low; unconnect=High
    jumper_level    <= iJUMPER;
    
    -- LED: '1'=On, '0'=Off
    oLED            <=  led_status;
    led_clk_freq_ok <= clkd_freq_ok(0) and clkd_freq_ok(1) and clkd_freq_ok(2) and 
                       clkd_freq_ok(4) and clkd_freq_ok(5) and clkd_freq_ok(6) and clkd_freq_ok(7) and 
                       clkd_freq_ok(8) and clkd_freq_ok(9) and 
                       clkd_freq_ok(12) and clkd_freq_ok(13);
    led_pcie_link   <= "11" when (pcie_link_up='1' and board_cfg_status.pcie_curr_speed="100") else -- 8.0GT/s
                       "10" when (pcie_link_up='1' and board_cfg_status.pcie_curr_speed="010") else -- 5.0GT/s
                       "01" when (pcie_link_up='1' and board_cfg_status.pcie_curr_speed="001") else -- 2.5GT/s
                       "00";
    led_sub_board(0)<= '1' when board_cfg_status.product_type(11 downto 8)/="0000" else '0';    -- left sub-board available
    led_sub_board(1)<= '1' when board_cfg_status.product_type(15 downto 12)/="0000" else '0';   -- right sub-board available
                       
    led_status(0)   <= clkd_flag(0);        -- System Clock 50MHz, 1s flashing
    led_status(1)   <= led_clk_freq_ok;     -- All the clocks are fine
    led_status(2)   <= ddr64b_init_done;    -- DDR initial done
    led_status(3)   <= led_pcie_link(0);    -- PCIe link speed
    led_status(4)   <= led_pcie_link(1);
    led_status(5)   <= led_sub_board(0);    -- left sub-board available
    led_status(6)   <= led_sub_board(1);    -- right sub-board available
    led_status(7)   <= '0';
    led_status(8)   <= global_ts_pps;                                                   -- sfp1_rx_active;
    led_status(9)   <= '1' when (main_board_type="01" and voip_sys_rst='0') else '0';   -- sfp1_tx_active;  

    -- loop back IOs
    oLOOP_OUT0      <= '0';
    oLOOP_OUT1      <= '0';
    
    -- Virtual IOs
    exp_oLMH1983_RST        <= '0';
    exp_oCD1_SLEW_SD1_HD0   <= vidStd_is_rate_SD(sdi_tx_vid_std(0));
    exp_oCD2_SLEW_SD1_HD0   <= vidStd_is_rate_SD(sdi_tx_vid_std(1));  
    
	-- VAOP video reset	
	oVAOP_VID_RST_N         <= not sys_reset;
    -- Serial Port            
    oSER_TX         <= hdmi20_dbg_ser_tx when (gHDMI20_EN='1' and jumper_level(0)='1') else
                       voip_dbg_ser_tx   when (main_board_type="01" and jumper_level(0)='1') else
                       reg_dbg_ser_tx;
                                                            
    ----------------------------------------------------------------------------------
    -- Clock Manager
    ----------------------------------------------------------------------------------    
    clock_manager_inst: entity work.nio_clock_manager_top
    generic map(
        gRB8S_BASE_BRD      => '0',
        gLMH1983_MUXCLK_EN  => x"0003"
        )
    port map(
        ------------------------------------------
        -- System Clock, Reset and Timer
        ------------------------------------------
        iSYS_CLK100M        => iCLK_100MHz,          -- AF10
        oSYS_CLK50M         => sys_clk50m,
        oSI5338_REF100M_P   => oSI5338_REF100M_P,
        oSI5338_REF100M_N   => oSI5338_REF100M_N,
        oSYS_RESET          => sys_reset,
        oSYS_TIMER_1US      => sys_timer_1us,
        oSYS_TIMER_1MS      => sys_timer_1ms,
        oSYS_TIMER_1S       => sys_timer_1s,
        
        ------------------------------------------
        -- LMH1983
        ------------------------------------------
        -- Clock Ports
        iLMH1983_CLK27M_P   => iLMH1983_CLK27M_P,
        iLMH1983_CLK27M_N   => iLMH1983_CLK27M_N,
        iLMH1983_CLK49M152_P=> iLMH1983_CLK49M152_P,
        iLMH1983_CLK49M152_N=> iLMH1983_CLK49M152_N,
        iLMH1983_CLK148M5_P => iLMH1983_CLK148M5_P,
        iLMH1983_CLK148M5_N => iLMH1983_CLK148M5_N,
        iLMH1983_CLK148M35_P=> iLMH1983_CLK148M35_P,
        iLMH1983_CLK148M35_N=> iLMH1983_CLK148M35_N,
        -- Buffered Clocks
        oLMH1983_CLK27M     => lmh1983_clk27m,
        oLMH1983_CLK49M152  => lmh1983_clk49m152,
        oLMH1983_CLK148M5   => lmh1983_clk148m5,
        oLMH1983_CLK148M35  => lmh1983_clk148m35,
        -- Multiplexed Clocks between 148M5 and 148M35
        iLMH1983_MUXCLK_SEL => lmh1983_muxclk_sel,      -- '0': select 148M35; '1': select 148M5
        oLMH1983_MUXCLK148M => lmh1983_muxclk148m,
        -- Lock Driving
        oLMH1983_F          => oLMH1983_F,
        oLMH1983_V          => oLMH1983_V,
        oLMH1983_H          => oLMH1983_H,
        iLMH1983_LOCKED     => (not exp_iLMH1983_NO_LOCK),
        
        ------------------------------------------
        -- System Refernce Locking (LMH1983 Locking)
        ------------------------------------------
        iSYS_REF_SRC        => board_cfg_ctrl.sys_ref_source,
        oSYS_REF_STATUS     => board_cfg_status.sys_ref_status, -- "00": not present; "01": present but not locked; "11": present and locked  
        iPROC_IN_FVH        => proc_in_fvh,
        iPROC_IN_PRES       => proc_in_pres,
        iPROC_IN_STD        => proc_in_std,
        -- PPS Out
        oPPS_OUT            => vid_pps,             -- b0 for integer rate; b1 for fractional rate
        oTS_PPS_OUT         => global_ts_pps,       -- global timestamp pps
        --SYSTEM FRAME INTERRUPT
        iSYS_INTR_EN        => board_cfg_ctrl.interrupt_enable(31 downto 24),
        oSYS_INTR_OUT       => sys_frm_interrupt, 
        ------------------------------------------
        -- VCO27M
        ------------------------------------------
        iVCO_CLK27M         => iVCO_CLK27M,
        oVCO_CLK27M         => vco_clk27m,
        oVCO_27M_PU         => oVCO_27M_PU,
        oVCO_27M_PD         => oVCO_27M_PD,
    
        ------------------------------------------
        -- DDR Clock
        ------------------------------------------
        iCLK_64_150M_P      => iCLK_64_150M_P,
        iCLK_64_150M_N      => iCLK_64_150M_N,
        oDDR1_REFCLK_OK     => ddr64b_refclk_ok,        -- indicate the 300MHz clock are ready
        oDDR1_REFCLK_150M   => ddr64b_refclk_150m,      -- 300MHz reference clock for DDR core
        iDDR1_INIT_DONE     => ddr64b_init_done,
        iDDR1_CLK150M       => ddr64b_clk150m,
        iDDR1_APPCLK        => app_clk,
        oVID_CE_CLK150M     => vid_ce_clk150m,           -- all the video clock enables are running under iDDR1_CLK150M
        
        ------------------------------------------
        -- DDR Clock (32b set)
        ------------------------------------------    
        iCLK_32_150M_P      => iCLK_32_150M_P,
        iCLK_32_150M_N      => iCLK_32_150M_N,
        oDDR2_REFCLK_150M   => ddr32b_refclk_150m,      -- 150MHz reference clock for DDR core
    
        ------------------------------------------
        -- PCIe AXI Clock
        ------------------------------------------
        iPCIe_AXI_CLK       => axi_aclk,

        ------------------------------------------
        -- HDMI 1.3 Tx Clock
        ------------------------------------------    
        iHDMI13_TX_STD      => hdmi13_tx_std,
        oHDMI13_TX_CLK      => hdmi13_tx_clk,           -- 148.5MHz or 138.35MHz 
        oHDMI13_TX_CE       => hdmi13_tx_ce,            -- 148M/74M/27M
            
        ------------------------------------------
        -- LMH1981
        ------------------------------------------
        iLMH1981_OE         => iLMH1981_OE,
        iLMH1981_VS         => iLMH1981_VS,
        iLMH1981_HS         => iLMH1981_HS,
        oGL_PRES            => board_cfg_status.gl_pres,
        oGL_STD             => board_cfg_status.gl_std,
        
        ------------------------------------------
        -- LTC IN in 27m clock domain
        ------------------------------------------
        iLTC_VALID          => port_io_status.ltc_rx_valid,
        iLTC_PRES           => port_io_status.ltc_rx_pres,
        iLTC_DATA           => port_io_status.ltc_rx_data,
        
        ------------------------------------------
        -- Global Timestamp
        ------------------------------------------
        iGBL_TS_LOAD        => board_cfg_ctrl.global_TS_load,
        iGLB_TS_SET_VALUE   => board_cfg_ctrl.global_TS_value_set,
        oGLB_TIMESTAMP      => board_cfg_status.global_TS_value_fb,
        oREF_INT_OUT        => ref_interrupt,      --synchronize interrupt out
        
        ------------------------------------------
        -- Force Black for test synchroniztion
        ------------------------------------------
        iTSG_FORCE_BLK_EN   => port_io_ctrl.tsg_rx_force_blk_en,
        oTSG_FORCE_BLK      => tsg_rx_force_blk,
        
        ------------------------------------------
        -- Flags
        ------------------------------------------
        oCLK_FREQ_OK        => clkd_freq_ok,
        oCLK_FLAGS          => clkd_flag,
        oLED_SHIFT          => led_shift
    );
    sys_startup_done    <= (not sys_reset) and ddr64b_refclk_ok;    -- the ddr clock are initiated
    
    ----------------------------------------------------------------------------------
    -- Board infrastructure
    ----------------------------------------------------------------------------------    
    infrastructure_inst: entity work.nio_infrastructure_top
    port map(
        iSYS_RESET          => sys_reset,
        iSYS_CLK50M         => sys_clk50m,
        iSYS_TIMER_1US      => sys_timer_1us,
        iSYS_TIMER_1MS      => sys_timer_1ms,
        iSYS_TIMER_1S       => sys_timer_1s,
        -- Temperature
        oTEMP_ADC_CODE      => board_cfg_status.temp_adc_code,
        oTEMP_STATUS        => board_cfg_status.temp_status,
        -- Fan
        iFAN_RUN_MODE       => board_cfg_ctrl.fan_run_mode,     -- "00": auto; "01": disabled; "10": slow; "11": fast
        oFAN_RPM_STATUS     => board_cfg_status.fan_rpm_status, -- fan rpm status (rpm = 60*1000/reg/2)
        iFAN_PWM_STATUS     => iFAN_PWM_STATUS,                 -- fan speed status from fan pin
        oFAN_PWM_CTRL       => oFAN_PWM_CTRL,                   -- fan speed control to fan pin
        -- Authorization
        oDNA_DATA           => board_cfg_status.dna_port,
        oDNA_VALID          => open,            
        -- Debugs
        iDEBUG_IN           => (others=>'0'),
        oDEBUG_OUT          => open
    );
        
    ----------------------------------------------------------------------------------
    -- I2C Center
    ----------------------------------------------------------------------------------   
    i2c_config_top_inst: entity work.i2c_config_top
    generic map(
        gSIL9136_INCLUDE        => gHDMI13_EN,
        gADV7391_INCLUDE        => gCMPST_IN_EN,  --composite video in
        gADV7281_INCLUDE        => gCMPST_OUT_EN,
        gSDI_SUB_EN             => gSDI_SUB_BRD,
        gRB8S_BASE_BRD          => '0'
    )
    port map(
        iSYS_RESET              => sys_reset,   -- Do NOT use sys_startup_done !!!
        iSYS_CLK50M             => sys_clk50m,
        iTIMER_1MS              => sys_timer_1ms,
        oINIT_DONE              => i2c_init_done,
        
        -------------------------------------------------
        -- I2C Manual Interface
        -------------------------------------------------
        -- Shared Interface
        iMAN_INIT_REQ           => board_cfg_ctrl.i2c_init_req,
        iMAN_CMD_TRIG           => board_cfg_ctrl.i2c_cmd_trig,
        iMAN_SLV_ADDR           => board_cfg_ctrl.i2c_slv_addr,
        iMAN_REG_ADDR           => board_cfg_ctrl.i2c_reg_addr,
        iMAN_W0R1               => board_cfg_ctrl.i2c_cmd_w0r1,
        iMAN_WDATA              => board_cfg_ctrl.i2c_wdata,
        oMAN_RDATA              => i2c_rdata,
        oMAN_I2C_BUSY           => i2c_bus_busy,
        iMAN_CMD_FLAG_I2C_EXP   => board_cfg_ctrl.i2c_ctrl_en(0),   -- I2C Expander on based board
        iMAN_CMD_FLAG_IO_EXP    => board_cfg_ctrl.i2c_ctrl_en(1),   -- IO Expander on base board
        iMAN_CMD_FLAG_SDI_SUB   => board_cfg_ctrl.i2c_ctrl_en(2),   -- I2C Bus for SDI sub board
        
        -------------------------------------------------
        -- IO Expander (Virtual IOs)
        ------------------------------------------------- 
        -- Base Board - TCA6416 SFP
        oSFP1_LOS               => exp_iSFP1_LOS,               -- Loss of Signal£ºLow indicates normal operation.When high, this output indicates the received optical power is below the worst-case receiver sensitivity
        oSFP1_MOD_ABS           => exp_iSFP1_MOD_ABSENT,        -- Mod-Def 0 is grounded by the module to indicate that the module is present
        oSFP1_TX_FAULT          => exp_iSFP1_TX_FAULT,          -- When high,output indicates a laser fault of some kind. Low indicates normal operation.
        oSFP2_LOS               => exp_iSFP2_LOS,
        oSFP2_MOD_ABS           => exp_iSFP2_MOD_ABSENT,           
        oSFP2_TX_FAULT          => exp_iSFP2_TX_FAULT,
        oNO_LOCK                => exp_iLMH1983_NO_LOCK,        -- Loss of lock status flag for PLLs 1-4 (active high)
        oNO_REF                 => exp_iLMH1983_NO_REF,         -- Loss of reference status flag (active high)  
        oLOS_INT_N              => exp_iCD1_LOS_INTn,           -- unused in Rev 2
        oCDR_LOCK_B             => exp_iCD1_CDR_LOCKn,          -- changed to output port for iSDI1_SD1_HD0 in Rev 2
        oCD1                    => exp_iEQ1_IN_PRESn,           -- Loss of signal.active high  H = No input signal detected.L = Input signal detected.
        oCD2                    => exp_iEQ2_IN_PRESn,
        iSFP1_TX_DISABLE        => exp_oSFP1_TX_DISABLE,        -- Module disables on high or open. TX disable is an input that is used to shut down the transmitter optical output.
        iSFP2_TX_DISABLE        => exp_oSFP2_TX_DISABLE,
        iRST_1983               => exp_oLMH1983_RST,
        iSDI1_SD1_HD0           => exp_oCD1_SLEW_SD1_HD0,       -- new added in Rev 2
        iSDI2_SD1_HD0           => exp_oCD2_SLEW_SD1_HD0,       -- SD_HD#_2 Output slew rate control. Output rise/fall time complies with SMPTE 424M / 292M when low and SMPTE 259M when high.
        iSDI_BYPASS             => '0',                         --relay crtl,only for IPAK
        -- Base Board - TCA6416 TALLY
        iTALLY_DIR_IN1_OUT0     => exp_TALLY_IN1_OUT0,          -- select the direction of the IOs
        oTALLY_INPUT_LEVEL      => exp_iTALLY_INPUT,
        iTALLY_OUTPUT_LEVEL     => exp_oTALLY_OUTPUT,
    
        -- HDMI 1.3 Sub Board - PCA9555
        oHDMI1_3_PCB_VERSION    => exp_iHDMI13_PCB_VER,         --P14:P13 for PCB version£¬"00" indicate "Version 1.0"
        oHDMI1_3_SUB_TYPE       => exp_iHDMI13_BRD_TYPE,        --P17:P15 for sub-board type,"002" indicate "HDMI1.3_SUB" card
        
        -- HDMI 2.0 Sub Board - PCA9555
        oINT_C1B                => exp_iSI5324_INT_C1B,         -- This pin functions as a device interrupt output or an alarm output for CKIN1.          
        oLOL                    => exp_iSI5324_LOL,             -- PLL Loss of Lock Indicator
        oHPD_SRC                => exp_iHDMI_TX_HPD_SRC,        -- Hot plug detect output
        oSOURCE_DET_N           => exp_iHDMI_RX_SRC_DETn,       -- HDMI SORCE +5V detect output.L:+5V detected; H:+5V not detected
        oHDMI2_0_PCB_VERSION    => exp_iHDMI20_PCB_VER,         -- P14:P13 for PCB version£¬"00" indicate "Version 1.0"
        oHDMI2_0_SUB_TYPE       => exp_iHDMI20_BRD_TYPE,        -- P17:P15 for sub-board type,"000" indicate "HDMI2.0_SUB" card
        
        iRST_5324               => exp_oSI5324_RST,             -- RST_5324
        iRX_I2C_EN              => exp_oHDMI_RX_I2C_EN,         -- Active-high repeater enable input
        iTX_HDMI_EN             => exp_oHDMI_TX_EN,             -- Operation enable/reset pin   OE = L: Power-down mode OE = H: Normal operation
                                                                -- Internal weak pullup: Resets device when transitions from H to L
        -- SDI Sub Board - PCA9555
        oLOCK_N                 => exp_iLMH0397_LOCKn,          -- match to iLOCK_N10 to iLOCK_N3
        oSDI_PCB_VERSION        => exp_iSDI_SUB_PCB_VER,        -- P14:P13 for PCB version£¬"00" indicate "Version 1.0"
        oSDI_SUB_TYPE           => exp_iSDI_SUB_BRD_TYPE,       -- P17:P15 for sub-board type,"001" indicate "SDI5X_SUB" card
          
        -------------------------------------------------
        -- I2C Bus for SDI Sub-board
        -------------------------------------------------
        -- LMH0397     
        iEQ0_CD1                => sdi_sub_eq0cd1(9 downto 2),
        
        -------------------------------------------------
        -- I2C Bus for HDMI 1.3 Sub-board
        -------------------------------------------------
        -- Video Standard for SIL9136
        iHDMI_TX_STD            => hdmi13_tx_std,

        -------------------------------------------------
        -- I2C Bus for VAOP board
        -------------------------------------------------   
        iCMPST_TX_STD          => cmpst_tx_std,
        -- TX Analog video type 
        iCMPST_TX_TYPE         => port_io_ctrl.cmpst_tx_type,   --00:CVBS_YC;  01:YUV
        -- Video Standard for ADV7281
        iCMPST_RX_STD          => cmpst_rx_std,
        -- RX Analog video type
        iCMPST_RX_TYPE         => port_io_ctrl.cmpst_rx_type,  --00:CVBS;  01:YC Component;  10:YUV Component
                
        ---------------------------------------------------------------
        --  I2C IO
        ---------------------------------------------------------------
        oSCL_I2C_EXP            => oSCL_I2C_EXP,
        ioSDA_I2C_EXP           => ioSDA_I2C_EXP,
        
        oSCL_IO_EXP             => oSCL_IO_EXP,
        ioSDA_IO_EXP            => ioSDA_IO_EXP,      
        
        oSCL_SDI_SUB            => sSCL_SDI_SUB,
        ioSDA_SDI_SUB           => ioJ14_P35,
        
        ---------------------------------------------------------------
        -- RB8S Base Board
        ---------------------------------------------------------------
        iEQ0_CD1_RB8S           => (others=>'0'),   -- b0 for SDI 1; b1 for SDI 2; b2 for SDI 11; b3 for SDI 12
        oSCL_RB8S_SDI           => open,
        ioSDA_RB8S_SDI          => sSDA_RB8S_SDI    -- not used for RB8 board
    );
    oI2C_EXP_RSTn   <= '1';       
    scl_sdi_sub_gen: if gSDI_SUB_BRD='1' generate
        ioJ14_P36   <= sSCL_SDI_SUB;
    end generate scl_sdi_sub_gen;
    
    -- i2c bus for HDMI 2.0 sub-board: to control AT24C02 via HDMI 2.0 subsystem IP core
    i2c_bus_hdmi20: if gHDMI_SUB_BRD='1' generate 
        hdmi20_i2c_bus_ctrl(0)              <= board_cfg_ctrl.i2c_ctrl_en(2);   --bit0:ctrl_en
        hdmi20_i2c_bus_ctrl(1)              <= board_cfg_ctrl.i2c_init_req;     --bit1:init_irq
        hdmi20_i2c_bus_ctrl(2)              <= board_cfg_ctrl.i2c_cmd_trig;     --bit2:cmd_trig; trigger on rising edge of cmd_trig
        hdmi20_i2c_bus_ctrl(3)              <= board_cfg_ctrl.i2c_cmd_w0r1;     --bit3:r/w  0:write; 1:read
        hdmi20_i2c_bus_ctrl(15 downto 8)    <= board_cfg_ctrl.i2c_slv_addr;     --bit15-8: slv_addr
        hdmi20_i2c_bus_ctrl(23 downto 16)   <= board_cfg_ctrl.i2c_reg_addr;     --bit23-16:reg_addr
        hdmi20_i2c_bus_ctrl(31 downto 24)   <= board_cfg_ctrl.i2c_wdata;        --bit31-24:wr_data
    end generate;
    board_cfg_status.i2c_rdata      <= hdmi20_i2c_bus_rdata when (gHDMI_SUB_BRD='1' and board_cfg_ctrl.i2c_ctrl_en(2)='1') else i2c_rdata;
    board_cfg_status.i2c_bus_busy   <= hdmi20_i2c_bus_busy when (gHDMI_SUB_BRD='1' and board_cfg_ctrl.i2c_ctrl_en(2)='1') else i2c_bus_busy;
    board_cfg_status.i2c_init_done  <= i2c_init_done;
                
    ----------------------------------------------------------------------------------
    -- SPI Flash Interface
    ----------------------------------------------------------------------------------
    spi_flash_rw_inst: entity work.spi_flash_rw
    generic map(
        gBUFFER_DEPTH   => 8
        )
    port map(
        iSYS_RESET          => sys_reset,
        -- register interface
        iREG_CLK            => axi_aclk,            -- register clock, 250MHz
        -- commands and controls
        iSPI_CMD_DONE_CLR   => board_cfg_ctrl.flash_cmd_done_clr,
        iSPI_QUAD_MODE      => board_cfg_ctrl.flash_quad_mode,
        iSPI_CMD_TRIG       => board_cfg_ctrl.flash_cmd_trigger,
        iSPI_CMD_MODE       => board_cfg_ctrl.flash_cmd_mode,
        iSPI_CMD_TYPE       => board_cfg_ctrl.flash_cmd_type,
        iSPI_CMD_CODE       => board_cfg_ctrl.flash_cmd_code,
        iSPI_CMD_DLEN       => board_cfg_ctrl.flash_cmd_dlegnth,
        iSPI_CMD_ST_ADDR    => board_cfg_ctrl.flash_start_addr,
        oSPI_CMD_DONE       => board_cfg_status.flash_cmd_done,
        iDUMMY_CYCLES       => board_cfg_ctrl.flash_dummy_cycles,
        iSPI_WRITE_TYPE     => '0',     -- rb8f_ipg:ctrl by reg;  others:0
        
        -- spi buffer
        iBUFF_RESET         => board_cfg_ctrl.flash_buff_reset,
        iBUFF_WEN           => board_cfg_ctrl.flash_buff_wen,
        iBUFF_WDATA         => board_cfg_ctrl.flash_buff_wdata,
        iBUFF_FLASH_WDATA   => board_cfg_ctrl.flash_fifo_wdata,
        
        iBUFF_REN           => board_cfg_ctrl.flash_buff_ren,
        oBUFF_RDATA         => board_cfg_status.flash_buff_rdata,
        oBUFF_EMPTY         => board_cfg_status.flash_buff_empty,
        oBUFF_FULL          => board_cfg_status.flash_buff_full,
        -- spi flash ports (to the startup primitive)
        oSPI_FLASH_CLK      => spi_flash_clk,                       -- User CCLK input, flash CLK port
        oSPI_FLASH_CSn      => spi_flash_cs_n,                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
        oSPI_FLASH_DTS      => spi_flash_dts,                       -- Three-state control of external D[03:00] pins, '0' enable output; '1' set as Hi-Z and the pin is input
        oSPI_FLASH_MOSI     => spi_flash_mosi,                      -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
        iSPI_FLASH_MISO     => spi_flash_miso                       -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
    );
    STARTUPE3_inst : STARTUPE3
    generic map (
        PROG_USR    => "FALSE",        -- Activate program event security feature. Requires encrypted bitstreams.
        SIM_CCLK_FREQ=> 0.0             -- Set the Configuration Clock Frequency (ns) for simulation
    )
    port map (
        CFGCLK      => open,            -- 1-bit output: Configuration main clock output
        CFGMCLK     => open,            -- 1-bit output: Configuration internal oscillator clock output
        DI          => spi_flash_miso,  -- 4-bit output: Allow receiving on the D input pin
        EOS         => open,            -- 1-bit output: Active-High output signal indicating the End Of Startup
        PREQ        => open,            -- 1-bit output: PROGRAM request to fabric output
        DO          => spi_flash_mosi,  -- 4-bit input: Allows control of the D pin output
        DTS         => spi_flash_dts,   -- 4-bit input: Allows tristate of the D pin
        FCSBO       => spi_flash_cs_n,  -- 1-bit input: Controls the FCS_B pin for flash access
        FCSBTS      => '0',             -- 1-bit input: Tristate the FCS_B pin
        GSR         => '0',             -- 1-bit input: Global Set/Reset input (GSR cannot be used for the port)
        GTS         => '0',             -- 1-bit input: Global 3-state input (GTS cannot be used for the port name)
        KEYCLEARB   => '1',             -- 1-bit input: Clear AES Decrypter Key input from Battery-Backed RAM (BBRAM)
        PACK        => '0',             -- 1-bit input: PROGRAM acknowledge input
        USRCCLKO    => spi_flash_clk,   -- 1-bit input: User CCLK input
        USRCCLKTS   => '0',             -- 1-bit input: User CCLK 3-state enable input
        USRDONEO    => '1',             -- 1-bit input: User DONE pin output control
        USRDONETS   => '0'              -- 1-bit input: User DONE 3-state enable output
    );
                                       
    ----------------------------------------------------------------------------------
    -- PCIe Interface
    ----------------------------------------------------------------------------------
    h2c_brdg_rst    <= (not ddr64b_init_done) or board_cfg_ctrl.dma_h2c_brdg_rst;
    c2h_brdg_rst    <= (not ddr64b_init_done) or board_cfg_ctrl.dma_c2h_brdg_rst;
    pcie_core_gen: if gPCIE_EN='1' generate
        pcie_dma_top_inst: entity work.pcie_dma_top
        generic map(
            -- PCIe Configuration
            gDEVICE             => "US7",      -- device type, "US7" for ultrascale 7, "A7" for airtex 7
            gLINK_SPEED         => 3,           -- PCIe Generation, 2 or 3
            gLANE_NUM           => 8,           -- Lane Number, 4 or 8
            gAXI_DW_IN_BYTE     => 32,          -- AXI Data width. 8 for Gen 2 4x, 32 for Gen 3 8x
            -- Function Enable
            gDBG_FIFO_EN        => '1'          -- Enable DMA debug fifo
            )
        port map(
            ------------------------------------------------------------
            -- System Level Controls
            ------------------------------------------------------------
            iSYS_RST            => sys_reset,           -- system asychronized reset, still reset PCIe core 16ms after it is de-asserted
            iSYS_CLK            => sys_clk50m,
            iTIMER_1MS          => sys_timer_1ms,       -- 1ms pluse, running under iSYS_CLK
            
--            ------------------------------------------------------------
--            -- Startup Primitive Ports
--            ------------------------------------------------------------
--            iSTARTUP_USRCCLKO   => spi_flash_clk,       -- User CCLK input, flash CLK port
--            iSTARTUP_FCSBO      => spi_flash_cs_n,      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
--            iSTARTUP_DTS        => spi_flash_dts,       -- Three-state control of external D[03:00] output pins   
--            iSTARTUP_DO         => spi_flash_mosi,      -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
--            oSTARTUP_DI         => spi_flash_miso,      -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
                                 
            ------------------------------------------------------------
            -- PCIe Physical Links
            ------------------------------------------------------------
            iPCIe_RSTn          => iPCIe_RSTn,
            iPCIe_REFCLK_p      => iPCIe_REFCLK_p,
            iPCIe_REFCLK_n      => iPCIe_REFCLK_n,
            oPCIe_TX_p          => oPCIe_TX_p,
            oPCIe_TX_n          => oPCIe_TX_n,
            iPCIe_RX_p          => iPCIe_RX_p,
            iPCIe_RX_n          => iPCIe_RX_n,
            
            ------------------------------------------------------------
            -- PCIe Core Signals
            ------------------------------------------------------------
            oAXI_ACLK           => axi_aclk,                        -- AXI Clock, all the registger buses running under this clock
            oAXI_ARESETn        => axi_aresetn,
            oPCIe_LINK_UP       => pcie_link_up,                    -- active high to indicate the PCIe is ready
            oPCIe_NEGO_WIDTH    => pcie_nego_width,                 -- negotiated PCIe width: 0100b = x4; 1000b = x8
            oPCIe_CURR_SPEED    => pcie_curr_speed,                 -- final PCIe link speed: 001b=2.5GT/s; 010b=5GT/s; 100b=8GT/s
            iPCIE_IRQ_REQ       => pcie_irq_req,
            
            ------------------------------------------------------------
            -- Register Interface
            ------------------------------------------------------------
            oREG_WADDR          => reg_waddr,
            oREG_WEN            => reg_wen,                         -- active high to indicate write operation      
            oREG_WEN_BE         => reg_wen_be,                      -- byte enable
            oREG_WDATA          => reg_wdata,
            oREG_REN            => reg_ren,                         -- active high to indicate read operation
            oREG_REN_32b        => reg_ren_32b,                    -- active high to indiate a 32b read operation (mask the latter three oREG_REN)
            oREG_RADDR          => reg_raddr,
            iREG_RDATA          => reg_rdata,                       -- RDATA should be ready within 4 clocks after RADDR are proper
            
            ------------------------------------------------------------
            -- DMA between DDR Interface
            ------------------------------------------------------------ 
            -- Reset
            iH2C_BRDG_RST       => h2c_brdg_rst,
            iC2H_BRDG_RST       => c2h_brdg_rst,
            -- APP Interface
            iAPP_CLK            => app_clk,
            oAPP_WR_REQ         => app_client_wr_req(0),
            iAPP_WR_ACK         => app_client_wr_ack(0),
            oAPP_WR_ADDR        => app_client_wr_addr(0),
            oAPP_WR_DATA        => app_client_wr_data(0),
            oAPP_RD_REQ         => app_client_rd_req(0),
            iAPP_RD_ACK         => app_client_rd_ack(0),
            oAPP_RD_ADDR        => app_client_rd_addr(0),
            iAPP_RD_DVALID      => app_client_rd_dvalid(0),
            iAPP_RD_DATA        => app_client_rd_data(0),  
                    
            ------------------------------------------------------------
            -- Others
            ------------------------------------------------------------
            -- H2C
            iH2C_FIFO_RST       => alarm_debug_ctrl.debug_dma.h2c_fifo_rst,
            oH2C_FIFO_DCNT      => alarm_debug_status.debug_dma.h2c_fifo_dcnt,
            oH2C_FIFO_STATUS    => alarm_debug_status.debug_dma.h2c_fifo_status,
            iH2C_FIFO_REN       => alarm_debug_ctrl.debug_dma.h2c_fifo_ren,
            oH2C_FIFO_RDATA     => alarm_debug_status.debug_dma.h2c_fifo_rdata,
            oH2C_DEBUG_OUT      => alarm_debug_status.debug_dma.h2c_debug_out,
            -- C2H
            iC2H_FIFO_RST       => alarm_debug_ctrl.debug_dma.c2h_fifo_rst,
            oC2H_FIFO_DCNT      => alarm_debug_status.debug_dma.c2h_fifo_dcnt,
            oC2H_FIFO_STATUS    => alarm_debug_status.debug_dma.c2h_fifo_status,
            iC2H_FIFO_REN       => alarm_debug_ctrl.debug_dma.c2h_fifo_ren,
            oC2H_FIFO_RDATA     => alarm_debug_status.debug_dma.c2h_fifo_rdata,
            oC2H_DEBUG_OUT      => alarm_debug_status.debug_dma.c2h_debug_out
        );
    end generate pcie_core_gen;
    
    ----------------------------------------------------------------------------------
    -- Registers
    ----------------------------------------------------------------------------------
    registers_top_inst: entity work.registers_top
    generic map(
        gADV_PROC_EN        => gADV_PROC_EN(1 downto 0),
        gSFP_EN             => gSFP_EN,
        gPROC_CH_EN         => cPROC_CH_EN,
        gUART_MON_EN        => '0'
        )
    port map(
        ------------------------------------------------------------
        -- Register Bus
        ------------------------------------------------------------
        iREG_CLK            => axi_aclk,
        iREG_WADDR          => reg_waddr,
        iREG_WEN            => reg_wen,                 -- active high to indicate write operation      
        iREG_WEN_BE         => reg_wen_be,              -- byte enable
        iREG_WDATA          => reg_wdata,
        iREG_REN            => reg_ren,                 -- active high to indicate read operation
        iREG_REN_32b        => reg_ren_32b,
        iREG_RADDR          => reg_raddr,
        oREG_RDATA          => reg_rdata,
        ------------------------------------------------------------
        -- Board Configure Capability
        ------------------------------------------------------------
        oBOARD_CFG_CTRL     => board_cfg_ctrl,
        iBOARD_CFG_STATUS   => board_cfg_status,
        ------------------------------------------------------------
        -- Port IO Capability
        ------------------------------------------------------------
        oPORT_IO_CTRL       => port_io_ctrl,
        iPORT_IO_STATUS     => port_io_status,
        ------------------------------------------------------------
        -- Advance Proc
        ------------------------------------------------------------
        oADV_PROC_CTRL      => adv_proc_ctrl,
        iADV_PROC_STATUS    => adv_proc_status,
        ------------------------------------------------------------
        -- VOIP
        ------------------------------------------------------------
        oVOIP_CTRL1         => sfp1_voip_ctrl,
        iVOIP_STATUS1       => sfp1_voip_status,
        oVOIP_CTRL2         => sfp2_voip_ctrl,
        iVOIP_STATUS2       => sfp2_voip_status,
        ------------------------------------------------------------
        -- Proc Chanels
        ------------------------------------------------------------
        oPROC_IN_CTRL_x16   => proc_in_ctrl_x16,
        iPROC_IN_STATUS_x16 => proc_in_status_x16,
        oPROC_OUT_CTRL_x16  => proc_out_ctrl_x16,
        iPROC_OUT_STATUS_x16=> proc_out_status_x16,
        oPROC_BUFF_CTRL_x16 => proc_buff_ctrl_x16,
        iPROC_BUFF_STATUS_x16=>proc_buff_status_x16,
        ------------------------------------------------------------
        -- Alarm & Debug Capability
        ------------------------------------------------------------    
        oALARM_DEBUG_CTRL   => alarm_debug_ctrl,
        iALARM_DEBUG_STATUS => alarm_debug_status,
        
        ------------------------------------------------------------
        -- Serial Debug
        ------------------------------------------------------------   
        iTS_CLK             => sys_clk50m,                    -- clock for generating the 1ms/1s timer
        iTS_1MS             => sys_timer_1ms,
        iCLK50M             => sys_clk50m,                    -- 50MHz clock for generating serial baud rate
        iSER_RX             => iSER_RX,
        oSER_TX             => reg_dbg_ser_tx  
    );
    -- interrupt
    pcie_interrupt_assign: for i in 0 to 15 generate
        board_cfg_status.interrupt_assert(i)    <= proc_buff_status_x16(i).host_interrupt;
    end generate pcie_interrupt_assign;
    board_cfg_status.interrupt_assert(16)       <= ref_interrupt;
    
    system_intrrrupt_assign: for i in 0 to 7 generate
        board_cfg_status.interrupt_assert(24+i) <= sys_frm_interrupt(i);  
    end generate system_intrrrupt_assign;
    
    pcie_irq_req    <= board_cfg_ctrl.pcie_irq_req;     -- the logic of pcie_irq_req is implemented in the module board_config_reg
    -- board configure
--    board_cfg_status.dbg_reg_status1    <= x"12345678";
--    board_cfg_status.dbg_reg_status2    <= x"FEDCBA98";
    board_cfg_status.product_type(3 downto 0)   <= gPRODUCT_TYPE;
    board_cfg_status.product_type(7 downto 4)   <= main_board_type & main_board_hw_ver;
    board_cfg_status.product_type(11 downto 8)  <= "0001" when exp_iHDMI20_BRD_TYPE="000" else      -- HDMI20 sub-board
                                                   "0010" when exp_iSDI_SUB_BRD_TYPE="001" else     -- SDI5X sub-board
                                                   "0011" when exp_iHDMI20_BRD_TYPE="011" else      -- HDMI20_SDI4x sub-board
                                                   "0100" when exp_iSDI_SUB_BRD_TYPE="100" else     -- SDI8X sub-board
                                                   "0000";
--    board_cfg_status.product_type(11 downto 8)  <= board_cfg_ctrl.dbg_reg_ctrl1(3 downto 0);
    board_cfg_status.product_type(15 downto 12) <= "0001" when exp_iHDMI13_BRD_TYPE="010" else
                                                   "0000";
    board_cfg_status.product_type(23 downto 20) <= board_cfg_ctrl.daughter_board_type;
    board_cfg_status.fpga_version               <= gFPGA_VERSION;
    board_cfg_status.mc_version                 <= voip_mc_version when main_board_type="01" else hdmi20_mc_version;
    board_cfg_status.clock_freq_ok              <= clkd_freq_ok;
    board_cfg_status.ddr64b_init_done           <= ddr64b_init_done;
    board_cfg_status.pcie_nego_width            <= pcie_nego_width;
    board_cfg_status.pcie_curr_speed            <= pcie_curr_speed;
    -- port io
    port_io_status.port_input_basebrd(0)            <= exp_iSFP1_LOS;
    port_io_status.port_input_basebrd(1)            <= exp_iSFP1_MOD_ABSENT;
    port_io_status.port_input_basebrd(2)            <= exp_oSFP1_TX_DISABLE;
    port_io_status.port_input_basebrd(3)            <= exp_iSFP1_TX_FAULT;
    port_io_status.port_input_basebrd(4)            <= exp_iSFP2_LOS;
    port_io_status.port_input_basebrd(5)            <= exp_iSFP2_MOD_ABSENT;  
    port_io_status.port_input_basebrd(6)            <= exp_oSFP2_TX_DISABLE;   
    port_io_status.port_input_basebrd(7)            <= exp_iSFP2_TX_FAULT;
    port_io_status.port_input_basebrd(8)            <= exp_iLMH1983_NO_LOCK;
    port_io_status.port_input_basebrd(9)            <= exp_iLMH1983_NO_REF;
    port_io_status.port_input_basebrd(10)           <= exp_oLMH1983_RST;
    port_io_status.port_input_basebrd(11)           <= exp_oCD2_SLEW_SD1_HD0;
    port_io_status.port_input_basebrd(12)           <= exp_iCD1_LOS_INTn;       -- unused in Rev 2
    port_io_status.port_input_basebrd(13)           <= exp_iCD1_CDR_LOCKn;      -- changed to output port for exp_oCD1_SLEW_SD1_HD0 in Rev 2 
    port_io_status.port_input_basebrd(14)           <= exp_iEQ2_IN_PRESn;
    port_io_status.port_input_basebrd(15)           <= exp_iEQ1_IN_PRESn;
    
    -- b[11:8] are used for hardware version and should be forced to input
    exp_TALLY_IN1_OUT0  <= port_io_ctrl.port_tally_in1out0(11 downto 8) & "1111" & port_io_ctrl.port_tally_in1out0(7 downto 0);
    exp_oTALLY_OUTPUT   <= port_io_ctrl.port_tally_output(11 downto 8) & "0000" & port_io_ctrl.port_tally_output(7 downto 0);
    port_io_status.port_tally_input <= exp_iTALLY_INPUT(15 downto 12) & exp_iTALLY_INPUT(7 downto 0);
    main_board_type                 <= "01" when gPRODUCT_TYPE=x"A" else "00";  --exp_iTALLY_INPUT(11 downto 10);
    main_board_hw_ver               <= exp_iTALLY_INPUT(9 downto 8);
    
    port_io_status.port_input_hdmi20(0)             <= exp_iSI5324_INT_C1B;       
    port_io_status.port_input_hdmi20(1)             <= exp_iSI5324_LOL;
    port_io_status.port_input_hdmi20(2)             <= exp_oSI5324_RST;
    port_io_status.port_input_hdmi20(3)             <= exp_oHDMI_RX_I2C_EN;
    port_io_status.port_input_hdmi20(4)             <= exp_oHDMI_TX_EN;
    port_io_status.port_input_hdmi20(5)             <= exp_iHDMI_TX_HPD_SRC;
    port_io_status.port_input_hdmi20(6)             <= exp_iHDMI_RX_SRC_DETn;
    port_io_status.port_input_hdmi20(12 downto 11)  <= exp_iHDMI20_PCB_VER;
    port_io_status.port_input_hdmi20(15 downto 13)  <= exp_iHDMI20_BRD_TYPE;
    
    port_io_status.port_input_sdi_sub(7 downto 0)   <= exp_iLMH0397_LOCKn;
    port_io_status.port_input_sdi_sub(12 downto 11) <= exp_iSDI_SUB_PCB_VER;
    port_io_status.port_input_sdi_sub(15 downto 13) <= exp_iSDI_SUB_BRD_TYPE;
    sdi_sub_eq0cd1      <= port_io_ctrl.sdi_sub_eq0cd1;
      
    port_io_status.port_input_hdmi13(12 downto 11)  <= exp_iHDMI13_PCB_VER;
    port_io_status.port_input_hdmi13(15 downto 13)  <= exp_iHDMI13_BRD_TYPE;
    
    oVAOP_LTC_AES_IN_S  <= port_io_ctrl.aes78_ltc_in_sel;
    oVAOP_LTC_AES_OUT_S <= port_io_ctrl.aes78_ltc_out_sel;
    oVAOP_HP_LINE_OUT_S <= port_io_ctrl.hp_lineout_sel;
             
    ----------------------------------------------------------------------------------
    -- DDR Interface
    ----------------------------------------------------------------------------------
    ddr_mig_rst     <= (not sys_startup_done);
    ddr_mig_top_inst: entity work.ddr_mig_top
    generic map(
        gDDR_MIG_EN             => gDDR_MIG_EN,     -- enable MIG core
        gDDR_BRAM_EN            => gDDR_BRAM_EN,    -- use BRAM instead of DDR chipsets
        gRD_BUS_CONV128b        => x"FFFE",        -- whether convert 512b to 128b at read side
        gMAX_CONT_SLOT          => 4                -- max continuous slot for a single channel,1-16
        )
    port map(
        -- System Reset
        iReset                  => ddr_mig_rst,                 -- System Reset
        iScanMode               => board_cfg_ctrl.ddr64b_scan_mode,
        
        -- App Clients Interface
        oAppClk                 => app_clk,                      -- DDR APP Clock, 300MHz
        -- Writing
        iAppWrREQ               => app_client_wr_req,
        oAppWrACK               => app_client_wr_ack,
        iAppWrAddr              => app_client_wr_addr,
        iAppWrData              => app_client_wr_data,
        -- Reading
        iAppRdREQ               => app_client_rd_req,
        oAppRdACK               => app_client_rd_ack,
        iAppRdAddr              => app_client_rd_addr,
        oAppRdDataVal           => app_client_rd_dvalid,
        oAppRdData              => app_client_rd_data,
        -- 128b data bus (to reduce the utilization of BRAM in downstream)
        oAppRdDataVal_128b      => app_rd_dvalid_128b,
        oAppRdData_128b         => app_rd_data_128b,
        oAppRdData_MCnt_128b    => app_rd_data_mcnt_128b,
        -- Status
        oAppActvState           => board_cfg_status.ddr64b_actv_state,  -- active state within 1s
        oAppIdleState           => board_cfg_status.ddr64b_idle_state,  -- idle state within 1s
               
        -- DDR Clock
        iDDR_REFCLK_150M        => ddr64b_refclk_150m,
        oDDR_CLK50M             => ddr64b_clk50m,
        oDDR_CLK100M            => ddr64b_clk100m,
        oDDR_CLK150M            => ddr64b_clk150m,
        oDDR_CLK300M            => ddr64b_clk300m,
        
        -- DDR Chipset IOs
        ioDDR4_64_DQ            => ioDDR4_64_DQ,
        ioDDR4_64_DQS_T         => ioDDR4_64_DQS_T,
        ioDDR4_64_DQS_C         => ioDDR4_64_DQS_C,
        ioDDR4_64_DM            => ioDDR4_64_DM,
        oDDR4_64_ADDR           => oDDR4_64_ADDR,
        oDDR4_64_BA             => oDDR4_64_BA,
        oDDR4_64_BG             => oDDR4_64_BG,
        oDDR4_64_RESET_B        => oDDR4_64_RESET_B,   
        oDDR4_64_CS_B           => oDDR4_64_CS_B,
        oDDR4_64_ODT            => oDDR4_64_ODT,
        oDDR4_64_CKE            => oDDR4_64_CKE,
        oDDR4_64_CK_T           => oDDR4_64_CK_T,
        oDDR4_64_CK_C           => oDDR4_64_CK_C,
        oDDR4_64_ACT_B          => oDDR4_64_ACT_B,             
        iDDR4_64_ALERT_B        => iDDR4_64_ALERT_B,
        oDDR4_64_TEN            => oDDR4_64_TEN,
        oDDR4_64_PAR            => oDDR4_64_PAR,
        -- DDR Status
        oDDR4_INIT_DONE         => ddr64b_init_done
    );
    
    ----------------------------------------------------------------------------------
    -- VAM Proc Center
    ----------------------------------------------------------------------------------
    vid_proc_clk150m    <= ddr64b_clk150m;
    tsg_rx_clk          <= lmh1983_muxclk148m(1);
    tsg_rx_std          <= port_io_ctrl.tsg_rx_std;
    tsg_rx_type         <= port_io_ctrl.tsg_rx_type;
    lmh1983_muxclk_sel(1)   <= vidStd_is_framerate_whole(tsg_rx_std) or vidStd_is_rate_SD(tsg_rx_std);
           
    app_proc_bus_assign: for i in 0 to 13 generate
            app_client_wr_req(i+1)      <= app_wr_req_vamproc(i);
            app_wr_ack_vamproc(i)       <= app_client_wr_ack(i+1);
            app_client_wr_addr(i+1)     <= app_wr_addr_vamproc(i);
            app_client_wr_data(i+1)     <= app_wr_data_vamproc(i);
            app_client_rd_req(i+1)      <= app_rd_req_vamproc(i);
            app_rd_ack_vamproc(i)       <= app_client_rd_ack(i+1);
            app_client_rd_addr(i+1)     <= app_rd_addr_vamproc(i);
            app_rd_valid_128b_vamproc(i)<= app_rd_dvalid_128b(i+1);
            app_rd_data_128b_vamproc(i) <= app_rd_data_128b(i+1);
            app_rd_mcnt_128b_vamproc(i) <= app_rd_data_mcnt_128b(i+1);
    end generate app_proc_bus_assign;    
    
    ipg_flag <= '1' when gPRODUCT_TYPE = x"C" else
                '0';
    manufacture_encpy_en    <= board_cfg_ctrl.se_check_result and gENCPY_EN;
    ltc_sync_ref_en         <= '0' when board_cfg_ctrl.sys_ref_source = "00000" else    --freerun
                                   '0' when exp_iLMH1983_NO_LOCK = '1' else                  --system clock can't lock to the reference
                                   '1';
    vam_proc_top_inst: entity work.vam_proc_top
    generic map(
        -- Configurations of proc channels
        gPROC_IN_CH_EN          => gPROC_IN_CH_EN,
        gPROC_IN_4K_EN          => gPROC_IN_4K_EN,
        gPROC_IN_ALPHA_EN       => gPROC_IN_ALPHA_EN,
        gPROC_IN_VID_EN         => gPROC_IN_VID_EN,
        gPROC_IN_AUD_EN         => gPROC_IN_AUD_EN,
        gPROC_IN_AUD_DMX        => gPROC_IN_AUD_DMX,
        gPROC_IN_AUD_SRC        => gPROC_IN_AUD_SRC,
        gPROC_IN_META_EN        => gPROC_IN_META_EN,
        gPROC_IN_ALARM_EN       => x"0000",
        gPROC_OUT_CH_EN         => gPROC_OUT_CH_EN,
        gPROC_OUT_4K_EN         => gPROC_OUT_4K_EN,
        gPROC_OUT_VID_EN        => gPROC_OUT_VID_EN,
        gPROC_OUT_AUD_EN        => gPROC_OUT_AUD_EN,
        gPROC_OUT_AUD_MUTE      => x"0000",
        gPROC_OUT_AUD_MUX       => gPROC_OUT_AUD_MUX,
        gPROC_OUT_META_EN       => gPROC_OUT_META_EN,
        gPROC_OUT_INFO_EN       => (others=>gSFP_EN(0)),
        -- special features
        gIPG_MODE               => '0',
        gBUFFER_ACT_EXT         => '0', -- extend the active video area to cover VANC area as well
        -- Advance Proc channels
        gADV_PROC_EN            => gADV_PROC_EN,
        gADV_PROC_CHRM_EN       => gADV_PROC_CHRM_EN,
        -- UHD2HD Conversting Channel
        gUHD2HD_EN              => gUHD2HD_EN,
        -- Configurations of input channels
        gVID_IN_EN              => gVID_IN_EN,
        -- Configurations of output channels
        gVID_OUT_EN             => gVID_OUT_EN,
        gAES_OUT_EN             => gAES_OUT_EN,
        gI2S_OUT_EN             => gI2S_OUT_EN,
        -- Configurations of AES/ANALOG AUIDO IN                
        gAES_RX_EN              => gAES_IN_EN,
        gANA_RX_EN              => gANA_IN_EN,
        gAES_SRC_EN             => gAES_SRC_EN,
        -- Configuration of LTC
        gLTC_RX_EN              => '1'
        )
    port map(
        ------------------------------------------------------------
        -- General
        ------------------------------------------------------------
        iSYS_RESET              => sys_reset,
        iREG_CLK                => axi_aclk,            -- register clock
        iPROC_CLK150M           => vid_proc_clk150m,    -- proc clock 150MHz or higher
        iPROC_CLK150M_CE        => vid_ce_clk150m,      -- video clock enable for each standard running under iPROC_CLK150M 
        iAUD_CLK49M152          => lmh1983_clk49m152,
        iCLK27M                 => lmh1983_clk27m,      -- 27M clock  
        iVID_PPS_IN             => vid_pps,             -- b0 for integer rate; b1 for fractional rate
        iREF_INTR               => ref_interrupt,
        iLTC_SYNC_REF           => ltc_sync_ref_en,
        iGLB_TIMESTAMP          => board_cfg_status.global_TS_value_fb, -- global time stamp
        iCHECK_FAIL_FLAG        => manufacture_encpy_en,      -- 1:fail£»  0£ºsuccess
        iST352M_BUF_EN          => board_cfg_ctrl.st352m_buf_en,
        ------------------------------------------------------------
        -- Controls & Status
        ------------------------------------------------------------
        iPROC_IN_CTRL_x16       => proc_in_ctrl_x16,
        oPROC_IN_STATUS_x16     => proc_in_status_x16,
        iPROC_OUT_CTRL_x16      => proc_out_ctrl_x16,
        oPROC_OUT_STATUS_x16    => proc_out_status_x16,
        iPROC_IN_BUFF_CTRL_x16  => proc_buff_ctrl_x16,
        iPROC_OUT_BUFF_CTRL_x16 => proc_buff_ctrl_x16,
        oPROC_BUFF_STATUS_x16   => proc_buff_status_x16,
        iADV_PROC_CTRL          => adv_proc_ctrl,
        oADV_PROC_STATUS        => adv_proc_status,
        ------------------------------------------------------------
        -- Inputs
        ------------------------------------------------------------
        -- video sdi
        iSDI_RX_CLK             => sdi_rx_clk,
        iSDI_RX_CE              => sdi_rx_clk_en,
        iSDI_RX_DATA            => sdi_rx_data,
        iSDI_RX_FVH             => sdi_rx_fvh,
        iSDI_RX_PRES            => sdi_rx_pres,
        iSDI_RX_STD             => sdi_rx_vid_std,
        -- video sdi uhd
        iSDI_UHD_RX_CLK         => sdi12g_rx_clk,
        iSDI_UHD_RX_CE          => sdi12g_rx_clk_en,
        iSDI_UHD_RX_DATA        => sdi12g_rx_data,
        iSDI_UHD_RX_PRES        => sdi12g_rx_pres,
        iSDI_UHD_RX_STD         => sdi12g_rx_vid_std,
        -- voip sfp 1 (only stream 0-5 are supported)
        iSFP1_RX_CLK            => (others=>vid_proc_clk150m),
        iSFP1_RX_CE             => sfp1_rx_clk_en,
        iSFP1_RX_DATA           => sfp1_rx_data,
        iSFP1_RX_PRES           => sfp1_rx_pres,
        iSFP1_RX_STD            => sfp1_rx_vid_std,
        iSFP1_RX_2110           => (others => '0'),
        -- st2110 audio stream
        iSFP1_RX_AUD_VALID      => (others => '0'),
        iSFP1_RX_AUD_CHAN       => (others => (others => '0')),
        iSFP1_RX_AUD_DATA       => (others => (others => '0')),
        iSFP1_RX_AUD_PRES       => (others => '0'),
        iSFP1_RX_AUD_ADJ        => (others => (others => '0')),
        -- voip sfp 2 (only stream 0-5 are supported)
        iSFP2_RX_CLK            => (others=>vid_proc_clk150m),
        iSFP2_RX_CE             => sfp2_rx_clk_en,
        iSFP2_RX_DATA           => sfp2_rx_data,
        iSFP2_RX_PRES           => sfp2_rx_pres,
        iSFP2_RX_STD            => sfp2_rx_vid_std,
        iSFP2_RX_2110           => (others => '0'),
        -- st2110 audio stream
        iSFP2_RX_AUD_VALID      => (others => '0'),
        iSFP2_RX_AUD_CHAN       => (others => (others => '0')),
        iSFP2_RX_AUD_DATA       => (others => (others => '0')),
        iSFP2_RX_AUD_PRES       => (others => '0'),
        iSFP2_RX_AUD_ADJ        => (others => (others => '0')),
        -- composite
        iCMPST_RX_CLK           => cmpst_rx_clk,
        iCMPST_RX_DATA          => cmpst_rx_data,
        iCMPST_RX_FVH           => cmpst_rx_fvh,
        iCMPST_RX_PRES          => cmpst_rx_pres,
        iCMPST_RX_STD           => cmpst_rx_std,
        
        -- video hdmi 1.3
        iHDMI13_RX_CLK          => hdmi13_rx_clk,
        iHDMI13_RX_CE           => hdmi13_rx_ce,
        iHDMI13_RX_DATA         => hdmi13_rx_data,
        iHDMI13_RX_FVH          => hdmi13_rx_fvh,
        iHDMI13_RX_PRES         => hdmi13_rx_pres,
        iHDMI13_RX_STD          => hdmi13_rx_std,        
        -- audio hdmi 1.3        
        iHDMI13_RX_AUD_VALID    => hdmi13_rx_aud_valid,
        iHDMI13_RX_AUD_CHAN     => hdmi13_rx_aud_chan,
        iHDMI13_RX_AUD_DATA     => hdmi13_rx_aud_data,
        iHDMI13_RX_AUD_PRES     => hdmi13_rx_aud_pres,
        
        -- video hdmi 2.0
        iHDMI20_RX_CLK          => vid_proc_clk150m,
        iHDMI20_RX_CE           => hdmi20_rx_vid_ce,
        iHDMI20_RX_DATA         => hdmi20_rx_vid_data,
        iHDMI20_RX_FVH          => hdmi20_rx_vid_fvh,
        iHDMI20_RX_PRES         => hdmi20_rx_vid_pres,
        iHDMI20_RX_STD          => hdmi20_rx_vid_std,
        iHDMI20_RX_COLOR_INFO   => hdmi20_rx_color_info,
        -- audio hdmi 2.0
        iHDMI20_RX_AUD_VALID    => hdmi20_rx_aud_valid,
        iHDMI20_RX_AUD_CHAN     => hdmi20_rx_aud_chan, 
        iHDMI20_RX_AUD_DATA     => hdmi20_rx_aud_data,    --cuvz & audio data
        iHDMI20_RX_AUD_PRES     => hdmi20_rx_aud_pres,
        
        --AES
        iAES_RX_IN              => aes_rx_in,
        iAES_SRC_BYPASS         => port_io_ctrl.aes_in_src_bypass,        --audio pair, 1: src bypass; 0:src available 
        oAES_RX_PRES            => aes_rx_pres,
        --Analog dB full scale
        iAUD_RX_CONV_EN         => port_io_ctrl.ana_rx_conv_en,
        iAUD_TX_CONV_EN         => port_io_ctrl.ana_tx_conv_en, 
         
        --Analog Audio
        oANA_I2S_BCLK           => ana_rx_i2s_bclk,
        oANA_I2S_LRCLK          => ana_rx_i2s_lrclk,
        iANA_I2S_DATA           => ana_rx_i2s_data,
        iANA_SRC_BYPASS         => port_io_ctrl.ana_in_src_bypass,         --audio pair, 1: src bypass; 0:src available
        
        -- LTC IN   
        iLTC_RX_PIN             => iVAOP_LTC_IN,
        oLTC_VALID              => port_io_status.ltc_rx_valid,
        oLTC_PRES               => port_io_status.ltc_rx_pres,
        oLTC_FR                 => port_io_status.ltc_rx_frame_rate,    -- "00":23/24; "01":25; "10":29/30;
        oLTC_RX_DATA            => port_io_status.ltc_rx_data,
        
        -- tsg
        iTSG_RX_CLK             => tsg_rx_clk,      -- 148.5MHz or 148.35MHz based on iTSG_RX_STD
        iTSG_RX_STD             => tsg_rx_std,
        iTSG_RX_TYPE            => tsg_rx_type,     -- select tsg pattern
        iTSG_RX_FORCE_BLK       => tsg_rx_force_blk,
        ------------------------------------------------------------
        -- Outputs
        ------------------------------------------------------------
        -- video sdi
        iSDI_TX_SRC             => port_io_ctrl.sdi_tx_src,
        iSDI_TX_CLK             => sdi_tx_clk,
        iSDI_TX_CE              => sdi_tx_clk_en,
        oSDI_TX_DATA            => sdi_tx_data,
        oSDI_TX_FVH             => open,
        oSDI_TX_STD             => sdi_tx_vid_std,
        oSDI_TX_VPLD            => sdi_tx_vpld,
        -- video sdi 12g/6g/3g/hd/sd for RB8S
        iSDI_UHD_TX_MODE        => sdi12g_tx_mode,          -- '1' for SDI is 6G/12G, '0' for SD/HD/3G
        iSDI_UHD_TX_CLK         => sdi12g_tx_clk,
        iSDI_UHD_TX_CE          => sdi12g_tx_clk_en,
        oSDI_UHD_TX_DATA        => sdi12g_tx_data,
        oSDI_UHD_TX_STD         => sdi12g_tx_vid_std,
        oSDI_UHD_TX_VPLD        => sdi12g_tx_vpld,
        -- voip sfp1 (only stream 0-5 are supported)
        iSFP1_TX_SRC            => sfp1_tx_src,
        oSFP1_TX_CLK            => sfp1_tx_clk,
        oSFP1_TX_CE             => sfp1_tx_clk_en,
        oSFP1_TX_DATA           => sfp1_tx_data,
        oSFP1_TX_FVH            => open,
        oSFP1_TX_STD            => sfp1_tx_vid_std,
        -- voip sfp2 (only stream 0-5 are supported)
        iSFP2_TX_SRC            => sfp2_tx_src,
        oSFP2_TX_CLK            => sfp2_tx_clk,
        oSFP2_TX_CE             => sfp2_tx_clk_en,
        oSFP2_TX_DATA           => sfp2_tx_data,
        oSFP2_TX_FVH            => open,
        oSFP2_TX_STD            => sfp2_tx_vid_std,
        -- hi3531 vi
        iHI3531_VI_SRC          => port_io_ctrl.mon_tx_src,
        iHI3531_VI_CLK          => hi3531_vi_clk,
        iHI3531_VI_CE           => hi3531_vi_ce,
        oHI3531_VI_DATA         => hi3531_vi_data,
        oHI3531_VI_STD          => hi3531_vi_std,
        -- composite
        iCMPST_TX_SRC           => port_io_ctrl.cmpst_tx_src,
        iCMPST_TX_CLK           => cmpst_tx_clk, 
        oCMPST_TX_DATA          => cmpst_tx_data,
        oCMPST_TX_FVH           => cmpst_tx_fvh,
        oCMPST_TX_STD           => cmpst_tx_std,
        -- video hdmi 1.3
        iHDMI13_TX_SRC          => port_io_ctrl.hdmi13_tx_src,
        iHDMI13_TX_CLK          => hdmi13_tx_clk,
        iHDMI13_TX_CE           => hdmi13_tx_ce,
        oHDMI13_TX_DATA         => hdmi13_tx_data,
        oHDMI13_TX_FVH          => open,
        oHDMI13_TX_STD          => hdmi13_tx_std,
        -- video hdmi 2.0 (all running in iPROC_CLK150M) 
        iHDMI20_TX_SRC          => port_io_ctrl.hdmi20_tx_src,
        oHDMI20_TX_CLK          => open,
        oHDMI20_TX_CE           => hdmi20_tx_vid_ce,
        oHDMI20_TX_DATA         => hdmi20_tx_vid_data,
        oHDMI20_TX_FVH          => hdmi20_tx_vid_fvh,
        oHDMI20_TX_STD          => hdmi20_tx_vid_std,
        
        -- HDMI2.0 audio out
        oHDMI20_TX_AUD_VALID    => hdmi20_tx_aud_valid,
        oHDMI20_TX_AUD_CHAN     => hdmi20_tx_aud_chan,
        oHDMI20_TX_AUD_DATA     => hdmi20_tx_aud_data,
        
        -- discrete audio
        iAES_OUT_SOURCE         => port_io_ctrl.aes_out_source,
        oAES_OUT                => aes_out,
        iI2S_OUT_SOURCE         => port_io_ctrl.i2s_out_source,
        iHP_OUT_SOURCE          => port_io_ctrl.aud_hp_out_source,
        oI2S_MCLK               => i2s_mclk,
        oI2S_BCLK               => i2s_bclk,
        oI2S_LRCLK              => i2s_lrclk,
        oI2S_SDATA              => i2s_sdata,
        
        ------------------------------------------------------------
        -- UHD2HD Converter
        ------------------------------------------------------------
        iUHD2HD_1_SRC_SEL       => port_io_ctrl.uhd2hd_1_src_sel,
        iUHD2HD_2_SRC_SEL       => port_io_ctrl.uhd2hd_2_src_sel,
        
        ------------------------------------------------------------
        -- Memory Interface
        ------------------------------------------------------------
        iAPP_CLK                => app_clk,
        oAPP_WR_REQ             => app_wr_req_vamproc,
        iAPP_WR_ACK             => app_wr_ack_vamproc,
        oAPP_WR_ADDR            => app_wr_addr_vamproc,
        oAPP_WR_DATA            => app_wr_data_vamproc,
        oAPP_RD_REQ             => app_rd_req_vamproc,
        iAPP_RD_ACK             => app_rd_ack_vamproc,
        oAPP_RD_ADDR            => app_rd_addr_vamproc,
        iAPP_RD_VALID_128b      => app_rd_valid_128b_vamproc,
        iAPP_RD_DATA_128b       => app_rd_data_128b_vamproc,
        iAPP_RD_MCNT_128b       => app_rd_mcnt_128b_vamproc,     
        ------------------------------------------------------------
        -- Others
        ------------------------------------------------------------
        oDEBUG_OUT              => open
    );
    
    port_io_status.aes_rx_pres  <= aes_rx_pres;    

    process(lmh1983_clk49m152)
    begin
        if(lmh1983_clk49m152'event and lmh1983_clk49m152 = '1') then
            i2s_mclk_24m576 <= not i2s_mclk_24m576;
        end if;
    end process;    
    --Analog Audio I2S channel Out mapping:     15:HP/Line out; 
    --                                          14/13/12/11:HDMI 1.3 audio out;
    --                                          3-0:Analog Audio Out;   
    -- Audio Headphone Output on base board
    oAUD_HP_MCLK        <= i2s_mclk(15);
    oAUD_HP_BCLK        <= i2s_bclk(15);
    oAUD_HP_WCLK        <= i2s_lrclk(15);
    oAUD_HP_SDATA       <= i2s_sdata(15);
    oAUD_HP_RSTn        <= not sys_reset;
    oAUD_LINEOUT_MUTE   <= '1';     -- this port is low active
    
    proc_in_info: for i in 0 to 15 generate
        proc_in_fvh(i)  <= proc_in_status_x16(i).sig_fvh;
        proc_in_pres(i) <= proc_in_status_x16(i).sig_pres;
        proc_in_std(i)  <= proc_in_status_x16(i).sig_std;
    end generate proc_in_info;
            
    ----------------------------------------------------------------------------------
    -- SDI
    ----------------------------------------------------------------------------------
    mgt_power_down  <= (others=>'0');
    
    sdi_refclk148m5         <= mgtrefclko_227(0);
    sdi_refclk148m35        <= mgtrefclko_227(1);
    sdi_channel_1: if (gSDI_RX_EN(0)='1' or gSDI_TX_EN(0)='1') generate
                    sdi_rx_p(0) <= iMGTHRXP_226(0); sdi_rx_n(0) <= iMGTHRXN_226(0);  oMGTHTXP_226(0) <= sdi_tx_p(0); oMGTHTXN_226(0) <= sdi_tx_n(0); end generate;
    sdi_channel_2: if (gSDI_RX_EN(1)='1' or gSDI_TX_EN(1)='1') generate
                    sdi_rx_p(1) <= iMGTHRXP_226(1); sdi_rx_n(1) <= iMGTHRXN_226(1);  oMGTHTXP_226(1) <= sdi_tx_p(1); oMGTHTXN_226(1) <= sdi_tx_n(1); end generate;
    sdi_channel_3: if (gSDI_RX_EN(2)='1' or gSDI_TX_EN(2)='1') generate
                    sdi_rx_p(2) <= iMGTHRXP_227(0); sdi_rx_n(2) <= iMGTHRXN_227(0);  oMGTHTXP_227(0) <= sdi_tx_p(2); oMGTHTXN_227(0) <= sdi_tx_n(2); end generate;                                                     
    sdi_channel_4: if (gSDI_RX_EN(3)='1' or gSDI_TX_EN(3)='1') generate
                    sdi_rx_p(3) <= iMGTHRXP_227(1); sdi_rx_n(3) <= iMGTHRXN_227(1);  oMGTHTXP_227(1) <= sdi_tx_p(3); oMGTHTXN_227(1) <= sdi_tx_n(3); end generate;
    sdi_channel_5: if (gSDI_RX_EN(4)='1' or gSDI_TX_EN(4)='1') generate
                    sdi_rx_p(4) <= iMGTHRXP_227(2); sdi_rx_n(4) <= iMGTHRXN_227(2);  oMGTHTXP_227(2) <= sdi_tx_p(4); oMGTHTXN_227(2) <= sdi_tx_n(4); end generate;   
    sdi_channel_6: if (gSDI_RX_EN(5)='1' or gSDI_TX_EN(5)='1') generate
                    sdi_rx_p(5) <= iMGTHRXP_227(3); sdi_rx_n(5) <= iMGTHRXN_227(3);  oMGTHTXP_227(3) <= sdi_tx_p(5); oMGTHTXN_227(3) <= sdi_tx_n(5); end generate; 
    sdi_channel_7: if (gSDI_RX_EN(6)='1' or gSDI_TX_EN(6)='1') generate
                    sdi_rx_p(6) <= iMGTHRXP_228(0); sdi_rx_n(6) <= iMGTHRXN_228(0);  oMGTHTXP_228(0) <= sdi_tx_p(6); oMGTHTXN_228(0) <= sdi_tx_n(6); end generate;                                                     
    sdi_channel_8: if (gSDI_RX_EN(7)='1' or gSDI_TX_EN(7)='1') generate
                    sdi_rx_p(7) <= iMGTHRXP_228(1); sdi_rx_n(7) <= iMGTHRXN_228(1);  oMGTHTXP_228(1) <= sdi_tx_p(7); oMGTHTXN_228(1) <= sdi_tx_n(7); end generate;
    sdi_channel_9: if (gSDI_RX_EN(8)='1' or gSDI_TX_EN(8)='1') generate
                    sdi_rx_p(8) <= iMGTHRXP_228(2); sdi_rx_n(8) <= iMGTHRXN_228(2);  oMGTHTXP_228(2) <= sdi_tx_p(8); oMGTHTXN_228(2) <= sdi_tx_n(8); end generate;   
    sdi_channel_10:if (gSDI_RX_EN(9)='1' or gSDI_TX_EN(9)='1') generate 
                    sdi_rx_p(9) <= iMGTHRXP_228(3); sdi_rx_n(9) <= iMGTHRXN_228(3);  oMGTHTXP_228(3) <= sdi_tx_p(9); oMGTHTXN_228(3) <= sdi_tx_n(9); end generate; 
    
    -- Note: when SFP is enabled (VOIP option), VPLD/LN/CRC are inserted on the Proc Out Chan, therefore it is not necessary to insert them again on SDI output
    xcku_sdi_rxtx_top_inst: entity work.xcku_sdi_rxtx_top
    generic map(
        gSDI_MAX_NUM        => 12,
        gUSE_CPLL           => ("0000000000" & gSFP_EN(0) & gSFP_EN(0)),  -- only bit [1:0] could be set as 11b or 00b, all other configurations are forbidden
        gSDI_RX_EN          => ("00" & gSDI_RX_EN),
        gSDI_TX_EN          => ("00" & gSDI_TX_EN),
        gSDI_TX_INFO_EN     => (others=>(not gSFP_EN(0)))                 -- insert VPLD/LN/CRC on SDI output 
    )
    port map(    
        iCLK27M             => lmh1983_clk27m,
        iSYS_RST            => (not sys_startup_done),
        
        -- Reference Clock
        iMGT_REFCLK0        => sdi_refclk148m5,     --must connect to IBUFDS_GTE3 ,source from lmh1983 148m5
        iMGT_REFCLK1        => sdi_refclk148m35,    --must connect to IBUFDS_GTE3 ,source from lmh1983 148m35
        
        -- GTH Ports;  gth226(0,1) gth227 gth228
        iMGT_RX_P           => sdi_rx_p, 
        iMGT_RX_N           => sdi_rx_n,
        oMGT_TX_P           => sdi_tx_p,
        oMGT_TX_N           => sdi_tx_n,
        -- GTH Channels power down 
        iMGT_PDN            => mgt_power_down,         
        
        -- SDI Rx Bus
        oRX_CLK             => sdi_rx_clk,          -- 148MHz@SD/3G; 74MHz@HD
        oRX_CLK_EN          => sdi_rx_clk_en,       -- 27M@SD; '1'@HD/3G
        oRX_DATA            => sdi_rx_data,  
        oRX_PRES            => sdi_rx_pres,         -- presence
        oRX_VID_STD         => sdi_rx_vid_std,
        oRX_VPLD            => sdi_rx_vpld,         -- video payload
        oRX_YnC             => sdi_rx_y0c1, 
        oRX_TRS             => sdi_rx_trs, 
        oRX_FVH             => sdi_rx_fvh,
        oRX_PIC             => sdi_rx_pic,     
    
        --SDI Tx Bus
        oTX_CLK             => sdi_tx_clk,          -- 148MHz
        oTX_CLK_EN          => sdi_tx_clk_en,       -- 27M@SD; 74M@HD; '1'@3G
        iTX_VID_STD         => sdi_tx_vid_std,      -- video standard
        iTX_DATA            => sdi_tx_data,
        iTX_VID_VPLD        => sdi_tx_vpld,         -- video payload
        
        -- Others Status
        oGT_QPLL_LOCKED     => gt_qpll_locked,
        oGTH_STATUS         => gth_status,
        -- Debug Ports
        iDEBUG_IN           => board_cfg_ctrl.dbg_reg_ctrl2,
        oDEBUG_OUT          => board_cfg_status.dbg_reg_status2
    );
    sdi_rx_info: for i in 0 to 9 generate
        port_io_status.sdi_rx_pres(i)   <= sdi_rx_pres(i);
        port_io_status.sdi_rx_std(i)    <= sdi_rx_vid_std(i);
    end generate sdi_rx_info;
    
    ----------------------------------------------------------------------------------
    -- HDMI 1.3 Rx and Tx
    ----------------------------------------------------------------------------------
    hdmi13_gen: if gHDMI13_EN='1' generate
        
        -- Chip Reset
        oHDMI13_TX_RSTn         <= sys_startup_done;
        -- HDMI 1.3 Tx Audio
        oHDMI13_TX_I2S_MCLK     <= i2s_mclk(11);
        oHDMI13_TX_I2S_SCLK     <= i2s_bclk(11);
        oHDMI13_TX_I2S_LRCLK    <= i2s_lrclk(11); 
        oHDMI13_TX_I2S_DATA(0)  <= i2s_sdata(11) when port_io_ctrl.hdmi13_tx_mute='0' else '0';
        oHDMI13_TX_I2S_DATA(1)  <= i2s_sdata(12) when port_io_ctrl.hdmi13_tx_mute='0' else '0';
        oHDMI13_TX_I2S_DATA(2)  <= i2s_sdata(13) when port_io_ctrl.hdmi13_tx_mute='0' else '0';
        oHDMI13_TX_I2S_DATA(3)  <= i2s_sdata(14) when port_io_ctrl.hdmi13_tx_mute='0' else '0';
        
        HDMI13_TOP_inst : entity work.HDMI13_TOP
        port map(
            iSYSTEM_RST             => (not sys_startup_done),
            iTIMER_CLK              => sys_clk50m,
            iTIMER_1US              => sys_timer_1us,
            iCLK150M                => vid_proc_clk150m,     
            ---------------------------------------------------------
            -- HDMI Rx
            ---------------------------------------------------------
            -- External Ports    
            oHDMI_IN_RSTN           => oHDMI13_RX_RSTn,
            iHDMI_IN_CLK            => iHDMI13_RX_VCLK,
            iHDMI_IN_FS             => iHDMI13_RX_FS,
            iHDMI_IN_VS             => iHDMI13_RX_VS,
            iHDMI_IN_HS             => iHDMI13_RX_HS,
            iHDMI_IN_DATA           => iHDMI13_RX_DATA,
            -- External Audio Ports   
            iLRCLK                  => iHDMI13_RX_I2S_LRCLK,
            iBCLK                   => iHDMI13_RX_I2S_SCLK,
            iSDATA                  => iHDMI13_RX_I2S_DATA,
                   
            -- Rx Video Bus 
            iRX_VID_RST             => '0',
            oRX_VID_CLK             => hdmi13_rx_clk,
            oRX_VID_EN              => hdmi13_rx_ce,
            oRX_VID_DATA            => hdmi13_rx_data,
            oRX_VID_STD             => hdmi13_rx_std,
            oRX_VID_PIC             => open,
            oRX_VID_YnC             => open,
            oRX_VID_PRES            => hdmi13_rx_pres, 
            -- Rx Audio Bus
            oRX_AUD_VALID           => hdmi13_rx_aud_valid,
            oRX_AUD_CHAN            => hdmi13_rx_aud_chan,
            oRX_AUD_DATA            => hdmi13_rx_aud_data,
            oRX_AUD_PRES            => hdmi13_rx_aud_pres,   
              
            ---------------------------------------------------------
            -- HDMI Tx
            ---------------------------------------------------------
            -- External Ports 
            oHDMI_OUT_IDCLK         => oHDMI13_TX_VCLK,
            oHDMI_OUT_DE            => oHDMI13_TX_DE,
            oHDMI_OUT_HS            => oHDMI13_TX_HS,
            oHDMI_OUT_VS            => oHDMI13_TX_VS,
            oHDMI_OUT_B_CB          => oHDMI13_TX_B_CB,
            oHDMI_OUT_R_CR          => oHDMI13_TX_R_CR,
            oHDMI_OUT_G_Y           => oHDMI13_TX_G_Y,
            -- Tx Video Bus
            iTX_VID_RST             => '0',
            iTX_VID_CLK             => hdmi13_tx_clk, 
            iTX_VID_EN              => hdmi13_tx_ce,
            iTX_VID_DATA            => hdmi13_tx_data,
            iTX_VID_STD             => hdmi13_tx_std
        );
        
        port_io_status.hdmi13_rx_status.vid_pres    <= hdmi13_rx_pres;
        port_io_status.hdmi13_rx_status.vid_std     <= hdmi13_rx_std;
        port_io_status.hdmi13_rx_status.connected   <= hdmi13_rx_pres;  -- should be connected to +5V indicator
        port_io_status.hdmi13_tx_hotplug            <= iHDMI13_TX_HPD;
        port_io_status.hdmi13_rx_status.aud_pres    <= hdmi13_rx_aud_pres;
        
    end generate hdmi13_gen;    
    ----------------------------------------------------------------------------------
    -- HDMI 2.0 Rx and Tx
    ----------------------------------------------------------------------------------
    hdmi20_gen: if gHDMI20_EN='1' generate
        
        with board_cfg_status.product_type(11 downto 8) select
        hdmi20_polarity                     <= "111" when "0011",       -- HDMI20_SDI4x sub-board
                                               "000" when others;
        hdmi20_sys_rst                      <= (not sys_startup_done);
        
        hdmi20_ctrl.hdmiout_vid_standard    <= hdmi20_tx_vid_std;
        hdmi20_ctrl.hdmiout_vid_color_depth <= "01";    --color depth. 8bit,10bit,12bit,16bit
        hdmi20_ctrl.hdmiout_vid_color_space <= "10";    --00:RGB; 01:YUV420; 10:YUV422; 11:YUV444
        hdmi20_ctrl.hdmiin_vid_reset        <= port_io_ctrl.hdmi20_ctrl.hdmiin_vid_reset; 
        hdmi20_ctrl.hdmiin_aud_reset        <= port_io_ctrl.hdmi20_ctrl.hdmiin_aud_reset;
        hdmi20_ctrl.hdmiin_dbg_reset        <= port_io_ctrl.hdmi20_ctrl.hdmiin_dbg_reset;
        hdmi20_ctrl.hdmiout_aud_disable     <= port_io_ctrl.hdmi20_ctrl.hdmiout_aud_disable;
        hdmi20_ctrl.hdmiout_aud_mute        <= port_io_ctrl.hdmi20_ctrl.hdmiout_aud_mute;
        hdmi20_ctrl.hdmiout_vid_reset       <= port_io_ctrl.hdmi20_ctrl.hdmiout_vid_reset;
        hdmi20_ctrl.hdmiout_aud_reset       <= port_io_ctrl.hdmi20_ctrl.hdmiout_aud_reset;
        hdmi20_ctrl.hdmiout_dbg_reset       <= port_io_ctrl.hdmi20_ctrl.hdmiout_dbg_reset;
        hdmi20_ctrl.mb_watchdog_disable     <= port_io_ctrl.hdmi20_ctrl.mb_watchdog_disable;
        hdmi20_src_sel  <= "0000" when port_io_ctrl.hdmi20_tx_src(4)= '1' and port_io_ctrl.hdmi20_tx_src(3 downto 0) = "1100" else   -- UHD proc 1
                           "0100" when port_io_ctrl.hdmi20_tx_src(4)= '1' and port_io_ctrl.hdmi20_tx_src(3 downto 0) = "1101" else   -- UHD proc 5
                           "1000" when port_io_ctrl.hdmi20_tx_src(4)= '1' and port_io_ctrl.hdmi20_tx_src(3 downto 0) = "1110" else   -- UHD proc 9
                           port_io_ctrl.hdmi20_tx_src(3 downto 0);       
        hdmi20_ctrl.hdmiout_EOTF            <= proc_out_ctrl_x16(conv_integer(hdmi20_src_sel)).st352m_trsf_chrctr;    
        hdmi20_ctrl.hdmiout_colorimetry     <= proc_out_ctrl_x16(conv_integer(hdmi20_src_sel)).st352m_colorimetry;
        
        hdmi20_tx_vid_data_Y                <= hdmi20_tx_vid_data(19 downto 10);    -- for debug only
        hdmi20_tx_vid_data_C                <= hdmi20_tx_vid_data(9 downto 0);      -- for debug only  
        
        hdmi20_rx_color_info(3 downto 2)    <= port_io_status.hdmi20_rx_status.colorimetry;
        hdmi20_rx_color_info(1 downto 0)    <= port_io_status.hdmi20_rx_status.EOTF;
        
        hdmi_top_inst: entity work.HDMI_TOP
        port map(
            iSYSTEM_RST             => hdmi20_sys_rst,                      --active high
            --tx video bus
            iTX_VID_RST             => '0',
            iTX_VID_CLK             => vid_proc_clk150m,                    --run at 150m    
            iTX_VID_EN              => hdmi20_tx_vid_ce,                    --clk & clk_en: clock of video bus,13.5M in sd;74.25M in hd;148.5M in 3g and 4k
            iTX_VID_DATA            => hdmi20_tx_vid_data,
            iTX_VID_FVH             => hdmi20_tx_vid_fvh,                   --aligned to  iTX_VID_DATA
            iTX_VID_STD             => hdmi20_tx_vid_std,
            --tx audio bus
            iTX_AUD_CLK48M          => lmh1983_clk49m152,                   --aud_clk 49.152M 
            iTX_AUD_RST             => '0',  --active high
            iTX_AUD_VALID           => hdmi20_tx_aud_valid,  
            iTX_AUD_CHAN            => hdmi20_tx_aud_chan,                  --max 8 audio channel in hdmi,compatible with 16 channels
            iTX_AUD_DATA            => hdmi20_tx_aud_data,                  --cuvz  & 24bit audio data
            
            oAXI_CLK_OUT            => open,                                --always is 100M,drive axi lite bus                
            iCLK_100M               => ddr64b_clk100m,                      -- only for microblaze and axi 
            iCLK_150M               => vid_proc_clk150m,                    --used as rx video and rx audio clock      
            --rx video bus 
            iRX_VID_RST             => '0',
            oRX_VID_EN              => hdmi20_rx_vid_ce,                    --13.5M in sd;74.25M in hd;148.5M in 3g and 4k
            oRX_VID_DATA            => hdmi20_rx_vid_data,                  --same as iTX_VID_DATA format
            oRX_VID_FVH             => hdmi20_rx_vid_fvh,
            oRX_VID_PRES            => hdmi20_rx_vid_pres,
            oRX_VID_STD             => hdmi20_rx_vid_std,                   -- generated by microblaze via register update
            oRX_VID_4K              => hdmi20_rx_vid_4k,                    --1:indicate rx video standard is 4K .0:none 4K
            --rx audio bus 
            iRX_AUD_RST             => '0',                                 --audio processor reset,active high
            oRX_AUD_VALID           => hdmi20_rx_aud_valid,                 --1: valid
            oRX_AUD_CHAN            => hdmi20_rx_aud_chan,                  --0, 1, 2, 3,.... 8, 9, 10, 11 <=> L1,L2,L3,L4,....R1,R2,R3, R4
            oRX_AUD_DATA            => hdmi20_rx_aud_data,                  --cuvz  & 24bit audio data    
            oRX_AUD_PRES            => hdmi20_rx_aud_pres,                  
            -----------  connect with register bus ---------------              
            iHDMI_CTRL              => hdmi20_ctrl,
            oHDMI_RX_STATE          => port_io_status.hdmi20_rx_status,
            oHDMI_TX_STATE          => port_io_status.hdmi20_tx_status,     --hdmi tx state register
            oMB_VERSION             => hdmi20_mc_version,                   --microblaze version,BCD code,yymmddss
            oHDMI_STATE_UPDATED     => open,                                --high indicate hdmi oHDMI_RX_STATE and oHDMI_TX_STATE have changed,need read them
            -----------------------  iic bus ----------------------- 
            iIIC_BUS_CTRL           => hdmi20_i2c_bus_ctrl,                 --bit0:ctrl_en
                                                                            --bit1:init_irq
                                                                            --bit2:cmd_trig; trigger on rising edge of cmd_trig
                                                                            --bit3:r/w  0:write; 1:read
                                                                            --bit15-8: slv_addr
                                                                            --bit23-16:reg_addr
                                                                            --bit31-24:wr_data
            oIIC_BUS_BUSY           => hdmi20_i2c_bus_busy,                 --1:iic bus is busy
            oIIC_BUS_RDATA          => hdmi20_i2c_bus_rdata,                --0: iic read data
            
            -----------------------  lm0397 mode config ----------------------- 
            iLM0397_MODE            => sdi_sub_eq0cd1(9 downto 2),          --1:cd; 0:eq;
            
            ---------------------------------------------------------
            --external port
            ---------------------------------------------------------
            -----------------------SI5324 related signal-------------------
            iTX_MGTREFCLK1_P        => iMGTREFCLKP_228(1),                  --from si5324 clkout1,61.25M in sd,148.5M in other standards
            iTX_MGTREFCLK1_N        => iMGTREFCLKN_228(1),
            iSI5324_LOL             => exp_iSI5324_LOL,                     --si5324 pll loss of lock,0:pll locked; 1:pll unlocked
            oSI5324_RST_N           => exp_oSI5324_RST,                     --active low,to si5324 reset port
            ---------------------hdmi tx port to hdmi cable------------------------
            oTX_TMDS_CLK_P          => sTX_TMDS_CLK_P,                      --to hdmi clk channel
            oTX_TMDS_CLK_N          => sTX_TMDS_CLK_N,
            oTX_TMDS_OUT_P          => oMGTHTXP_228(2 downto 0),            --to hdmi data channel
            oTX_TMDS_OUT_N          => oMGTHTXN_228(2 downto 0),
            oTX_TMDS_CLK            => hdmi20_tx_tmds_clk,                  --frequency equal to oTX_TMDS_CLK_P/N
            ioTX_DDC_SCL            => ioJ14_P33,                           --to ddc channel
            ioTX_DDC_SDA            => ioJ14_P32,
            iTX_HDMI_HPD            => hdmi20_tx_hpd,                       --from hdmi cable hot plug  ,active low             
            ---------------------dru clock ---------------------------- 
            iDRU_CLK_IN_P           => iMGTREFCLKP_226(0),                  --dru clk,from other GTE
            iDRU_CLK_IN_N           => iMGTREFCLKN_226(0),                  --dru clk,from other GTE        
            ---------------------hdmi rx/tx differential polarity control----------------------------  
            --0: Not inverted.  RXP is positive and RXN is negative.
            --1: Inverted.      RXP is negative and RXN is positive.
            rxpolarity_in           => hdmi20_polarity,       
            txpolarity_in           => hdmi20_polarity,
            ---------------------hdmi rx port from cable----------------------------      
            iRX_MGTREFCLK0_P        => iMGTREFCLKP_228(0),                  --from hdmi clk channel
            iRX_MGTREFCLK0_N        => iMGTREFCLKN_228(0),
            iRX_TMDS_IN_P           => iMGTHRXP_228(2 downto 0),            --from hdim data channel
            iRX_TMDS_IN_N           => iMGTHRXN_228(2 downto 0),
            ioRX_DDC_SCL            => ioJ14_P73,                           --rx ddc channel
            ioRX_DDC_SDA            => ioJ14_P72,
            oRX_HDMI_HPD            => hdmi20_rx_hpd,                       --when iRX_DET_IN assert,oRX_HDMI_HPD output high
            iRX_DET_IN              => exp_iHDMI_RX_SRC_DETn,               --detect hdmi 5v,active low
            --------------------hdmi rx recovered clock----------------------
            oRX_TMDS_CLK            => hdmi20_rx_tmds_clk,                  --singal port clock
            oRX_TMDS_CLK_P          => open,                                --differential clock;HDMI recovered clock,from vphy rx_tmds_clk port
            oRX_TMDS_CLK_N          => open,
             
            ---------------------EXT IIC TO OFFCHIP SI5324 and dp159 ------------------------------------------
            ioEXT_IIC_SCL           => ioJ14_P36,
            ioEXT_IIC_SDA           => ioJ14_P35,  
            
            iUART_RX                => iSER_RX,  --for microblaze debug
            oUART_TX                => hdmi20_dbg_ser_tx,
           
            ---------------------Debug Ports  ------------------------------------------  
            iDEBUG                  => (others=>'0')
        );
        -- SI5324 Ref Clock
        lmh1983_muxclk_sel(0)   <=vidStd_is_framerate_whole(hdmi20_tx_vid_std) or vidStd_is_rate_SD(hdmi20_tx_vid_std);
        OBUFDS_SI5324_REFCLK: OBUFDS
        port map (
            O   => oJ14_P69_LVDS_P,
            OB  => oJ14_P70_LVDS_N,
            I   => lmh1983_muxclk148m(0) 
        );
         
        -- HDMI Tx TMDS Clock
        oJ14_P29_LVDS_P <= sTX_TMDS_CLK_P;      
        oJ14_P30_LVDS_N <= sTX_TMDS_CLK_N;
                    
        -- Other IOs
        ioJ14_P38   <= hdmi20_tx_cec;       hdmi20_tx_cec   <= '1';             
        ioJ14_P39   <= 'Z';                 hdmi20_tx_hpd   <= ioJ14_P39;       
        ioJ14_P78   <= 'Z';                 hdmi20_rx_cec   <= ioJ14_P78;       
        ioJ14_P79   <= hdmi20_rx_hpd;
        
        exp_oHDMI_RX_I2C_EN <= '1';             -- Active-high repeater enable input
        exp_oHDMI_TX_EN     <= exp_oSI5324_RST; -- Operation enable/reset pin   OE = L: Power-down mode OE = H: Normal operation. Must have at least 100us low after power up!
        -- exp_iHDMI_TX_HPD_SRC :    TX_HDMI_HPD signal from SN65DP159. should be the same as "hdmi20_tx_hpd" port but it goes through an IO expander
        -- exp_iSI5324_INT_C1B  :    Not used.   This pin functions as a device interrupt output or an alarm output for CKIN1.
 
    end generate hdmi20_gen;
    
    hdmi20_disable: if gHDMI20_EN='0' generate
    
        OBUFDS_SI5324_REFCLK: OBUFDS
        port map (
            O   => oJ14_P69_LVDS_P,
            OB  => oJ14_P70_LVDS_N,
            I   => '0'
        );
        
        OBUFDS_HDMI_TX_TMDSCLK: OBUFDS
        port map (
            O   => oJ14_P29_LVDS_P,
            OB  => oJ14_P30_LVDS_N,
            I   => '0'
        );
        
    end generate hdmi20_disable;

    ----------------------------------------------------------------------------------
    -- SFP (VOIP)
    ----------------------------------------------------------------------------------
    -- reset for VOIP must be asserted until the 156.25MHz clock is stable
    process(sys_clk50m)
    begin
        if (sys_clk50m'event and sys_clk50m='1') then
            if (sys_reset='1' or i2c_init_done='0') then
                voip_rst_cnt    <= (others=>'1');
            elsif (voip_sys_rst='1' and sys_timer_1s='1') then
                voip_rst_cnt    <= voip_rst_cnt - '1';
            end if;
        end if;
    end process;
    voip_sys_rst    <= voip_rst_cnt(voip_rst_cnt'high);
    dual_voip_top_inst:entity work.dual_voip_top
    generic map(
        gSFP1_ENABLE            => gSFP_EN(0),
        gSFP1_RX_STRM_EN        => gSFP1_RX_EN,
        gSFP1_TX_STRM_EN        => gSFP1_TX_EN,
        gSFP1_RX_BUFF_EN        => "000000",
        gSFP2_ENABLE            => gSFP_EN(1),         -- note: for enable SFP2, SFP1 must be enabled
        gSFP2_RX_STRM_EN        => gSFP2_RX_EN,
        gSFP2_TX_STRM_EN        => gSFP2_TX_EN,
        gSFP2_RX_BUFF_EN        => "000000",
        gSD_BUS_20b             => '0'                  -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
        )
    port map(
        -----------------------------------------------------
        -- General
        -----------------------------------------------------   
        iSYS_RST                => voip_sys_rst,
        iAXI_ACLK               => sys_clk50m,          -- AXI Lite Clock, DRP clock etc, like 50MHz  
        iREF_CLK27M             => lmh1983_clk27m,
        -- rtp timestamp
        iRTP_TS_CLK_VID         => rtp_ts_clk_vid,
        iRTP_TS_VALUE_VID_2022  => rtp_ts_value_vid_2022,
        iRTP_TS_VALUE_VID_2110  => rtp_ts_value_vid_2110,
        iRTP_TS_CLK_AUD         => rtp_ts_clk_aud,
        iRTP_TS_VALUE_AUD       => rtp_ts_value_aud,
        -----------------------------------------------------
        -- Micro Controller
        -----------------------------------------------------  
        iMC_CLK                 => ddr64b_clk100m,              -- Microblaze Clock, like 100MHz
        iMC_SER_RX              => iSER_RX,                     -- Microblaze debug serial port 
        oMC_SER_TX              => voip_dbg_ser_tx,             -- Microblaze debug serial port
        oMC_VERSION             => voip_mc_version,
                    
        -----------------------------------------------------
        -- GTH Ports
        -----------------------------------------------------
        iMGTREFCLKP             => iMGTREFCLKP_226(0),
        iMGTREFCLKN             => iMGTREFCLKN_226(0),
        iSFP1_MGTHRXP           => iMGTHRXP_226(2),
        iSFP1_MGTHRXN           => iMGTHRXN_226(2),
        oSFP1_MGTHTXP           => oMGTHTXP_226(2),
        oSFP1_MGTHTXN           => oMGTHTXN_226(2),
        iSFP2_MGTHRXP           => iMGTHRXP_226(3),
        iSFP2_MGTHRXN           => iMGTHRXN_226(3),
        oSFP2_MGTHTXP           => oMGTHTXP_226(3),
        oSFP2_MGTHTXN           => oMGTHTXN_226(3),
        
        iVID_CE                 => vid_ce_clk150m,  -- video clock enable for each standard running under iPROC_CLK150M
        -----------------------------------------------------
        -- SFP1
        -----------------------------------------------------
        -- sfp ports
        iSFP1_LOSS              => exp_iSFP1_LOS,
        iSFP1_MOD_ABSENT        => exp_iSFP1_MOD_ABSENT,
        iSFP1_TX_FAULT          => exp_iSFP1_TX_FAULT,
        oSFP1_TX_DISABLE        => exp_oSFP1_TX_DISABLE,
        -- axis status
        iSFP1_RX_PKT_NUM_CLR    => sfp1_rx_pkt_num_clr,         -- active high to clear oSFP_RX_PKT_NUM
        oSFP1_RX_PKT_NUM        => sfp1_rx_pkt_num,             -- total packets received
        oSFP1_RX_BANDWIDTH      => sfp1_rx_bandwidth,           -- rx bandwidth, active data counted within 10000 clocks (Mbps)
        oSFP1_RX_ACTIVE         => sfp1_rx_active,              -- indicate if there is active stream packet within 1s time window.
        oSFP1_TX_BANDWIDTH      => sfp1_tx_bandwidth,           -- tx bandwidth, active data counted within 10000 clocks (Mbps)
        oSFP1_TX_ACTIVE         => sfp1_tx_active,              -- indicate if there is active stream packet within 1s time window.
        -- Video Rx Stream (only array 0-5 are useful)
            -- Auto Scan Interface
        iSFP1_SCAN_HOST_CLK     => axi_aclk,
        iSFP1_SCAN_ENABLE       => sfp1_voip_ctrl.rx_scan_enable,       -- enable auto scan 
        iSFP1_SCAN_TRIGGER      => sfp1_voip_ctrl.rx_scan_trigger,      -- low-to-high to trigger a scan
        oSFP1_SCAN_RUNNING      => sfp1_voip_status.rx_scan_running,    -- high to indicate scan is running
        iSFP1_SCAN_RAM_ADDR     => sfp1_voip_ctrl.rx_scan_ram_addr,     -- RAM read address
        oSFP1_SCAN_RAM_DATA     => sfp1_voip_status.rx_scan_ram_data,
            -- filter control
        iSFP1_RX_VID_STRM_MASK  => sfp1_rx_vid_strm_mask,       -- eth filter mask enable bits
        iSFP1_RX_VID_ETH_CFG    => sfp1_rx_vid_eth_cfg,         -- eth configuration for filtering proper video stream packets
            -- video stream
        iSFP1_RX_VID_CLK        => (others=>vid_proc_clk150m),
        oSFP1_RX_VID_CE         => sfp1_rx_clk_en,
        oSFP1_RX_VID_DATA       => sfp1_rx_data,
        oSFP1_RX_VID_PRES       => sfp1_rx_pres,     
        oSFP1_RX_VID_STD        => sfp1_rx_vid_std,
        oSFP1_RX_VID_BUFF_FULL  => open,   
            -- eth info
        oSFP1_RX_RTP_SEQ_NUM    => sfp1_rx_rtp_seq_num,
        oSFP1_RX_RTP_SEQ_NUM_ERR=> sfp1_rx_rtp_seq_num_err,             -- Seq Num Error Counter, reset by iETH_PKT_NUM_CLR
        oSFP1_RX_RTP_TIMESTAMP  => sfp1_rx_rtp_timestamp,
        iSFP1_RX_VID_PKT_NUM_CLR=> sfp1_rx_vid_pkt_num_clr,
        oSFP1_RX_VID_PKT_NUM    => sfp1_rx_vid_pkt_num,                 -- Video packet number for each streaming
        oSFP1_RX_VID_HBRMP_HD   => sfp1_rx_vid_hbrmp_hd,                -- Video HBRMP header info
        -- Video Tx Stream (only array 0-5 are useful)
            -- timestamp (identical for all channels)
--        iSFP1_TX_RTP_TS_CLK     => sfp1_tx_rtp_ts_clk,
--        iSFP1_TX_RTP_TIMESTAMP  => sfp1_tx_rtp_timestamp,
            -- controls
        iSFP1_TX_DST_MAC_SEL    => sfp1_tx_dst_mac_sel,                 -- select dst_mac's source, '0' set by MC; '1' set by register
        iSFP1_TX_VID_STRM_EN    => sfp1_tx_vid_strm_en,                 -- tx video streaming enable
        iSFP1_TX_VID_STRM_2110  => (others=>'0'),
        iSFP1_TX_VID_ETH_CFG    => sfp1_tx_vid_eth_cfg,                 -- video packets header configurations
            -- video stream
        iSFP1_TX_VID_CLK        => sfp1_tx_clk,    
        iSFP1_TX_VID_CE         => sfp1_tx_clk_en,
        iSFP1_TX_VID_DATA       => sfp1_tx_data,
        iSFP1_TX_VID_PRES       => (others=>'1'),
        iSFP1_TX_VID_STD        => sfp1_tx_vid_std, 
            -- audio stream (for ST2110)
        iSFP1_TX_AUD_CLK        => (others=>'0'), 
        iSFP1_TX_AUD_VALID      => (others=>'0'), 
        iSFP1_TX_AUD_CHAN       => (others=>(others=>'0')), 
        iSFP1_TX_AUD_DATA       => (others=>(others=>'0')), 
        iSFP1_TX_AUD_CUVZ       => (others=>(others=>'0')), 
        -----------------------------------------------------
        -- SFP2
        -----------------------------------------------------
        -- sfp ports
        iSFP2_LOSS              => exp_iSFP2_LOS,
        iSFP2_MOD_ABSENT        => exp_iSFP2_MOD_ABSENT,
        iSFP2_TX_FAULT          => exp_iSFP2_TX_FAULT,
        oSFP2_TX_DISABLE        => exp_oSFP2_TX_DISABLE,
        -- axis status
        iSFP2_RX_PKT_NUM_CLR    => sfp2_rx_pkt_num_clr,         -- active high to clear oSFP_RX_PKT_NUM
        oSFP2_RX_PKT_NUM        => sfp2_rx_pkt_num,             -- total packets received
        oSFP2_RX_BANDWIDTH      => sfp2_rx_bandwidth,           -- rx bandwidth, active data counted within 10000 clocks (Mbps)
        oSFP2_RX_ACTIVE         => sfp2_rx_active,              -- indicate if there is active stream packet within 1s time window.
        oSFP2_TX_BANDWIDTH      => sfp2_tx_bandwidth,           -- tx bandwidth, active data counted within 10000 clocks (Mbps)
        oSFP2_TX_ACTIVE         => sfp2_tx_active,              -- indicate if there is active stream packet within 1s time window.   
        -- Video Rx Stream (only array 0-5 are useful)
            -- Auto Scan Interface
        iSFP2_SCAN_HOST_CLK     => axi_aclk, 
        iSFP2_SCAN_ENABLE       => sfp2_voip_ctrl.rx_scan_enable,       -- enable auto scan
        iSFP2_SCAN_TRIGGER      => sfp2_voip_ctrl.rx_scan_trigger,      -- low-to-high to trigger a scan
        oSFP2_SCAN_RUNNING      => sfp2_voip_status.rx_scan_running,    -- high to indicate scan is running
        iSFP2_SCAN_RAM_ADDR     => sfp2_voip_ctrl.rx_scan_ram_addr,     -- RAM read address
        oSFP2_SCAN_RAM_DATA     => sfp2_voip_status.rx_scan_ram_data,
            -- filter control
        iSFP2_RX_VID_STRM_MASK  => sfp2_rx_vid_strm_mask,       -- eth filter mask enable bits
        iSFP2_RX_VID_ETH_CFG    => sfp2_rx_vid_eth_cfg,         -- eth configuration for filtering proper video stream packets
            -- video stream
        iSFP2_RX_VID_CLK        => (others=>vid_proc_clk150m),
        oSFP2_RX_VID_CE         => sfp2_rx_clk_en,
        oSFP2_RX_VID_DATA       => sfp2_rx_data,
        oSFP2_RX_VID_PRES       => sfp2_rx_pres,     
        oSFP2_RX_VID_STD        => sfp2_rx_vid_std,
        oSFP2_RX_VID_BUFF_FULL  => open,   
            -- eth info
        oSFP2_RX_RTP_SEQ_NUM    => sfp2_rx_rtp_seq_num,
        oSFP2_RX_RTP_SEQ_NUM_ERR=> sfp2_rx_rtp_seq_num_err,             -- active high to indicate sequency number error (hold 16 clocks)
        oSFP2_RX_RTP_TIMESTAMP  => sfp2_rx_rtp_timestamp,
        iSFP2_RX_VID_PKT_NUM_CLR=> sfp2_rx_vid_pkt_num_clr,
        oSFP2_RX_VID_PKT_NUM    => sfp2_rx_vid_pkt_num,                 -- Video packet number for each streaming
        oSFP2_RX_VID_HBRMP_HD   => sfp2_rx_vid_hbrmp_hd,                -- Video HBRMP header info
        -- Video Tx Stream (only array 0-5 are useful)
            -- timestamp (identical for all channels)
--        iSFP2_TX_RTP_TS_CLK     => sfp2_tx_rtp_ts_clk,
--        iSFP2_TX_RTP_TIMESTAMP  => sfp2_tx_rtp_timestamp,
            -- controls
        iSFP2_TX_DST_MAC_SEL    => sfp2_tx_dst_mac_sel,                 -- select dst_mac's source, '0' set by MC; '1' set by register
        iSFP2_TX_VID_STRM_EN    => sfp2_tx_vid_strm_en,                 -- tx video streaming enable
        iSFP2_TX_VID_STRM_2110  => (others=>'0'),
        iSFP2_TX_VID_ETH_CFG    => sfp2_tx_vid_eth_cfg,                 -- video packets header configurations
            -- video stream
        iSFP2_TX_VID_CLK        => sfp2_tx_clk,
        iSFP2_TX_VID_CE         => sfp2_tx_clk_en,
        iSFP2_TX_VID_DATA       => sfp2_tx_data,
        iSFP2_TX_VID_PRES       => (others=>'1'),
        iSFP2_TX_VID_STD        => sfp2_tx_vid_std,
            -- audio stream (for ST2110)
        iSFP2_TX_AUD_CLK        => (others=>'0'), 
        iSFP2_TX_AUD_VALID      => (others=>'0'), 
        iSFP2_TX_AUD_CHAN       => (others=>(others=>'0')), 
        iSFP2_TX_AUD_DATA       => (others=>(others=>'0')), 
        iSFP2_TX_AUD_CUVZ       => (others=>(others=>'0')),
        
        -- ETH RX Buffer control
        iSFP1_RX_BUFF_EN        => (others=>'0'),
        iSFP1_RX_BUFF_FRM       => (others=>(others=>'0')),
        iSFP2_RX_BUFF_EN        => (others=>'0'),
        iSFP2_RX_BUFF_FRM       => (others=>(others=>'0')),
        
        -- DDR32 APP Interface
        iAPP_CLK            => app_clk_32,
        oAPP_WR_REQ         => app_client_wr_req32,
        iAPP_WR_ACK         => app_client_wr_ack32,
        oAPP_WR_ADDR        => app_client_wr_addr32,
        oAPP_WR_DATA        => app_client_wr_data32,
        oAPP_RD_REQ         => app_client_rd_req32,
        iAPP_RD_ACK         => app_client_rd_ack32,
        oAPP_RD_ADDR        => app_client_rd_addr32,
        iAppRdDataVal       => app_client_rd_dvalid32,
        iAPP_RD_DATA        => app_client_rd_data32
        
    );
    
    -- RTP timestamp: video running based on 90KHz; audio running based on 48KHz
    rtp_ts_clk_vid  <= lmh1983_clk27m;
    rtp_ts_clk_aud  <= lmh1983_clk49m152;
    rtp_timestamp_gen_inst: entity work.rtp_timestamp_gen
    port map(
        iSYS_RST        => voip_sys_rst,  -- system reset
        iTS_RESET       => board_cfg_ctrl.interrupt_enable(0),  -- low-to-high to reset to init value
        -- Video Timestamp
        iCLK27M         => rtp_ts_clk_vid,
        iTS_INIT_VID    => board_cfg_ctrl.dbg_reg_ctrl1,
        oRTP_TS_VID_90K => rtp_ts_value_vid_2110,
        oRTP_TS_VID_27M => rtp_ts_value_vid_2022,
        -- Audio Timestamp
        iCLK48M         => rtp_ts_clk_aud,
        iTS_INIT_AUD    => board_cfg_ctrl.dbg_reg_ctrl2,
        oRTP_TS_AUD     => rtp_ts_value_aud
    );    
    
    -- timestamp
    process(lmh1983_clk27m)
    begin
        if (lmh1983_clk27m'event and lmh1983_clk27m='1') then
            timestamp_cnt   <= timestamp_cnt + '1';
        end if;
    end process;
    sfp1_tx_rtp_ts_clk      <= lmh1983_clk27m;
    sfp1_tx_rtp_timestamp   <= timestamp_cnt;
    sfp2_tx_rtp_ts_clk      <= lmh1983_clk27m;
    sfp2_tx_rtp_timestamp   <= timestamp_cnt;
    
    -- registers assignments
    sfp1_rx_pkt_num_clr             <= sfp1_voip_ctrl.rx_pkt_num_reset;
    sfp1_voip_status.rx_pkt_num     <= sfp1_rx_pkt_num;
    sfp1_voip_status.rx_bandwidth   <= sfp1_rx_bandwidth;
    sfp1_voip_status.rx_active      <= sfp1_rx_active;
    sfp1_voip_status.tx_bandwidth   <= sfp1_tx_bandwidth;
    sfp1_voip_status.tx_active      <= sfp1_tx_active;
    sfp1_reg_stream: for i in 0 to 5 generate
        sfp1_rx_vid_strm_mask(i)    <= sfp1_voip_ctrl.rx_ctrl_x6(i).filter_mask_en;
        sfp1_rx_vid_eth_cfg(i)      <= sfp1_voip_ctrl.rx_ctrl_x6(i).eth_filter_para;
        sfp1_rx_vid_pkt_num_clr(i)  <= sfp1_voip_ctrl.rx_ctrl_x6(i).vid_pkt_num_clr;
        sfp1_voip_status.rx_status_x6(i).vid_pres       <= sfp1_rx_pres(i);
        sfp1_voip_status.rx_status_x6(i).vid_std        <= sfp1_rx_vid_std(i);
        sfp1_voip_status.rx_status_x6(i).vid_pkt_num    <= sfp1_rx_vid_pkt_num(i);
        sfp1_voip_status.rx_status_x6(i).rtp_seq_num    <= sfp1_rx_rtp_seq_num(i);
        sfp1_voip_status.rx_status_x6(i).rtp_seq_num_err<= sfp1_rx_rtp_seq_num_err(i);
        sfp1_voip_status.rx_status_x6(i).rtp_timestamp  <= sfp1_rx_rtp_timestamp(i);
        sfp1_voip_status.rx_status_x6(i).vid_hbrmp_hd   <= sfp1_rx_vid_hbrmp_hd(i);
        
        sfp1_tx_src(i)              <= sfp1_voip_ctrl.tx_ctrl_x6(i).tx_src;
        sfp1_tx_vid_strm_en(i)      <= sfp1_voip_ctrl.tx_ctrl_x6(i).tx_en;
        sfp1_tx_dst_mac_sel(i)      <= sfp1_voip_ctrl.tx_ctrl_x6(i).tx_dst_mac_sel;
        sfp1_tx_vid_eth_cfg(i)      <= sfp1_voip_ctrl.tx_ctrl_x6(i).eth_config_para;
    end generate sfp1_reg_stream;

    sfp2_rx_pkt_num_clr             <= sfp2_voip_ctrl.rx_pkt_num_reset;
    sfp2_voip_status.rx_pkt_num     <= sfp2_rx_pkt_num;
    sfp2_voip_status.rx_bandwidth   <= sfp2_rx_bandwidth;
    sfp2_voip_status.rx_active      <= sfp2_rx_active;
    sfp2_voip_status.tx_bandwidth   <= sfp2_tx_bandwidth;
    sfp2_voip_status.tx_active      <= sfp2_tx_active;
    sfp2_reg_stream: for i in 0 to 5 generate
        sfp2_rx_vid_strm_mask(i)    <= sfp2_voip_ctrl.rx_ctrl_x6(i).filter_mask_en;
        sfp2_rx_vid_eth_cfg(i)      <= sfp2_voip_ctrl.rx_ctrl_x6(i).eth_filter_para;
        sfp2_rx_vid_pkt_num_clr(i)  <= sfp2_voip_ctrl.rx_ctrl_x6(i).vid_pkt_num_clr;
        sfp2_voip_status.rx_status_x6(i).vid_pres       <= sfp2_rx_pres(i);
        sfp2_voip_status.rx_status_x6(i).vid_std        <= sfp2_rx_vid_std(i);
        sfp2_voip_status.rx_status_x6(i).vid_pkt_num    <= sfp2_rx_vid_pkt_num(i);
        sfp2_voip_status.rx_status_x6(i).rtp_seq_num    <= sfp2_rx_rtp_seq_num(i);
        sfp2_voip_status.rx_status_x6(i).rtp_seq_num_err<= sfp2_rx_rtp_seq_num_err(i);
        sfp2_voip_status.rx_status_x6(i).rtp_timestamp  <= sfp2_rx_rtp_timestamp(i);
        sfp2_voip_status.rx_status_x6(i).vid_hbrmp_hd   <= sfp2_rx_vid_hbrmp_hd(i);
        
        sfp2_tx_src(i)              <= sfp2_voip_ctrl.tx_ctrl_x6(i).tx_src;
        sfp2_tx_vid_strm_en(i)      <= sfp2_voip_ctrl.tx_ctrl_x6(i).tx_en;
        sfp2_tx_dst_mac_sel(i)      <= sfp2_voip_ctrl.tx_ctrl_x6(i).tx_dst_mac_sel;
        sfp2_tx_vid_eth_cfg(i)      <= sfp2_voip_ctrl.tx_ctrl_x6(i).eth_config_para;
    end generate sfp2_reg_stream;    
    
    ----------------------------------------------------------------------------------
    -- CMPST
    ----------------------------------------------------------------------------------
    cmpst_tx_clk    <= lmh1983_clk27m;
    cmpst_top_inst: entity work.cmpst_top
    Port map ( 
        iSYSTEM_RST         => sys_reset,  --active high
        iCLK_27M            => lmh1983_clk27m,        
        
        --rx video bus   
        oRX_VID_CLK         => cmpst_rx_clk,  --27m
        oRX_VID_DATA        => cmpst_rx_data,
        oRX_VID_PRES        => cmpst_rx_pres,
        oRX_VID_STD         => cmpst_rx_std,
        oRX_VID_FVH         => cmpst_rx_fvh,
        --cmpst rx external pins
        iCMPST_RX_CLK       => iVAOP_DEC_CLK,  --27M in sd
        iCMPST_RX_DATA      => iVAOP_DEC_Y_IN,      
        
        --tx video bus
        iTX_VID_CLK         => cmpst_tx_clk,  --27m from lmh1983
        iTX_VID_STD         => cmpst_tx_std,
        iTX_VID_DATA        => cmpst_tx_data,--10bit sd     
        --cmpst tx external pins    
        oCMPST_TX_CLK       => oVAOP_ENC_CLK_OUT,  --through oddr 27m
        oCMPST_TX_DATA      => oVAOP_ENC_Y_OUT       
     );
     
     port_io_status.cmpst_rx_pres       <= cmpst_rx_pres;
     port_io_status.cmpst_rx_fmt_n0p1   <= '1' when cmpst_rx_std = vidStd_SD_625 else '0';
    
    ----------------------------------------------------------------------------------
    -- MGT Buffer IO
    ----------------------------------------------------------------------------------
    mgtio_bufio_inst: entity work.mgt_io_buffer
    generic map(
        gBUFIO_MGT224_CLK   => gBUFIO_MGT224_CLK,
        gBUFIO_MGT224_RX    => gBUFIO_MGT224_RX,
        gBUFIO_MGT224_TX    => gBUFIO_MGT224_TX,
        gBUFIO_MGT225_CLK   => gBUFIO_MGT225_CLK,
        gBUFIO_MGT225_RX    => gBUFIO_MGT225_RX,
        gBUFIO_MGT225_TX    => gBUFIO_MGT225_TX,
        gBUFIO_MGT226_CLK   => gBUFIO_MGT226_CLK,
        gBUFIO_MGT226_RX    => gBUFIO_MGT226_RX,
        gBUFIO_MGT226_TX    => gBUFIO_MGT226_TX,
        gBUFIO_MGT227_CLK   => gBUFIO_MGT227_CLK,
        gBUFIO_MGT227_RX    => gBUFIO_MGT227_RX,
        gBUFIO_MGT227_TX    => gBUFIO_MGT227_TX,
        gBUFIO_MGT228_CLK   => gBUFIO_MGT228_CLK,
        gBUFIO_MGT228_RX    => gBUFIO_MGT228_RX,
        gBUFIO_MGT228_TX    => gBUFIO_MGT228_TX
        )
    port map ( 
        -- MGTH 224
        iMGTREFCLKP_224     => iMGTREFCLKP_224,
        iMGTREFCLKN_224     => iMGTREFCLKN_224,
        iMGTHRXP_224        => iPCIe_RX_p(7 downto 4),
        iMGTHRXN_224        => iPCIe_RX_n(7 downto 4),
        oMGTHTXP_224        => oPCIe_TX_p(7 downto 4),
        oMGTHTXN_224        => oPCIe_TX_n(7 downto 4),
        oMGTREFCLKO_224     => mgtrefclko_224,          -- bufds output
        -- MGTH 225
        iMGTREFCLKP_225     => (iMGTREFCLK1P_225 & iPCIe_REFCLK_p),
        iMGTREFCLKN_225     => (iMGTREFCLK1N_225 & iPCIe_REFCLK_n),
        iMGTHRXP_225        => iPCIe_RX_p(3 downto 0),
        iMGTHRXN_225        => iPCIe_RX_n(3 downto 0),
        oMGTHTXP_225        => oPCIe_TX_p(3 downto 0),
        oMGTHTXN_225        => oPCIe_TX_n(3 downto 0),
        oMGTREFCLKO_225     => mgtrefclko_225,          -- bufds output
        -- MGTH 226
        iMGTREFCLKP_226     => iMGTREFCLKP_226,
        iMGTREFCLKN_226     => iMGTREFCLKN_226,
        iMGTHRXP_226        => iMGTHRXP_226,
        iMGTHRXN_226        => iMGTHRXN_226,
        oMGTHTXP_226        => oMGTHTXP_226,
        oMGTHTXN_226        => oMGTHTXN_226,
        oMGTREFCLKO_226     => mgtrefclko_226,          -- bufds output
        -- MGTH 227
        iMGTREFCLKP_227     => iMGTREFCLKP_227,
        iMGTREFCLKN_227     => iMGTREFCLKN_227,
        iMGTHRXP_227        => iMGTHRXP_227,
        iMGTHRXN_227        => iMGTHRXN_227,
        oMGTHTXP_227        => oMGTHTXP_227,
        oMGTHTXN_227        => oMGTHTXN_227,
        oMGTREFCLKO_227     => mgtrefclko_227,          -- bufds output
        -- MGTH 228
        iMGTREFCLKP_228     => iMGTREFCLKP_228,
        iMGTREFCLKN_228     => iMGTREFCLKN_228,
        iMGTHRXP_228        => iMGTHRXP_228,
        iMGTHRXN_228        => iMGTHRXN_228,
        oMGTHTXP_228        => oMGTHTXP_228,
        oMGTHTXN_228        => oMGTHTXN_228,
        oMGTREFCLKO_228     => mgtrefclko_228           -- bufds output
    );

    ----------------------------------------------------------------------------------
    -- Alarms
    ----------------------------------------------------------------------------------
    alarm_debug_status.alarm(0)     <= '1' when pcie_curr_speed/="100" else '0';    -- 001b=2.5GT/s; 010b=5GT/s; 100b=8GT/s
    alarm_debug_status.alarm(1)     <= '1' when pcie_nego_width/="1000" else '0';   -- 0100b = x4; 1000b = x8
    alarm_debug_status.alarm(2)     <= (not led_clk_freq_ok);
    alarm_debug_status.alarm(3)     <= (not ddr64b_init_done);
    alarm_debug_status.alarm(4)     <= '0'; -- authorization
    alarm_debug_status.alarm(5)     <= board_cfg_status.temp_status(1);                 -- temperature hot
    alarm_debug_status.alarm(6)     <= '1' when board_cfg_status.fan_rpm_status="1111" else '0';    -- fan stopped
    alarm_debug_status.alarm(8)     <= '1' when board_cfg_status.product_type(11 downto 8)="0000" else '0'; -- sub-board 1
    alarm_debug_status.alarm(9)     <= '1' when board_cfg_status.product_type(15 downto 12)="0000" else '0'; -- sub-board 2
    alarm_debug_status.alarm(10)    <= '0'; -- sub-board 3
    alarm_debug_status.alarm(11)    <= '0'; -- daughter card
    
    alarm_debug_status.alarm(16)    <= exp_iSFP1_MOD_ABSENT when main_board_type="01" else '0';
    alarm_debug_status.alarm(17)    <= exp_iSFP2_MOD_ABSENT when main_board_type="01" else '0';
    
    alarm_debug_status.alarm(32)    <= '1' when board_cfg_status.sys_ref_status/="11" else '0';    -- system is not locked
    alarm_debug_status.alarm(33)    <= not board_cfg_status.gl_pres;
    
    alarm_bandwidth: for i in 0 to 13 generate
        alarm_debug_status.alarm(96+i)  <= proc_buff_status_x16(i).err_flags(0);    -- bandwidth error
    end generate alarm_bandwidth;
    
    alarm_ql2si_phase: for i in 0 to 2 generate
    each_link: for j in 0 to 3 generate
        alarm_debug_status.alarm(112+4*i+j) <= '1' when (proc_buff_ctrl_x16(i).buff_mode="10" and proc_in_ctrl_x16(i).quad_link_enable='1' and proc_in_ctrl_x16(i).quad_link_sq0si1='1' and 
                                                         proc_in_status_x16(4*i+j).sig_pres='1' and proc_in_status_x16(i).ql2si_phase_status(2*j+1 downto 2*j)/="00") else '0';
    end generate each_link;
    end generate alarm_ql2si_phase;
    
    alarm_sig_status: for i in 0 to 13 generate
        alarm_debug_status.alarm(128+i) <= '1' when (proc_in_status_x16(i).sig_pres='0' and proc_buff_ctrl_x16(i).buff_mode="10") else '0';
        alarm_debug_status.alarm(144+i) <= '1' when (proc_in_status_x16(i).frmt_err_flag='1' and proc_buff_ctrl_x16(i).buff_mode="10") else '0';
    end generate alarm_sig_status;
    
    -------------------------Analog Audio MIC preamp--------------------------
    PGA2505_CTRL_inst : entity work.PGA2505_CTRL
    Port map(
        iCLK100M            => ddr64b_clk100m,          --100M
        iSYS_RST            => sys_reset,        
        iTRIG               => port_io_ctrl.mic_para_trig,              --rising edge
        
        iMIC48V_ON_L        => port_io_ctrl.mic_48v_on_L,          --PGA2502_1->GPO2.magic power 48v switch. 1:on; 0:off
        iMIC48V_ON_R        => port_io_ctrl.mic_48v_on_R,          --PGA2502_2->GPO2.magic power 48v switch. 1:on; 0:off
        iMIC_LINEIN_SEL     => port_io_ctrl.mic_linein_sel,        --PGA2502_1->GPO1. 0: line in; 1:mic 
        iGPO                => "00000",                           -- PGA2502_1->GPO4/3 & PGA2502_2->GPO4/3/1,unused
        iAMP_GAIN_L         => port_io_ctrl.mic_gain_L,   -- PGA2502_1->Preamplifier Gain£¬where N = G[5:0]DEC
        iAMP_GAIN_R         => port_io_ctrl.mic_gain_R,   -- PGA2502_2->Preamplifier Gain£¬where N = G[5:0]DEC
        
        --SPI Pins of PGA2505
        oSCLK               => pga2505_sck,                      --6.25Mhz
        oCS1_N              => pga2505_cs1,                      --PGA2502_1;
        oCS2_N              => pga2505_cs2,                      --PGA2502_2
        oSDATA              => pga2505_da
        );
        
    -------------------------j15 port remapping----------------
    J15_port_remap_inst :entity work.J15_port_remap
    Port map( 
        iCLK100M            => ddr64b_clk100m,
        iSYS_RST            => sys_reset,
        iCARD_TYPE          => board_cfg_ctrl.daughter_board_type,   --"0000":no card; "0001":vaop;  "0010":analog audio 
        
        iI2S_24M576_TX      => i2s_mclk_24m576,         --24.576Mhz
        iI2S_MCLK_TX        => i2s_mclk(0),             --12.288Mhz
        iI2S_BCLK_TX        => i2s_bclk(0),             --3.072Mhz
        iI2S_LRCLK_TX       => i2s_lrclk(0),            --48Khz
        iI2S_DATA_TX        => i2s_sdata,
        
        iI2S_BCLK_RX        => ana_rx_i2s_bclk,
        iI2S_LRCLK_RX       => ana_rx_i2s_lrclk,
        oI2S_DATA_RX        => ana_rx_i2s_data,
        
        iAES_DATA_TX        => aes_out,
        oAES_DATA_RX        => aes_rx_in, 
        
        iPGA2505_SCK        => pga2505_sck,
        iPGA2505_CS1        => pga2505_cs1,
        iPGA2505_CS2        => pga2505_cs2,
        iPGA2505_DATA       => pga2505_da,
        
        --VAOP/Analog Audio multiplex on J15
        --PORT  description:                          |   vaop         / analog audio          / direction
        ioJ15_P1            => ioJ15_P1,  --ALRCLK        / LRCK_OUT(CS4385)DA    / OUT
        ioJ15_P4            => ioJ15_P4,  --ABCLK         / MCLK_OUT(CS4385)24.576M      / OUT
        ioJ15_P5            => ioJ15_P5,  --ASDATA_IN1    / SDOUT3(CS5368)AD      / IN
        ioJ15_P7            => ioJ15_P7,  --ASDATA_IN3    / SDOUT2(CS5368)        / IN
        ioJ15_P8            => ioJ15_P8,  --ADDATA_IN2    / SDOUT4                / IN
        ioJ15_P9            => ioJ15_P9,  --DLRCLK        / LRCK_IN(CS5368)       / OUT
        ioJ15_P10           => ioJ15_P10,  --ASDATA_IN4    / SDOUT1(CS5368)        / OUT
        ioJ15_P12           => ioJ15_P12,  --DBCLK         / MCLK_IN(CS5368)12.288M/ OUT
        ioJ15_P13           => ioJ15_P13,  --DSDATA_OUT1   / SCLK_IN(CS5368)       / OUT
        ioJ15_P16           => ioJ15_P16,  --DSDATA_OUT2   / SDIN1(CS4385)         / OUT
        ioJ15_P17           => ioJ15_P17,  --DSDATA_OUT3   / SDIN2                 / OUT
        ioJ15_P18           => ioJ15_P18,  --DSDATA_OUT4   / RST                   / OUT
        ioJ15_P20           => ioJ15_P20,  --MCLKI(24.576M)/ SDIN3                 / OUT
        ioJ15_P21           => ioJ15_P21,  --NC
        ioJ15_P24           => ioJ15_P24,  --RST_N_AUD     / SCLK_OUT(CS4385)      / OUT
        ioJ15_P25           => ioJ15_P25,  --NC(OEOUT_1981)
        ioJ15_P28           => ioJ15_P28,  --NC(HSOUT_1981)
        ioJ15_P29           => ioJ15_P29,  --NC(VSOUT_1981)    
        ioJ15_P36           => ioJ15_P36,  --AES_OUT5/6_C  / SDI(PGA2505)          / OUT
        ioJ15_P37           => ioJ15_P37,  --AES_OUT7/8_C  / SDIN4(CS4385)         / OUT
        ioJ15_P40           => ioJ15_P40,  --AES_OUT1/2_C  / SCLK(PGA2505)         / OUT
        ioJ15_P41           => ioJ15_P41,  --AES_OUT3/4_C  / /CS2(PGA2505)         / OUT
        ioJ15_P44           => ioJ15_P44,  --AES_IN7/8_C   / NC                    / IN
        ioJ15_P45           => ioJ15_P45,  --AES_IN1/2_C   / NC                    / IN
        ioJ15_P47           => ioJ15_P47,  --ONE_WIRE      / /CS1(PGA2505)         / OUT
        ioJ15_P48           => ioJ15_P48,  --AES_IN3/4_C   / NC                    / IN
        ioJ15_P49           => ioJ15_P49    --AES_IN5/6_C   / NC                    / IN
    );
    
end Behavioral;
