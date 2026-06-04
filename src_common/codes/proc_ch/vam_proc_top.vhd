--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/19  ZK          Initial version
--  1.2     2018/01/03  ZK          Add some debug signals
--  1.3     2018/01/10  ZK          Add some debug signals
--  1.4     2018/01/17  ZK          Revise the clock_enable to 27M for HDMI 2.0 tx interface
--  1.5     2018/01/19  ZK          For HDMI 20, bypass the proc output to output directly without clock domain transferring
--  1.6     2018/01/25  ZK          Update vid_generator/video_info to support 4K interface
--  1.7     2018/02/01  ZK          Add gPROC_OUT_4K_EN for vam_proc_out and vam_frame_buffer
--  1.8     2018/02/11  ZK          Update iSDI_TX_SRC etc to 5b width
--  1.9     2018/02/26  ZK          Connect audio bus between vam_proc_in and vam_frame_buffer
--  1.10    2018/03/01  ZK          Add port iAUD_CLK49M152 and proc out audio ports in vam_frame_buffer
--  1.11    2018/03/15  ZK          Add port iVID_PPS_IN 
--  1.12    2018/03/19  LGX         Add ports and signals for audio outputs
--  1.13    2018/03/22  ZK          Add AES and I2S ports
--  1.14    2018/04/04  ZK          Add module adv_proc_top to insert on input or output path  
--  1.15    2018/04/04  ligx        rename ana_xxx relative signal and port name to i2s_signal_name  
--                                  Add iHP_OUT_SOURCE port 
--	1.16    2018/04/04  ligx        Add audio ports of hdmi1.3 and hdmi2.0
--  1.17    2018/04/18  ZK          Add port iHDMI13_TX_CE
--  1.18    2018/04/23  ZK          Add registers adv1_proc_en and adv2_proc_en  
--  1.19    2018/04/27  ligx        Add proc_in standard match flag for mask proc standard mismatch with video standard
--  1.20    2018/04/27  ZK          Correct oSDI_TX_VPLD for Quad Link 2SI format
--  1.21    2018/05/19  ZK          Remove the requirement for register adv_vid_src in vam_proc_top module
--  1.22    2018/5/22   ZK          Revise the connection for port iADV1_VID_SRC/iADV2_VID_SRC of adv_proc_top
--  1.23    2018/06/27  ZK          Add ports for SFP Rx/Tx streaming and set up the connection between vam_proc_in and vam_proc_out
--  1.24    2018/07/05  ZK          Add gPROC_OUT_INFO_EN
--  1.25    2018/07/15  ZK          Add gCAL_BITS in adv_proc_top
--  1.26    2018/07/17  ZK          Add colorimetry bits for ST352M payload
--  1.27    2018/08/15  ZK          Extend SDI Rx/Tx ports to 12 groups
--	1.28	2018/08/20	ligx		Add ports¡¢signal for VAOP
--  1.29    2018/08/21  ZK          Re-order the ports
--	1.30	2018/08/31	ligx		Add iAUD_RX_CONV_EN \iAUD_TX_CONV_EN \ iAES_SRC_BYPASS ports
--  1.31    2018/09/17  ligx        Add oAES_RX_PRES port
--  1.32    2018/09/19  ZK          Add gRB8S_BASE_BRD and some ports and signals for RB8S (no affect for RB8)
--  1.33    2018/10/06  ZK          Support UHD2HD processing path
--  1.34    2018/10/12  ZK          Assign all bits of iSDI_UHD_RX_STD to downstream modules
--  1.35    2018/10/25  ZK          Correct the assignment for proc_in0_out1(1) and proc_in0_out1(2)
--  1.36    2018/11/08  ZK          Assign SQD2HD mode for input buffer by FPGA automatically
--  1.37    2018/12/05  ZK          Add st352m transfer characteristics bits
--  1.38    2018/12/13  ZK          Add parameter gPROC_IN_ALPHA_EN
--  1.39    2018/12/14  ligx        Add LTC and global timestamp related ports
--  1.40    2018/12/15  ZK          Change oLTC_RX_DATA to type tTimeCode_Ext
--  1.41    2019/01/15  ZK          Support converting to 1080i format for uhd2hd module
--  1.42    2019/01/31  ZK          Add port iHDMI20_RX_COLOR_INFO and connect proc_in_color_info to frame buffer
--  1.43    2019/02/22  ZK          Support half rate conversion in UHD2HD
--  1.44    2019/02/26  ZK          Support passing VANC
--  1.45    2019/03/06  ZK          Add gIPG_MODE and change gBUFFER_ACT_EXT to one bit width
--                                  Separate iPROC_BUFF_CTRL_x16 to iPROC_IN_BUFF_CTRL_x16 and iPROC_OUT_BUFF_CTRL_x16
--  1.46    2019/03/08  ZK          Add generic parameter gPROC_OUT_AUD_MUTE
--  1.47    2019/03/12  ZK          Generation for frame buffers are also based on VID_EN
--  1.48    2019/03/29  ZK          Add HI3531 VI ports for IPG project
--  1.49    2019/04/05  ZK          Correct vpld info of SDI 1/2/11/12 on RB8S for quad link output
--                                  Add proc_out_vid_frozen connection
--  1.50    2019/05/07  ZK          Add alpha ports to follow the updates in Graphic project
--  1.51    2019/05/20  ZK          Add gMIX_PROC_EN
--  1.52    2019/05/22  ZK          Correct the source selection for vid_tx_trsf and vid_tx_color when vid_tx_ql_en='0'
--  1.53    2019/08/07  ZK          Support ST2110
--  1.54    2019/08/13  ZK          Support ST2110 video/audio alignment
--  1.55    2019/09/30  WYK         Add the signal iCHECK_FAIL_FLAG
--  1.56	2019/10/08	WYK			hi3531d video and audio sync
--  1.57	2019/10/08	WYK    		Add the signal iIPG_FLAG
--  1.58    2019/11/07  ligx        Removed port iIPG_FLAG and iHI3531_AO_LRCLK_VO_DOMAIN
--  1.59    2019/11/12  ligx        Support customer metadata
--  1.60    2019/11/14  ligx        Support tx colormetry and transfer Characteristic follow buffer 
--  1.61	2019/11/25	WYK    		Add gPROC_IN_ALARM_EN
--  1.62	2020/03/06	WYK    		Add gPROC_IN_KEY_EN
--  1.63    2020/03/19  ligx        For disable Chroma Key in useless project,changed default value of gPROC_IN_KEY_EN to "0000" 
--  1.64    2020/05/12  ligx        Add LTC synchronize with reference
--  1.65    2020/09/28  ligx        Add st352m_buf_en 
--  1.66    2026/3/11  CW          modify vid_tx_vpld byte3 bit map for HDSDI (ACCORDING TO SMPTE292-1-2018)
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.vam_proc_pkg.all;
use work.adv_proc_pkg.all;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
use work.ATC_Gen_pkg.all;

entity vam_proc_top is
generic(
    -- Main Board Type
    gRB8S_BASE_BRD          : std_logic:='0';  
    -- Configurations of proc channels
    gPROC_IN_CH_EN          : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_4K_EN          : std_logic_vector(15 downto 0):=x"0011";
    gPROC_IN_ALPHA_EN       : std_logic_vector(15 downto 0):=x"0000";
    gPROC_IN_VID_EN         : std_logic_vector(15 downto 0):=x"FFFF";  
    gPROC_IN_AUD_EN         : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_AUD_DMX        : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_AUD_SRC        : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_META_EN        : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_ALARM_EN       : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_KEY_EN         : std_logic_vector(15 downto 0):=x"0000";
    gPROC_OUT_CH_EN         : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_4K_EN         : std_logic_vector(15 downto 0):=x"0011";
    gPROC_OUT_VID_EN        : std_logic_vector(15 downto 0):=x"FFFF"; 
    gPROC_OUT_AUD_EN        : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_AUD_MUTE      : std_logic_vector(15 downto 0):=x"0000";
    gPROC_OUT_AUD_MUX       : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_META_EN       : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_INFO_EN       : std_logic_vector(15 downto 0):=x"0000";       -- insert VPLD/LN/CRC on the proc output
    -- special features
    gIPG_MODE               : std_logic:='0';
    gBUFFER_ACT_EXT         : std_logic:='0';                               -- extend the active video area to cover VANC area as well
    -- Advance Proc channels
    gADV_PROC_EN            : std_logic_vector(3 downto 0) := "1111";
    gADV_PROC_CHRM_EN       : std_logic_vector(15 downto 0):=x"FFFF";
    -- Graphic Mixer
    gMIX_PROC_EN            : std_logic_vector(3 downto 0) := "0000";
    -- UHD2HD Conversting channel
    gUHD2HD_EN              : std_logic_vector(1 downto 0) := "11";
    -- Configurations of input channels
    gVID_IN_EN              : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    -- Configurations of output channels
    gVID_OUT_EN             : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    gAES_OUT_EN             : std_logic_vector(15 downto 0):=x"FFFF";
    gI2S_OUT_EN             : std_logic_vector(15 downto 0):=x"FFFF";
    -- Configurations of discrete audio in
    gAES_RX_EN              : std_logic_vector(7 downto 0) := "00001111";
    gANA_RX_EN              : std_logic_vector(7 downto 0) := "00001111";
    gAES_SRC_EN             : std_logic;
    -- Configuration of LTC
    gLTC_RX_EN              : std_logic
    );
