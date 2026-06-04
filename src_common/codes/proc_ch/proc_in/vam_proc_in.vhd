--*******************************************************************************************************************
-- Description:
-- 
--      Video & Audio & Metadata Proc Input Side
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/19  ZK          Initial version
--  1.2     2018/01/10  ZK          Add pres/std/fvh status in oPROC_IN_STATUS_x16
--  1.3     2018/01/16  ZK          Add instants of sd_10to20_inst and proc_in_vid_info_inst
--  1.4     2018/01/25  ZK          Update video_info to support 4K interface
--  1.5     2018/02/11  ZK          Support Quad Link 2SI mode
--  1.6     2018/02/26  ZK          Add module proc_in_vid and proc_in_aud    
--  1.7     2018/03/01  ligx        update ports of proc_in_aud module
--  1.8     2018/03/08  ZK          Modify the port name iAUD_PROC_IN_CTRL
--  1.9     2018/03/19  ZK          Remove unused signals ql2si_vid_fvh1/ql2si_vid_fvh2
--  1.10    2018/03/20  ZK          Add feedback of aud_status
--  1.11    2018/03/21  ZK          Correct the assignment of aud_status
--  1.12    2018/04/12  ZK          Modify port oFRMT_ERR_FLAG in proc_in_vid
--                                  Modify oPROC_IN_STATUS_x16(i).sig_std from the selected input
--                                  Support 4K processing on Proc Chan 9
--  1.13    2018/01/12  ligx        Add rx audio ports of hdmi1.3 and hdmi2.0
--  1.14    2018/04/23  ZK          Add parameter gMUX_CH_4K in proc_in_router
--  1.15    2018/04/26  ligx        Add ql2si_vid_std_match1/2/3 signal for mask input video standard mismatch with proc standard 
--                                  Add oPROC_STD_MATCH port
--  1.16    2018/07/17  ZK          Add connection for iVID_CLIP_EN in proc_in_vid
--  1.17    2018/07/26  ZK          Support decoding ST352M payload for QL-2SI format for detecting link presence and mapping 
--  1.18    2018/08/06  ZK          Generate oPROC_STD_MATCH flag independent of gPROC_IN_4K_EN for SQ format
--  1.19    2018/08/20  ligx        Add discrete_audio_in module
--									Add ports and generic of discrete audio 
--                                  Connected discrete audio signal in proc_aud_in 
--	1.20	2018/08/31	ligx		Add iAUD_RX_CONV_EN port
--									Connected dis_aud_aes_pres signal
--  1.21    2018/09/17  ligx        Add oAES_RX_PRES port
--  1.22    2018/10/03  ZK          Add ports for UHD Quad Link Buses
--  1.23    2018/12/14  ligx        Add LTC related ports
--  1.24    2019/01/15  ZK          Generate clk_48khz for proc_in_aud module
--  1.25    2019/01/31  ZK          Support ST352M Video Payload decoder
--  1.26    2019/03/06  ZK          Update proc_std_match to support individual SD/HD/3G channel and feedback to register
--  1.27    2019/03/12  ZK          Adopt similiar processing mechanism for both SQD and 2SI
--  1.28    2019/05/07  ZK          Add alpha ports to follow the updates in Graphic project
--  1.29    2019/05/09  ZK          Modify the logic of proc_std_match to avoid the issues in Quad Link format
--  1.30    2019/08/07  ZK          Support ST2110
--  1.31    2019/08/13  ZK          Support adjust video/audio delay 
--  1.32	2019/10/08	WYK			hi3531d video and audio sync
--  1.33	2019/10/08	WYK			Add the signal iIPG_FLAG
--  1.34    2019/11/07  ligx        Removed port iIPG_FLAG and iHI3531_AO_LRCLK_VO_DOMAIN
--  1.35    2019/11/12  ligx        Support customer ANC metadata
--                                  Replace st352_det module by proc_in_meta
--  1.36    2019/11/14  ligx        Set proc_vpld default value to unspecified
--  1.37    2019/10/17  WYK         Add black/freeze/audio detect module for IPAK
--  1.38	2019/11/25	WYK    		Add gPROC_IN_ALARM_EN
--  1.39    2019/11/29  ligx        Update monitor_ipak_top module
--  1.40    2020/03/05  WYK         Add the color_proc_top module
--  1.41    2020/03/30  ligx        gPROC_IN_META_EN only control proc_in_meta,video payload always enable
--  1.42    2020/05/12  ligx        Update proc_in_meta module to support ATC decode
--  1.43    2020/05/20  ligx        Update generic map of proc_in_meta 
--  1.44    2025/10/28 CW           modify sdi_color_info for HDSDI (ACCORDING TO SMPTE292-1-2018)
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.vam_proc_pkg.all;
use work.smpte_pkg_conv.all;
use work.ATC_Gen_pkg.all;

entity vam_proc_in is
generic(
    -- Configurations of proc channels
    gPROC_IN_CH_EN      : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_4K_EN      : std_logic_vector(15 downto 0):=x"0011";
    gPROC_IN_VID_EN     : std_logic_vector(15 downto 0):=x"FFFF";  
    gPROC_IN_AUD_EN     : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_AUD_DMX    : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_AUD_SRC    : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_META_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_ALARM_EN   : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_IN_KEY_EN     : std_logic_vector(15 downto 0):=x"FFFF";
    -- Configurations of input channels
    gVID_IN_EN          : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    -- Configurations of discrete audio in
    gAES_RX_EN          : std_logic_vector(7 downto 0) := "00001111";
    gANA_RX_EN          : std_logic_vector(7 downto 0) := "00001111";
    gAES_SRC_EN         : std_logic;
    gLTC_RX_EN          : std_logic
    );
