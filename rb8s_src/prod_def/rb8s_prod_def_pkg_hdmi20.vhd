-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/08/15  First version derived from SDI version 18092122
-- 1.2  ZK      2018/10/12  Support UHD2HD 
--                          Fix SDI detection for UHD format
-- 1.3  ZK      2018/10/28  Enable audio Line Out
--                          Correct analog audio out channel mapping problem
--                          Disable Proc In 5-8 and Proc Out 9-1
--                          Fix UHD2HD direction judgment when sourced from Proc Chan 5 & 9
--                          Modify reset mechanism of HDMI 2.0 audio Tx and disable reset by silence
-- 1.4  LGX     2018/10/31  Fix HDMI 2.0 Tx audio phase corrupted issue
-- 1.5  ZK      2018/11/08  Assign SQD2HD mode for input buffer by FPGA automatically
-- 1.6  ZK      2018/11/10  Reset HDMI audio tx path when video format error is detected to avoid channel shifting 
-- 1.7  ZK      2018/11/12  Re-compile the project. The previous version fails in capturing video when loaded on RB8S board
-- 1.8  ZK      2018/12/12  Support RB6B-Analog Audio card 
--                          Support ST352M transfer characteristics bits
--                          Extend DDR arbiter to 16 clocks for each client and add app state registers
--                          Extend the AXI clock frequency detection range in nio_clock_manager_top
--                          Disable the Proc Chan 5 Adv Proc module and UART monitor module
-- 1.9  ZK      2018/12/13  Enable the Proc Chan 5 Adv Proc module and UART monitor module
--                          Request more data at one time in axi_mm_wr_to_ddr and proc_in_bus_merge to improve DDR efficiency
--                          Add iScanMode in chan_scan module and respond up-to 32 requests for single client as default
--                          Reduce resource utilization including,
--                              disable alpha scenario for video_storage_mapping_20b and video_storage_mapping_4k
--                              narrow bit width of vid_clk_xfer in proc_in_router
--                              remove pcie_dma_debug module in pcie_dma_top
-- 1.10 ZK      2018/12/16  Support metadata capturing including global timestamp and LTC
--                          Extend PCIe user interrupt to 2 bits
--                          Optimize axi_mm_rd_from_ddr module
--                          Add force black function in tsg_simple for debugging
-- 1.11 ZK      2018/12/25  Optimize DMA capturing mechanism to improve effiency
--                          Improve the stability for capturing frame start of LMH1981
--                          Improve composite video rx timing
-- 1.12 ligx    2019/01/31  Support HDMI2.0 Metadata
-- 1.13 ligx    2019/02/13  HDMI2.0 rx support RGB Format
--                          Make black video phase to input video in a closed distance in Proc_in_vid
-------------------------------------------------------------------------------------------------------------------------------
-- 3.14 ZK      2019/03/13  For HDMI 2.0 project, also enable audio processing on all enabled proc channels
--                          Adopt similar processing mechanism like 2SI for SQD format
--                          Support FS mechanism when output channels shares input channel
--                          Support filtering out illegal data even though clipping is off 
--                          Optimize the channel mappings mechanism in mig_arbiter
--                          Correct 1080i issue and support 1080p/half rate for UHD2HD
--                          Correct the issue that 12G-SDI output has one line shifted
--                          Correct oSYS_REF_STATUS when reference is present but unlocked
--                          Include some modules for IPG but not enabled,like active_area_extend, audio_mute
-- 3.15 ZK      2019/04/08  Correct vpld info of SDI 1/2/11/12 on RB8S for quad link output
--                          Update axi_mm_rd_from_ddr to append less dummy data for improving C2H efficiency slightly
--                          Optimize the mechanism to avoid discontinuity of pps_freerun to pps_refvid
--                          Support muting audio in FS mode (share input channel)
--                          Merge some updates for IPG project
--              2019/04/15  Resolve audio output contains short garbage data when re-start playing
--                          Correct PQ metadata info in HDMI 2.0 input and output
-- 3.16 ZK      2019/05/09  Update the constrains path for sdi rx/tx clocks to make a stable 12G-SDI timing performance
--                          Update the logic of proc_std_match to avoid the issues in Quad Link format 
--                          Update proc_out_rd_engine module to to improve DDR efficiency
--                          Merge some updated modules from Graphic project (no function affected) 
-- 3.17 ligx    2019/06/17  Correct temperature and fan speed mapping
-- 3.18 ligx    2019/06/25  Fixed cannot detect Analog video in
-- 3.18 ligx    2019/07/26  Support system Interrupt (23\24\25\29\30\50\59\60 fps)
-- 3.19 ligx    2019/10/01  Support encryption check
-- 3.20 ligx    2019/11/12  Support customer metadata
--                          Add generic gENCPY_EN
-- 3.21	WYK		2020/03/04  Change gFPGA_VERSION,x"20011911",add seek function in RB8S-HDMI20 project
-- 3.22 ligx    2020/01/19  Disable gPROC_IN_META_EN/gPROC_OUT_META_EN of all channel
-- 3.23         2020/09/27  st352m payload follow register or buffer
-- 3.24         2020/12/12   Fixed HDMI20 RX audio cannot receive PC DisplayCard signal
--                           Add chip lmklmk03328 to improve SDI tx clock jitter
--                           352payload embeded in all link on 12G SDI
--                           Audio only embeded in link 1 on 12G SDI
-------------------------------------------------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package prod_def_pkg is

    constant gPRODUCT_TYPE      : std_logic_vector(3 downto 0) :=x"2";              -- ID=1 for HDMI 2.0 project; ID=2 for SDI sub project
    constant gFPGA_VERSION      : std_logic_vector(31 downto 0):=x"260507" & gPRODUCT_TYPE & x"1";     -- address: 0x24
    constant gFIRMWARE_VERSION  : std_logic_vector(31 downto 0):=x"06000000"; 
    constant gENCPY_EN          : std_logic:='1';                                   -- Enable manufacture encryption check
    
    --------------------------------------------------
    -- Functions
    --------------------------------------------------
    -- the functions could be enabled or disabled in different scenarios, to reduce the compiling period    
    constant gPCIE_EN           : std_logic:='1';                                   -- Enable PCIe Link (if disabled, should comment the constrains of "Tandem Bootup" in bitgen.xdc)
    constant gDDR_MIG_EN        : std_logic:='1';                                   -- enable MIG core
    constant gDDR_BRAM_EN       : std_logic:='0';                                   -- use BRAM instead of DDR chipsets
    constant gHDMI20_EN         : std_logic:='0';                                   -- HDMI 2.0 function enable (use HDMI 2.0 sub-board)
    constant gHDMI13_EN         : std_logic:='0';                                   -- HDMI 1.3 function enable (use HDMI 1.3 sub-board)
    constant gSDI_RX_EN         : std_logic_vector(11 downto 0):="111111111111";    -- SDI Rx channel enable
    constant gSDI_TX_EN         : std_logic_vector(11 downto 0):="111111111111";    -- SDI Tx channel enable
    constant gSFP_EN            : std_logic_vector(1 downto 0):="00";               -- SFP enable (SFP1 must be enabled if using SFP2)
    constant gSFP1_RX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP1_TX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP2_RX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP2_TX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gCMPST_IN_EN       : std_logic:='1';                                   -- composite video input, enable resources for ADV7281 control
    constant gCMPST_OUT_EN      : std_logic:='1';                                   -- composite video output, enable resources for ADV7391 control
    constant gUHD2HD_EN         : std_logic_vector(1 downto 0):="11";               -- UHD2HD converter (considered as extra inputs)
        
    constant gMGT_CHANNEL_EN    : std_logic_vector(11 downto 0):= (gSDI_TX_EN(9) or gSDI_RX_EN(9)) & 
                                                                    (gSDI_TX_EN(8) or gSDI_RX_EN(8) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(7) or gSDI_RX_EN(7) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(6) or gSDI_RX_EN(6) or gHDMI20_EN) & 
                                                                    (gSDI_TX_EN(5) or gSDI_RX_EN(5)) & 
                                                                    (gSDI_TX_EN(4) or gSDI_RX_EN(4)) & 
                                                                    (gSDI_TX_EN(3) or gSDI_RX_EN(3)) & 
                                                                    (gSDI_TX_EN(2) or gSDI_RX_EN(2)) & 
                                                                    (gSFP_EN(1) or gSDI_TX_EN(11) or gSDI_RX_EN(11)) & 
                                                                    (gSFP_EN(0) or gSDI_TX_EN(10) or gSDI_RX_EN(10)) & 
                                                                    (gSDI_TX_EN(1) or gSDI_RX_EN(1)) & 
                                                                    (gSDI_TX_EN(0) or gSDI_RX_EN(0));
    constant gVID_IN_EN         : std_logic_vector(31 downto 0):=(gSDI_RX_EN(11) & gSDI_RX_EN(11) & gSDI_RX_EN(11) & gSDI_RX_EN(11) &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     gSDI_RX_EN(10) & gSDI_RX_EN(10) & gSDI_RX_EN(10) & gSDI_RX_EN(10) &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     gSDI_RX_EN(1)  & gSDI_RX_EN(1)  & gSDI_RX_EN(1)  & gSDI_RX_EN(1)  &   -- LSB used for SD/HD/3G, other bits used for UHD 
                                                                     gSDI_RX_EN(0)  & gSDI_RX_EN(0)  & gSDI_RX_EN(0)  & gSDI_RX_EN(0)  &   -- LSB used for SD/HD/3G, other bits used for UHD 
                                                                     '1'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- tsg, hdmi1.3, hdmi2.0, composite
                                                                     gUHD2HD_EN(1)  & gUHD2HD_EN(0)  & gSDI_RX_EN(9)  & gSDI_RX_EN(8)  & 
                                                                     gSDI_RX_EN(7)  & gSDI_RX_EN(6)  & gSDI_RX_EN(5)  & gSDI_RX_EN(4)  & 
                                                                     gSDI_RX_EN(3)  & gSDI_RX_EN(2)  & '0'            & '0');
    constant gVID_OUT_EN        : std_logic_vector(31 downto 0):=(gSDI_TX_EN(11) & gSDI_TX_EN(11) & gSDI_TX_EN(11) & gSDI_TX_EN(11) &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     gSDI_TX_EN(10) & gSDI_TX_EN(10) & gSDI_TX_EN(10) & gSDI_TX_EN(10) &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     gSDI_TX_EN(1)  & gSDI_TX_EN(1)  & gSDI_TX_EN(1)  & gSDI_TX_EN(1)  &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     gSDI_TX_EN(0)  & gSDI_TX_EN(0)  & gSDI_TX_EN(0)  & gSDI_TX_EN(0)  &   -- LSB used for SD/HD/3G, other bits used for UHD
                                                                     '0'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- unused, hdmi1.3, hdmi2.0, composite
                                                                     '0'            & '0'            & gSDI_TX_EN(9)  & gSDI_TX_EN(8)  & 
                                                                     gSDI_TX_EN(7)  & gSDI_TX_EN(6)  & gSDI_TX_EN(5)  & gSDI_TX_EN(4)  & 
                                                                     gSDI_TX_EN(3)  & gSDI_TX_EN(2)  & '0'            & '0');
    constant gPROC_IN_CH_EN     : std_logic_vector(15 downto 0):=x"FFFF";       -- top control for input processing channel and frame buffer, also for input router
    constant gPROC_IN_4K_EN     : std_logic_vector(15 downto 0):=x"1111";
    constant gPROC_IN_ALPHA_EN  : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_KEY_EN    : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_VID_EN    : std_logic_vector(15 downto 0):=x"FFFF";       -- control input video processing path and input frame buffer  
    constant gPROC_IN_AUD_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_IN_META_EN   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_CH_EN    : std_logic_vector(15 downto 0):=x"FFFF";       -- top control for output processing channel and frame buffer, also for output router
    constant gPROC_OUT_4K_EN    : std_logic_vector(15 downto 0):=x"1111";
    constant gPROC_OUT_VID_EN   : std_logic_vector(15 downto 0):=x"FFFF";       -- control output video processing path and output frame buffer  
    constant gPROC_OUT_AUD_EN   : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_OUT_META_EN  : std_logic_vector(15 downto 0):=x"0000";
        
    -- Audio Ports
    constant gANA_IN_EN         : std_logic_vector(7 downto 0) :=x"0F";
    constant gAES_IN_EN         : std_logic_vector(7 downto 0) :=x"0F";
    constant gAES_SRC_EN        : std_logic:='0';                           -- independent SRC for AES, transfer to local LRCLK which is also used for analog audio ADC 
    constant gAES_OUT_EN        : std_logic_vector(15 downto 0):=x"000F";
    constant gI2S_OUT_EN        : std_logic_vector(15 downto 0):=x"800F";   -- b15 for HP/Line out;
                                                                               -- b14/13/12/11 for HDMI 1.3 audio out 
                                                                               -- b[3:0] for analog out
     
    -- Additional function enable/disable
    constant gPROC_IN_AUD_DMX   : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_IN_AUD_SRC   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_AUD_MUX  : std_logic_vector(15 downto 0):=x"FFFF";
    -- Advance Proc channels
    constant gADV_PROC_EN       : std_logic_vector(3 downto 0) := "0011";   -- one bit for one group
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