port (
    ------------------------------------------------------------
    -- General
    ------------------------------------------------------------
    iSYS_RESET              : in    std_logic;
    iREG_CLK                : in    std_logic;                      -- register clock
    iPROC_CLK150M           : in    std_logic;                      -- proc clock 150MHz or higher
    iPROC_CLK150M_CE        : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    iAUD_CLK49M152          : in    std_logic;                      -- audio 49.152MHz clock, synchronized to output
    iCLK27M                 : in    std_logic;                      -- 27M clock
    iVID_PPS_IN             : in    std_logic_vector(1 downto 0);   -- b0 for integer rate; b1 for fractional rate
    iREF_INTR               : in    std_logic;
    iLTC_SYNC_REF           : in    std_logic;
    iGLB_TIMESTAMP          : in    std_logic_vector(63 downto 0);  -- global time stamp
    iCHECK_FAIL_FLAG        : in    std_logic;                      -- licensed ctrl
    iST352M_BUF_EN          : in    std_logic;
    ------------------------------------------------------------
    -- Controls & Status
    ------------------------------------------------------------
    iPROC_IN_CTRL_x16       : in    tPROC_IN_CTRL_x16;
    oPROC_IN_STATUS_x16     : out   tPROC_IN_STATUS_x16;
    iPROC_OUT_CTRL_x16      : in    tPROC_OUT_CTRL_x16;
    oPROC_OUT_STATUS_x16    : out   tPROC_OUT_STATUS_x16;
    iPROC_IN_BUFF_CTRL_x16  : in    tPROC_BUFF_CTRL_x16;
    iPROC_OUT_BUFF_CTRL_x16 : in    tPROC_BUFF_CTRL_x16;
    oPROC_BUFF_STATUS_x16   : out   tPROC_BUFF_STATUS_x16; 
    iADV_PROC_CTRL          : in    tADV_PROC_CTRL;
    oADV_PROC_STATUS        : out   tADV_PROC_STATUS;      
    ------------------------------------------------------------
    -- Inputs
    ------------------------------------------------------------
    -- video sdi
    iSDI_RX_CLK             : in    tD1_x12;
    iSDI_RX_CE              : in    tD1_x12;
    iSDI_RX_DATA            : in    tD20_x12;
    iSDI_RX_FVH             : in    tD3_x12;
    iSDI_RX_PRES            : in    tD1_x12;
    iSDI_RX_STD             : in    tD9_x12;
    -- video sdi uhd
    iSDI_UHD_RX_CLK         : in    tD1_x4;
    iSDI_UHD_RX_CE          : in    tD1_x4;
    iSDI_UHD_RX_DATA        : in    tD80_x4;
    iSDI_UHD_RX_PRES        : in    tD1_x4;
    iSDI_UHD_RX_STD         : in    tD9_x4;
    -- voip sfp 1 (only stream 0-5 are supported)
    iSFP1_RX_CLK            : in    tD1_x8;
    iSFP1_RX_CE             : in    tD1_x8;
    iSFP1_RX_DATA           : in    tD20_x8;
    iSFP1_RX_PRES           : in    tD1_x8;
    iSFP1_RX_STD            : in    tD9_x8;
    iSFP1_RX_2110           : in    tD1_x8;
        -- st2110 audio stream
    iSFP1_RX_AUD_VALID      : in    tD1_x8;  
    iSFP1_RX_AUD_CHAN       : in    tD4_x8;  
    iSFP1_RX_AUD_DATA       : in    tD24_x8;
    iSFP1_RX_AUD_PRES       : in    tD1_x8;
    iSFP1_RX_AUD_ADJ        : in    tD8_x8;
    -- voip sfp 2 (only stream 0-5 are supported)
    iSFP2_RX_CLK            : in    tD1_x8;
    iSFP2_RX_CE             : in    tD1_x8;
    iSFP2_RX_DATA           : in    tD20_x8;
    iSFP2_RX_PRES           : in    tD1_x8;
    iSFP2_RX_STD            : in    tD9_x8;
    iSFP2_RX_2110           : in    tD1_x8;
        -- st2110 audio stream
    iSFP2_RX_AUD_VALID      : in    tD1_x8;  
    iSFP2_RX_AUD_CHAN       : in    tD4_x8;  
    iSFP2_RX_AUD_DATA       : in    tD24_x8;
    iSFP2_RX_AUD_PRES       : in    tD1_x8;
    iSFP2_RX_AUD_ADJ        : in    tD8_x8;
    -- composite
    iCMPST_RX_CLK           : in    std_logic;
    iCMPST_RX_DATA          : in    std_logic_vector(9 downto 0); 
    iCMPST_RX_FVH           : in    std_logic_vector(2 downto 0);
    iCMPST_RX_PRES          : in    std_logic; 
    iCMPST_RX_STD           : in    std_logic_vector(8 downto 0);
    -- video hdmi 1.3
    iHDMI13_RX_CLK          : in    std_logic;
    iHDMI13_RX_CE           : in    std_logic;
    iHDMI13_RX_DATA         : in    std_logic_vector(19 downto 0);
    iHDMI13_RX_FVH          : in    std_logic_vector(2 downto 0);
    iHDMI13_RX_PRES         : in    std_logic;
    iHDMI13_RX_STD          : in    std_logic_vector(8 downto 0);
    -- rx audio hdmi 1.3
    iHDMI13_RX_AUD_VALID    : in    std_logic;
    iHDMI13_RX_AUD_CHAN     : in    std_logic_vector(3 downto 0);
    iHDMI13_RX_AUD_DATA     : in    std_logic_vector(27 downto 0);
    iHDMI13_RX_AUD_PRES     : in    std_logic_vector(3 downto 0); 
    -- video hdmi 2.0
    iHDMI20_RX_CLK          : in    std_logic;
    iHDMI20_RX_CE           : in    std_logic;
    iHDMI20_RX_DATA         : in    std_logic_vector(95 downto 0);
    iHDMI20_RX_FVH          : in    std_logic_vector(2 downto 0);
    iHDMI20_RX_PRES         : in    std_logic;
    iHDMI20_RX_STD          : in    std_logic_vector(8 downto 0);
    iHDMI20_RX_COLOR_INFO   : in    std_logic_vector(3 downto 0);   -- b[3:2]: Colorimetry;  b[1:0]: Transfer Characteristics
    -- rx audio hdmi 2.0
    iHDMI20_RX_AUD_VALID    : in    std_logic;
    iHDMI20_RX_AUD_CHAN     : in    std_logic_vector(3 downto 0);
    iHDMI20_RX_AUD_DATA     : in    std_logic_vector(27 downto 0);
    iHDMI20_RX_AUD_PRES     : in    std_logic_vector(3 downto 0);
            
    -- AES 
    iAES_RX_IN              : in    tD1_x8;
    oAES_RX_PRES            : out   std_logic_vector(7 downto 0);  --pairs present
    
    --Analog dB full scale;  '1': convert from 22dBu to 24dBu; '0': no convert
    iAUD_RX_CONV_EN         : in    std_logic;
    iAUD_TX_CONV_EN         : in    std_logic;
    
    -- Analog Audio RX
    oANA_I2S_BCLK           : out   std_logic;
    oANA_I2S_LRCLK          : out   std_logic;
    iANA_I2S_DATA           : in    tD1_x8;                 
    
    -- SRC BYPASS
    iAES_SRC_BYPASS         : in    std_logic_vector(7 downto 0);   --audio pair; 1: src bypass; 0:src used  
    iANA_SRC_BYPASS         : in    std_logic_vector(7 downto 0);   --audio pair; 1: src bypass; 0:src used     
    
    -- LTC IN   
    iLTC_RX_PIN             : in    std_logic;
    oLTC_VALID              : out   std_logic;
    oLTC_PRES               : out   std_logic;
    oLTC_FR                 : out   std_logic_vector(1 downto 0);   -- "00":23/24; "01":25; "10":29/30;
    oLTC_RX_DATA            : out   tTimeCode_Ext; 
    
    -- tsg
    iTSG_RX_CLK             : in    std_logic;                      -- 148.5MHz or 148.35MHz based on iTSG_RX_STD
    iTSG_RX_STD             : in    std_logic_vector(8 downto 0);
    iTSG_RX_TYPE            : in    std_logic_vector(3 downto 0);   -- select tsg pattern
    iTSG_RX_FORCE_BLK       : in    std_logic;
    ------------------------------------------------------------
    -- Outputs
    ------------------------------------------------------------
    -- video sdi
    iSDI_TX_SRC             : in    tD5_x12;
    iSDI_TX_CLK             : in    tD1_x12;
    iSDI_TX_CE              : in    tD1_x12;
    oSDI_TX_DATA            : out   tD20_x12;
    oSDI_TX_FVH             : out   tD3_x12;
    oSDI_TX_STD             : out   tD9_x12;
    oSDI_TX_VPLD            : out   tD32_x12;
    -- video sdi 12g/6g/3g/hd/sd for RB8S
    iSDI_UHD_TX_MODE        : in    tD1_x4;                 -- '1' for SDI is 6G/12G, '0' for SD/HD/3G
    iSDI_UHD_TX_CLK         : in    tD1_x4;
    iSDI_UHD_TX_CE          : in    tD1_x4;
    oSDI_UHD_TX_DATA        : out   tD80_x4;
    oSDI_UHD_TX_STD         : out   tD9_x4;
    oSDI_UHD_TX_VPLD        : out   tD32_x4;
    -- voip sfp1 (only stream 0-5 are supported)
    iSFP1_TX_SRC            : in    tD5_x8;
    oSFP1_TX_CLK            : out   tD1_x8;
    oSFP1_TX_CE             : out   tD1_x8;
    oSFP1_TX_DATA           : out   tD20_x8;
    oSFP1_TX_FVH            : out   tD3_x8;
    oSFP1_TX_STD            : out   tD9_x8;
    -- voip sfp2 (only stream 0-5 are supported)
    iSFP2_TX_SRC            : in    tD5_x8;
    oSFP2_TX_CLK            : out   tD1_x8;
    oSFP2_TX_CE             : out   tD1_x8;
    oSFP2_TX_DATA           : out   tD20_x8;
    oSFP2_TX_FVH            : out   tD3_x8;
    oSFP2_TX_STD            : out   tD9_x8;
    -- hi3531 vi
    iHI3531_VI_SRC          : in    tD5_x4;
    iHI3531_VI_CLK          : in    tD1_x4;
    iHI3531_VI_CE           : in    tD1_x4;
    oHI3531_VI_DATA         : out   tD20_x4;
    oHI3531_VI_STD          : out   tD9_x4;
    -- composite
    iCMPST_TX_SRC           : in    std_logic_vector(4 downto 0);
    iCMPST_TX_CLK           : in    std_logic;  
    oCMPST_TX_DATA          : out   std_logic_vector(9 downto 0);
    oCMPST_TX_FVH           : out   std_logic_vector(2 downto 0);
    oCMPST_TX_STD           : out   std_logic_vector(8 downto 0);
    -- video hdmi 1.3 (TBD)
    iHDMI13_TX_SRC          : in    std_logic_vector(4 downto 0);
    iHDMI13_TX_CLK          : in    std_logic;                      -- 148.5MHz or 138.35MHz 
    iHDMI13_TX_CE           : in    std_logic;                      -- 148M/74M/27M
    oHDMI13_TX_DATA         : out   std_logic_vector(19 downto 0);
    oHDMI13_TX_FVH          : out   std_logic_vector(2 downto 0);
    oHDMI13_TX_STD          : out   std_logic_vector(8 downto 0);
    -- video hdmi 2.0 (all running in iPROC_CLK150M) 
    iHDMI20_TX_SRC          : in    std_logic_vector(4 downto 0);
    oHDMI20_TX_CLK          : out   std_logic;
    oHDMI20_TX_CE           : out   std_logic;
    oHDMI20_TX_DATA         : out   std_logic_vector(95 downto 0);
    oHDMI20_TX_FVH          : out   std_logic_vector(2 downto 0);
    oHDMI20_TX_STD          : out   std_logic_vector(8 downto 0);
    -- audio hdmi2.0
    oHDMI20_TX_AUD_VALID    : out   std_logic;
    oHDMI20_TX_AUD_CHAN     : out   std_logic_vector(3 downto 0);
    oHDMI20_TX_AUD_DATA     : out   std_logic_vector(27 downto 0);
    
    -- discrete audio
    iAES_OUT_SOURCE         : in    tD8_x8;
    oAES_OUT                : out   tD1_x8;
    iI2S_OUT_SOURCE         : in    tD8_x8;
    iHP_OUT_SOURCE          : in    std_logic_vector(7 downto 0);
    
    oI2S_MCLK               : out   tD1_x16;
    oI2S_BCLK               : out   tD1_x16;
    oI2S_LRCLK              : out   tD1_x16;
    oI2S_SDATA              : out   tD1_x16;
    
    -- st2110 audio
    oSFP1_TX_AUD_CLK        : out   tD1_x8;
    oSFP1_TX_AUD_VALID      : out   tD1_x8;
    oSFP1_TX_AUD_CHAN       : out   tD4_x8;
    oSFP1_TX_AUD_DATA       : out   tD24_x8;
    oSFP1_TX_AUD_CUVZ       : out   tD4_x8;
    
    oSFP2_TX_AUD_CLK        : out   tD1_x8;
    oSFP2_TX_AUD_VALID      : out   tD1_x8;
    oSFP2_TX_AUD_CHAN       : out   tD4_x8;
    oSFP2_TX_AUD_DATA       : out   tD24_x8;
    oSFP2_TX_AUD_CUVZ       : out   tD4_x8;
    
    ------------------------------------------------------------
    -- UHD2HD Converter
    ------------------------------------------------------------
    iUHD2HD_1_SRC_SEL       : in    std_logic_vector(1 downto 0);
    iUHD2HD_2_SRC_SEL       : in    std_logic_vector(1 downto 0);
    
    ------------------------------------------------------------
    -- Memory Interface
    ------------------------------------------------------------
    iAPP_CLK                : in    std_logic;
    oAPP_WR_REQ             : out   tD1_x16;
    iAPP_WR_ACK             : in    tD1_x16;
    oAPP_WR_ADDR            : out   tD28_x16;
    oAPP_WR_DATA            : out   tD512_x16;
    oAPP_RD_REQ             : out   tD1_x16;
    iAPP_RD_ACK             : in    tD1_x16;
    oAPP_RD_ADDR            : out   tD28_x16;
    iAPP_RD_VALID_128b      : in    tD1_x16;
    iAPP_RD_DATA_128b       : in    tD128_x16;
    iAPP_RD_MCNT_128b       : in    tD2_x16;      
    ------------------------------------------------------------
    -- Others
    ------------------------------------------------------------
    oDEBUG_OUT              : out   std_logic_vector(127 downto 0)   
);
end vam_proc_top;