port (
    ------------------------------------------------------------
    -- General
    ------------------------------------------------------------
    iREG_CLK            : in    std_logic;                      -- pcie 250MHz
    iSYS_RESET          : in    std_logic;
    iPROC_CLK150M       : in    std_logic;                      -- proc clock 150MHz or higher
    iPROC_CLK150M_CE    : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    iCLK_49M152         : in    std_logic;
    iCLK27M             : in    std_logic;                      -- 27M clock    
    ------------------------------------------------------------
    -- Controls & Status
    ------------------------------------------------------------
    iPROC_IN_CTRL_x16   : in    tPROC_IN_CTRL_x16;
    oPROC_IN_STATUS_x16 : out   tPROC_IN_STATUS_x16;
    ------------------------------------------------------------
    -- Inputs
    ------------------------------------------------------------
    -- Video
    iVID_CLK            : in    tD1_x32;
    iVID_CLK_EN         : in    tD1_x32;                        -- 27M/74M/148M
    iVID_DATA           : in    tD96_x32;                       -- 10b for SD; 20b for HD/3G; 80b for 4K
    iVID_FVH            : in    tD3_x32;
    iVID_PRES           : in    tD1_x32;
    iVID_STD            : in    tD9_x32;
    iVID_STATUS         : in    tD32_x32;       -- bit 0 is used for indicating informal VANC
    
    -- ST2110 Audio (only 12 groups are used, 6 groups each for SFP 1/2
    -- all signals are running at iPROC_CLK150M clock domain
    iST2110_AUD_EN      : in    tD1_x16;
    iST2110_AUD_VALID   : in    tD1_x16;
    iST2110_AUD_CHAN    : in    tD4_x16;
    iST2110_AUD_DATA    : in    tD24_x16;
    iST2110_AUD_PRES    : in    tD1_x16; 
    iST2110_AUD_ADJ     : in    tD8_x16;
    
    -- Embeded Audio
    -- HDMI2.0 RX AUDIO
    iHDMI20_AUD_VALID   : in    std_logic;
    iHDMI20_AUD_CHAN    : in    std_logic_vector(3 downto 0);
    iHDMI20_AUD_DATA    : in    std_logic_vector(27 downto 0);
    iHDMI20_AUD_PRES    : in    std_logic_vector(3 downto 0);
    -- HDMI2.0 RX Color Info
    iHDMI20_COLOR_INFO  : in    std_logic_vector(3 downto 0);   -- b[3:2]: Colorimetry;  b[1:0]: Transfer Characteristics
    
    -- HDMI1.3 RX AUDIO
    iHDMI13_AUD_VALID   : in    std_logic;
    iHDMI13_AUD_CHAN    : in    std_logic_vector(3 downto 0);
    iHDMI13_AUD_DATA    : in    std_logic_vector(27 downto 0);
    iHDMI13_AUD_PRES    : in    std_logic_vector(3 downto 0);
    
    -- Discrete Audio
    iAES_RX_IN          : in    tD1_x8;
    oAES_RX_PRES        : out   std_logic_vector(7 downto 0);   --audio pair       
    oANA_I2S_BCLK       : out   std_logic;      --3.072m clock
    oANA_I2S_LRCLK      : out   std_logic;      --48k
    iANA_I2S_DATA       : in    tD1_x8;
    iAUD_RX_CONV_EN     : in    std_logic;
    
    -- SRC BYPASS
    iAES_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available  
    iANA_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available     
    
    -- LTC_RX
    iLTC_RX             : in    std_logic;    
    
    ------------------------------------------------------------
    -- Interface between frame buffer
    ------------------------------------------------------------
    -- to video frame buffer
    oPROC_VID_CLK       : out   tD1_x16;
    oPROC_VID_CE        : out   tD1_x16;                        -- 13M5/74M/148M
    oPROC_VID_DATA      : out   tD96_x16;                       -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future)
    oPROC_VID_ALPHA     : out   tD48_x16;                       -- 10b for SD/HD/3G; 40b for 4K (48b for 12b accuracny in future)
    oPROC_VID_FVH       : out   tD3_x16;
    oPROC_VID_PRES      : out   tD1_x16;
    oPROC_VID_STD       : out   tD9_x16;
    oPROC_STD_MATCH     : out   tD1_x16;                        -- used only for QL-SQ capturing
    oPROC_COLOR_INFO    : out   tD4_x16;
    -- to audio frame buffer
    oPROC_AUD_VALID     : out   tD1_x16;
    oPROC_AUD_CHAN      : out   tD4_x16;
    oPROC_AUD_DATA      : out   tD24_x16;
    oPROC_AUD_CUVZ      : out   tD4_x16;
    oPROC_AUD_PRES      : out   tD16_x16;
    oPROC_AUD_ADJ       : out   tD8_x16;
    -- to metadata frame buffer
        -- runs at proc in video clock
    oCUS_ANC_PRES       : out   tD1_x16;
    oCUS_ANC_CS_ERR     : out   tD1_x16;
    oCUS_ANC_DVALID     : out   tD1_x16;
    oCUS_ANC_DC_FLAG    : out   tD1_x16;
    oCUS_ANC_DATA       : out   tD8_x16;
        --runs at iCLK27M domain
    oLTC_VALID          : out   std_logic;
    oLTC_PRES           : out   std_logic;
    oLTC_FR             : out   std_logic_vector(1 downto 0);   --"00":23/24; "01":25; "10":29/30;
    oLTC_DATA           : out   std_logic_vector(63 downto 0);     
        --
    oATC_VALID          : out   tD1_x16;
    oATC_PRES           : out   tD1_x16;
    oATC_DATA           : out   tTimeCode_Ext_x16;
     
    ------------------------------------------------------------
    -- UHD Quad Link Buses
    ------------------------------------------------------------
    oUHD1_SQD_MODE      : out   std_logic;
    oUHD1_PRES          : out   tD1_x4;
    oUHD1_STD           : out   tD9_x4;
    oUHD1_CE            : out   tD1_x4;
    oUHD1_DATA          : out   tD20_x4;

    oUHD2_SQD_MODE      : out   std_logic;
    oUHD2_PRES          : out   tD1_x4;
    oUHD2_STD           : out   tD9_x4;
    oUHD2_CE            : out   tD1_x4;
    oUHD2_DATA          : out   tD20_x4;
    
    oUHD3_SQD_MODE      : out   std_logic;
    oUHD3_PRES          : out   tD1_x4;
    oUHD3_STD           : out   tD9_x4;
    oUHD3_CE            : out   tD1_x4;
    oUHD3_DATA          : out   tD20_x4;
    
    oUHD4_SQD_MODE      : out   std_logic;
    oUHD4_PRES          : out   tD1_x4;
    oUHD4_STD           : out   tD9_x4;
    oUHD4_CE            : out   tD1_x4;
    oUHD4_DATA          : out   tD20_x4;
    ------------------------------------------------------------
    -- Others
    ------------------------------------------------------------
    oDEBUG              : out   std_logic_vector(127 downto 0)     
);
end vam_proc_in;

