-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/03/16  Follow hdmi20 project
-- 1.2  ZK      2018/03/19  (Version not verified)
--                          Modify audio routing assignments at proc in side
--                          Support audio processing at output proc side (module proc_out_aud etc)
--                          Fix the host_page_num calculation of output buffer
--                          Generate FVH inner quad_link_2si_multiplex to fix 2SI receiving problem
-- 1.3  ZK      2018/03/22  Update the flow control mechanism in proc_out_strg2vid to avoid bandwidth error for 4Kp60 format
--                          Connect presence status in HDMI 2.0 video bus to avoid black screen 
--                          Add ports for headphone audio and related debug codes in proc_out_aud
--                          Generate silence data when the audio output buffer is reset
--                          Correct audio presence routing and register mapping
--              2018/03/27  Connect HDMI 1.3 sub board feedback (product_type)
--                          Support interleave buffer mode at both input and output side
--                          Fix frame non-aligned problem for capturing quad link SQ format
--                          Update the buffer hold mechanism to benifit reading out each frozen page
-- 1.4  ZK      2018/03/30  Re-map audio storage structure mapping that uses higher 24b for audio data
--                          Correct audio LR channel mapping for storage
-- 1.5  ZK      2018/04/04  Add Adv proc module and registers
--                          Add HDMI 1.3 module and the hdmi13_sub_loc.xdc
-- 1.6  ZK      2018/04/06  Correct bugs in the chromaticity processing modules and validate the function
--                          Update proc_out_aud and aud_out_merge, validata Headphone audio output
-- 1.7  ZK      2018/04/12  Support 12 proc channels and 3 UHD groups
--                          Support alarms asserting
--                          Invert FVH polarity for LMH1983 when they are sourced from SDI timing
--                          Use individual HDR control for source side and destination side
--                          Validate audio receiver of HDMI 2.0
-- 1.8  ZK      2018/04/14  Add module sd525_vblk_crrct to fix SD525 capturing and playing issue
--                          Validate audio receiver of HDMI 1.3
--                          Fix SD receiver problem of HDMI 2.0
-- 1.9  ZK      2018/04/20  Fix HDMI 2.0 input captured in interleave mode
--                          Support HDMI 1.3 Rx and Tx (including processing modules and I2C control)
--                          Support 12 GPIO and main-board hardware version feedback
-- 1.10 ZK      2018/04/24  Fix Proc Chan 9 4K capturing and Proc Chan 11/12 capturing failure
--                          Add audio registers initialization for SIL9136 and chang its output format from RGB to be YC
--                          Disable I2C_EN bit in SYSMONE1 for pins I2C_SDA and I2C_SCLK as general purpose IOs (HDMI 1.3 Tx Audio SCLK/LRCLK)
--                          Modify the adv proc register address of group 2
--                          Add cpu_rsps_page_num in vam_proc_reg to validate CPU performance
-- 1.11 ZK      2018/04/27  Support quald link SQ for Proc channel 9-12 (both input and output side)
--                          Add standard mismatch flag to mask unexpected video foramt for both SQ and 2SI quad link receiver
--                          Update DscrPktEmb module to insert VPLD externally for quad link format
--                          Fix HDMI 1.3 FV timing error at 1080i and 525i format
--                          Update some modules to add HDMI 2.0 Tx audio ports
--                          Correct card edge LED led_clk_freq_ok
--                          Support dummy cycles configuration for different SPI flash part
--                          Support slew rate control for SDI 1 output following PCB Rev 2
-- 1.12 ZK      2018/05/02  Fix the DDR read bandwidth limitation including the following changes:
--                              Employ two mig_rdata_width_conv modules in mig_arbiter
--                              Modify the scan slot to 8 commands for each client in the chan_scan module
--                              Optimize the flow control in proc_out_rd_engine module
-- 1.13 ZK      2018/05/20  Support HDMI 2.0 Audio Tx
--                          Fix HDMI 1.3 SD Tx problem
--                          Add extra reset after video standard changes in GTPio module
--                          Remove the requirement for register adv_vid_src in vam_proc_top module
-- 1.14 ZK      2018/05/25  Change the scan period for each client back to 16 in chan_scan module to improve DDR bandwidth efficiency
--                          Fix the Adv Proc fails working in output proc channels
--                          Support audio presence detection for HDMI 1.3 Rx
--                          Add "cmd_done_clr" mechanism for SPI flash access
-- 1.15 ZK      2018/05/30  Fix audio capturing pop noise for SQ format by updating the module proc_in_bus_merge
--                          Fix Output Proc Chan 9-12 overflow problem by adding flag conv_fifo_alfull2 in mig_arbiter
--                          Improve SDI out stability by extending tx_std_xcnt to wait 128ms in GTHio
-- 1.16 ZK      2018/05/31  Optimize async_fifo_s2f to make the transferring safer (failure of Internal TSG and input capturing may be caused by it)
-- 1.17 ZK      2018/06/06  Support Proc Chan 13&14 (update nio_top,registers_top,vam_proc_out)
--                          Fix buffer overlapped when capturing or playing in field mode
--                          Support polarity swap control for HDMI 2.0 Rx/Tx MTGio
-- 1.18 ZK      2018/06/11  Enable audio function for Proc Chan 13 and 14
--                          Add controls for buffer share mechanism
--                          Modify the card edge LED(5)(6) definition
--                          Add feedback for sub-board HDMI20_SDI4X and SDI8X
-- 1.19 ZK      2018/06/21  Enable SDI channel 8-10 to be compatible for SDI8X sub-board
--                          Adopt simple ultrascale_0_gthe3_channel_wrapper module for GTH tx path
--                          Correct field swapped issue in proc_interrupt
--                          Report "locked" when the reference source is internal freerun
--                          Optimize alarms generation based on proper settings
-- 1.20 ZK      2018/07/03  Include the modules for VOIP options
--                          Fix pixel shifted in field 2 in interleave mode when sending video
--                          Fix link 1/2 and link 3/4 are swapped in QL-2SI mode when capturing video
-- 1.21 ZK      2018/07/16  Update ADV_PROC and support 12b precision and 4096 steps LUT
-- 1.22 ZK      2018/07/18  Support colorimetry bits for ST352M payload
--                          Add video legalization function for inputs and outputs
-- 1.23 ZK      2018/07/25  Update vid_clk_xfer_thres to fix random failure for 3G standard
-- 1.24 ZK      2018/07/26  Support decoding ST352M payload for QL-2SI format for detecting link presence and mapping
-- 1.25 ZK      2018/07/30  Fix ADV LUT problem
--                          Update proc_interrupt to optimize hold procedures
-- 1.26 ZK      2018/08/12  Update i2c_exp_init2 to generate proper EDIT for HDMI 1.3 and add hot plug insertion after EDIT is ready
--                          Fix video_legalization for non-4K format
--                          Fix SQ link shifting when gPROC_IN_4K_EN is disabled
--                          Update proc_out_strg2vid to generate black signals when buffer is reset or disabled
--                          Integrate VAOP ports, add composite video, analog & aes tx audio, and i2c_vaop_top module
-- 1.27 ZK      2018/09/05  Validate VAOP function including Composite Video Tx, Analog Audio Rx/Tx and AES Rx/Tx, and also SRC mechanism
--                          Adopt 12G-SDI compatible module ultrascale_0_gthe3_channel_wrapper and use kugth_uhdsdi_control_3g for DRP
-- 1.28 ZK      2018/09/20  Add black video mechanism on output after power up
--                          Fix some issues for VAOP
--                          Change CCLK to 82MHz in bitgen.xdc
--                          Update proc_in_router and vam_proc_top module for RB8S board (no affect for RB8)
-- 1.29 ZK      2018/10/22  Add UHD2HD module
--                          Enable audio Line Out
--                          Correct analog audio out channel mapping problem
-- 1.30 ZK      2018/10/28  Fix UHD2HD direction judgment when sourced from Proc Chan 5 & 9
-- 1.31 LGX     2018/10/31  Re-compiled version
-- 1.32 ZK      2018/11/08  Assign gVID_IN_EN bit 10&11 for UHD2HD function
--                          Assign SQD2HD mode for input buffer by FPGA automatically
-- 1.33 ZK      2018/12/14  Support RB6B-Analog Audio card 
--                          Support ST352M transfer characteristics bits
--                          Extend the AXI clock frequency detection range in nio_clock_manager_top
--                          Request more data at one time in axi_mm_wr_to_ddr and proc_in_bus_merge to improve DDR efficiency
--                          Add iScanMode in chan_scan module and respond up-to 32 requests for single client as default
--                          Add app state registers
--                          Reduce resource utilization including,
--                              disable alpha scenario for video_storage_mapping_20b and video_storage_mapping_4k
--                              narrow bit width of vid_clk_xfer in proc_in_router
--                              remove pcie_dma_debug module in pcie_dma_top
--                              disable the UART monitor module
-- 1.34 ZK      2018/12/16  Support metadata capturing including global timestamp and LTC
--                          Extend PCIe user interrupt to 2 bits
--                          Optimize axi_mm_rd_from_ddr module
--                          Add force black function in tsg_simple for debugging
-- 1.35 ZK      2018/12/17  Correct bit mapping for interrupt group 2
-- 1.36 ZK      2018/12/25  Optimize DMA capturing mechanism to improve effiency
--                          Improve the stability for capturing frame start of LMH1981
--                          Improve composite video rx timing
-- 1.37 ZK      2019/01/31  Support metadata in HDMI 2.0 Tx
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
-----------------------------------------------------------------------------------------
-- 3.38 ZK      2019/04/15  Merge updates as described in RB8S project
-- 3.39 ligx    2019/06/17  Improve DDR efficiency
--                          Correct temprature and fan speed mapping
-- 3.40 ligx    2019/11/22  Add generic gENCPY_EN
-- 3.41	WYK		2019/12/13  Open META_EN
-- 3.42	WYK		2019/12/23	gFPGA_VERSION  
-- 3.43 ligx    2020/01/19  Disable gPROC_IN_META_EN/gPROC_OUT_META_EN of all channel
-- 3.44 xxxx    2020/10/14  Enable ATC process
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package prod_def_pkg is

    constant gPRODUCT_TYPE      : std_logic_vector(3 downto 0) :=x"2";          -- ID=1 for HDMI 2.0 project; ID=2 for SDI sub project
    constant gFPGA_VERSION      : std_logic_vector(31 downto 0):=x"201012" & gPRODUCT_TYPE & x"1";     -- address: 0x24
    constant gENCPY_EN          : std_logic:='1';                                -- Enable manufacture encryption check
    --------------------------------------------------
    -- Functions
    --------------------------------------------------
    -- the functions could be enabled or disabled in different scenarios, to reduce the compiling period
    constant gPCIE_EN           : std_logic:='1';                                   -- Enable PCIe Link (if disabled, should comment the constrains of "Tandem Bootup" in bitgen.xdc)
    constant gDDR_MIG_EN        : std_logic:='1';                                   -- enable MIG core
    constant gDDR_BRAM_EN       : std_logic:='0';                                   -- use BRAM instead of DDR chipsets
    constant gHDMI20_EN         : std_logic:='0';                                   -- HDMI 2.0 function enable (use HDMI 2.0 sub-board)
    constant gHDMI13_EN         : std_logic:='1';                                   -- HDMI 1.3 function enable (use HDMI 1.3 sub-board)
    constant gSDI_RX_EN         : std_logic_vector(9 downto 0):="1111111111";    -- SDI Rx channel enable
    constant gSDI_TX_EN         : std_logic_vector(9 downto 0):="1111111111";    -- SDI Tx channel enable
    constant gSFP_EN            : std_logic_vector(1 downto 0):="00";             -- SFP enable (SFP1 must be enabled if using SFP2)
    constant gSFP1_RX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP1_TX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP2_RX_EN        : std_logic_vector(5 downto 0):="000000";
    constant gSFP2_TX_EN        : std_logic_vector(5 downto 0):="000000";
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
                                                                     '1'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- tsg, hdmi2.0, hdmi1.3, composite
                                                                     gUHD2HD_EN(1)  & gUHD2HD_EN(0)  & gSDI_RX_EN(9)  & gSDI_RX_EN(8)  & 
                                                                     gSDI_RX_EN(7)  & gSDI_RX_EN(6)  & gSDI_RX_EN(5)  & gSDI_RX_EN(4)  & 
                                                                     gSDI_RX_EN(3)  & gSDI_RX_EN(2)  & gSDI_RX_EN(1)  & gSDI_RX_EN(0));
    constant gVID_OUT_EN        : std_logic_vector(31 downto 0):=('0'             & '0'           & '0'            & '0'            &
                                                                     gSFP2_TX_EN(5) & gSFP2_TX_EN(4) & gSFP2_TX_EN(3) & gSFP2_TX_EN(2) &
                                                                     gSFP2_TX_EN(1) & gSFP2_TX_EN(0) & gSFP1_TX_EN(5) & gSFP1_TX_EN(4) & 
                                                                     gSFP1_TX_EN(3) & gSFP1_TX_EN(2) & gSFP1_TX_EN(1) & gSFP1_TX_EN(0) &
                                                                     '0'            & gHDMI20_EN     & gHDMI13_EN     & '1'            &   -- unused, hdmi2.0, hdmi1.3, composite
                                                                     '0'            & '0'            & gSDI_TX_EN(9)  & gSDI_TX_EN(8)  & 
                                                                     gSDI_TX_EN(7)  & gSDI_TX_EN(6)  & gSDI_TX_EN(5)  & gSDI_TX_EN(4)  & 
                                                                     gSDI_TX_EN(3)  & gSDI_TX_EN(2)  & gSDI_TX_EN(1)  & gSDI_TX_EN(0));
    
    constant gPROC_IN_CH_EN     : std_logic_vector(15 downto 0):=x"3FFF";
    constant gPROC_IN_4K_EN     : std_logic_vector(15 downto 0):=x"0111";
    constant gPROC_IN_ALPHA_EN  : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_VID_EN    : std_logic_vector(15 downto 0):=x"FFFF";  
    constant gPROC_IN_AUD_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    constant gPROC_IN_META_EN   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_CH_EN    : std_logic_vector(15 downto 0):=x"3FFF";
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