architecture rtl of vam_proc_top is
    
    signal vid_rx_clk           : tD1_x32;
    signal vid_rx_ce            : tD1_x32;
    signal vid_rx_data          : tD96_x32;
    signal vid_rx_fvh           : tD3_x32;
    signal vid_rx_pres          : tD1_x32;
    signal vid_rx_std           : tD9_x32;
    signal vid_rx_status        : tD32_x32;
    
    signal aud2110_rx_en        : tD1_x16;
    signal aud2110_rx_valid     : tD1_x16;
    signal aud2110_rx_chan      : tD4_x16;
    signal aud2110_rx_data      : tD24_x16;
    signal aud2110_rx_pres      : tD1_x16;
    signal aud2110_rx_adj       : tD8_x16;
    
    signal tsg_rx_ce            : std_logic;  
    signal tsg_rx_data          : std_logic_vector(95 downto 0);
    signal tsg_rx_fvh           : std_logic_vector(2 downto 0);
        
    signal proc_in_vid_clk      : tD1_x16;
    signal proc_in_vid_ce       : tD1_x16;
    signal proc_in_vid_data     : tD96_x16;
    signal proc_in_vid_alpha    : tD48_x16;
    signal proc_in_vid_fvh      : tD3_x16;
    signal proc_in_vid_pres     : tD1_x16;
    signal proc_in_vid_std      : tD9_x16;
    
    signal proc_in_aud_valid    : tD1_x16;
    signal proc_in_aud_chan     : tD4_x16;
    signal proc_in_aud_data     : tD24_x16;
    signal proc_in_aud_cuvz     : tD4_x16;
    signal proc_in_aud_pres     : tD16_x16; 
    signal proc_in_aud_adj      : tD8_x16; 
    
    signal cus_anc_pres         : tD1_x16;
    signal cus_anc_cs_err       : tD1_x16;
    signal cus_anc_dvalid       : tD1_x16;
    signal cus_anc_dc_flag      : tD1_x16;
    signal cus_anc_data         : tD8_x16;
    
    signal ltc_valid            : std_logic;
    signal ltc_pres             : std_logic;
    signal ltc_frame_rate       : std_logic_vector(1 downto 0);
    signal ltc_data             : std_logic_vector(63 downto 0);
    
    signal proc_atc_pres        : tD1_x16;
    signal proc_atc_valid       : tD1_x16;
    signal proc_atc_data        : tTimeCode_Ext_x16;
    
    signal ltc_valid_sync       : std_logic;
    signal ltc_data_sync        : std_logic_vector(65 downto 0);
    
    signal ltc_valid_xfer       : std_logic;
    signal ltc_data_xfer        : std_logic_vector(65 downto 0);  --ltc_frame_rate & ltc_data
    signal ltc_struction_xfer   : tTimeCode_Ext; 
    
    signal glb_timestamp_xfer   : std_logic_vector(63 downto 0);
    
    signal proc_out_vid_clk     : tD1_x16;
    signal proc_out_vid_ce_t    : tD1_x16;
    signal proc_out_vid_fvh_t   : tD3_x16;
    signal proc_out_vid_std     : tD9_x16;
    signal proc_out_vid_ce      : tD1_x16;
    signal proc_out_vid_data    : tD96_x16;
    signal proc_out_vid_alpha   : tD48_x16;
    signal proc_out_vid_fvh     : tD3_x16;
    
    signal proc_out_aud_clk     : tD1_x16;
    signal proc_out_aud_valid   : tD1_x16;
    signal proc_out_aud_chan    : tD4_x16;
    signal proc_out_aud_data    : tD24_x16;
    signal proc_out_aud_cuvz    : tD4_x16;
    
    signal proc_out_meta_valid  : tD1_x16;
    signal proc_out_meta_data   : tD8_x16;
    signal proc_out_meta_dcnt   : tD11_x16;
    
    signal aud_aes_proc_out_sel : tD4_x8;
    signal aud_aes_chan_src_sel : tD3_x8;
    signal aud_i2s_proc_out_sel : tD4_x8;
    signal aud_i2s_chan_src_sel : tD3_x8;
    signal aud_hp_proc_out_sel  : std_logic_vector(3 downto 0);
    signal aud_hp_pair_src_sel  : std_logic_vector(2 downto 0);
           
    signal vid_tx_clk           : tD1_x32;
    signal vid_tx_ce            : tD1_x32;
    signal vid_tx_ce_proc       : tD1_x32;
    signal vid_tx_data          : tD96_x32;
    signal vid_tx_fvh           : tD3_x32;
    signal vid_tx_std           : tD9_x32;
    signal vid_tx_vpld          : tD32_x32;
    signal vid_tx_ql2si         : tD1_x32;
    signal vid_tx_src           : tD5_x32;
    signal vid_tx_src_ql        : tD4_x32;
    signal vid_tx_ql_en         : tD1_x32;
    signal vid_tx_trsf          : tD2_x32;
    signal vid_tx_color         : tD2_x32;
    
    signal buf_tx_color_info    : tD4_x16;
    signal buf_tx_trsf          : tD2_x16;
    signal buf_tx_color         : tD2_x16;
    signal buf_tx_trsf_ql       : tD2_x16;
    signal buf_tx_color_ql      : tD2_x16;
    
    signal sdi_tx_src           : tD5_x4;
    signal sdi_uhd_tx_src       : tD5_x4;
    signal sdi_uhd_tx_flag      : tD1_x4;
    signal sdi_12g_tx_flag      : tD1_x4;
    signal sdi_ql2si_tx_flag    : tD1_x4;
    signal sdi_uhd_tx_std       : tD9_x4;
    signal sdi_uhd_tx_trsf      : tD2_x4;
    signal sdi_uhd_tx_color     : tD2_x4;
    signal sdi_uhd_tx_vpld      : tD32_x4;
    signal sdi_uhd_tx_data      : tD80_x4;
    
    signal st352m_buf_en        : std_logic;
    signal buf_uhd_tx_trsf      : tD2_x4;
    signal buf_uhd_tx_color     : tD2_x4;
    
    signal vid2_tx_clk          : tD1_x32;
    signal vid2_tx_ce           : tD1_x32;
    signal vid2_tx_ce_proc      : tD1_x32;
    signal vid2_tx_data         : tD96_x32;
    signal vid2_tx_fvh          : tD3_x32;
    signal vid2_tx_std          : tD9_x32;
    signal vid2_tx_src          : tD5_x32;
    
    signal adv1_in0_out1        : std_logic;
    signal adv1_proc_en         : tD1_x4; 
    signal adv1_vid_ce          : tD1_x4; 
    signal adv1_vid_data        : tD96_x4; 
    signal adv1_vid_fvh         : tD3_x4; 
    signal adv1_vid_std         : tD9_x4;
    signal adv2_in0_out1        : std_logic;
    signal adv2_proc_en         : tD1_x4;
    signal adv2_vid_ce          : tD1_x4; 
    signal adv2_vid_data        : tD96_x4; 
    signal adv2_vid_fvh         : tD3_x4; 
    signal adv2_vid_std         : tD9_x4;
    signal adv_proc_on_input    : tD1_x16; 
    signal adv_proc_on_output   : tD1_x16; 
    signal proc_in_std_match    : tD1_x16;
    signal proc_in_color_info   : tD4_x16;
    signal proc_in_vid_ce_adv   : tD1_x16; 
    signal proc_in_vid_data_adv : tD96_x16;
    signal proc_in_vid_fvh_adv  : tD3_x16; 
    signal proc_out_vid_ce_adv  : tD1_x16; 
    signal proc_out_vid_data_adv: tD96_x16;
    signal proc_out_vid_fvh_adv : tD3_x16; 
    
    signal proc_in0_out1        : std_logic_vector(2 downto 0);
    signal proc_in1_sqd_mode    : std_logic;
    signal proc_in1_uhd_pres    : tD1_x4;
    signal proc_in1_uhd_std     : tD9_x4;
    signal proc_in1_uhd_ce      : tD1_x4;
    signal proc_in1_uhd_data    : tD20_x4;
    signal proc_in5_sqd_mode    : std_logic;
    signal proc_in5_uhd_pres    : tD1_x4;
    signal proc_in5_uhd_std     : tD9_x4;
    signal proc_in5_uhd_ce      : tD1_x4;
    signal proc_in5_uhd_data    : tD20_x4;
    signal proc_in9_sqd_mode    : std_logic;
    signal proc_in9_uhd_pres    : tD1_x4;
    signal proc_in9_uhd_std     : tD9_x4;
    signal proc_in9_uhd_ce      : tD1_x4;
    signal proc_in9_uhd_data    : tD20_x4;
    signal proc_in13_sqd_mode   : std_logic;
    signal proc_in13_uhd_pres   : tD1_x4;
    signal proc_in13_uhd_std    : tD9_x4;
    signal proc_in13_uhd_ce     : tD1_x4;
    signal proc_in13_uhd_data   : tD20_x4;
    
    signal proc_out1_sqd_mode   : std_logic;
    signal proc_out1_uhd_pres   : tD1_x4;
    signal proc_out1_uhd_std    : tD9_x4;
    signal proc_out1_uhd_ce     : tD1_x4;
    signal proc_out1_uhd_data   : tD20_x4;
    signal proc_out5_sqd_mode   : std_logic;
    signal proc_out5_uhd_pres   : tD1_x4;
    signal proc_out5_uhd_std    : tD9_x4;
    signal proc_out5_uhd_ce     : tD1_x4;
    signal proc_out5_uhd_data   : tD20_x4;
    signal proc_out9_sqd_mode   : std_logic;
    signal proc_out9_uhd_pres   : tD1_x4;
    signal proc_out9_uhd_std    : tD9_x4;
    signal proc_out9_uhd_ce     : tD1_x4;
    signal proc_out9_uhd_data   : tD20_x4;
    signal proc_out13_sqd_mode  : std_logic;
    signal proc_out13_uhd_pres  : tD1_x4;
    signal proc_out13_uhd_std   : tD9_x4;
    signal proc_out13_uhd_ce    : tD1_x4;
    signal proc_out13_uhd_data  : tD20_x4;
    
    signal hd1_half_fr          : std_logic;
    signal hd1_vid_pres         : std_logic;
    signal hd1_vid_std          : std_logic_vector(8 downto 0);
    signal hd1_vid_ce           : std_logic;
    signal hd1_vid_data         : std_logic_vector(19 downto 0);
    signal hd2_half_fr          : std_logic;
    signal hd2_vid_pres         : std_logic;
    signal hd2_vid_std          : std_logic_vector(8 downto 0);
    signal hd2_vid_ce           : std_logic;
    signal hd2_vid_data         : std_logic_vector(19 downto 0);
    signal proc_buff_sqd2hd_x16 : tD1_x16;
    
    signal proc_buff_status_x16 : tPROC_BUFF_STATUS_x16;
    signal proc_out_vid_frozen  : tD1_x16;
    
    signal global_ts_l32bit_d1  : std_logic_vector(31 downto 0);
    signal global_ts_l32bit_d2  : std_logic_vector(31 downto 0);
    
    -- signals for debug
    signal tsg_rx_dataY         : std_logic_vector(9 downto 0);
    signal tsg_rx_dataC         : std_logic_vector(9 downto 0);
  
    signal proc_in_vid_clk0     : std_logic;
    signal proc_in_vid_ce0      : std_logic;
    signal proc_in_vid_dataY0   : std_logic_vector(9 downto 0);
    signal proc_in_vid_dataC0   : std_logic_vector(9 downto 0);
    signal proc_in_vid_fvh0     : std_logic_vector(2 downto 0);
    signal proc_in_vid_pres0    : std_logic;
    signal proc_in_vid_std0     : std_logic_vector(8 downto 0);
    signal proc_in_vid_lncnt0   : std_logic_vector(10 downto 0);
    
    signal proc_in_aud_valid0   : std_logic;
    signal proc_in_aud_chan0    : std_logic_vector(3 downto 0);
    signal proc_in_aud_data0    : std_logic_vector(23 downto 0);
    signal proc_in_aud_cuvz0    : std_logic_vector(3 downto 0);
    signal proc_in_aud_pres0    : std_logic_vector(15 downto 0);

    signal oHD_vid1_fvh       : std_logic_vector(2 downto 0);
    signal oHD_vid1_ce        : std_logic;
    signal oHD_vid1_data      : std_logic_vector(19 downto 0);
    signal oHD_vid1_std      : std_logic_vector(8 downto 0);
        
    signal oHD_vid2_fvh       : std_logic_vector(2 downto 0);
    signal oHD_vid2_ce        : std_logic;
    signal oHD_vid2_data      : std_logic_vector(19 downto 0);
    signal oHD_vid2_std      : std_logic_vector(8 downto 0);
    
    signal p2i_vid1_en           : std_logic;
    signal p2i_vid1_clk_ce       : std_logic;
    signal p2i_vid1_std          : std_logic_vector(8 downto 0); 
    signal p2i_vid1_data         : std_logic_vector(19 downto 0);       
    signal p2i_vid1_fvh          : std_logic_vector(2 downto 0);
    
    signal p2i_vid2_en           : std_logic;
    signal p2i_vid2_clk_ce       : std_logic;
    signal p2i_vid2_std          : std_logic_vector(8 downto 0); 
    signal p2i_vid2_data         : std_logic_vector(19 downto 0);       
    signal p2i_vid2_fvh          : std_logic_vector(2 downto 0);
       
    attribute mark_debug    : string;     
    -- attribute mark_debug of iGLB_TIMESTAMP        : signal is "true";
--    attribute mark_debug of tsg_rx_ce           : signal is "true";
--    attribute mark_debug of tsg_rx_fvh          : signal is "true";
--    attribute mark_debug of tsg_rx_dataY        : signal is "true";
--    attribute mark_debug of tsg_rx_dataC        : signal is "true";
    
--    attribute mark_debug of proc_in_vid_ce0     : signal is "true";
--    attribute mark_debug of proc_in_vid_dataY0  : signal is "true";
--    attribute mark_debug of proc_in_vid_dataC0  : signal is "true";
--    attribute mark_debug of proc_in_vid_fvh0    : signal is "true";
--    attribute mark_debug of proc_in_vid_lncnt0  : signal is "true";

--    attribute mark_debug of proc_in_aud_valid0      : signal is "true";
--    attribute mark_debug of proc_in_aud_chan0       : signal is "true";
--    attribute mark_debug of proc_in_aud_data0       : signal is "true";
--    attribute mark_debug of proc_in_aud_cuvz0       : signal is "true";
--    attribute mark_debug of proc_in_aud_pres0       : signal is "true";   
 
begin
    
    ------------------------------------------------------------
    -- Proc Input
    ------------------------------------------------------------
    -- SDI Input
--    sdi_rx_assignment: for i in 0 to 9 generate
    sdi_rx_assignment: for i in 0 to 11 generate
        vid_rx_clk(i)   <= iSDI_RX_CLK(i);  
        vid_rx_ce(i)    <= iSDI_RX_CE(i);   
        vid_rx_data(i)  <= conv_std_logic_vector(0,96-20) & iSDI_RX_DATA(i); 
        vid_rx_fvh(i)   <= iSDI_RX_FVH(i);
        vid_rx_pres(i)  <= iSDI_RX_PRES(i); 
        vid_rx_std(i)   <= iSDI_RX_STD(i);
    end generate sdi_rx_assignment;
    
--    -- UHD2HD Converter, considered as extra inputs
--    vid_rx_clk(10)  <= iPROC_CLK150M;
--    vid_rx_ce(10)   <= hd1_vid_ce;
--    vid_rx_data(10) <= conv_std_logic_vector(0,96-20) & hd1_vid_data;
--    vid_rx_fvh(10)  <= "000";
--    vid_rx_pres(10) <= hd1_vid_pres;
--    vid_rx_std(10)  <= hd1_vid_std;

--    vid_rx_clk(11)  <= iPROC_CLK150M;
--    vid_rx_ce(11)   <= hd2_vid_ce;
--    vid_rx_data(11) <= conv_std_logic_vector(0,96-20) & hd2_vid_data;
--    vid_rx_fvh(11)  <= "000";
--    vid_rx_pres(11) <= hd2_vid_pres;
--    vid_rx_std(11)  <= hd2_vid_std;

--    -- UHD2HD Converter, considered as extra inputs
--    UHD2HD_0: if gUHD2HD_EN(0) ='1' generate    
--    vid_rx_clk(10)  <= iPROC_CLK150M;
--    vid_rx_ce(10)   <= p2i_vid1_clk_ce;
--    vid_rx_data(10) <= conv_std_logic_vector(0,96-20) & p2i_vid1_data;
--    vid_rx_fvh(10)  <= p2i_vid1_fvh;
--    vid_rx_pres(10) <= '1';
--    vid_rx_std(10)  <= p2i_vid1_std;
--    end generate UHD2HD_0;

--    UHD2HD_1: if gUHD2HD_EN(1) ='1' generate    
--    vid_rx_clk(11)  <= iPROC_CLK150M;
--    vid_rx_ce(11)   <= p2i_vid2_clk_ce;
--    vid_rx_data(11) <= conv_std_logic_vector(0,96-20) & p2i_vid2_data;
--    vid_rx_fvh(11)  <= p2i_vid2_fvh;
--    vid_rx_pres(11) <= '1';
--    vid_rx_std(11)  <= p2i_vid2_std;
--    end generate UHD2HD_1;

    
    -- Composite Input
    vid_rx_clk(12)  <= iCMPST_RX_CLK;  
    vid_rx_ce(12)   <= '1';   
    vid_rx_data(12) <= conv_std_logic_vector(0,96-10) & iCMPST_RX_DATA; 
    vid_rx_fvh(12)  <= iCMPST_RX_FVH;
    vid_rx_pres(12) <= iCMPST_RX_PRES; 
    vid_rx_std(12)  <= iCMPST_RX_STD;
    
