-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/09/29  Initial Draft
-- 1.3  ZK      2017/12/19  Support Tandem bootup mode (including update pcie_gen3_8x_uscl.xci and bitgen.xdc)
--                          Temporarily generate DDR 300MHz from 100MHz (MIG core not available)
--                          Update SDI block to remove BUFG (the inner BUFG_GT is fine to drive fabric logic)
--                          Enlarge appd_cmd_cnt in axi_mm_rd_from_ddr module to avoid DMA C2H hang out
--                          Revise the assignment of mig_arbiter_rst in ddr_mig_top
--                          Support four thresholds reporting for temperature status
--  1.4 ZK      2017/12/19  Add the product revision 
--  1.5 ZK      2017/12/26  Integrate the first draft of vam proc and related registers
--                          Generate reference clock for SI5338 and modify its configuration
--                          Change the DDR reference clock (from SI5338) to 150MHz 
--  1.6 ZK      2018/01/03  Adopt the released PCIE ID values
--                          Validate proc in chan 1 rx with internal tsg pattern
--                          Validate pcie user interrupt mechanism
--                          Add fan control module (not verified)  
--                          Improve the configuration procedures of SI5338
--                          Set proper IO standards for LMH1983 clock inputs
--                          Associate h2c/c2h reset with ddr64b_init_done
--                          Update HDMI 2.0 IP to fix Rx and Tx timing
--  1.7 ZK      2018/01/10  Validate proc in ch 1 to out ch 2 at 1080i/50 standard and fix issues
--                          Enable HDMI 2.0 block and validate its output routed from proc out chan 2
--                          Update I2C modules to fix EQ/CD configuration, status feedback of SDI_Sub and boot up issue
--                          Update the design according to the fan's spec
--                          Support lock source selection for LMH1983
--                          Connect the product_type info
--                          Add registers for spi-flash control and feedback
--  1.8 ZK      2018/01/17  Support YUV 10b input/output processing
--                          Support motion_box in vid_generator
--                          Re-organize the processing path for SD format
--                          Update HDMI tx path and change SD format to 27MHz-10b bus interface
--                          Design new mechanism in chan_scan for DDR arbiter 
--  1.9 ZK      2018/01/22  Optimize the DDR controller and video w/r buffer to acheive higher bandwidth, including
--                              Adopt "ROW+COLUMN+BANK" address map mechanism in the ddr controller
--                              Enlarge read/write request to 24 at one time for higher continuous r/w performance (proc_in_bus_merge & proc_out_rd_engine)
--                              Reduce the depth of bus_conv_fifo in mig_arbiter and enlarge the almost full threshold of bridger_app2vid in proc_out_strg2vid to avoid buffer overflow
--                          Add spi_flash_rw module
--                          Add vid_clk_xfer_thres which is safer for clock domain transferring at output side
--                          Support SDI Rx status feedback
--  1.10 ZK     2018/01/25  Update vid_generator/tsg_simple/video_info etc to support 4K format
--                          Add video_storage_mapping_4k and sub-modules to support 4K storage
--                          Validate SDI inputs/output including the following updates:
--                              Correct the configuration issue for LMH0397
--                              Correct the reset mechanism in vid_clk_xfer_thres
--                              Correct txrate_in in GTHio
--                          Correct product_type assignment for sub-board
--                          Assign oREG_REN_32b same as oREG_REN due to the update in SDK driver
--                          Modify the buffer depth of spi_flash_rw to 11 (2048B) 
--  1.11 ZK     2018/01/31  Increase gALMOST_EMPTY_OFFSET of ddr_cmd_fifo_inst to 5 in axi_mm_rd_from_ddr to avoid underflow issue after improving DDR bandwidth
--                          Increase gALMOST_EMPTY_OFFSET of data_buffer to 5 in proc_in_bus_merge to avoid underflow issue
--  1.12 ZK     2018/02/01  Support 4K output (YUV 8b/10b)
--                          Support motion box for 4K format
--  1.13 ZK     2018/02/05  Support Quad Link SQ mode at both input side and output side
--                          Give exp_oHDMI_TX_EN a low reset to fix HDMI Tx unrecognized after cold boot up
--  1.14 ZK     2018/02/11  Project for SDI-SUB (gPRODUCT_TYPE=2)
--                          Support Quad Link 2SI mode at both input side and output side
--                          Merge strg2vid_yuv_4k into strg2vid_top to multiplex oBRDG_FIFO_REN with timing logic
--                          Re-organize Tx router and add independent channel for UHD 96b
--  1.15 ZK     2018/02/26  Project for SDI-SUB (gPRODUCT_TYPE=2)
--                          Add module proc_in_aud and related processing modules including audio generator
--                          Update input frame buffer to support audio storage
--                          Add module proc_in_vid and support black insertion and format error detection
--                          Add debug way to reset GTP and GTP Tx channel
--                          Update I2C bus connection to support control the EEPROM via HDMI_TOP core
--                          Re-organize the card edge LED status
--  1.16 ZK     2018/03/01  Project for SDI-SUB (gPRODUCT_TYPE=2)
--                          Add audio_demux_top and audio_proc_in_router in proc_in_aud (not verified)
--                          Add module proc_out_strg2aud and fix some issues for other related modules
--                          Change the clock frequency of SPI flash to 110MHz in bitgen.xdc including rd_addr_ctrl_aud,proc_out_rd_engine,vam_frame_buffer_out etc
--  1.17 ZK     2018/03/07  Project for SDI-SUB (gPRODUCT_TYPE=2)
--                          Support SPI flash register write/read and data read
--                          Upgrade proc_in_aud module to optimize the processing mechanism
--  1.18 ZK     2018/03/15  Project for HDMI-SUB (gPRODUCT_TYPE=1)
--                          Update HDMI system to fix the issues in video receiving
--                          Support output phase control 
--                          Support SPI flash upgrade
--                          Disable Tandem bootup function because it fails due to external control of STARTUP primitive
--                          Change the configuration clock to 90MHz and enable bitstream compression
-- 1.19 ZK      2018/03/20  (Version not verified)
--                          Modify audio routing assignments at proc in side
--                          Support audio processing at output proc side (module proc_out_aud etc)
--                          Fix the host_page_num calculation of output buffer
--                          Generate FVH inner quad_link_2si_multiplex to fix 2SI receiving problem
--                          Trigger microblaze interrupt on iic_cmd_trig risign edge in HDMI_TOP
-- 1.20 ZK      2018/03/22  Update the flow control mechanism in proc_out_strg2vid to avoid bandwidth error for 4Kp60 format
--                          Connect presence status in HDMI 2.0 video bus to avoid black screen 
--                          Add ports for headphone audio and related debug codes in proc_out_aud
--                          Generate silence data when the audio output buffer is reset
--                          Correct audio presence routing and register mapping
-- 1.21 ZK      2018/03/27  Connect HDMI 1.3 sub board feedback (product_type)
--                          Support interleave buffer mode at both input and output side
--                          Fix frame non-aligned problem for capturing quad link SQ format
--                          Update the buffer hold mechanism to benifit reading out each frozen page
--                          Re-compile to avoid signal receiving issue in HDMI 2.0 for 4Kp60
-- 1.22 ZK      2018/03/30  Re-map audio storage structure mapping that uses higher 24b for audio data
--                          Correct audio LR channel mapping for storage
-- 1.23 ZK      2018/04/04  Add Adv proc module and registers
--                          Add HDMI 1.3 module and the hdmi13_sub_loc.xdc
-- 1.24 ZK      2018/04/06  Correct bugs in the chromaticity processing modules and validate the function
--                          Update proc_out_aud and aud_out_merge, validata Headphone audio output
-- 1.25 ZK      2018/04/12  Support 12 proc channels and 3 UHD groups
--                          Support alarms asserting
--                          Invert FVH polarity for LMH1983 when they are sourced from SDI timing
--                          Use individual HDR control for source side and destination side
--                          Validate audio receiver of HDMI 2.0
-- 1.25 ZK      2018/04/16  Add module sd525_vblk_crrct to fix SD525 capturing and playing issue
--                          Validate audio receiver of HDMI 1.3
--                          Fix SD receiver problem of HDMI 2.0
-- 1.26 ZK      2018/04/20  Fix HDMI 2.0 input captured in interleave mode
--                          Support HDMI 1.3 Rx and Tx (including processing modules and I2C control)
--                          Support 12 GPIO and main-board hardware version feedback
-- 1.27 ZK      2018/04/24  Fix Proc Chan 9 4K capturing and Proc Chan 11/12 capturing failure
--                          Add audio registers initialization for SIL9136 and chang its output format from RGB to be YC
--                          Disable I2C_EN bit in SYSMONE1 for pins I2C_SDA and I2C_SCLK as general purpose IOs (HDMI 1.3 Tx Audio SCLK/LRCLK)
--                          Modify the adv proc register address of group 2
--                          Add cpu_rsps_page_num in vam_proc_reg to validate CPU performance
-- 1.28 ZK      2018/04/27  Support quald link SQ for Proc channel 9-12 (both input and output side)
--                          Add standard mismatch flag to mask unexpected video foramt for both SQ and 2SI quad link receiver
--                          Update DscrPktEmb module to insert VPLD externally for quad link format
--                          Fix HDMI 1.3 FV timing error at 1080i and 525i format
--                          Update some modules to add HDMI 2.0 Tx audio ports
--                          Correct card edge LED led_clk_freq_ok
--                          Support dummy cycles configuration for different SPI flash part
--                          Support slew rate control for SDI 1 output following PCB Rev 2
-- 1.29 ZK      2018/05/02  Fix the DDR read bandwidth limitation including the following changes:
--                              Employ two mig_rdata_width_conv modules in mig_arbiter
--                              Modify the scan slot to 8 commands for each client in the chan_scan module
--                              Optimize the flow control in proc_out_rd_engine module
-- 1.30 ZK      2018/05/20  Support HDMI 2.0 Audio Tx
--                          Fix HDMI 1.3 SD Tx problem
--                          Add extra reset after video standard changes in GTPio module
--                          Remove the requirement for register adv_vid_src in vam_proc_top module
-- 1.31 ZK      2018/05/28  Change the scan period for each client back to 16 in chan_scan module to improve DDR bandwidth efficiency
--                          Fix the Adv Proc fails working in output proc channels
--                          Support audio presence detection for HDMI 1.3 Rx
--                          Add "cmd_done_clr" mechanism for SPI flash access  
--                          (note: add chipscope debug core in the module proc_interrupt)  
-- 1.32 ZK      2018/05/30  Fix audio capturing pop noise for SQ format by updating the module proc_in_bus_merge
--                          Fix Output Proc Chan 9-12 overflow problem by adding flag conv_fifo_alfull2 in mig_arbiter
--                          Improve SDI out stability by extending tx_std_xcnt to wait 128ms in GTHio
-- 1.33 ZK      2018/05/31  Optimize async_fifo_s2f to make the transferring safer (failure of Internal TSG and input capturing may be caused by it)
-- 1.34 ZK      2018/06/06  Support Proc Chan 13&14 (update nio_top,registers_top,vam_proc_out)
--                          Fix buffer overlapped when capturing or playing in field mode
--                          Support polarity swap control for HDMI 2.0 Rx/Tx MTGio
-- 1.34 ZK      2018/06/21  Enable SDI channel 8-10 to be compatible for SDI8X sub-board
--                          Adopt simple ultrascale_0_gthe3_channel_wrapper module for GTH tx path
--                          Correct field swapped issue in proc_interrupt
--                          Report "locked" when the reference source is internal freerun
--                          Optimize alarms generation based on proper settings
--                          Optimize HDMI 2.0 core to avoid audo channel mass-up after power on
-- 1.35 ZK      2018/07/04  Merge VOIP related modules and parameters
--                          Update quad_link_2si_multiplex to fix link 1/2 and link 3/4 are swapped
--                          Update rd_addr_ctrl_vid to fix pixel shifted in field 2 in interleave mode
--                          Only support audio processing on Proc Chan 1/5/9/13/14
-- 1.36 ZK      2018/07/17  Update ADV_PROC and support 12b precision and 4096 steps LUT
--                          Add clock constrain hdmi20_phy_clock to resolve HDMI20 noisy data for receiving
-- 1.37 ZK      2018/07/19  Support and validate HDMI20_SDI4X board
--                          Support colorimetry bits for ST352M payload
--                          Add video legalization function for inputs and outputs
-- 1.38 ZK      2018/07/25  Enable SDI 3-6 for supporting HDMI20_SDI4X board
--                          Update MC to fix LMH0397 configurations
--                          Update vid_clk_xfer_thres to fix random failure for 3G standard
-- 1.39 ZK      2018/07/27  Fix pixel noise problem at 2160p50 format
--                          Support decoding ST352M payload for QL-2SI format for detecting link presence and mapping
-- 1.40 ZK      2018/07/30  Fix ADV LUT problem
--                          Update proc_interrupt to optimize hold procedures
-- 1.41 ligx    2018/08/03  Support Analog video and audio
-- 1.42 ZK      2018/08/14  Update HDMI 2.0 Rx EDIT value
--                          Update i2c_exp_init2 to generate proper EDIT for HDMI 1.3 and add hot plug insertion after EDIT is ready
--                          Fix video_legalization for non-4K format
--                          Fix SQ link shifting when gPROC_IN_4K_EN is disabled
--                          Update proc_out_strg2vid to generate black signals when buffer is reset or disabled
--                          Integrate VAOP ports, add composite video, analog & aes tx audio, and i2c_vaop_top module
--                          Remove generic parameter gCMPST_EN
-- 1.43 ZK      2018/08/21  Update modules to be compatible for RB8S board
--                          Include audio SRC, i2c_adv7391_ctrl,i2c_adv7281_ctrl etc for VAOP board
--                          Add more gerenic parameters for VAOP board
--                          Add pipe line delay on video path for phase alignment between links when audio embedder is disabled
-- 1.44 ZK      2018/09/05  Validate VAOP function including Composite Video Tx, Analog Audio Rx/Tx and AES Rx/Tx, and also SRC mechanism
--                          Adopt 12G-SDI compatible module ultrascale_0_gthe3_channel_wrapper and use kugth_uhdsdi_control_3g for DRP
--                          Fix audio compatibility issue of HDMI 2.0 output at 2160p50/59/60 format
-- 1.45 ZK      2018/09/20  Add black video mechanism on output after power up
--                          Fix some issues for VAOP
--                          Change CCLK to 82MHz in bitgen.xdc
--                          Update proc_in_router and vam_proc_top module for RB8S board (no affect for RB8)
-- 1.46 ZK      2018/10/18  Add UHD2HD module
--                          Enable audio Line Out
--                          Correct analog audio out channel mapping problem
-- 1.47 ZK      2018/10/28  Fix UHD2HD direction judgment when sourced from Proc Chan 5 & 9
--                          Modify reset mechanism of HDMI 2.0 audio Tx and disable reset by silence
-- 1.48 LGX     2018/10/31  Fix HDMI 2.0 Tx audio phase corrupted issue
-- 1.49 ZK      2018/11/08  Assign gVID_IN_EN bit 10&11 for UHD2HD function
--                          Assign SQD2HD mode for input buffer by FPGA automatically
-- 1.50 ZK      2018/11/10  Reset HDMI audio tx path when video format error is detected to avoid channel shifting
-- 1.51 ZK      2018/12/14  Support RB6B-Analog Audio card 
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
-- 1.52 ZK      2018/12/16  Support metadata capturing including global timestamp and LTC
--                          Extend PCIe user interrupt to 2 bits
--                          Optimize axi_mm_rd_from_ddr module
--                          Add force black function in tsg_simple for debugging
-- 1.53 ZK      2018/12/17  Correct bit mapping for interrupt group 2
-- 1.54 ZK      2018/12/25  Optimize DMA capturing mechanism to improve effiency
--                          Improve the stability for capturing frame start of LMH1981
--                          Improve composite video rx timing
-- 1.55 ZK      2019/01/31  Support metadata in HDMI 2.0 Tx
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
-- 1.56 ligx    2019/02/13  HDMI2.0 rx support RGB Format
--                          Make black video phase to input video in a closed distance in Proc_in_vid
-----------------------------------------------------------------------------------------
-- 3.57 ZK      2019/04/15  Merge updates as described in RB8S project
-- 3.58 ligx    2019/06/17  Improve DDR efficiency
--							Correct temprature and fan speed mapping
-- 3.59 ligx    2019/06/25  Fixed cannot detect Analog video in
-- 3.60 ligx    2019/11/20  Support customer ANC
-- 3.61	WYK		2019/12/23	gFPGA_VERSION	
-- 3.62 ligx    2020/01/19  Disable gPROC_IN_META_EN/gPROC_OUT_META_EN of all channel
-- 3.63 xxxx    2020/10/14  Enable ATC process
-- 3.64 xxxx    2020/12/12  Fixed hdmi2.0 cannot receive pc display card audio 
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package prod_def_pkg is

    constant gPRODUCT_TYPE      : std_logic_vector(3 downto 0) :=x"1";          -- ID=1 for HDMI 2.0 project
    constant gFPGA_VERSION      : std_logic_vector(31 downto 0):=x"201212" & gPRODUCT_TYPE & x"1";     -- address: 0x24
    constant gENCPY_EN          : std_logic:='1';                                -- Enable manufacture encryption check
    --------------------------------------------------
    -- Functions
    --------------------------------------------------
    -- the functions could be enabled or disabled in different scenarios, to reduce the compiling period
    constant gPCIE_EN           : std_logic:='1';                                   -- Enable PCIe Link (if disabled, should comment the constrains of "Tandem Bootup" in bitgen.xdc)
    constant gDDR_MIG_EN        : std_logic:='1';                                   -- enable MIG core
    constant gDDR_BRAM_EN       : std_logic:='0';                                   -- use BRAM instead of DDR chipsets
    constant gHDMI20_EN         : std_logic:='1';                                   -- HDMI 2.0 function enable (use HDMI 2.0 sub-board)
    constant gHDMI13_EN         : std_logic:='1';                                   -- HDMI 1.3 function enable (use HDMI 1.3 sub-board)
    constant gSDI_RX_EN         : std_logic_vector(9 downto 0):="0000111111";    -- SDI Rx channel enable
    constant gSDI_TX_EN         : std_logic_vector(9 downto 0):="0000111111";    -- SDI Tx channel enable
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
                                                                         
    constant gPROC_IN_CH_EN     : std_logic_vector(15 downto 0):=x"3FFF";
    constant gPROC_IN_4K_EN     : std_logic_vector(15 downto 0):=x"0111";
    constant gPROC_IN_ALPHA_EN  : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_IN_VID_EN    : std_logic_vector(15 downto 0):=x"FFFF";  
    constant gPROC_IN_AUD_EN    : std_logic_vector(15 downto 0):=x"3111";
    constant gPROC_IN_META_EN   : std_logic_vector(15 downto 0):=x"0000";
    constant gPROC_OUT_CH_EN    : std_logic_vector(15 downto 0):=x"3FFF";
    constant gPROC_OUT_4K_EN    : std_logic_vector(15 downto 0):=x"0111";
    constant gPROC_OUT_VID_EN   : std_logic_vector(15 downto 0):=x"FFFF";  
    constant gPROC_OUT_AUD_EN   : std_logic_vector(15 downto 0):=x"3111";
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