architecture rtl of vam_proc_in is

    signal proc_source_sel      : tD5_x16;
    
    signal vid_rt_ce            : tD1_x16;
    signal vid_rt_data          : tD96_x16;
    signal vid_rt_fvh           : tD3_x16;
    signal vid_rt_pres          : tD1_x16;
    signal vid_rt_std           : tD9_x16;
    signal vid_rt_std_match     : tD1_x16;
    signal vid_rt_status        : tD32_x16;
    
    signal vid_12g_sdi_fvh      : tD3_x16;
    
    signal procamp_rx_ce        : tD1_x16;
    signal procamp_rx_data      : tD96_x16;
    signal procamp_rx_alpha     : tD10_x16;
    signal procamp_rx_fvh       : tD3_x16;
    signal procamp_rx_pres      : tD1_x16;
    signal procamp_rx_std       : tD9_x16;    
    signal procamp_rx_match     : tD1_x16; 
    
    signal st2110_aud_rt_en     : tD1_x16;
    signal st2110_aud_rt_valid  : tD1_x16;
    signal st2110_aud_rt_chan   : tD4_x16;
    signal st2110_aud_rt_data   : tD24_x16;
    signal st2110_aud_rt_pres   : tD1_x16;
    signal st2110_aud_rt_adj    : tD8_x16;
    
    signal black_vid_std        : tD9_x16;                            
    
    signal proc_vid_pres        : tD1_x16;
    signal proc_vid_std         : tD9_x16;
    signal proc_vid_ce          : tD1_x16;
    signal proc_vid_data        : tD96_x16;
    signal proc_vid_fvh         : tD3_x16;
    signal proc_std_match       : tD1_x16;
    signal proc_vpld_pres       : tD1_x16;
    signal proc_vpld_data       : tD32_x16;
    signal proc_color_info      : tD4_x16;
    signal cus_anc_cs_pres      : tD1_x16;       
    signal CUS_ANC_PRES         : tD1_x16;
    signal CUS_ANC_CS_ERR       : tD1_x16;
    signal CUS_ANC_DVALID       : tD1_x16;
    signal CUS_ANC_DC_FLAG      : tD1_x16;
    signal CUS_ANC_DATA         : tD8_x16; 
    
    signal clk48m_cnt           : std_logic_vector(9 downto 0);
    signal clk_48khz            : std_logic;
    signal aud_i2s_lrclk        : std_logic;
    signal aud_i2s_bclk         : std_logic;
    signal aud_i2s_data         : tD1_x8;
    signal dis_aud_aes_pres     : std_logic_vector(7 downto 0);
    signal dis_aud_aes_data_x16 : tD28_x16;
    signal dis_aud_ana_data_x16 : tD28_x16;
    
    signal ltc_rx_pres          : std_logic;    
    signal ltc_frame_rate       : std_logic_vector(1 downto 0);
    signal ltc_valid            : std_logic;
    signal ltc_data             : std_logic_vector(63 downto 0);
    
    -- color_key_control
    signal video_rx_std_sd      : tD1_x16;
    signal math_ram_clk         : std_logic;
    signal math_init_rst        : std_logic;
    
    signal lut_ram_clk          : std_logic;
    signal math_div_wen         : tD1_x16;  --: std_logic;
    signal math_div_waddr       : tD10_x16; --: std_logic_vector(9 downto 0);
    signal math_div_wdata       : tD18_x16; --: std_logic_vector(17 downto 0);
    signal math_hue_wen         : tD1_x16;  --: std_logic;
    signal math_hue_waddr       : tD11_x16; --: std_logic_vector(10 downto 0);
    signal math_hue_wdata       : tD13_x16; --: std_logic_vector(12 downto 0);    
    
    signal aud_lrclk_48khz      : tD1_x16;
    signal proc_aud_pres        : tD16_x16;    
    
    signal ql2si_en             : tD1_x16;
    signal ql2si_vid_ce1        : tD1_x4;           
    signal ql2si_vid_data1      : tD20_x4;     
    signal ql2si_vid_pres1      : tD1_x4;   
    signal ql2si_vid_std1       : tD9_x4;
    signal ql2si_vid_std_match1 : tD1_x4;   
    signal ql2si_vid_ce2        : tD1_x4;           
    signal ql2si_vid_data2      : tD20_x4;    
    signal ql2si_vid_pres2      : tD1_x4;   
    signal ql2si_vid_std2       : tD9_x4;
    signal ql2si_vid_std_match2 : tD1_x4;  
    signal ql2si_vid_ce3        : tD1_x4;           
    signal ql2si_vid_data3      : tD20_x4;    
    signal ql2si_vid_pres3      : tD1_x4;   
    signal ql2si_vid_std3       : tD9_x4;
    signal ql2si_vid_std_match3 : tD1_x4; 
    signal ql2si_vid_ce4        : tD1_x4;           
    signal ql2si_vid_data4      : tD20_x4;    
    signal ql2si_vid_pres4      : tD1_x4;   
    signal ql2si_vid_std4       : tD9_x4;
    signal ql2si_vid_std_match4 : tD1_x4;
    signal ql2si_uhd_ce         : tD1_x16;
    signal ql2si_uhd_data       : tD96_x16;
    signal ql2si_uhd_fvh        : tD3_x16;
    signal ql2si_uhd_pres       : tD1_x16;
    signal ql2si_uhd_std        : tD9_x16;
    signal ql2si_phase_status   : tD8_x16;
    signal sdi_color_info       : tD4_x16;
        