--    -- HDMI 1.3 Input
--    vid_rx_clk(13)  <= iHDMI13_RX_CLK;  
--    vid_rx_ce(13)   <= iHDMI13_RX_CE;   
--    vid_rx_data(13) <= conv_std_logic_vector(0,96-20) & iHDMI13_RX_DATA;
--    vid_rx_fvh(13)  <= iHDMI13_RX_FVH;
--    vid_rx_pres(13) <= iHDMI13_RX_PRES; 
--    vid_rx_std(13)  <= iHDMI13_RX_STD;
    
    -- HDMI 2.0 Input
    vid_rx_clk(14)  <= iHDMI20_RX_CLK;  
    vid_rx_ce(14)   <= iHDMI20_RX_CE;   
    vid_rx_data(14) <= iHDMI20_RX_DATA;
    vid_rx_fvh(14)  <= iHDMI20_RX_FVH;
    vid_rx_pres(14) <= iHDMI20_RX_PRES; 
    vid_rx_std(14)  <= iHDMI20_RX_STD;
    vid_rx_status(14)<=conv_std_logic_vector(0,31) & '1';   -- informal VANC
    
    -- Internal TSG
    vid_rx_clk(15)  <= iTSG_RX_CLK;  
    vid_rx_ce(15)   <= tsg_rx_ce;   
    vid_rx_data(15) <= tsg_rx_data; 
    vid_rx_fvh(15)  <= tsg_rx_fvh;
    vid_rx_pres(15) <= '1'; 
    vid_rx_std(15)  <= iTSG_RX_STD;
    
--    -- VOIP (for RB8 only)
--    streaming_inputs: if gRB8S_BASE_BRD='0' generate
--        sfp1_rx_assignment: for i in 0 to 5 generate
--            vid_rx_clk(16+i)    <= iSFP1_RX_CLK(i);  
--            vid_rx_ce(16+i)     <= iSFP1_RX_CE(i);   
--            vid_rx_data(16+i)   <= conv_std_logic_vector(0,96-20) & iSFP1_RX_DATA(i); 
--            vid_rx_fvh(16+i)    <= "000";
--            vid_rx_pres(16+i)   <= iSFP1_RX_PRES(i); 
--            vid_rx_std(16+i)    <= iSFP1_RX_STD(i);
--            vid_rx_status(16+i) <= conv_std_logic_vector(0,31) & iSFP1_RX_2110(i);  -- informal VANC
            
--            aud2110_rx_valid(i) <= iSFP1_RX_AUD_VALID(i);
--            aud2110_rx_chan(i)  <= iSFP1_RX_AUD_CHAN(i);  
--            aud2110_rx_data(i)  <= iSFP1_RX_AUD_DATA(i);
--            aud2110_rx_pres(i)  <= iSFP1_RX_AUD_PRES(i);
--            aud2110_rx_adj(i)   <= iSFP1_RX_AUD_ADJ(i);
--            aud2110_rx_en(i)    <= iSFP1_RX_2110(i);
--        end generate sfp1_rx_assignment;
--        sfp2_rx_assignment: for i in 0 to 5 generate
--            vid_rx_clk(22+i)    <= iSFP2_RX_CLK(i);  
--            vid_rx_ce(22+i)     <= iSFP2_RX_CE(i);   
--            vid_rx_data(22+i)   <= conv_std_logic_vector(0,96-20) & iSFP2_RX_DATA(i); 
--            vid_rx_fvh(22+i)    <= "000";
--            vid_rx_pres(22+i)   <= iSFP2_RX_PRES(i); 
--            vid_rx_std(22+i)    <= iSFP2_RX_STD(i);
--            vid_rx_status(22+i) <= conv_std_logic_vector(0,31) & iSFP2_RX_2110(i);    -- informal VANC
            
--            aud2110_rx_valid(6+i)<=iSFP2_RX_AUD_VALID(i);
--            aud2110_rx_chan(6+i)<= iSFP2_RX_AUD_CHAN(i);  
--            aud2110_rx_data(6+i)<= iSFP2_RX_AUD_DATA(i);
--            aud2110_rx_pres(6+i)<= iSFP2_RX_AUD_PRES(i);
--            aud2110_rx_adj(6+i) <= iSFP2_RX_AUD_ADJ(i);
--            aud2110_rx_en(6+i)  <= iSFP2_RX_2110(i);
--        end generate sfp2_rx_assignment;
--    end generate streaming_inputs;
    
    -- SDI UHD (for RB8S only)
    sdi_uhd_inputs: if gRB8S_BASE_BRD='1' generate
        sdi_uhd_rx_chan: for i in 0 to 3 generate
        sdi_uhd_rx_link: for j in 0 to 3 generate
            vid_rx_clk(16+i*4+j)    <= iSDI_UHD_RX_CLK(i);  
            vid_rx_ce(16+i*4+j)     <= iSDI_UHD_RX_CE(i);   
            vid_rx_data(16+i*4+j)   <= conv_std_logic_vector(0,96-20) & iSDI_UHD_RX_DATA(i)(20*j+19 downto 20*j); 
            vid_rx_fvh(16+i*4+j)    <= "000";
            vid_rx_pres(16+i*4+j)   <= iSDI_UHD_RX_PRES(i); 
            vid_rx_std(16+i*4+j)    <= iSDI_UHD_RX_STD(i);
        end generate sdi_uhd_rx_link;
        end generate sdi_uhd_rx_chan;
    end generate sdi_uhd_inputs;
    
    proc_in_tsg: entity work.vid_generator
    generic map(
        gSD_BUS_20b     => '0',
        gSUPPORT_4K     => '1',     -- support 4K standard
        gMOTION_BOX_EN  => '1'
        )
    port map( 
        -- inputs   
        iVID_CLK        => iTSG_RX_CLK,
        iVID_CE_SEL     => '1',                 -- '0': use iCLK_EN_IN; '1': use internal freerun enable
        iVID_CE         => '0',
        iVID_STD        => iTSG_RX_STD,
        iVID_MODE       => iTSG_RX_TYPE,
        iVID_FORCE_BLK  => iTSG_RX_FORCE_BLK,     
        iPHASE_RST      => '0',                 -- one clock high (enable) to reset phase
        iPHASE_LINE     => (others=>'0'),
        iPHASE_PIXEL    => (others=>'0'),
        -- outputs  
        oVID_CE         => tsg_rx_ce,           -- 74M/148M for HD/3G, 13.5M/27M for SD based on gSD_BUS_20b
        oVID_FVH        => tsg_rx_fvh,          -- H: active low for active video pixel
        oVID_DATA       => tsg_rx_data,
        oVID_ALPHA      => open
    );
    tsg_rx_dataY    <= tsg_rx_data(19 downto 10);
    tsg_rx_dataC    <= tsg_rx_data(9 downto 0);
    
    vam_proc_in_inst: entity work.vam_proc_in
    generic map(
        -- Configurations of proc channels
        gPROC_IN_CH_EN      => gPROC_IN_CH_EN,
        gPROC_IN_4K_EN      => gPROC_IN_4K_EN,
        gPROC_IN_VID_EN     => gPROC_IN_VID_EN,  
        gPROC_IN_AUD_EN     => gPROC_IN_AUD_EN,
        gPROC_IN_AUD_DMX    => gPROC_IN_AUD_DMX,
        gPROC_IN_AUD_SRC    => gPROC_IN_AUD_SRC,
        gPROC_IN_META_EN    => gPROC_IN_META_EN,
        gPROC_IN_ALARM_EN   => gPROC_IN_ALARM_EN,
        gPROC_IN_KEY_EN     => gPROC_IN_KEY_EN,
        -- Configurations of input channels
        gVID_IN_EN          => gVID_IN_EN,
        -- Configurations of discrete audio in
        gAES_RX_EN          => gAES_RX_EN,
        gANA_RX_EN          => gANA_RX_EN,
        gAES_SRC_EN         => gAES_SRC_EN,
        gLTC_RX_EN          => gLTC_RX_EN
        )
    port map(
        ------------------------------------------------------------
        -- General
        ------------------------------------------------------------
        iREG_CLK            => iREG_CLK,
        iSYS_RESET          => iSYS_RESET,
        iPROC_CLK150M       => iPROC_CLK150M,                   -- proc clock 150MHz or higher
        iPROC_CLK150M_CE    => iPROC_CLK150M_CE,                -- video clock enable for each standard running under iPROC_CLK150M
        iCLK_49M152         => iAUD_CLK49M152,                  -- from lmh1983 49.152Mhz
        iCLK27M             => iCLK27M,
        ------------------------------------------------------------
        -- Controls & Status
        ------------------------------------------------------------
        iPROC_IN_CTRL_x16   => iPROC_IN_CTRL_x16,
        oPROC_IN_STATUS_x16 => oPROC_IN_STATUS_x16,
        ------------------------------------------------------------
        -- Inputs
        ------------------------------------------------------------
        -- Video
        iVID_CLK            => vid_rx_clk,
        iVID_CLK_EN         => vid_rx_ce,                       -- 27M/74M/148M
        iVID_DATA           => vid_rx_data,                     -- 10b for SD; 20b for HD/3G; 80b for 4K
        iVID_FVH            => vid_rx_fvh,
        iVID_PRES           => vid_rx_pres,
        iVID_STD            => vid_rx_std,
        iVID_STATUS         => vid_rx_status,                   -- bit 0 is used for indicating informal VANC
        -- ST2110 Audio
        iST2110_AUD_EN      => aud2110_rx_en,
        iST2110_AUD_VALID   => aud2110_rx_valid,
        iST2110_AUD_CHAN    => aud2110_rx_chan,
        iST2110_AUD_DATA    => aud2110_rx_data,
        iST2110_AUD_PRES    => aud2110_rx_pres,
        iST2110_AUD_ADJ     => aud2110_rx_adj,   
        -- HDMI2.0 RX AUDIO
        iHDMI20_AUD_VALID   => iHDMI20_RX_AUD_VALID,
        iHDMI20_AUD_CHAN    => iHDMI20_RX_AUD_CHAN,
        iHDMI20_AUD_DATA    => iHDMI20_RX_AUD_DATA,     --cuvz & audio data
        iHDMI20_AUD_PRES    => iHDMI20_RX_AUD_PRES,
        -- HDMI2.0 RX Color Info
        iHDMI20_COLOR_INFO  => iHDMI20_RX_COLOR_INFO,   -- b[3:2]: Colorimetry;  b[1:0]: Transfer Characteristics
            
        -- HDMI1.3 RX AUDIO
        iHDMI13_AUD_VALID   => iHDMI13_RX_AUD_VALID,
        iHDMI13_AUD_CHAN    => iHDMI13_RX_AUD_CHAN,
        iHDMI13_AUD_DATA    => iHDMI13_RX_AUD_DATA,     --cuvz & audio data
        iHDMI13_AUD_PRES    => iHDMI13_RX_AUD_PRES,
                
        -- Discrete Audio
        iAES_RX_IN          => iAES_RX_IN,
        oAES_RX_PRES        => oAES_RX_PRES,
        oANA_I2S_BCLK       => oANA_I2S_BCLK,
        oANA_I2S_LRCLK      => oANA_I2S_LRCLK,
        iANA_I2S_DATA       => iANA_I2S_DATA,
        iAUD_RX_CONV_EN     => iAUD_RX_CONV_EN,
        
        iAES_SRC_BYPASS     => iAES_SRC_BYPASS,
        iANA_SRC_BYPASS     => iANA_SRC_BYPASS,
        
        -- LTC RX
        iLTC_RX             => iLTC_RX_PIN,        
        
        ------------------------------------------------------------
        -- Interface between frame buffer
        ------------------------------------------------------------
        -- to video frame buffer
        oPROC_VID_CLK       => proc_in_vid_clk,
        oPROC_VID_CE        => proc_in_vid_ce,                  -- 13M5/74M/148M
        oPROC_VID_DATA      => proc_in_vid_data,                -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future)
        oPROC_VID_ALPHA     => proc_in_vid_alpha,               -- video alpha (12b accuracny in future)
        oPROC_VID_FVH       => proc_in_vid_fvh,
        oPROC_VID_PRES      => proc_in_vid_pres,
        oPROC_VID_STD       => proc_in_vid_std,
        oPROC_STD_MATCH     => proc_in_std_match,
        oPROC_COLOR_INFO    => proc_in_color_info,
        -- to audio frame buffer
        oPROC_AUD_VALID     => proc_in_aud_valid,
        oPROC_AUD_CHAN      => proc_in_aud_chan,
        oPROC_AUD_DATA      => proc_in_aud_data,
        oPROC_AUD_CUVZ      => proc_in_aud_cuvz,
        oPROC_AUD_PRES      => proc_in_aud_pres,
        oPROC_AUD_ADJ       => proc_in_aud_adj,
        -- to metadata frame buffer
            -- runs at proc in video clock
        oCUS_ANC_PRES       => cus_anc_pres,
        oCUS_ANC_CS_ERR     => cus_anc_cs_err,
        oCUS_ANC_DVALID     => cus_anc_dvalid,
        oCUS_ANC_DC_FLAG    => cus_anc_dc_flag,
        oCUS_ANC_DATA       => cus_anc_data,
            -- runs at iCLK27M domain
        oLTC_VALID          => ltc_valid,
        oLTC_PRES           => ltc_pres,
        oLTC_DATA           => ltc_data,
        oLTC_FR             => ltc_frame_rate,
        
        oATC_VALID          => proc_atc_valid,
        oATC_PRES           => proc_atc_pres,
        oATC_DATA           => proc_atc_data,
             
        ------------------------------------------------------------
        -- UHD Quad Link Buses
        ------------------------------------------------------------
        oUHD1_SQD_MODE      => proc_in1_sqd_mode,
        oUHD1_PRES          => proc_in1_uhd_pres,
        oUHD1_STD           => proc_in1_uhd_std,
        oUHD1_CE            => proc_in1_uhd_ce,
        oUHD1_DATA          => proc_in1_uhd_data,
    
        oUHD2_SQD_MODE      => proc_in5_sqd_mode,
        oUHD2_PRES          => proc_in5_uhd_pres,
        oUHD2_STD           => proc_in5_uhd_std,
        oUHD2_CE            => proc_in5_uhd_ce,
        oUHD2_DATA          => proc_in5_uhd_data,
        
        oUHD3_SQD_MODE      => proc_in9_sqd_mode,
        oUHD3_PRES          => proc_in9_uhd_pres,
        oUHD3_STD           => proc_in9_uhd_std,
        oUHD3_CE            => proc_in9_uhd_ce,
        oUHD3_DATA          => proc_in9_uhd_data,
        
        oUHD4_SQD_MODE      => proc_in13_sqd_mode,
        oUHD4_PRES          => proc_in13_uhd_pres,
        oUHD4_STD           => proc_in13_uhd_std,
        oUHD4_CE            => proc_in13_uhd_ce,
        oUHD4_DATA          => proc_in13_uhd_data,
        
        ------------------------------------------------------------
        -- Others
        ------------------------------------------------------------
        oDEBUG              => open    
    );

    oLTC_VALID      <= ltc_valid;
    oLTC_PRES       <= ltc_pres;
    oLTC_RX_DATA    <= ltc_struction_xfer;
    oLTC_FR         <= ltc_frame_rate;
        
