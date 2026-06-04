-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/06/27  Follow sdi project (v180621)
--                          Add SFP streaming modules
-- 1.2  ZK      2018/06/29  Test version for enabling 4 I/O Proc Channels
--                          (MC is disabled)
-- 1.3  ZK      2018/07/02  Add MC and connect registers
-- 1.4  ZK      2018/07/05  Option Definition: Not support 2SI, ADV_PROC, only support 12 proc channels
--                          Support using CPLL for SDI 1&2
--                          Support inserting VPLD/LN/CRC on Proc Out Chan path for VOIP option
--                          Fix pixel shifted in field 2 in interleave mode when sending video
--                          Fix link 1/2 and link 3/4 are swapped in QL-2SI mode when capturing video
-- 1.5  ZK      2018/07/10  Hold reset for VOIP module until 156.25M clock is stable otherwise the ETH core can't work after cold reboot
--                          Update eth_rx_axis and eth_rx_filter_s to fix some MC packets receiving issue 
--                          Update VOIP MC modules to improve communication efficiency and fix some issues
-- 1.6  ZK      2018/07/11  Fix fifo underflow problem for 625i at VOIP transmitter side
--                          Improve the feedback of VOIP bandwidth
-- 1.7  ZK      2018/07/19  Support VLAN packets for both inputs and outputs
--                          Support colorimetry bits for ST352M payload
--                          Add video legalization function for inputs and outputs
-- 1.8  LGX     2018/07/27  Update MC to add interrupt for parameter update
--                          Update MC to disable ARP packet when tx stream is disabled
-- 1.9  ZK      2018/08/12  Update i2c_exp_init2 to generate proper EDIT for HDMI 1.3 and add hot plug insertion after EDIT is ready
--                          Fix video_legalization for non-4K format
--                          Fix SQ link shifting when gPROC_IN_4K_EN is disabled
--                          Update proc_out_strg2vid to generate black signals when buffer is reset or disabled
--                          Integrate VAOP ports, add composite video, analog & aes tx audio, and i2c_vaop_top module
-- 1.10 ZK      2018/09/05  Validate VAOP function including Composite Video Tx, Analog Audio Rx/Tx and AES Rx/Tx, and also SRC mechanism
--                          Adopt 12G-SDI compatible module ultrascale_0_gthe3_channel_wrapper and use kugth_uhdsdi_control_3g for DRP
-- 1.11 ZK      2018/09/20  Add black video mechanism on output after power up
--                          Fix some issues for VAOP
--                          Change CCLK to 82MHz in bitgen.xdc
--                          Update proc_in_router and vam_proc_top module for RB8S board (no affect for RB8)
-- 1.12 ZK      2018/10/22  Add UHD2HD module (function not enabled)
--                          Enable audio Line Out
--                          Correct analog audio out channel mapping problem
-- 1.13 ZK      2018/12/17  Aligned to the update from HDMI20/SDI project
-- 1.14 ZK      2018/12/25  Optimize DMA capturing mechanism to improve effiency
--                          Improve the stability for capturing frame start of LMH1981
--                          Improve composite video rx timing
-- 1.15 ZK      2019/02/15  Support metadata in HDMI 2.0 Tx
--                          Support capturing color info from HDMI 2.0 and SDI inputs
--                          Support 1080i mode converter in UHD2HD module
--                          Add fast detection mechanism for genlock to benifit holdover performance when it is lost
--                          Enable DMA H2C and C2H debug signals
--                          Optimize structures for saving resources, including:
--                              Adopt BRAM mechnism for vam_proc_reg, adv_proc_reg and port_io_reg
--                              Optimize MatrixMult when converting between YUV and RGB used in ADV Proc
--                              All 2C modules to share single 1ms timer and system reset
--                              Disable EDH insertion on SDI Tx path
--                          Fix the following issues:
--                              timestamp won't update when sourced from genlock while it is lost
--                              for capturing, the audio sample number isn't correct when video is lost
--                              output video would corrupt when switch from genlock mode to freerun
--                          The following update for VOIP version:
--                              Enable proc channels 13 & 14 (bi-directional)
--                              Enable two UHD2HD modules
--                              Use BRAM mechanism for reading control registers in voip_reg
-- 1.16 ZK      2019/02/24  Add VOIP Rx auto scan mechanism
--                          Add status for VOIP stream active
--                          Fix the issue 2SI output has one line shifted above
--                          UHD2HD improvement including:
--                              Support half frame rate conversion for 1080p
--                              Format error free for converting to 1080i
--                              Fix the incorrect converting for 1080i from SQD, and the "interlace mode" of input channel must be "field"
-----------------------------------------------------------------------------------------
-- 3.38 ZK      2019/04/15  Merge updates as described in RB8S project
--                          Support VOIP auto scan mechanism
-- 3.39 ligx    2019/06/17  Correct tempature and fan speed mapping
-- 3.40 ligx    2019/06/25  Fixed cannot detect Analog video in
-- 3.41 WYK     2019/12/13  Open META_EN
-- 3.42 ligx    2020/01/19  Disable gPROC_IN_META_EN/gPROC_OUT_META_EN of all channel
-- 3.43 xxxx    2020/10/14  Enable ATC process
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package prod_def_pkg is

    constant gPRODUCT_TYPE      : std_logic_vector(3 downto 0) :=x"A";          -- ID=1 for HDMI 2.0 project; ID=2 for SDI sub project
                                                                                   -- ID=A for VOIP project
    constant gFPGA_VERSION      : std_logic_vector(31 downto 0):=x"201012" & gPRODUCT_TYPE & x"1";     -- address: 0x24
    
    --------------------------------------------------
    -- Functions
    --------------------------------------------------
    -- the functions could be enabled or disabled in different scenarios, to reduce the compiling period
    constant gENCPY_EN          : std_logic:='1';
    constant gPCIE_EN           : std_logic:='1';                                   -- Enable PCIe Link (if disabled, should comment the constrains of "Tandem Bootup" in bitgen.xdc)
    constant gDDR_MIG_EN        : std_logic:='1';                                   -- enable MIG core
    constant gDDR_BRAM_EN       : std_logic:='0';                                   -- use BRAM instead of DDR chipsets
    constant gHDMI20_EN         : std_logic:='0';                                   -- HDMI 2.0 function enable (use HDMI 2.0 sub-board)
    constant gHDMI13_EN         : std_logic:='1';                                   -- HDMI 1.3 function enable (use HDMI 1.3 sub-board)
    constant gSDI_RX_EN         : std_logic_vector(9 downto 0):="1111111111";    -- SDI Rx channel enable
    constant gSDI_TX_EN         : std_logic_vector(9 downto 0):="1111111111";    -- SDI Tx channel enable
    constant gSFP_EN            : std_logic_vector(1 downto 0):="11";             -- SFP enable (SFP1 must be enabled if using SFP2)
    constant gSFP1_RX_EN        : std_logic_vector(5 downto 0):="111111";
    constant gSFP1_TX_EN        : std_logic_vector(5 downto 0):="111111";
    constant gSFP2_RX_EN        : std_logic_vector(5 downto 0):="111111";
    constant gSFP2_TX_EN        : std_logic_vector(5 downto 0):="111111";
    constant gCMPST_IN_EN       : std_logic:='1';                                   -- composite video input, enable resources for ADV7281 control
    constant gCMPST_OUT_EN      : std_logic:='1';                                   -- composite video output, enable resources for ADV7391 control
    constant gUHD2HD_EN         : std_logic_vector(1 downto 0):="11";             -- UHD2HD converter (considered as extra inputs)
    
    constant gMGT_CHANNEL_EN    : std_logic_vector(11 downto 0):= (gSDI_TX_EN(9) or gSDI_RX_EN(9)) & 
                                                                    (gSDI_TX_EN(8) or gSDI_RX_EN(8) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(7) or gSDI_RX_EN(7) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(6) or gSDI_RX_EN(6) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(5) or gSDI_RX_EN(5)) & 
                                                                    (gSDI_TX_EN(4) or gSDI_RX_EN(4)) & 
                                                                    (gSDI_TX_EN(3) or gSDI_RX_EN(3)) & 
                                                                    (gSDI_TX_EN(2) or gSDI_RX_EN(2)) & 
                                                                    (gSFP_EN(1)) & 
                                                                    (gSFP_EN(0)) & 
                                                                    (gSDI_TX_EN(1) or gSDI_RX_EN(1)) & 
                                                                    (gSDI_TX_EN(0) or gSDI_RX_EN(0));
    constant gVID_IN_EN         : std_logic_vector(31 downto 0):=('0'             & '0'           & '0'            & '0'            &
                                                                     gSFP2_RX_EN(5) & gSFP2_RX_EN(4) & gSFP2_RX_EN(3) & gSFP2_RX_EN(2) &
                                                                     gSFP2_RX_EN(1) & gSFP2_RX_EN(0) & gSFP1_RX_EN(5) & gSFP1_RX_EN(4) & 
                                                                     gSFP1_RX_EN(3) & gSFP1_RX_EN(2) & gSFP1_RX_EN(1) & gSFP1_RX_EN(0) &
                                                                     '1'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- tsg, hdmi1.3, hdmi2.0, composite
                                                                     gUHD2HD_EN(1)  & gUHD2HD_EN(0)  & gSDI_RX_EN(9)  & gSDI_RX_EN(8)  & 
                                                                     gSDI_RX_EN(7)  & gSDI_RX_EN(6)  & gSDI_RX_EN(5)  & gSDI_RX_EN(4)  & 
                                                                     gSDI_RX_EN(3)  & gSDI_RX_EN(2)  & gSDI_RX_EN(1)  & gSDI_RX_EN(0));
    constant gVID_OUT_EN        : std_logic_vector(31 downto 0):=('0'             & '0'           & '0'            & '0'            &
                                                                     gSFP2_TX_EN(5) & gSFP2_TX_EN(4) & gSFP2_TX_EN(3) & gSFP2_TX_EN(2) &
                                                                     gSFP2_TX_EN(1) & gSFP2_TX_EN(0) & gSFP1_TX_EN(5) & gSFP1_TX_EN(4) & 
                                                                     gSFP1_TX_EN(3) & gSFP1_TX_EN(2) & gSFP1_TX_EN(1) & gSFP1_TX_EN(0) &
                                                                     '0'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- unused, hdmi1.3, hdmi2.0, composite
                                                                     '0'            & '0'            & gSDI_TX_EN(9)  & gSDI_TX_EN(8)  & 
                                                                     gSDI_TX_EN(7)  & gSDI_TX_EN(6)  & gSDI_TX_EN(5)  & gSDI_TX_EN(4)  & 
                                                                     gSDI_TX_EN(3)  & gSDI_TX_EN(2)  & gSDI_TX_EN(1)  & gSDI_TX_EN(0));
                                                                    
    constant gPROC_IN_CH_EN     : std_logic_vector(15 downto 0):=x"3F0F";
    constant gPROC_IN_4K_EN     : std_logic_vector(15 downto 0):=x"0111";
    constant gPROC_IN_ALPHA_EN  : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_VID_EN    : std_logic_vector(15 downto 0):=x"FFFF";  
    constant gPROC_IN_AUD_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_IN_META_EN   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_ALARM_EN  : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_CH_EN    : std_logic_vector(15 downto 0):=x"30FF";
    constant gPROC_OUT_4K_EN    : std_logic_vector(15 downto 0):=x"0111";
    constant gPROC_OUT_VID_EN   : std_logic_vector(15 downto 0):=x"FFFF";  
    constant gPROC_OUT_AUD_EN   : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_OUT_META_EN  : std_logic_vector(15 downto 0):=x"0000";

    -- Audio Ports
    constant gANA_IN_EN         : std_logic_vector(7 downto 0) :=x"0F";
    constant gAES_IN_EN         : std_logic_vector(7 downto 0) :=x"0F";
    constant gAES_SRC_EN        : std_logic:='0';                           -- independent SRC for AES, transfer to local LRCLK which is also used for analog audio ADC 
    constant gAES_OUT_EN        : std_logic_vector(15 downto 0):=x"000F";
    constant gI2S_OUT_EN        : std_logic_vector(15 downto 0):=x"F80F";   -- b15 for HP/Line out;
                                                                               -- b14/13/12/11 for HDMI 1.3 audio out 
                                                                               -- b[3:0] for analog out                                                               
    -- Additional function enable/disable
    constant gPROC_IN_AUD_DMX   : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_IN_AUD_SRC   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_AUD_MUX  : std_logic_vector(15 downto 0):=x"FFFF";
    -- Advance Proc channels
    constant gADV_PROC_EN       : std_logic_vector(3 downto 0) := "0000";   -- one bit for one group
    constant gADV_PROC_CHRM_EN  : std_logic_vector(15 downto 0):=x"00FF";   -- four bits for one group
        
    -- board type definition
    constant gHDMI_SUB_BRD      : std_logic:= (not gPRODUCT_TYPE(3)) and (not gPRODUCT_TYPE(2)) and (not gPRODUCT_TYPE(1)) and gPRODUCT_TYPE(0);  
    constant gSDI_SUB_BRD       : std_logic:=not gHDMI_SUB_BRD;
    
    --------------------------------------------------
    -- MGT Settings
    --------------------------------------------------
    -- for HDMI 2.0 project, the MGT228 channel 4 are treated as a common IOs, therefore never enable the MGT buffio for it
    constant gBUFIO_MGT224_CLK  : std_logic_vector(1 downto 0):="11";                   -- unused in all scenarios, always connnect them to a bufio
    constant gBUFIO_MGT224_RX   : std_logic_vector(3 downto 0):= (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN);
    constant gBUFIO_MGT224_TX   : std_logic_vector(3 downto 0):= (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN);
    constant gBUFIO_MGT225_CLK  : std_logic_vector(1 downto 0):= '1' & (not gPCIE_EN) ;  -- refclk1 is unused in all scenarios, always connnect them to a bufio
    constant gBUFIO_MGT225_RX   : std_logic_vector(3 downto 0):= (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN);
    constant gBUFIO_MGT225_TX   : std_logic_vector(3 downto 0):= (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN) & (not gPCIE_EN);
    
    constant gBUFIO_MGT226_CLK  : std_logic_vector(1 downto 0):= '1' & (not (gHDMI20_EN or gSFP_EN(0)));
    constant gBUFIO_MGT226_RX   : std_logic_vector(3 downto 0):= (not gMGT_CHANNEL_EN(3)) & (not gMGT_CHANNEL_EN(2)) & (not gMGT_CHANNEL_EN(1)) & (not gMGT_CHANNEL_EN(0));
    constant gBUFIO_MGT226_TX   : std_logic_vector(3 downto 0):= (not gMGT_CHANNEL_EN(3)) & (not gMGT_CHANNEL_EN(2)) & (not gMGT_CHANNEL_EN(1)) & (not gMGT_CHANNEL_EN(0));
    
    constant gBUFIO_MGT227_CLK  : std_logic_vector(1 downto 0):= "11";                  -- always enabled, the SDI reference clock are clarified in MGT buffio and routed to GTH cores
    constant gBUFIO_MGT227_RX   : std_logic_vector(3 downto 0):= (not gMGT_CHANNEL_EN(7)) & (not gMGT_CHANNEL_EN(6)) & (not gMGT_CHANNEL_EN(5)) & (not gMGT_CHANNEL_EN(4));
    constant gBUFIO_MGT227_TX   : std_logic_vector(3 downto 0):= (not gMGT_CHANNEL_EN(7)) & (not gMGT_CHANNEL_EN(6)) & (not gMGT_CHANNEL_EN(5)) & (not gMGT_CHANNEL_EN(4));
    
    constant gBUFIO_MGT228_CLK  : std_logic_vector(1 downto 0):= (not gHDMI20_EN) & (not gHDMI20_EN);
    constant gBUFIO_MGT228_RX   : std_logic_vector(3 downto 0):= ((not gMGT_CHANNEL_EN(11)) and (not gHDMI_SUB_BRD)) & 
                                                                   (not gMGT_CHANNEL_EN(10)) & 
                                                                   (not gMGT_CHANNEL_EN(9)) & 
                                                                   (not gMGT_CHANNEL_EN(8));
    constant gBUFIO_MGT228_TX   : std_logic_vector(3 downto 0):= ((not gMGT_CHANNEL_EN(11)) and (not gHDMI_SUB_BRD)) & 
                                                                   (not gMGT_CHANNEL_EN(10)) & 
                                                                   (not gMGT_CHANNEL_EN(9)) & 
                                                                   (not gMGT_CHANNEL_EN(8));
        
end prod_def_pkg;