begin
    
    signal_bus_assignment: for i in 0 to 15 generate
    
        proc_source_sel(i)  <= iPROC_IN_CTRL_x16(i).proc_source_sel;
        
    end generate signal_bus_assignment;
    
    -----------------------------------------------------------
    -- Video Clock Domain Transfer and Multiplex
    -----------------------------------------------------------
    proc_in_router_inst: entity work.proc_in_router
    generic map(
        gVID_CH_EN          => gVID_IN_EN,
        gMUX_CH_EN          => gPROC_IN_CH_EN,
        gMUX_CH_4K          => gPROC_IN_4K_EN
        )
    port map(
        -- Video Inputs
        iVID_CLK            => iVID_CLK,
        iVID_CLK_EN         => iVID_CLK_EN,
        iVID_DATA           => iVID_DATA,
        iVID_FVH            => iVID_FVH,
        iVID_PRES           => iVID_PRES,
        iVID_STD            => iVID_STD,
        iVID_STATUS         => iVID_STATUS,
        -- Mux Output
        iCLK150M            => iPROC_CLK150M,
        iMUX_SRC            => proc_source_sel, -- source selection
        oMUX_CLK_EN         => vid_rt_ce,
        oMUX_DATA           => vid_rt_data,
        oMUX_FVH            => vid_rt_fvh,
        oMUX_PRES           => vid_rt_pres,
        oMUX_STD            => vid_rt_std,
        oMUX_STATUS         => vid_rt_status
    );
    -- standard match flag
    vid_rt_std_match_flag: for i in 0 to 3 generate
            vid_rt_std_match(i)     <= '1' when iPROC_IN_CTRL_x16(0).quad_link_enable='1' and iPROC_IN_CTRL_x16(0).vid_std(7 downto 0) = vid_rt_std(i)(7 downto 0) else 
                                       '1' when iPROC_IN_CTRL_x16(0).quad_link_enable='0' and iPROC_IN_CTRL_x16(i).vid_std(8 downto 0) = vid_rt_std(i)(8 downto 0) else
                                       '0';
            vid_rt_std_match(i+4)   <= '1' when iPROC_IN_CTRL_x16(4).quad_link_enable='1' and iPROC_IN_CTRL_x16(4).vid_std(7 downto 0) = vid_rt_std(i+4)(7 downto 0) else 
                                       '1' when iPROC_IN_CTRL_x16(4).quad_link_enable='0' and iPROC_IN_CTRL_x16(i+4).vid_std(8 downto 0) = vid_rt_std(i+4)(8 downto 0) else 
                                       '0';
            vid_rt_std_match(i+8)   <= '1' when iPROC_IN_CTRL_x16(8).quad_link_enable='1' and iPROC_IN_CTRL_x16(8).vid_std(7 downto 0) = vid_rt_std(i+8)(7 downto 0) else 
                                       '1' when iPROC_IN_CTRL_x16(8).quad_link_enable='0' and iPROC_IN_CTRL_x16(i+8).vid_std(8 downto 0) = vid_rt_std(i+8)(8 downto 0) else 
                                       '0';
            vid_rt_std_match(i+12)  <= '1' when iPROC_IN_CTRL_x16(12).quad_link_enable='1' and iPROC_IN_CTRL_x16(12).vid_std(7 downto 0) = vid_rt_std(i+12)(7 downto 0) else 
                                       '1' when iPROC_IN_CTRL_x16(12).quad_link_enable='0' and iPROC_IN_CTRL_x16(i+12).vid_std(8 downto 0) = vid_rt_std(i+12)(8 downto 0) else 
                                       '0';                                       
            --vid_rt_std_match(i+12)  <= '1' when iPROC_IN_CTRL_x16(i+12).vid_std(8 downto 0) = vid_rt_std(i+12)(8 downto 0) else '0';
    end generate vid_rt_std_match_flag;
    
    -----------------------------------------------------------
    -- discrete audio input
    -----------------------------------------------------------
    discrete_audio_in_inst : entity work.discrete_audio_in
    generic map(
        gAES_RX_EN          => gAES_RX_EN,
        gANA_RX_EN          => gANA_RX_EN,
        gAES_SRC_EN         => gAES_SRC_EN
    )
    Port map(
        iSRC_REF_CLK        => iPROC_CLK150M,
        iCLK_48M            => iCLK_49M152,          -- 49.152 MHz clock             
        iSYS_RST            => iSYS_RESET,           -- active high
        
        --AES input
        iAES_IN             => iAES_RX_IN,             -- from AES cable
        iAES_SRC_BYPASS     => iAES_SRC_BYPASS,
        
        --Analog input i2s interface
        oANA_IN_I2S_BCLK    => aud_i2s_bclk,            --3.072M
        oANA_IN_I2S_LRCLK   => aud_i2s_lrclk,           --48K
        iANA_IN_I2S_DATA    => aud_i2s_data,
        iAUD_RX_CONV_EN     => iAUD_RX_CONV_EN,
        
        oLRCLK              => open,                    --the same as oANA_IN_I2S_BCLK
        --AES/Analog parallel data out,,synchronized with oANA_IN_I2S_BCLK 
        oAES_DATA_OUT       => dis_aud_aes_data_x16,    --parallel 16 audio channels; L0R0L1R1...L7R7   
        oAES_PRES           => dis_aud_aes_pres, 
        oANA_DATA_OUT       => dis_aud_ana_data_x16     --parallel 16 audio channels; L0R0L1R1...L7R7
     );
     
     oAES_RX_PRES       <= dis_aud_aes_pres;
     oANA_I2S_LRCLK     <= aud_i2s_lrclk;
     oANA_I2S_BCLK      <= aud_i2s_bclk;
     aud_i2s_data       <= iANA_I2S_DATA;
    
    -----------------------------------------------------------
    -- LTC RX
    -----------------------------------------------------------
    ltc_rx_top_inst : entity work.ltc_rx_top
    Port map( 
        iCLK27M         => iCLK27M,
        iSYS_RST        => iSYS_RESET,
        
        iLTC_IN         => iLTC_RX,
        
        oLTC_VALID      => oLTC_VALID,      -- one iCLK27M clock puls        
        oLTC_PRES       => oLTC_PRES,        
        oLTC_FR         => oLTC_FR,         -- frame rate. "00":23/24; "01":25; "10":29/30;
        oLTC_OUT_DATA   => oLTC_DATA        -- 64bit
    );
    
    color_proc_top_init_u1 : entity work.color_proc_top_init
    Port map
    ( 
        iCLK27M             => iCLK27M,
        oMATH_RAM_CLK       => math_ram_clk,
        oMATH_INIT_RST      => math_init_rst
    );
    
    -----------------------------------------------------------
    -- Processing for Each Channel
    -----------------------------------------------------------
    process(iCLK_49M152)
    begin
        if (iCLK_49M152'event and iCLK_49M152='1') then
            clk48m_cnt  <= clk48m_cnt + '1';
        end if;
    end process;
    clk_48khz   <= clk48m_cnt(9);
    proc_grp: for i in 0 to 15 generate
    proc_ch: if (gPROC_IN_CH_EN(i)='1') generate
        
        -- Video Processing
        proc_vid_gen: if (gPROC_IN_VID_EN(i)='1') generate
            --  black/freeze/audio detect
            detect_alarm_gen: if (gPROC_IN_ALARM_EN(i)='1') generate
            monitor_ipak_top_inst :entity work.monitor_ipak_top
                generic map(
                    gDATA_WIDTH         => 10,  -- vaild option: 8,9,10,
                    gRESOLUTION         => 1   -- re-scaled resolution, valid option: 1,2,3,
                )
                port map(
                    iREF_CLK            => iCLK27M,
                    
                    iVID_CLK            => iPROC_CLK150M,
                    iVID_CLK_EN         => vid_rt_ce(i),
                    iVID_PRES           => vid_rt_pres(i),
                    iVID_DATA           => vid_rt_data(i)(19 downto 0),
                    iVID_STD            => vid_rt_std(i),
                
                    ------------------------------------------------------------
                    -- Controls & Status
                    ------------------------------------------------------------
                    iPROC_ALARM_CTRL    => iPROC_IN_CTRL_x16(i).proc_alarm_ctrl,
                    oPROC_ALARM_STATUS  => oPROC_IN_STATUS_x16(i).proc_alarm_status
                );
            end generate detect_alarm_gen;

            ql2si_en(i)         <= iPROC_IN_CTRL_x16(i).quad_link_enable;   -- the new mechanism adopts the same processing way for both SQD and 2SI
            black_vid_std(i)    <= iPROC_IN_CTRL_x16(i).vid_std when ql2si_en(i)='0' else ('1' & iPROC_IN_CTRL_x16(i).vid_std(7 downto 0));
            proc_in_vid_inst: entity work.proc_in_vid
            generic map(
                gSUPPORT_4K         => gPROC_IN_4K_EN(i),
                gSUPPORT_ALPHA      => '0'
                )
            port map(
                -- General
                iSYS_RESET          => iSYS_RESET,
                -- Video Inputs
                iVID_CLK            => iPROC_CLK150M,
                iVID_CE             => vid_rt_ce(i),            -- 27M/74M/148M
                iVID_DATA           => vid_rt_data(i),          -- 10b for SD; 20b for HD/3G; 80b for 4K
                iVID_ALPHA          => (others=>'0'),
                iVID_PRES           => vid_rt_pres(i),
                iVID_STD            => vid_rt_std(i),
                -- Quad Link 2SI multiplexed to UHD
                iQL2SI_EN           => ql2si_en(i),
                iQL2SI_UHD_CE       => ql2si_uhd_ce(i),
                iQL2SI_UHD_DATA     => ql2si_uhd_data(i),
                iQL2SI_UHD_ALPHA    => (others=>'0'),
                iQL2SI_UHD_PRES     => ql2si_uhd_pres(i),
                iQL2SI_UHD_STD      => ql2si_uhd_std(i),
                -- Black Signals Generator
                iBLACK_VID_STD      => black_vid_std(i),
                iBLACK_VID_CE_GRP   => iPROC_CLK150M_CE,
                -- Video Legalization
                iVID_CLIP_EN        => iPROC_IN_CTRL_x16(i).vid_clip_en,
                -- Video Outputs
                oPROC_VID_CE        => proc_vid_ce(i),                      -- 13M5/74M/148M
                oPROC_VID_DATA      => proc_vid_data(i),
                oPROC_VID_ALPHA     => open,   
                oPROC_VID_FVH       => proc_vid_fvh(i),
                oPROC_VID_PRES      => proc_vid_pres(i),
                oPROC_VID_STD       => proc_vid_std(i),
                oPROC_VID_STD_MATCH => proc_std_match(i),
                -- Error Status
                iFRMT_ERR_MASK      => iPROC_IN_CTRL_x16(i).frmt_err_mask,
                iFRMT_ERR_CLR       => iPROC_IN_CTRL_x16(i).frmt_err_clr,
                oFRMT_ERR_CNT       => oPROC_IN_STATUS_x16(i).frmt_err_cnt,
                oFRMT_ERR_VALUE     => oPROC_IN_STATUS_x16(i).frmt_err_value,
                oFRMT_ERR_FLAG      => oPROC_IN_STATUS_x16(i).frmt_err_flag
            );
     
            --  color_key_control
            color_key_gen: if (gPROC_IN_KEY_EN(i)='1') generate
			color_proc_top_rb8_inst : entity work.color_proc_top_rb8
			generic map(
				gRGB_PROC_EN    => '1',   -- RGB gain & offset processing
				gHSV_PROC_EN    => '1',   -- H rotating, SV gain & offset processing
				gCHROMA_KEY_EN  => '1',   -- chroma key enable
				gRGBA_MIXER     => '1',   -- RGB/A Mixer at Tx side, for debugging CHROMA KEY
				gVID_INFO_EN    => '1'    -- video info generation enable
				)
			port map
			( 
				iCLK        	=> iPROC_CLK150M,
				-- Inputs
				iVID_CE         => proc_vid_ce(i),          -- 13M5/74M/148M
				iVID_DATA       => proc_vid_data(i)(19 downto 0),
				iVID_ALPHA      => (others => '1'),			-- no use
				iVID_FVH        => proc_vid_fvh(i),
				iVID_PRES       => proc_vid_pres(i),
				iVID_STD        => proc_vid_std(i),
				iVID_STD_MATCH  => proc_std_match(i),
				-- Outputs
				oVID_CE         => procamp_rx_ce(i),       	-- 13M5/74M/148M
				oVID_DATA       => procamp_rx_data(i)(19 downto 0),      
				oVID_ALPHA      => procamp_rx_alpha(i),     
				oVID_FVH        => procamp_rx_fvh(i),
				oVID_PRES       => procamp_rx_pres(i),
				oVID_STD        => procamp_rx_std(i),
				oVID_STD_MATCH  => procamp_rx_match(i),
				oVID_YnC    	=> open,
				oVID_TRS    	=> open,
				oVID_PIC    	=> open,
				-- Controls
				iLUT_RAM_CLK	=> iREG_CLK,                -- pcie 250MHz
				iCP_CTRL    	=> iPROC_IN_CTRL_x16(i),
				oCK_STATUS  	=> oPROC_IN_STATUS_x16(i).chroma_key_status,
				-- Math RAMs Initialization
				iMATH_RAM_CLK	=> math_ram_clk,			-- just use a low speed clk
				iMATH_RAM_RST	=> math_init_rst,
				-- Debug
				oDEBUG      	=> open
			);     
            end generate color_key_gen;        

            color_key_pass: if (gPROC_IN_KEY_EN(i)='0') generate
                procamp_rx_ce(i)        <= proc_vid_ce(i);
                procamp_rx_data(i)      <= proc_vid_data(i);
                procamp_rx_alpha(i)     <= (others => '1');
                procamp_rx_fvh(i)       <= proc_vid_fvh(i);
                procamp_rx_pres(i)      <= proc_vid_pres(i);
                procamp_rx_std(i)       <= proc_vid_std(i);
                procamp_rx_match(i)     <= proc_std_match(i);
            end generate color_key_pass;
     
            oPROC_VID_CLK(i)    <= iPROC_CLK150M;
            oPROC_VID_CE(i)     <= procamp_rx_ce(i);
            oPROC_VID_DATA(i)   <= procamp_rx_data(i);
            oPROC_VID_ALPHA(i)  <= (conv_std_logic_vector(1,48-10)) & procamp_rx_alpha(i);
            oPROC_VID_FVH(i)    <= procamp_rx_fvh(i);
            oPROC_VID_PRES(i)   <= procamp_rx_pres(i);
            oPROC_VID_STD(i)    <= procamp_rx_std(i);
            oPROC_STD_MATCH(i)  <= procamp_rx_match(i);
            
            --oPROC_IN_STATUS_x16(i).sig_fvh      <= proc_vid_fvh(i);
            oPROC_IN_STATUS_x16(i).sig_fvh  <= vid_12g_sdi_fvh(i) when ((i=0 or i=4 or i=8 or i=12) and proc_vid_std(i)(8)='1') else proc_vid_fvh(i);  
            
            -- for feedback, use vid_rt_* signals  
            oPROC_IN_STATUS_x16(i).sig_pres     <= vid_rt_pres(i);
            oPROC_IN_STATUS_x16(i).sig_std      <= vid_rt_std(i);
            oPROC_IN_STATUS_x16(i).sig_std_match<= vid_rt_std_match(i); 
            oPROC_IN_STATUS_x16(i).informal_vanc<= vid_rt_status(i)(0);               
        end generate proc_vid_gen;
        
        -- Audio Processing
        proc_aud_gen: if (gPROC_IN_AUD_EN(i)='1') generate 
                        
            proc_in_aud_inst: entity work.proc_in_aud
            generic map(
                gAUD_DMX_EN         => gPROC_IN_AUD_DMX(i),
                gAUD_SRC_EN         => gPROC_IN_AUD_SRC(i)
                )
            port map(
                -- General                
                iSYS_RESET          => iSYS_RESET,
                iCLK_48KHz          => clk_48khz,
                -- Video Inputs
                iVID_CLK            => iPROC_CLK150M,
                iVID_CE             => vid_rt_ce(i),                        -- 27M/74M/148M
                iVID_DATA           => vid_rt_data(i)(19 downto 0),         -- 10b for SD; 20b for HD/3G; 80b for 4K
                iVID_PRES           => vid_rt_pres(i),
                iVID_STD            => vid_rt_std(i),
                
                iST2110_AUD_EN      => st2110_aud_rt_en(i),
                iST2110_AUD_VALID   => st2110_aud_rt_valid(i),
                iST2110_AUD_CHAN    => st2110_aud_rt_chan(i),
                iST2110_AUD_DATA    => st2110_aud_rt_data(i),
                iST2110_AUD_PRES    => st2110_aud_rt_pres(i),
                iST2110_AUD_ADJ     => st2110_aud_rt_adj(i),
                
                -- HDMI Rx Audio
                iHDMI13_AUD_VALID   => iHDMI13_AUD_VALID,
                iHDMI13_AUD_CHAN    => iHDMI13_AUD_CHAN,
                iHDMI13_AUD_DATA    => iHDMI13_AUD_DATA,
                iHDMI13_AUD_PRES    => iHDMI13_AUD_PRES,
                
                iHDMI20_AUD_VALID   => iHDMI20_AUD_VALID,
                iHDMI20_AUD_CHAN    => iHDMI20_AUD_CHAN,
                iHDMI20_AUD_DATA    => iHDMI20_AUD_DATA,
                iHDMI20_AUD_PRES    => iHDMI20_AUD_PRES,
                
                -- Discrete Audio  
                iAUD_LRCLK          => aud_i2s_lrclk,       --rx analog audio i2s lrclk;48k                
                iAES_RX_DATA        => dis_aud_aes_data_x16,
                iAES_RX_PRES        => dis_aud_aes_pres,
                iANA_RX_DATA        => dis_aud_ana_data_x16,
                -- SRC Bypass
                iAES_SRC_BYPASS     => iAES_SRC_BYPASS,
                iANA_SRC_BYPASS     => iANA_SRC_BYPASS,
                
                -- Audio TSG
                iAUD_TSG_MODE       => iPROC_IN_CTRL_x16(i).aud_tsg_mode,   -- "00": mute; "01": test counter; "10": 1KHz tone out
                --Audio Proc Control register
                iAUD_PROC_IN_CTRL   => iPROC_IN_CTRL_x16(i).aud_ctrl,
                
                -- 48KHz LR Clock
                oLRCLK_48KHZ        => aud_lrclk_48khz(i),
                -- Audio Bus & Status
                oPROC_AUD_VALID     => oPROC_AUD_VALID(i),
                oPROC_AUD_CHAN      => oPROC_AUD_CHAN(i),
                oPROC_AUD_DATA      => oPROC_AUD_DATA(i),
                oPROC_AUD_CUVZ      => oPROC_AUD_CUVZ(i),
                oPROC_AUD_PRES      => proc_aud_pres(i),
                oPROC_AUD_ADJ       => oPROC_AUD_ADJ(i)
            );
            oPROC_AUD_PRES(i)   <= proc_aud_pres(i);
            -- for FPGA logic, the b[7:0] is for left channel which means channel 1/3/5/7/9/11/13/15, and b[15:8] for channel 2/4/6/8/10/12/14/16.
            aud_pres_reg: for j in 0 to 7 generate
                -- audio presence (pair status)
                oPROC_IN_STATUS_x16(i).aud_status(2*j)  <= proc_aud_pres(i)(j) or proc_aud_pres(i)(j+8);
                -- audio non-pcm  (pair status)
                oPROC_IN_STATUS_x16(i).aud_status(2*j+1)<= '0'; 
            end generate aud_pres_reg;
            
            -- ST2110 audio multiplexing
           --  proc_source_sel(i): channel 16-27 are used for SFP video bus
            process(iPROC_CLK150M)
            begin
                if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                    if (proc_source_sel(i)(4)='1' and proc_source_sel(i)(3 downto 2)/="11") then
                        st2110_aud_rt_en(i)     <= iST2110_AUD_EN(conv_integer(proc_source_sel(i)(3 downto 0)));
                        st2110_aud_rt_valid(i)  <= iST2110_AUD_VALID(conv_integer(proc_source_sel(i)(3 downto 0)));
                        st2110_aud_rt_chan(i)   <= iST2110_AUD_CHAN(conv_integer(proc_source_sel(i)(3 downto 0)));
                        st2110_aud_rt_data(i)   <= iST2110_AUD_DATA(conv_integer(proc_source_sel(i)(3 downto 0)));
                        st2110_aud_rt_pres(i)   <= iST2110_AUD_PRES(conv_integer(proc_source_sel(i)(3 downto 0)));
                        st2110_aud_rt_adj(i)    <= iST2110_AUD_ADJ(conv_integer(proc_source_sel(i)(3 downto 0)));   -- only used for ST2110
                    else
                        st2110_aud_rt_en(i)     <= '0';
                    end if;
                end if;
            end process;
        end generate proc_aud_gen;
        
        -- Metadata Processing
        
    end generate proc_ch;
    end generate proc_grp;
    
    -----------------------------------------------------------
    -- Quad Link 2SI Multiplexing
    -----------------------------------------------------------
    quad_link_2si_grp1: if (gPROC_IN_CH_EN(0)='1' and gPROC_IN_4K_EN(0)='1') generate
        
        ql2si_bus_assign: for i in 0 to 3 generate
            ql2si_vid_ce1(i)    <= vid_rt_ce(i);
            ql2si_vid_data1(i)  <= vid_rt_data(i)(19 downto 0);
            ql2si_vid_pres1(i)  <= vid_rt_pres(i);
            ql2si_vid_std1(i)   <= vid_rt_std(i);
            ql2si_vid_std_match1(i) <= vid_rt_std_match(i);

            oPROC_IN_STATUS_x16(0).ql2si_link_pres(i)   <= ql2si_vid_pres1(i);
            -- link mapping detection for 2SI (ST352M byte 4 bit [7:6] for link assignment)
            oPROC_IN_STATUS_x16(0).ql2si_link_map_ok(i) <= '1' when (proc_vpld_data(i)(31 downto 30)=conv_std_logic_vector(i,2) and proc_vpld_pres(i)='1') else '0';
        end generate ql2si_bus_assign;
        
        quad_link_2si_multiplex_inst: entity work.quad_link_2si_multiplex
        port map(
            ------------------------------------------------------------
            -- Inputs
            ------------------------------------------------------------
            -- Mode
            iMODE_SQ0_SI1       => iPROC_IN_CTRL_x16(0).quad_link_sq0si1,   -- SQ mode (0) or 2SI mode (1)  
            -- Video
            iVID_CLK            => iPROC_CLK150M,       -- all the input channels should be drived by the same clock 
            iVID_CE             => ql2si_vid_ce1,             
            iVID_DATA           => ql2si_vid_data1,     -- Y & C
            iVID_PRES           => ql2si_vid_pres1,
            iVID_STD            => ql2si_vid_std1,
            iVID_STD_MATCH      => ql2si_vid_std_match1,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_UHD_LINK_FVH   => vid_12g_sdi_fvh(0),
            oUHD_CE             => ql2si_uhd_ce(0),
            oUHD_DATA           => ql2si_uhd_data(0),   -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            oUHD_FVH            => ql2si_uhd_fvh(0),
            oUHD_PRES           => ql2si_uhd_pres(0),
            oUHD_STD            => ql2si_uhd_std(0),
            ------------------------------------------------------------
            -- Timing Status
            ------------------------------------------------------------
            oPHASE_STATUS       => ql2si_phase_status(0)  -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced  
        );
        oPROC_IN_STATUS_x16(0).ql2si_phase_status   <= ql2si_phase_status(0);
    end generate quad_link_2si_grp1;

    quad_link_2si_grp2: if (gPROC_IN_CH_EN(4)='1' and gPROC_IN_4K_EN(4)='1') generate
        
        ql2si_bus_assign: for i in 0 to 3 generate
            ql2si_vid_ce2(i)    <= vid_rt_ce(i+4);
            ql2si_vid_data2(i)  <= vid_rt_data(i+4)(19 downto 0);
            ql2si_vid_pres2(i)  <= vid_rt_pres(i+4);
            ql2si_vid_std2(i)   <= vid_rt_std(i+4);
            ql2si_vid_std_match2(i) <= vid_rt_std_match(i+4);
            
            oPROC_IN_STATUS_x16(4).ql2si_link_pres(i)   <= ql2si_vid_pres2(i);
            -- link mapping detection for 2SI (ST352M byte 4 bit [7:6] for link assignment)
            oPROC_IN_STATUS_x16(4).ql2si_link_map_ok(i) <= '1' when (proc_vpld_data(i+4)(31 downto 30)=conv_std_logic_vector(i,2) and proc_vpld_pres(i+4)='1') else '0';
        end generate ql2si_bus_assign;
        
        quad_link_2si_multiplex_inst: entity work.quad_link_2si_multiplex
        port map(
            ------------------------------------------------------------
            -- Inputs
            ------------------------------------------------------------
            -- Mode
            iMODE_SQ0_SI1       => iPROC_IN_CTRL_x16(4).quad_link_sq0si1,   -- SQ mode (0) or 2SI mode (1)  
            -- Video
            iVID_CLK            => iPROC_CLK150M,       -- all the input channels should be drived by the same clock 
            iVID_CE             => ql2si_vid_ce2,             
            iVID_DATA           => ql2si_vid_data2,     -- Y & C
            iVID_PRES           => ql2si_vid_pres2,
            iVID_STD            => ql2si_vid_std2,
            iVID_STD_MATCH      => ql2si_vid_std_match2,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_UHD_LINK_FVH   => vid_12g_sdi_fvh(4),
            oUHD_CE             => ql2si_uhd_ce(4),
            oUHD_DATA           => ql2si_uhd_data(4),   -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            oUHD_FVH            => ql2si_uhd_fvh(4),
            oUHD_PRES           => ql2si_uhd_pres(4),
            oUHD_STD            => ql2si_uhd_std(4),
            ------------------------------------------------------------
            -- Timing Status
            ------------------------------------------------------------
            oPHASE_STATUS       => ql2si_phase_status(4)  -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced  
        );
        oPROC_IN_STATUS_x16(4).ql2si_phase_status   <= ql2si_phase_status(4);
    end generate quad_link_2si_grp2;

    quad_link_2si_grp3: if (gPROC_IN_CH_EN(8)='1' and gPROC_IN_4K_EN(8)='1') generate
        
        ql2si_bus_assign: for i in 0 to 3 generate
            ql2si_vid_ce3(i)    <= vid_rt_ce(i+8);
            ql2si_vid_data3(i)  <= vid_rt_data(i+8)(19 downto 0);
            ql2si_vid_pres3(i)  <= vid_rt_pres(i+8);
            ql2si_vid_std3(i)   <= vid_rt_std(i+8);
            ql2si_vid_std_match3(i) <= vid_rt_std_match(i+8);
            
            oPROC_IN_STATUS_x16(8).ql2si_link_pres(i)   <= ql2si_vid_pres3(i);
            -- link mapping detection for 2SI (ST352M byte 4 bit [7:6] for link assignment)
            oPROC_IN_STATUS_x16(8).ql2si_link_map_ok(i) <= '1' when (proc_vpld_data(i+8)(31 downto 30)=conv_std_logic_vector(i,2) and proc_vpld_pres(i+8)='1') else '0';
        end generate ql2si_bus_assign;
        
        quad_link_2si_multiplex_inst: entity work.quad_link_2si_multiplex
        port map(
            ------------------------------------------------------------
            -- Inputs
            ------------------------------------------------------------
            -- Mode
            iMODE_SQ0_SI1       => iPROC_IN_CTRL_x16(8).quad_link_sq0si1,   -- SQ mode (0) or 2SI mode (1)  
            -- Video
            iVID_CLK            => iPROC_CLK150M,       -- all the input channels should be drived by the same clock 
            iVID_CE             => ql2si_vid_ce3,             
            iVID_DATA           => ql2si_vid_data3,     -- Y & C
            iVID_PRES           => ql2si_vid_pres3,
            iVID_STD            => ql2si_vid_std3,
            iVID_STD_MATCH      => ql2si_vid_std_match3,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_UHD_LINK_FVH   => vid_12g_sdi_fvh(8),
            oUHD_CE             => ql2si_uhd_ce(8),
            oUHD_DATA           => ql2si_uhd_data(8),   -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            oUHD_FVH            => ql2si_uhd_fvh(8),
            oUHD_PRES           => ql2si_uhd_pres(8),
            oUHD_STD            => ql2si_uhd_std(8),
            ------------------------------------------------------------
            -- Timing Status
            ------------------------------------------------------------
            oPHASE_STATUS       => ql2si_phase_status(8)  -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced  
        );
        oPROC_IN_STATUS_x16(8).ql2si_phase_status   <= ql2si_phase_status(8);
    end generate quad_link_2si_grp3;
    
    
    quad_link_2si_grp4: if (gPROC_IN_CH_EN(12)='1' and gPROC_IN_4K_EN(12)='1') generate
        
        ql2si_bus_assign: for i in 0 to 3 generate
            ql2si_vid_ce4(i)    <= vid_rt_ce(i+12);
            ql2si_vid_data4(i)  <= vid_rt_data(i+12)(19 downto 0);
            ql2si_vid_pres4(i)  <= vid_rt_pres(i+12);
            ql2si_vid_std4(i)   <= vid_rt_std(i+12);
            ql2si_vid_std_match4(i) <= vid_rt_std_match(i+12);
            
            oPROC_IN_STATUS_x16(12).ql2si_link_pres(i)   <= ql2si_vid_pres4(i);
            -- link mapping detection for 2SI (ST352M byte 4 bit [7:6] for link assignment)
            oPROC_IN_STATUS_x16(12).ql2si_link_map_ok(i) <= '1' when (proc_vpld_data(i+12)(31 downto 30)=conv_std_logic_vector(i,2) and proc_vpld_pres(i+12)='1') else '0';
        end generate ql2si_bus_assign;
        
        quad_link_2si_multiplex_inst: entity work.quad_link_2si_multiplex
        port map(
            ------------------------------------------------------------
            -- Inputs
            ------------------------------------------------------------
            -- Mode
            iMODE_SQ0_SI1       => iPROC_IN_CTRL_x16(12).quad_link_sq0si1,   -- SQ mode (0) or 2SI mode (1)  
            -- Video
            iVID_CLK            => iPROC_CLK150M,       -- all the input channels should be drived by the same clock 
            iVID_CE             => ql2si_vid_ce4,             
            iVID_DATA           => ql2si_vid_data4,     -- Y & C
            iVID_PRES           => ql2si_vid_pres4,
            iVID_STD            => ql2si_vid_std4,
            iVID_STD_MATCH      => ql2si_vid_std_match4,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_UHD_LINK_FVH   => vid_12g_sdi_fvh(12),
            oUHD_CE             => ql2si_uhd_ce(12),
            oUHD_DATA           => ql2si_uhd_data(12),   -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            oUHD_FVH            => ql2si_uhd_fvh(12),
            oUHD_PRES           => ql2si_uhd_pres(12),
            oUHD_STD            => ql2si_uhd_std(12),
            ------------------------------------------------------------
            -- Timing Status
            ------------------------------------------------------------
            oPHASE_STATUS       => ql2si_phase_status(12)  -- 2b for each channel. "00" phase is fine; "01": phase is delayed; "10": phase is advanced  
        );
        oPROC_IN_STATUS_x16(12).ql2si_phase_status   <= ql2si_phase_status(12);
    end generate quad_link_2si_grp4;
    
    -----------------------------------------------------------
    -- UHD Quad Link Signals
    -----------------------------------------------------------
    -- the following buses are always quad link style for UHD format, including SQD and 2SI mode
    -- note: the following buses dont contain: entire 96b UHD signal as HDMI 20 input
    --                                         advanced processing like HDR converting which is implemented outside
    oUHD1_SQD_MODE  <= not iPROC_IN_CTRL_x16(0).quad_link_sq0si1;
    uhd_bus1: for i in 0 to 3 generate
        oUHD1_PRES(i)   <= vid_rt_pres(i);
        oUHD1_STD(i)    <= vid_rt_std(i);
        oUHD1_CE(i)     <= vid_rt_ce(i);
        oUHD1_DATA(i)   <= vid_rt_data(i)(19 downto 0);
    end generate uhd_bus1;

    oUHD2_SQD_MODE  <= not iPROC_IN_CTRL_x16(4).quad_link_sq0si1;
    uhd_bus2: for i in 0 to 3 generate
        oUHD2_PRES(i)   <= vid_rt_pres(i+4);
        oUHD2_STD(i)    <= vid_rt_std(i+4);
        oUHD2_CE(i)     <= vid_rt_ce(i+4);
        oUHD2_DATA(i)   <= vid_rt_data(i+4)(19 downto 0);
    end generate uhd_bus2;
    
    oUHD3_SQD_MODE  <= not iPROC_IN_CTRL_x16(8).quad_link_sq0si1;
    uhd_bus3: for i in 0 to 3 generate
        oUHD3_PRES(i)   <= vid_rt_pres(i+8);
        oUHD3_STD(i)    <= vid_rt_std(i+8);
        oUHD3_CE(i)     <= vid_rt_ce(i+8);
        oUHD3_DATA(i)   <= vid_rt_data(i+8)(19 downto 0);
    end generate uhd_bus3;
    
    oUHD4_SQD_MODE  <= not iPROC_IN_CTRL_x16(12).quad_link_sq0si1;
    uhd_bus4: for i in 0 to 3 generate
        oUHD4_PRES(i)   <= vid_rt_pres(i+12);
        oUHD4_STD(i)    <= vid_rt_std(i+12);
        oUHD4_CE(i)     <= vid_rt_ce(i+12);
        oUHD4_DATA(i)   <= vid_rt_data(i+12)(19 downto 0);
    end generate uhd_bus4;

    -----------------------------------------------------------
    -- Metadata Demux
    -----------------------------------------------------------
    meta_grp: for i in 0 to 13 generate
    meta_chan:  if (gPROC_IN_CH_EN(i)='1') generate    
        -- Customer ANC Data           
        proc_in_meta_inst: entity work.proc_in_meta 
        generic map (
            gSUPPORT_ATC        => '1',
            gSUPPORT_CUS_ANC    => gPROC_IN_META_EN(i)
        )
        port map(
            iVID_CLK    => iPROC_CLK150M,
            iVID_CLK_EN => vid_rt_ce(i),
            iVID_PRES   => vid_rt_pres(i),
            iVID_STD    => std_conv_4k_to_3g(vid_rt_std(i)),
            iVID_DATA   => vid_rt_data(i)(19 downto 0),
            oVID_DATA   => open,
            -- SMPTE 352M video payload
            oDSCR_PRES  => proc_vpld_pres(i),  -- presence
            oDSCR_DATA  => proc_vpld_data(i),   -- msb:lsb <-> byte 4:1
            -- SMPTE 12-2
            oATC_VALID  => oATC_VALID(i),
            oATC_PRES   => oATC_PRES(i),
            oATC_DATA   => oATC_DATA(i),
            -- Customer ANC
            iCUS_DID    => iPROC_IN_CTRL_x16(i).meta_dmx_ctrl.cust_anc_dmx_did,
            iCUS_SDID   => iPROC_IN_CTRL_x16(i).meta_dmx_ctrl.cust_anc_dmx_sdid,
            
            oCUS_PRES   => cus_anc_cs_pres(i),          -- packet presence (updated every frame/field)
            oCUS_CS_ERR => oCUS_ANC_CS_ERR(i),          -- packet checksum error (updated every frame/field)
            oCUS_DVAILD => oCUS_ANC_DVALID(i),          -- ANC data valid
            oCUS_DC_FLAG=> oCUS_ANC_DC_FLAG(i),         -- indicate the DC value (first data of the data stream)
            oCUS_DATA   => oCUS_ANC_DATA(i)             -- ANC data
        );        
        
        oCUS_ANC_PRES(i)    <= cus_anc_cs_pres(i);
        oPROC_IN_STATUS_x16(i).cust_anc_pres    <= cus_anc_cs_pres(i);        
        oCUS_ANC_CS_ERR(i) <= CUS_ANC_CS_ERR(i);        
        oCUS_ANC_DVALID(i) <= CUS_ANC_DVALID(i);          
        oCUS_ANC_DC_FLAG(i)<= CUS_ANC_DC_FLAG(i);        
        oCUS_ANC_DATA(i)   <= CUS_ANC_DATA(i);        
        
        
        -- Video Payload Info
--        sdi_color_info(i)   <= (proc_vpld_data(i)(21 downto 20) & proc_vpld_data(i)(13 downto 12)) when proc_vpld_pres(i)='1' else "1111";    -- default as unspeccified
        sdi_color_info(i)   <= (proc_vpld_data(i)(23) & proc_vpld_data(i)(20) & proc_vpld_data(i)(13 downto 12))  when proc_vpld_data(i)(7 downto 0) = "10000101" else
                               (proc_vpld_data(i)(21 downto 20) & proc_vpld_data(i)(13 downto 12))
                                when proc_vpld_pres(i)='1' else "1111";    -- default as unspeccified
        --                      Colorimetry: BT709/BT2020         Transfer Characteristics: SDR/HLG/PQ
        --                      Byte 3, bit 5 and bit 4           Byte 2, bit 5 and bit 4
        --  if hdsdi            Byte 3, bit 7 and bit 4
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (vid_rt_pres(i)='1') then
                    if (proc_source_sel(i)="01110") then  -- sourced from HDMI 2.0
                        proc_color_info(i)  <= iHDMI20_COLOR_INFO;
                    else
                        proc_color_info(i)  <= sdi_color_info(i);
                    end if;
                end if;
            end if;
        end process;
        oPROC_COLOR_INFO(i)                 <= proc_color_info(i);
        oPROC_IN_STATUS_x16(i).color_info   <= proc_color_info(i);        
        
    end generate meta_chan;
    end generate meta_grp;
                    
end rtl;