--    proc_in_vid_clk0    <= proc_in_vid_clk(0);
--    proc_in_vid_ce0     <= proc_in_vid_ce(0);
--    proc_in_vid_dataY0  <= proc_in_vid_data(0)(19 downto 10);
--    proc_in_vid_dataC0  <= proc_in_vid_data(0)(9 downto 0);
--    proc_in_vid_fvh0    <= proc_in_vid_fvh(0);
--    proc_in_vid_pres0   <= proc_in_vid_pres(0);
--    proc_in_vid_std0    <= proc_in_vid_std(0);
    
--    proc_in_aud_valid0  <= proc_in_aud_valid(0);
--    proc_in_aud_chan0   <= proc_in_aud_chan(0);
--    proc_in_aud_data0   <= proc_in_aud_data(0);
--    proc_in_aud_cuvz0   <= proc_in_aud_cuvz(0);
--    proc_in_aud_pres0   <= proc_in_aud_pres(0);
    
--    proc_in_ch0_info: entity work.video_info
--    generic map(
--        gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
--        )
--    port map(
--        iSTD_4K     => proc_in_vid_std(0)(8),
--        iSTD_SD     => proc_in_vid_std(0)(5),
--        iCLK        => proc_in_vid_clk(0),
--        iCLK_EN     => proc_in_vid_ce(0),                     -- 27M(13.5MHz)/74M/148M
--        iVID_IN     => proc_in_vid_data(0),
--        iALPHA_IN   => (others=>'0'),
--        oVID_OUT    => open,
--        oALPHA_OUT  => open,
--        oVID_LNCNT  => proc_in_vid_lncnt0,
--        oVID_YnC    => open,
--        oVID_TRS    => open,
--        oVID_FVH    => open,
--        oVID_PIC    => open  
--    );
            
    ------------------------------------------------------------
    -- Proc Output
    ------------------------------------------------------------
    aud_ctrl_reg:for i in 0 to 7 generate
        aud_aes_proc_out_sel(i)    <= iAES_OUT_SOURCE(i)(7 downto 4);
        aud_aes_chan_src_sel(i)    <= iAES_OUT_SOURCE(i)(2 downto 0);
        aud_i2s_proc_out_sel(i)    <= iI2S_OUT_SOURCE(i)(7 downto 4);
        aud_i2s_chan_src_sel(i)    <= iI2S_OUT_SOURCE(i)(2 downto 0);        
        
        aud_hp_proc_out_sel         <= iHP_OUT_SOURCE(7 downto 4);
        aud_hp_pair_src_sel         <= iHP_OUT_SOURCE(2 downto 0);
    end generate aud_ctrl_reg;
    
    proc_out_aud_clk    <= (others=> iAUD_CLK49M152);
    vam_proc_out_inst: entity work.vam_proc_out
    generic map(
        -- Configurations of proc channels
        gPROC_OUT_CH_EN     => gPROC_OUT_CH_EN,
        gPROC_OUT_4K_EN     => gPROC_OUT_4K_EN,
        gPROC_OUT_VID_EN    => gPROC_OUT_VID_EN,
        gPROC_OUT_MIX_EN    => ("000"&gMIX_PROC_EN(3)&"000"&gMIX_PROC_EN(2)&"000"&gMIX_PROC_EN(1)&"000"&gMIX_PROC_EN(0)),
        gPROC_OUT_AUD_EN    => gPROC_OUT_AUD_EN,
        gPROC_OUT_AUD_MUTE  => gPROC_OUT_AUD_MUTE,
        gPROC_OUT_AUD_MUX   => gPROC_OUT_AUD_MUX,
        gPROC_OUT_META_EN   => gPROC_OUT_META_EN,
        gPROC_OUT_INFO_EN   => gPROC_OUT_INFO_EN,   -- insert VPLD/LN/CRC on the proc output
        -- Configurations of output channels
        gVID_OUT_EN         => gVID_OUT_EN,
        gVID_OUT_XFER_EN    => ("1111" & 
                               gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD &  -- if channel 16-27 are used for SFP streaming, clock xfer should be disabled
                               gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD &
                               gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD & gRB8S_BASE_BRD &
                               x"BFFF"),                                                           -- channel 14 is used for HDMI 2.0, clock xfer should be disabled
        gVID2_OUT_EN        => (x"0000000" & gIPG_MODE & gIPG_MODE & gIPG_MODE & gIPG_MODE),
        gVID2_OUT_XFER_EN   => (x"0000000F"),
        gAES_OUT_EN         => gAES_OUT_EN,
        gI2S_OUT_EN         => gI2S_OUT_EN
        )
    port map (
        ------------------------------------------------------------
        -- General
        ------------------------------------------------------------
        iSYS_RESET          => iSYS_RESET,
        iPROC_CLK150M       => iPROC_CLK150M,       -- proc clock 150MHz or higher
        iPROC_VID_CE        => iPROC_CLK150M_CE,    -- video clock enable for each standard running under iPROC_CLK150M
        iVID_PPS_IN         => iVID_PPS_IN,         -- b0 for integer rate; b1 for fractional rate 
        iCHECK_FAIL_FLAG    => iCHECK_FAIL_FLAG,
        ------------------------------------------------------------
        -- Controls & Status
        ------------------------------------------------------------
        iPROC_OUT_CTRL_x16  => iPROC_OUT_CTRL_x16,
        oPROC_OUT_STATUS_x16=> oPROC_OUT_STATUS_x16,
        ------------------------------------------------------------
        -- Interface between frame buffer
        ------------------------------------------------------------
        -- video
        oPROC_OUT_VID_CLK   => proc_out_vid_clk,
        oPROC_OUT_VID_CE    => proc_out_vid_ce_t,           -- 13M5/74M/148M
        oPROC_OUT_VID_FVH   => proc_out_vid_fvh_t,
        oPROC_OUT_VID_STD   => proc_out_vid_std,
        iPROC_OUT_VID_CE    => proc_out_vid_ce_adv,
        iPROC_OUT_VID_DATA  => proc_out_vid_data_adv,       -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
        iPROC_OUT_VID_ALPHA => proc_out_vid_alpha,  -- (not updated)          -- video alpha (12b accuracny in future)
        iPROC_OUT_VID_FVH   => proc_out_vid_fvh_adv,        -- output fvh, aligned with oVID_DATA
        iPROC_OUT_VID_FROZEN=> proc_out_vid_frozen,         -- indicate video frozen state by FS, to mute output audio
        -- audio       
        iAUD_CLK            => proc_out_aud_clk,
        iAUD_VALID          => proc_out_aud_valid,
        iAUD_CHAN           => proc_out_aud_chan,
        iAUD_DATA           => proc_out_aud_data,
        iAUD_CUVZ           => proc_out_aud_cuvz,
        --Metadata Input from proc_buff 
        iMETA_CLK           => proc_out_vid_clk,
        iMETA_VALID         => proc_out_meta_valid,           
        iMETA_DATA          => proc_out_meta_data,
        iMETA_DCNT          => proc_out_meta_dcnt,
       
        ------------------------------------------------------------
        -- Video
        ------------------------------------------------------------
        -- major router outputs
        iVID_CLK            => vid_tx_clk,
        iVID_CLK_EN         => vid_tx_ce,                   -- 27M/74M/148M
        oVID_CLK_EN         => vid_tx_ce_proc,              -- bypass from iPROC_CLK_EN when clock xfer is disabled
        oVID_DATA           => vid_tx_data,                 -- 10b for SD; 20b for HD/3G; 80b for 4K
        oVID_FVH            => vid_tx_fvh,
        oVID_STD            => vid_tx_std,
        iVID_SRC_SEL        => vid_tx_src,                  -- source selection from proc channel to output video channel
        -- secondary router outputs (for IPG product)
        iVID2_CLK           => vid2_tx_clk,
        iVID2_CLK_EN        => vid2_tx_ce,                   -- 27M/74M/148M
        oVID2_CLK_EN        => vid2_tx_ce_proc,              -- bypass from iPROC_CLK_EN when clock xfer is disabled
        oVID2_DATA          => vid2_tx_data,                 -- 10b for SD; 20b for HD/3G; 80b for 4K
        oVID2_FVH           => vid2_tx_fvh,
        oVID2_STD           => vid2_tx_std,
        iVID2_SRC_SEL       => vid2_tx_src,                  -- source selection from proc channel to output video channel
        
        -- HDMI2.0 Audio 
        oHDMI20_AUD_VALID   => oHDMI20_TX_AUD_VALID,
        oHDMI20_AUD_CHAN    => oHDMI20_TX_AUD_CHAN,
        oHDMI20_AUD_DATA    => oHDMI20_TX_AUD_DATA,
        
        ------------------------------------------------------------
        -- Discrete Audio
        ------------------------------------------------------------    
        -- AES audio output
        iAES_PROC_OUT_SEL   => aud_aes_proc_out_sel,
        iAES_CHAN_SRC_SEL   => aud_aes_chan_src_sel,
        oAES_OUT            => oAES_OUT,
        -- I2S audio output
        iI2S_PROC_OUT_SEL   => aud_i2s_proc_out_sel,
        iI2S_CHAN_SRC_SEL   => aud_i2s_chan_src_sel,
        -- headphone output
        iHP_PROC_OUT_SEL    => aud_hp_proc_out_sel,
        iHP_PAIR_SRC_SEL    => aud_hp_pair_src_sel,
         
        iAUD_TX_CONV_EN     => iAUD_TX_CONV_EN,
        oI2S_MCLK           => oI2S_MCLK,
        oI2S_BCLK           => oI2S_BCLK, 
        oI2S_LRCLK          => oI2S_LRCLK, 
        oI2S_SDATA          => oI2S_SDATA,
        
        -- st2110 audio
        iSFP1_TX_SRC        => iSFP1_TX_SRC,
        oSFP1_TX_AUD_CLK    => oSFP1_TX_AUD_CLK,  
        oSFP1_TX_AUD_VALID  => oSFP1_TX_AUD_VALID,
        oSFP1_TX_AUD_CHAN   => oSFP1_TX_AUD_CHAN,
        oSFP1_TX_AUD_DATA   => oSFP1_TX_AUD_DATA,
        oSFP1_TX_AUD_CUVZ   => oSFP1_TX_AUD_CUVZ,
        
        iSFP2_TX_SRC        => iSFP2_TX_SRC,
        oSFP2_TX_AUD_CLK    => oSFP2_TX_AUD_CLK,  
        oSFP2_TX_AUD_VALID  => oSFP2_TX_AUD_VALID,
        oSFP2_TX_AUD_CHAN   => oSFP2_TX_AUD_CHAN,
        oSFP2_TX_AUD_DATA   => oSFP2_TX_AUD_DATA,
        oSFP2_TX_AUD_CUVZ   => oSFP2_TX_AUD_CUVZ,
        
        oCOLOR_INFO         => buf_tx_color_info,
        
        ------------------------------------------------------------
        -- UHD Quad Link Buses
        ------------------------------------------------------------   
        oUHD1_SQD_MODE      => proc_out1_sqd_mode,
        oUHD1_PRES          => proc_out1_uhd_pres,
        oUHD1_STD           => proc_out1_uhd_std,
        oUHD1_CE            => proc_out1_uhd_ce,
        oUHD1_DATA          => proc_out1_uhd_data,
    
        oUHD2_SQD_MODE      => proc_out5_sqd_mode,
        oUHD2_PRES          => proc_out5_uhd_pres,
        oUHD2_STD           => proc_out5_uhd_std,
        oUHD2_CE            => proc_out5_uhd_ce,
        oUHD2_DATA          => proc_out5_uhd_data,
        
        oUHD3_SQD_MODE      => proc_out9_sqd_mode,
        oUHD3_PRES          => proc_out9_uhd_pres,
        oUHD3_STD           => proc_out9_uhd_std,
        oUHD3_CE            => proc_out9_uhd_ce,
        oUHD3_DATA          => proc_out9_uhd_data,
        
        oUHD4_SQD_MODE      => proc_out13_sqd_mode,
        oUHD4_PRES          => proc_out13_uhd_pres,
        oUHD4_STD           => proc_out13_uhd_std,
        oUHD4_CE            => proc_out13_uhd_ce,
        oUHD4_DATA          => proc_out13_uhd_data,
        
        ------------------------------------------------------------
        -- Others
        ------------------------------------------------------------
        oDEBUG              => open    
    );
    st352m_buf_en   <= iST352M_BUF_EN;
    -- SDI Output
    sdi_tx_assignment: for i in 0 to 11 generate
        
        vid_tx_src(i)   <= iSDI_TX_SRC(i);
        vid_tx_clk(i)   <= iSDI_TX_CLK(i);
        vid_tx_ce(i)    <= iSDI_TX_CE(i);
        oSDI_TX_DATA(i) <= vid_tx_data(i)(19 downto 0);
        oSDI_TX_FVH(i)  <= vid_tx_fvh(i);
        oSDI_TX_STD(i)  <= vid_tx_std(i);
        -- quad link flag
        vid_tx_src_ql(i)<= vid_tx_src(i)(3 downto 2) & "00";    -- the quad link format is determined by the settings of proc out channel 1/5/9
        vid_tx_ql_en(i) <= iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src_ql(i))).quad_link_enable;
        vid_tx_ql2si(i) <= vid_tx_ql_en(i) and iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src_ql(i))).quad_link_sq0si1;
        
        -- st352m video paylaod (refer to SMPTE 425-5)        
        buf_tx_trsf(i)      <= buf_tx_color_info(conv_integer(vid_tx_src(i)))(1 downto 0);
        buf_tx_color(i)     <= buf_tx_color_info(conv_integer(vid_tx_src(i)))(3 downto 2);
        buf_tx_trsf_ql(i)   <= buf_tx_color_info(conv_integer(vid_tx_src_ql(i)))(1 downto 0);
        buf_tx_color_ql(i)  <= buf_tx_color_info(conv_integer(vid_tx_src_ql(i)))(3 downto 2);                
             
        vid_tx_trsf(i)      <= buf_tx_trsf_ql(i) when st352m_buf_en='1' and vid_tx_ql_en(i)='1' else
                               buf_tx_trsf(i)    when st352m_buf_en='1' and vid_tx_ql_en(i)='0'  else
                               iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src_ql(i))).st352m_trsf_chrctr when vid_tx_ql_en(i)='1' else 
                               iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src(i))).st352m_trsf_chrctr;
        vid_tx_color(i)     <= buf_tx_color_ql(i) when st352m_buf_en='1'and vid_tx_ql_en(i)='1' else
                               buf_tx_color(i)    when st352m_buf_en='1' and vid_tx_ql_en(i)='0' else
                               iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src_ql(i))).st352m_colorimetry when vid_tx_ql_en(i)='1' else 
                               iPROC_OUT_CTRL_x16(conv_integer(vid_tx_src(i))).st352m_colorimetry;
--        vid_tx_vpld(i)      <= vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) &    -- Byte 1
--                               vidStd_smpte352m_vpld(vid_tx_std(i))(23 downto 22) & vid_tx_trsf(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
--                               vidStd_smpte352m_vpld(vid_tx_std(i))(15 downto 14) & vid_tx_color(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
--                               vidStd_smpte352m_vpld(vid_tx_std(i))(7 downto 0);       -- Byte 4     
        vid_tx_vpld(i)      <= (vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) &    -- Byte 1
                               vidStd_smpte352m_vpld(vid_tx_std(i))(23 downto 22) & vid_tx_trsf(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
                               vid_tx_color(i)(1) & vidStd_smpte352m_vpld(vid_tx_std(i))(15 downto 14) & vid_tx_color(i)(0) & vidStd_smpte352m_vpld(vid_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
                               vidStd_smpte352m_vpld(vid_tx_std(i))(7 downto 0)) when vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) = "10000101" else
                               (vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) &    -- Byte 1
                               vidStd_smpte352m_vpld(vid_tx_std(i))(23 downto 22) & vid_tx_trsf(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
                               vidStd_smpte352m_vpld(vid_tx_std(i))(15 downto 14) & vid_tx_color(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
                               vidStd_smpte352m_vpld(vid_tx_std(i))(7 downto 0)) ;       -- Byte 4     

        oSDI_TX_VPLD(i) <= (x"97" & vid_tx_vpld(i)(23 downto 8) & vid_tx_src(i)(1 downto 0) & vid_tx_vpld(i)(5 downto 0)) when vid_tx_ql2si(i)='1' else vid_tx_vpld(i);  
    end generate sdi_tx_assignment;

    -- Composite Output
    vid_tx_src(12)  <= iCMPST_TX_SRC;
    vid_tx_clk(12)  <= iCMPST_TX_CLK;  
    vid_tx_ce(12)   <= '1';
    oCMPST_TX_DATA  <= vid_tx_data(12)(9 downto 0);
    oCMPST_TX_FVH   <= vid_tx_fvh(12);
    oCMPST_TX_STD   <= vid_tx_std(12);
    
--    -- HDMI 1.3 Output
--    vid_tx_src(13)  <= iHDMI13_TX_SRC;
--    vid_tx_clk(13)  <= iHDMI13_TX_CLK;  
--    vid_tx_ce(13)   <= iHDMI13_TX_CE;
--    oHDMI13_TX_DATA <= vid_tx_data(13)(19 downto 0);
--    oHDMI13_TX_FVH  <= vid_tx_fvh(13);
--    oHDMI13_TX_STD  <= vid_tx_std(13);
    
    -- HDMI 2.0 Output
    vid_tx_ce(14)   <= vid_tx_ce_proc(14);
    vid_tx_src(14)  <= iHDMI20_TX_SRC;
    vid_tx_clk(14)  <= iPROC_CLK150M;
    oHDMI20_TX_CLK  <= vid_tx_clk(14);
    oHDMI20_TX_CE   <= vid_tx_ce(14);
    oHDMI20_TX_DATA <= vid_tx_data(14);
    oHDMI20_TX_FVH  <= vid_tx_fvh(14);
    oHDMI20_TX_STD  <= vid_tx_std(14);
    
--    -- VOIP (for RB8 only)
--    streaming_outputs: if gRB8S_BASE_BRD='0' generate
--        sfp1_tx_assignment: for i in 0 to 5 generate
--            vid_tx_src(16+i)    <= iSFP1_TX_SRC(i);
--            oSFP1_TX_CLK(i)     <= iPROC_CLK150M;
--            oSFP1_TX_CE(i)      <= vid_tx_ce_proc(16+i);
--            oSFP1_TX_DATA(i)    <= vid_tx_data(16+i)(19 downto 0);
--            oSFP1_TX_FVH(i)     <= vid_tx_fvh(16+i);
--            oSFP1_TX_STD(i)     <= vid_tx_std(16+i);
--        end generate sfp1_tx_assignment;    
    
--        sfp2_tx_assignment: for i in 0 to 5 generate
--            vid_tx_src(22+i)    <= iSFP2_TX_SRC(i);
--            oSFP2_TX_CLK(i)     <= iPROC_CLK150M;
--            oSFP2_TX_CE(i)      <= vid_tx_ce_proc(22+i);
--            oSFP2_TX_DATA(i)    <= vid_tx_data(22+i)(19 downto 0);
--            oSFP2_TX_FVH(i)     <= vid_tx_fvh(22+i);
--            oSFP2_TX_STD(i)     <= vid_tx_std(22+i);
--        end generate sfp2_tx_assignment;
--    end generate streaming_outputs;
    
    -- SDI 1/2/11/12 (12G/6G/3G/HD/SD) (for RB8S only)
    sdi_uhd_outputs: if gRB8S_BASE_BRD='1' generate
    
        sdi_tx_src(0)   <= iSDI_TX_SRC(0);
        sdi_tx_src(1)   <= iSDI_TX_SRC(1);
        sdi_tx_src(2)   <= iSDI_TX_SRC(10);
        sdi_tx_src(3)   <= iSDI_TX_SRC(11);
        
        sdi_uhd_tx_chan: for i in 0 to 3 generate            
            -- each link for router (for all 12G/6G/3G/HD/SD formats)
            sdi_uhd_tx_link: for j in 0 to 3 generate
                vid_tx_src(16+i*4+j)   <= sdi_tx_src(i) + conv_std_logic_vector(j,5);
                vid_tx_clk(16+i*4+j)   <= iSDI_UHD_TX_CLK(i);
                vid_tx_ce(16+i*4+j)    <= iSDI_UHD_TX_CE(i);
            end generate sdi_uhd_tx_link;
            ----------------------------------------
            -- UHD Scenario
            ----------------------------------------
            -- for UHD, only use channel 1/5/9/12
            sdi_uhd_tx_src(i)       <=  '0' & sdi_tx_src(i)(3 downto 2) & "00";
            -- UHD flag
            sdi_uhd_tx_flag(i)      <= iPROC_OUT_CTRL_x16(conv_integer(sdi_uhd_tx_src(i))).quad_link_enable;
            sdi_12g_tx_flag(i)      <= sdi_uhd_tx_flag(i) and iPROC_OUT_CTRL_x16(conv_integer(sdi_uhd_tx_src(i))).quad_link_sq0si1 and iSDI_UHD_TX_MODE(i);
            sdi_ql2si_tx_flag(i)    <= sdi_uhd_tx_flag(i) and iPROC_OUT_CTRL_x16(conv_integer(sdi_uhd_tx_src(i))).quad_link_sq0si1 and (not iSDI_UHD_TX_MODE(i));
            -- standard
            sdi_uhd_tx_std(i)       <= sdi_12g_tx_flag(i) & vid_tx_std(16+i*4)(7 downto 0);       -- add UHD bit
            oSDI_UHD_TX_STD(i)      <= sdi_uhd_tx_std(i);
            -- st352m video paylaod (refer to SMPTE 2081-10/2082-10)
            buf_uhd_tx_trsf(i)      <= buf_tx_color_info(conv_integer(sdi_uhd_tx_src(i)))(1 downto 0) when sdi_uhd_tx_flag(i)='1' else buf_tx_color_info(conv_integer(sdi_tx_src(i)))(1 downto 0);
            buf_uhd_tx_color(i)     <= buf_tx_color_info(conv_integer(sdi_uhd_tx_src(i)))(3 downto 2) when sdi_uhd_tx_flag(i)='1' else buf_tx_color_info(conv_integer(sdi_tx_src(i)))(3 downto 2);
            
            sdi_uhd_tx_trsf(i)      <= buf_uhd_tx_trsf(i) when st352m_buf_en='1' else
                                       iPROC_OUT_CTRL_x16(conv_integer(sdi_uhd_tx_src(i))).st352m_trsf_chrctr when sdi_uhd_tx_flag(i)='1' else 
                                       iPROC_OUT_CTRL_x16(conv_integer(sdi_tx_src(i))).st352m_trsf_chrctr;
            sdi_uhd_tx_color(i)     <= buf_uhd_tx_color(i) when st352m_buf_en='1'else
                                       iPROC_OUT_CTRL_x16(conv_integer(sdi_uhd_tx_src(i))).st352m_colorimetry when sdi_uhd_tx_flag(i)='1' else 
                                       iPROC_OUT_CTRL_x16(conv_integer(sdi_tx_src(i))).st352m_colorimetry;
--            sdi_uhd_tx_vpld(i)      <= vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(31 downto 24) &    -- Byte 1
--                                       vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(23 downto 22) & sdi_uhd_tx_trsf(i) & vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
--                                       vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(15 downto 14) & sdi_uhd_tx_color(i) & vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
--                                       vidStd_smpte352m_vpld(sdi_uhd_tx_std(i))(7 downto 0);       -- Byte 4
        sdi_uhd_tx_vpld(i)      <= (vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) &    -- Byte 1
                                   vidStd_smpte352m_vpld(vid_tx_std(i))(23 downto 22) & vid_tx_trsf(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
                                   vid_tx_color(i)(1) & vidStd_smpte352m_vpld(vid_tx_std(i))(15 downto 14) & vid_tx_color(i)(0) & vidStd_smpte352m_vpld(vid_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
                                   vidStd_smpte352m_vpld(vid_tx_std(i))(7 downto 0)) when vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) = "10000101" else
                                   (vidStd_smpte352m_vpld(vid_tx_std(i))(31 downto 24) &    -- Byte 1
                                   vidStd_smpte352m_vpld(vid_tx_std(i))(23 downto 22) & vid_tx_trsf(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
                                   vidStd_smpte352m_vpld(vid_tx_std(i))(15 downto 14) & vid_tx_color(i) & vidStd_smpte352m_vpld(vid_tx_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
                                   vidStd_smpte352m_vpld(vid_tx_std(i))(7 downto 0)) ;       -- Byte 4     

            oSDI_UHD_TX_VPLD(i)     <= (x"97" & sdi_uhd_tx_vpld(i)(23 downto 8) & sdi_tx_src(i)(1 downto 0) & sdi_uhd_tx_vpld(i)(5 downto 0)) when sdi_ql2si_tx_flag(i)='1' else sdi_uhd_tx_vpld(i);   
            -- phase alignment for each link
            sdi_uhd_tx_data(i)      <= vid_tx_data(16+i*4+3)(19 downto 0) & vid_tx_data(16+i*4+2)(19 downto 0) & vid_tx_data(16+i*4+1)(19 downto 0) & vid_tx_data(16+i*4)(19 downto 0);
            sdi_uhd_align: entity work.sdi_phase_align
            port map(
                iVID_STD    => sdi_uhd_tx_std(i),
                iVID_CLK    => iSDI_UHD_TX_CLK(i),      -- 297M@12G; 148M@SD/3G/6G; 74M@HD
                iVID_CLK_EN => iSDI_UHD_TX_CE(i),       -- 148M@12G; 74M@6G; 27M@SD; '1'@HD/3G;              
                iVID_DATA   => sdi_uhd_tx_data(i),      -- b[9:0] for SD; b[19:0] for HD/3G; b[79:0] for 6G/12G; Y on higher 10b
                oVID_DATA   => oSDI_UHD_TX_DATA(i)
            );
        end generate sdi_uhd_tx_chan;
    end generate sdi_uhd_outputs;
    
    -- hi3531 vi
    hi3531_vi_assignment: for i in 0 to 3 generate
        vid2_tx_src(i)      <= iHI3531_VI_SRC(i);
        vid2_tx_clk(i)      <= iHI3531_VI_CLK(i);
        vid2_tx_ce(i)       <= iHI3531_VI_CE(i);
        oHI3531_VI_DATA(i)  <= vid2_tx_data(i)(19 downto 0);
        oHI3531_VI_STD(i)   <= vid2_tx_std(i);
    end generate hi3531_vi_assignment;
    
    ------------------------------------------------------------
    -- LTC Time Code clock transfer
    ------------------------------------------------------------  
    
    -- clk27m clock transfer to 150m clock domain   
    ts_clk_xfer_inst: entity work.vid_clk_xfer
    generic map(
      gBUS_WIDTH  => 64
      )
    port map(
      iRX_CLK     => iCLK27M,
      iRX_CLK_EN  => '1',
      iRX_DATA    => iGLB_TIMESTAMP,
      iRX_PRES    => '1',                     -- used for fifo reset
      
      iCLK150M    => iPROC_CLK150M,
      oXFER_CLK_EN=> open,
      oXFER_DATA  => glb_timestamp_xfer
    );       
    
    -- LTC synchronize with reference
    process(iCLK27M)
    begin
        if(iCLK27M'event and iCLK27M='1') then
            ltc_valid_sync   <= ltc_valid;
                if(iLTC_SYNC_REF = '1') then
                    if(iREF_INTR = '1') then
                        ltc_data_sync     <= ltc_frame_rate & ltc_data;
                    else
                        ltc_data_sync     <= ltc_data_sync;
                    end if;
                else                
                    ltc_data_sync <= ltc_frame_rate & ltc_data;
                end if;
        end if;
    end process;
    
    ltc_clk_xfer_inst: entity work.vid_clk_xfer
    generic map(
      gBUS_WIDTH  => 66
      )
    port map(
      iRX_CLK       => iCLK27M,
      iRX_CLK_EN    => ltc_valid_sync,
      iRX_DATA      => ltc_data_sync,
      iRX_PRES      => ltc_pres,                     -- used for fifo reset      
      
      iCLK150M    => iPROC_CLK150M,
      oXFER_CLK_EN=> ltc_valid_xfer,
      oXFER_DATA  => ltc_data_xfer
    );   
    
    ltc_remap_2tc_inst: entity work.ltc_remap_2tc
    port map(  
      -- LTC Port Input
      iLTC_CLK        => '0',
      iLTC_IN_VAL     => '0',
      iLTC_IN_DATA    => ltc_data_xfer(63 downto 0),        -- 64 bits inputs from oLTC_OUT_DATA
      iLTC_IN_FR      => ltc_data_xfer(65 downto 64),
      -- Remapped Output
      oLTC_OUT_DATA   => ltc_struction_xfer                 -- Time Code Struction Output  
    );      
    
    ------------------------------------------------------------
    -- Frame Buffer
    ------------------------------------------------------------
    vam_frame_buffer_inst: entity work.vam_frame_buffer
    generic map(
        gIN_BUFFER_EN       => (gPROC_IN_CH_EN and gPROC_IN_VID_EN),
        gIN_4K_SUPPORT      => gPROC_IN_4K_EN,
        gIN_ALPHA_SUPPORT   => gPROC_IN_ALPHA_EN,
        gIN_METADATA_EN     => (gPROC_IN_CH_EN and gPROC_IN_META_EN),
        gOUT_BUFFER_EN      => (gPROC_OUT_CH_EN and gPROC_OUT_VID_EN),
        gOUT_4K_SUPPORT     => gPROC_OUT_4K_EN,
        gOUT_4K_ALPHA       => x"0000",
        gOUT_RGB_SUPPORT    => x"0000",
        gOUT_METADATA_EN    => (gPROC_OUT_CH_EN and gPROC_OUT_META_EN),
        -- special features
        gIPG_MODE           => gIPG_MODE,
        gBUFFER_ACT_EXT     => gBUFFER_ACT_EXT
        )
    port map(
        ------------------------------------------------------------
        -- General
        ------------------------------------------------------------
        iSYS_RESET          => iSYS_RESET,
        ------------------------------------------------------------
        -- Controls & Status
        ------------------------------------------------------------
        iBUFF_SQD2HD_x16    => proc_buff_sqd2hd_x16,         -- for input buffer only, used for UHD2HD mode when the sourced UHD is SQD mode
        iBUFF_IN_CTRL_x16   => iPROC_IN_BUFF_CTRL_x16,
        iBUFF_OUT_CTRL_x16  => iPROC_OUT_BUFF_CTRL_x16,
        oBUFF_STATUS_x16    => proc_buff_status_x16,
        ------------------------------------------------------------
        -- Proc Input
        ------------------------------------------------------------
        -- Video
        iPROC_IN_VID_CLK    => proc_in_vid_clk,
        iPROC_IN_VID_CE     => proc_in_vid_ce_adv,          -- 13M5/74M/148M
        iPROC_IN_VID_DATA   => proc_in_vid_data_adv,        -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
        iPROC_IN_VID_ALPHA  => proc_in_vid_alpha, -- (not updated)           -- video alpha (12b accuracny in future)
        iPROC_IN_VID_FVH    => proc_in_vid_fvh_adv, 
        iPROC_IN_VID_PRES   => proc_in_vid_pres,
        iPROC_IN_VID_STD    => proc_in_vid_std,
        iPROC_IN_STD_MATCH  => proc_in_std_match,
        iPROC_IN_COLOR_INFO => proc_in_color_info,
        -- Audio (audio signals all running in iVID_CLK)
        iPROC_IN_AUD_VALID  => proc_in_aud_valid,
        iPROC_IN_AUD_CHAN   => proc_in_aud_chan,
        iPROC_IN_AUD_DATA   => proc_in_aud_data,
        iPROC_IN_AUD_CUVZ   => proc_in_aud_cuvz,
        iPROC_IN_AUD_PRES   => proc_in_aud_pres, 
        iPROC_IN_AUD_ADJ    => proc_in_aud_adj,
        -- Metadata
            -- customer ANC
        iCUS_ANC_PRES       => cus_anc_pres,
        iCUS_ANC_CS_ERR     => cus_anc_cs_err,
        iCUS_ANC_DVALID     => cus_anc_dvalid,
        iCUS_ANC_DC_FLAG    => cus_anc_dc_flag,
        iCUS_ANC_DATA       => cus_anc_data,
            -- timestamp
        iGLOBAL_TIMESTAMP   => glb_timestamp_xfer,
            -- LTC
        iLTC_IN_VALID       => ltc_valid_xfer,
        iLTC_IN_PRES        => ltc_pres,
        iLTC_IN_DATA        => ltc_struction_xfer,
        
        iATC_IN_VALID       => proc_atc_valid,
        iATC_IN_PRES        => proc_atc_pres,
        iATC_IN_DATA        => proc_atc_data,
        ------------------------------------------------------------
        -- Proc Output
        ------------------------------------------------------------
        -- Video
        iPROC_OUT_VID_CLK   => proc_out_vid_clk,
        iPROC_OUT_VID_CE    => proc_out_vid_ce_t,           -- 13M5/74M/148M
        iPROC_OUT_VID_FVH   => proc_out_vid_fvh_t,
        iPROC_OUT_VID_STD   => proc_out_vid_std,
        oPROC_OUT_VID_DATA  => proc_out_vid_data,           -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
        oPROC_OUT_VID_ALPHA => proc_out_vid_alpha,          -- 10b for SD/HD/3G; 40b for 4K (48b for 12b accuracny in future) 
        oPROC_OUT_VID_FVH   => proc_out_vid_fvh,            -- output fvh, aligned with oVID_DATA
        -- Audio
        iPROC_OUT_AUD_CLK   => proc_out_aud_clk,            -- should be 49.152MHz
        oPROC_OUT_AUD_VALID => proc_out_aud_valid,
        oPROC_OUT_AUD_CHAN  => proc_out_aud_chan,
        oPROC_OUT_AUD_DATA  => proc_out_aud_data,
        oPROC_OUT_AUD_CUVZ  => proc_out_aud_cuvz,
        -- Metadata (under iPROC_OUT_VID_CLK domain)
        oPROC_OUT_META_VALID=> proc_out_meta_valid,
        oPROC_OUT_META_DATA => proc_out_meta_data,
        oPROC_OUT_META_DCNT => proc_out_meta_dcnt,          -- support max 2048 bytes
        ------------------------------------------------------------
        -- APP Interface
        ------------------------------------------------------------
        iAPP_CLK            => iAPP_CLK,
        oAPP_WR_REQ         => oAPP_WR_REQ,
        iAPP_WR_ACK         => iAPP_WR_ACK,
        oAPP_WR_ADDR        => oAPP_WR_ADDR,
        oAPP_WR_DATA        => oAPP_WR_DATA,
        oAPP_RD_REQ         => oAPP_RD_REQ,
        iAPP_RD_ACK         => iAPP_RD_ACK,
        oAPP_RD_ADDR        => oAPP_RD_ADDR,
        iAPP_RD_VALID_128b  => iAPP_RD_VALID_128b,
        iAPP_RD_DATA_128b   => iAPP_RD_DATA_128b,
        iAPP_RD_MCNT_128b   => iAPP_RD_MCNT_128b
    );
    oPROC_BUFF_STATUS_x16   <= proc_buff_status_x16; 
    vid_frozen_status: for i in 0 to 15 generate
        proc_out_vid_frozen(i)  <= proc_buff_status_x16(i).vid_page_frozen;
    end generate vid_frozen_status;
    
    ------------------------------------------------------------
    -- Advance Processing
    ------------------------------------------------------------
    -- proc_in -> Adv -> frame_buffer_in
    -- frame_buffer_out -> Adv -> proc_out     
    adv_proc_top_inst: entity work.adv_proc_top
    generic map(
        -- General
        gCAL_BITS           => 12,  -- calculation precision, 10 or 12 bits
        -- Group 1
        gGRP1_EN            => gADV_PROC_EN(0),
        gGRP1_4K_EN         => '1',
        gGRP1_CHRM_EN       => gADV_PROC_CHRM_EN(3 downto 0),
        gGRP1_ALPHA_EN      => "0000",
        -- Group 2
        gGRP2_EN            => gADV_PROC_EN(1),
        gGRP2_4K_EN         => '1',
        gGRP2_CHRM_EN       => gADV_PROC_CHRM_EN(7 downto 4),
        gGRP2_ALPHA_EN      => "0000"
        )
    port map(
        iREG_CLK            => iREG_CLK,
        iVID_CLK            => iPROC_CLK150M,
        -- Input Bus
        iPROC_IN_VID_CE     => proc_in_vid_ce,
        iPROC_IN_VID_DATA   => proc_in_vid_data,
        iPROC_IN_VID_ALPHA  => (others=>(others=>'0')),
        iPROC_IN_VID_FVH    => proc_in_vid_fvh,
        iPROC_IN_VID_STD    => proc_in_vid_std,
        iPROC_OUT_VID_CE    => proc_out_vid_ce_t,   -- note: proc_out_vid_data is timing aligned with proc_out_vid_ce_t
        iPROC_OUT_VID_DATA  => proc_out_vid_data,
        iPROC_OUT_VID_ALPHA => (others=>(others=>'0')),
        iPROC_OUT_VID_FVH   => proc_out_vid_fvh,
        iPROC_OUT_VID_STD   => proc_out_vid_std,
        -- Group 1
        iADV1_VID_SRC       => adv1_in0_out1,                   -- '0' select proc in 1-4; '1': select proc out 1-4
--        iADV1_HDR2SDR_EN    => iADV_PROC_CTRL.adv1_hdr2sdr_en,     
--        iADV1_SDR2HDR_EN    => iADV_PROC_CTRL.adv1_sdr2hdr_en, 
--        iADV1_PQ2HLG_EN     => iADV_PROC_CTRL.adv1_pq2hlg_en, 
        iADV1_PROC_EN       => iADV_PROC_CTRL.adv1_proc_en,
        iADV1_CHROMA_CTRL   => iADV_PROC_CTRL.adv1_chroma_ctrl,  
        oADV1_CHROMA_STATUS => oADV_PROC_STATUS.adv1_chroma_status,
        oADV1_VID_CE        => adv1_vid_ce,
        oADV1_VID_DATA      => adv1_vid_data,
        oADV1_VID_ALPHA     => open,
        oADV1_VID_FVH       => adv1_vid_fvh,
        oADV1_VID_STD       => adv1_vid_std,

        oHDVID1_FVH          => oHD_vid1_fvh,
        oHDVID1_CE           => oHD_vid1_ce,
        oHDVID1_DATA         => oHD_vid1_data,
        oHDVID1_STD          => oHD_vid1_std,       
       
        oHDVID2_FVH          => oHD_vid2_fvh,
        oHDVID2_CE           => oHD_vid2_ce,
        oHDVID2_DATA         => oHD_vid2_data,
        oHDVID2_STD          => oHD_vid2_std,       
        
        
        -- Group 2
        iADV2_VID_SRC       => adv2_in0_out1,                   -- '0' select proc in 5-8; '1': select proc out 5-8
--        iADV2_HDR2SDR_EN    => iADV_PROC_CTRL.adv2_hdr2sdr_en,   
--        iADV2_SDR2HDR_EN    => iADV_PROC_CTRL.adv2_sdr2hdr_en,   
--        iADV2_PQ2HLG_EN     => iADV_PROC_CTRL.adv2_pq2hlg_en, 
        iADV2_PROC_EN       => iADV_PROC_CTRL.adv2_proc_en,
        iADV2_CHROMA_CTRL   => iADV_PROC_CTRL.adv2_chroma_ctrl,
        oADV2_CHROMA_STATUS => oADV_PROC_STATUS.adv2_chroma_status,
        oADV2_VID_CE        => adv2_vid_ce,
        oADV2_VID_DATA      => adv2_vid_data,
        oADV2_VID_ALPHA     => open,
        oADV2_VID_FVH       => adv2_vid_fvh,
        oADV2_VID_STD       => adv2_vid_std
    );
    adv1_proc_en(0) <= iADV_PROC_CTRL.adv1_proc_en;
    adv1_proc_en(1) <= iADV_PROC_CTRL.adv1_proc_en and iPROC_IN_BUFF_CTRL_x16(0).buff_quad_sq;
    adv1_proc_en(2) <= adv1_proc_en(1);
    adv1_proc_en(3) <= adv1_proc_en(1);
    adv1_in0_out1   <= iPROC_IN_BUFF_CTRL_x16(0).buff_mode(0); 
    adv1_proc_insert: for i in 0 to 3 generate
        adv_proc_on_input(i)    <= adv1_proc_en(i) and (not adv1_in0_out1);
        adv_proc_on_output(i)   <= adv1_proc_en(i) and adv1_in0_out1;
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (adv_proc_on_input(i)='1') then
                    proc_in_vid_ce_adv(i)   <= adv1_vid_ce(i);
                    proc_in_vid_data_adv(i) <= adv1_vid_data(i);
                    proc_in_vid_fvh_adv(i)  <= adv1_vid_fvh(i);
                    proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
                    proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
                    proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
                elsif (adv_proc_on_output(i)='1') then
                    proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
                    proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
                    proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
                    proc_out_vid_ce_adv(i)  <= adv1_vid_ce(i);
                    proc_out_vid_data_adv(i)<= adv1_vid_data(i);
                    proc_out_vid_fvh_adv(i) <= adv1_vid_fvh(i);
                else
                    proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
                    proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
                    proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
                    proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
                    proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
                    proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
                end if;
            end if;
        end process;
    end generate adv1_proc_insert;
    
    adv2_proc_en(0) <= iADV_PROC_CTRL.adv2_proc_en;
    adv2_proc_en(1) <= iADV_PROC_CTRL.adv2_proc_en and iPROC_IN_BUFF_CTRL_x16(4).buff_quad_sq;
    adv2_proc_en(2) <= adv2_proc_en(1);
    adv2_proc_en(3) <= adv2_proc_en(1);
    adv2_in0_out1   <= iPROC_IN_BUFF_CTRL_x16(4).buff_mode(0); 
    adv2_proc_insert: for i in 4 to 7 generate
        adv_proc_on_input(i)    <= adv2_proc_en(i-4) and (not adv2_in0_out1);
        adv_proc_on_output(i)   <= adv2_proc_en(i-4) and adv2_in0_out1;
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (adv_proc_on_input(i)='1') then
                    proc_in_vid_ce_adv(i)   <= adv2_vid_ce(i-4);
                    proc_in_vid_data_adv(i) <= adv2_vid_data(i-4);
                    proc_in_vid_fvh_adv(i)  <= adv2_vid_fvh(i-4);
                    proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
                    proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
                    proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
                elsif (adv_proc_on_output(i)='1') then
                    proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
                    proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
                    proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
                    proc_out_vid_ce_adv(i)  <= adv2_vid_ce(i-4);
                    proc_out_vid_data_adv(i)<= adv2_vid_data(i-4);
                    proc_out_vid_fvh_adv(i) <= adv2_vid_fvh(i-4);
                else
                    proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
                    proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
                    proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
                    proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
                    proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
                    proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
                end if;
            end if;
        end process;
    end generate adv2_proc_insert;
    
--    no_adv_channels: for i in 8 to 15 generate
--        proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
--        proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
--        proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
--        proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
--        proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
--        proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
--    end generate no_adv_channels;

--  20250514 chenwei modify  

--    no_adv_channels1: for i in 8 to 13 generate
    no_adv_channels1: for i in 8 to 12 generate
        proc_in_vid_ce_adv(i)   <= proc_in_vid_ce(i);
        proc_in_vid_data_adv(i) <= proc_in_vid_data(i);
        proc_in_vid_fvh_adv(i)  <= proc_in_vid_fvh(i);
        proc_out_vid_ce_adv(i)  <= proc_out_vid_ce_t(i);
        proc_out_vid_data_adv(i)<= proc_out_vid_data(i);
        proc_out_vid_fvh_adv(i) <= proc_out_vid_fvh(i);
    end generate no_adv_channels1;


        proc_in_vid_ce_adv(13)   <= proc_in_vid_ce(13);
        proc_in_vid_data_adv(13) <= proc_in_vid_data(13);
        proc_in_vid_fvh_adv(13)  <= proc_in_vid_fvh(13);
        
        proc_out_vid_ce_adv(13)  <= p2i_vid1_clk_ce;
        proc_out_vid_data_adv(13) <= conv_std_logic_vector(0,96-20) & p2i_vid1_data;
        proc_out_vid_fvh_adv(13) <= p2i_vid1_fvh;

        proc_in_vid_ce_adv(14)   <= proc_in_vid_ce(14);
        proc_in_vid_data_adv(14) <= proc_in_vid_data(14);
        proc_in_vid_fvh_adv(14)  <= proc_in_vid_fvh(14);
        
        proc_out_vid_ce_adv(14)  <= p2i_vid2_clk_ce;
        proc_out_vid_data_adv(14) <= conv_std_logic_vector(0,96-20) & p2i_vid2_data;
        proc_out_vid_fvh_adv(14) <= p2i_vid2_fvh;




    p2i_convert_inst1: entity work.p2i_fvh
    port map(
        iP2I_EN     => '1',

        iVID_CLK    => iPROC_CLK150M,
        iVID_CLK_EN => oHD_vid1_ce,
        iVID_DIN    => oHD_vid1_data,
        iVID_FVH    => oHD_vid1_fvh,
        iVID_STD    => oHD_vid1_std,

        oVID_CLK_EN => p2i_vid1_clk_ce,
        oVID_DOUT   => p2i_vid1_data,
        oVID_FVH    => p2i_vid1_fvh,
        oVID_STD    => p2i_vid1_std
    );

    p2i_convert_inst2: entity work.p2i_fvh
    port map(
        iP2I_EN     => '1',

        iVID_CLK    => iPROC_CLK150M,
        iVID_CLK_EN => oHD_vid2_ce,
        iVID_DIN    => oHD_vid2_data,
        iVID_FVH    => oHD_vid2_fvh,
        iVID_STD    => oHD_vid2_std,

        oVID_CLK_EN => p2i_vid2_clk_ce,
        oVID_DOUT   => p2i_vid2_data,
        oVID_FVH    => p2i_vid2_fvh,
        oVID_STD    => p2i_vid2_std
    );

    ------------------------------------------------------------
    -- UHD2HD Converting
    ------------------------------------------------------------
    proc_in0_out1(0)    <= iPROC_IN_BUFF_CTRL_x16(0).buff_mode(0);
    proc_in0_out1(1)    <= iPROC_IN_BUFF_CTRL_x16(4).buff_mode(0);
    proc_in0_out1(2)    <= iPROC_IN_BUFF_CTRL_x16(8).buff_mode(0);
    
    hd1_half_fr         <= not (proc_in_vid_std(12)(3) or get_vid_std_i(proc_in_vid_std(12)));
    hd2_half_fr         <= not (proc_in_vid_std(13)(3) or get_vid_std_i(proc_in_vid_std(13)));
     
--    uhd2hd_inst: entity work.uhd2hd_rb8_top
--    generic map(
--        gUHD2HD_EN          => gUHD2HD_EN
--        )
--    port map(
--        iVID_CLK            => iPROC_CLK150M,       -- all channels share the same master clock
--        iPROC_IN0_OUT1      => proc_in0_out1,       -- direction for proc channel 1(b0),4(b1) and 9(b2)
--        -- Proc Channels
--        iPROC_IN1_SQD_MODE  => proc_in1_sqd_mode,
--        iPROC_IN1_VID_PRES  => proc_in1_uhd_pres,
--        iPROC_IN1_VID_STD   => proc_in1_uhd_std,
--        iPROC_IN1_VID_CE    => proc_in1_uhd_ce,
--        iPROC_IN1_VID_DATA  => proc_in1_uhd_data,
        
--        iPROC_IN5_SQD_MODE  => proc_in5_sqd_mode,
--        iPROC_IN5_VID_PRES  => proc_in5_uhd_pres,
--        iPROC_IN5_VID_STD   => proc_in5_uhd_std,
--        iPROC_IN5_VID_CE    => proc_in5_uhd_ce,
--        iPROC_IN5_VID_DATA  => proc_in5_uhd_data,
        
--        iPROC_IN9_SQD_MODE  => proc_in9_sqd_mode,
--        iPROC_IN9_VID_PRES  => proc_in9_uhd_pres,
--        iPROC_IN9_VID_STD   => proc_in9_uhd_std,
--        iPROC_IN9_VID_CE    => proc_in9_uhd_ce,
--        iPROC_IN9_VID_DATA  => proc_in9_uhd_data,
        
--        iPROC_OUT1_SQD_MODE => proc_out1_sqd_mode,
--        iPROC_OUT1_VID_PRES => proc_out1_uhd_pres,
--        iPROC_OUT1_VID_STD  => proc_out1_uhd_std,
--        iPROC_OUT1_VID_CE   => proc_out1_uhd_ce,
--        iPROC_OUT1_VID_DATA => proc_out1_uhd_data,
        
--        iPROC_OUT5_SQD_MODE => proc_out5_sqd_mode,
--        iPROC_OUT5_VID_PRES => proc_out5_uhd_pres,
--        iPROC_OUT5_VID_STD  => proc_out5_uhd_std,
--        iPROC_OUT5_VID_CE   => proc_out5_uhd_ce,
--        iPROC_OUT5_VID_DATA => proc_out5_uhd_data,
        
--        iPROC_OUT9_SQD_MODE => proc_out9_sqd_mode,
--        iPROC_OUT9_VID_PRES => proc_out9_uhd_pres,
--        iPROC_OUT9_VID_STD  => proc_out9_uhd_std,
--        iPROC_OUT9_VID_CE   => proc_out9_uhd_ce,
--        iPROC_OUT9_VID_DATA => proc_out9_uhd_data,
        
--        -- Converster 1
--        iHD1_SRC_SEL        => iUHD2HD_1_SRC_SEL,
--        iHD1_P2I_EN         => get_vid_std_i(proc_in_vid_std(12)),
--        iHD1_HALF_FR        => hd1_half_fr,
--        oHD1_PRES           => hd1_vid_pres,
--        oHD1_STD            => hd1_vid_std,
--        oHD1_CE             => hd1_vid_ce,
--        oHD1_DATA           => hd1_vid_data,
        
--         -- Converster 2
--        iHD2_SRC_SEL        => iUHD2HD_2_SRC_SEL,
--        iHD2_P2I_EN         => get_vid_std_i(proc_in_vid_std(13)),
--        iHD2_HALF_FR        => hd2_half_fr,
--        oHD2_PRES           => hd2_vid_pres,
--        oHD2_STD            => hd2_vid_std,
--        oHD2_CE             => hd2_vid_ce,
--        oHD2_DATA           => hd2_vid_data
--    );
    
    -- assign the configuration for proc_buff_sqd2hd_x16
    -- for Proc Chan 13/14, this bit should be set to 1 if the sourced UHD processing channel is SQD mode.
    proc_buff_sqd2hd_x16(12)<=  '0' when iPROC_IN_CTRL_x16(12).proc_source_sel/="01010" else -- the source is not UHD2HD converter 1
                                proc_in1_sqd_mode  when (iUHD2HD_1_SRC_SEL="00" and proc_in0_out1(0)='0') else
                                proc_out1_sqd_mode when (iUHD2HD_1_SRC_SEL="00" and proc_in0_out1(0)='1') else
                                proc_in5_sqd_mode  when (iUHD2HD_1_SRC_SEL="01" and proc_in0_out1(1)='0') else
                                proc_out5_sqd_mode when (iUHD2HD_1_SRC_SEL="01" and proc_in0_out1(1)='1') else
                                proc_in9_sqd_mode  when (iUHD2HD_1_SRC_SEL="10" and proc_in0_out1(2)='0') else
                                proc_out9_sqd_mode when (iUHD2HD_1_SRC_SEL="10" and proc_in0_out1(2)='1') else
                                '0';
    proc_buff_sqd2hd_x16(13)<=  '0' when iPROC_IN_CTRL_x16(13).proc_source_sel/="01011" else -- the source is not UHD2HD converter 2
                                proc_in1_sqd_mode  when (iUHD2HD_2_SRC_SEL="00" and proc_in0_out1(0)='0') else
                                proc_out1_sqd_mode when (iUHD2HD_2_SRC_SEL="00" and proc_in0_out1(0)='1') else
                                proc_in5_sqd_mode  when (iUHD2HD_2_SRC_SEL="01" and proc_in0_out1(1)='0') else
                                proc_out5_sqd_mode when (iUHD2HD_2_SRC_SEL="01" and proc_in0_out1(1)='1') else
                                proc_in9_sqd_mode  when (iUHD2HD_2_SRC_SEL="10" and proc_in0_out1(2)='0') else
                                proc_out9_sqd_mode when (iUHD2HD_2_SRC_SEL="10" and proc_in0_out1(2)='1') else
                                '0';
    no_uhd2hd_channels: for i in 0 to 11 generate
        proc_buff_sqd2hd_x16(i) <= '0';
    end generate no_uhd2hd_channels;
       
end rtl;
