--*******************************************************************************************************************
-- Description:
-- 
--      Video & Audio & Metadata Proc Output Side
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/19  ZK          Initial version
--  1.2     2018/01/10  ZK          Add debug codes
--  1.3     2018/01/17  ZK          Update the debug codes after re-organizing the SD processing path
--  1.4     2018/01/19  ZK          Add port oVID_CLK_EN
--  1.5     2018/02/01  ZK          Add gPROC_OUT_4K_EN for module proc_out_vid
--  1.6     2018/02/05  ZK          Support Quad Link SQ mode
--  1.7     2018/02/11  ZK          Support Quad Link 2SI mode
--  1.8     2018/03/15  ZK          Update proc_out_vid ports for phase control   
--  1.9     2018/03/19  ligx        Add proc_out_aud module
--  1.10    2018/03/22  ZK          Add AES and I2S ports
--  1.11    2018/03/22  ZK          Add port iPROC_OUT_VID_CE
--  1.12    2018/04/12  ZK          Support 4K processing on Proc Chan 9 
--	1.13	2018/04/27	ligx		Add hdmi2.0 audio out port
--	1.14	2018/05/18	ligx		pass iHDMI20_PROC_OUT_SEL use 5 bits in proc_aud_out module
--  1.15    2018/06/06  ZK          Support channel 13-16 (connect signals vid_demul_*)
--  1.16    2018/07/05  ZK          Add sdi_tx_top module on Proc Out Channel for VOIP option
--  1.17    2018/07/17  ZK          Add connection for iVID_CLIP_EN in proc_out_vid
--                                  Add colorimetry bits for st352m payload  
--	1.18	2018/08/31	ligx		Add iAUD_TX_CONV_EN port
--  1.19    2018/10/03  ZK          Add ports for UHD Quad Link Buses
--  1.20    2018/12/05  ZK          Add st352m transfer characteristics bits
--  1.21    2019/01/08  ZK          Disable EDH insertion on Tx path
--  1.22    2019/03/08  ZK          Add generic parameter gPROC_OUT_AUD_MUTE
--  1.23    2019/03/12  ZK          Adopt similiar processing mechanism for both SQD and 2SI
--  1.24    2019/03/28  ZK          Add secondary output router(proc_out_router2_inst) for IPG project
--  1.25    2019/04/05  ZK          Add iPROC_OUT_VID_FROZEN
--  1.26    2019/05/18  ZK          Add module graphic_mixer and related logic
--  1.27    2019/05/22  ZK          Fix incorrect connections when gPROC_OUT_MIX_EN is disabled
--  1.28    2019/08/07  ZK          Support ST2110
--  1.29    2019/08/16  ZK          Add graphic_mode to smoothly turn on/off the mixer
--  1.30    2019/09/30  WYK         Display the blue picture when encryption check failed
--  1.31    2019/11/12  ligx        Support customer ANC metadata
--                                  Removed codes of encryption check failed play blue part,placed it into video_legalization module
--  1.32    2019/11/20  ligx        Add port oCOLOR_INFO
--  1.33    2020/05/18  ligx        Removed video payload follow buffer in IPG
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.vam_proc_pkg.all;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
        
entity vam_proc_out is
generic(
    -- Configurations of proc channels
    gPROC_OUT_CH_EN     : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_4K_EN     : std_logic_vector(15 downto 0):=x"0111";
    gPROC_OUT_VID_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_MIX_EN    : std_logic_vector(15 downto 0):=x"0000";   -- only bit 0/4/8 could be enabled
    gPROC_OUT_AUD_EN    : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_AUD_MUTE  : std_logic_vector(15 downto 0):=x"0000";
    gPROC_OUT_AUD_MUX   : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_META_EN   : std_logic_vector(15 downto 0):=x"FFFF";
    gPROC_OUT_INFO_EN   : std_logic_vector(15 downto 0):=x"0000";   -- insert VPLD/LN/CRC on the proc output
    -- Configurations of output channels
    gVID_OUT_EN         : std_logic_vector(31 downto 0):=x"FFFFFFFF";
    gVID_OUT_XFER_EN    : std_logic_vector(31 downto 0):=x"FFFFBFFF";
    gVID2_OUT_EN        : std_logic_vector(31 downto 0):=x"00000000";
    gVID2_OUT_XFER_EN   : std_logic_vector(31 downto 0):=x"00000000";
    -- Configuartion of embed audio 
    gAES_OUT_EN         : std_logic_vector(15 downto 0):=x"FFFF";
    gI2S_OUT_EN         : std_logic_vector(15 downto 0):=x"FFFF"
    );
port (
    ------------------------------------------------------------
    -- General
    ------------------------------------------------------------
    iSYS_RESET          : in    std_logic;
    iPROC_CLK150M       : in    std_logic;                      -- proc clock 150MHz or higher
    iPROC_VID_CE        : in    std_logic_vector(7 downto 0);   -- video clock enable for each standard running under iPROC_CLK150M
    iVID_PPS_IN         : in    std_logic_vector(1 downto 0);   -- b0 for integer rate; b1 for fractional rate 
    iCHECK_FAIL_FLAG    : in    std_logic;                      -- licensed
    
    ------------------------------------------------------------
    -- Controls & Status
    ------------------------------------------------------------
    iPROC_OUT_CTRL_x16   : in    tPROC_OUT_CTRL_x16;
    oPROC_OUT_STATUS_x16 : out   tPROC_OUT_STATUS_x16;
    ------------------------------------------------------------
    -- Interface between frame buffer
    ------------------------------------------------------------
    -- video
    oPROC_OUT_VID_CLK   : out   tD1_x16;
    oPROC_OUT_VID_CE    : out   tD1_x16;                -- 13M5/74M/148M
    oPROC_OUT_VID_FVH   : out   tD3_x16;
    oPROC_OUT_VID_STD   : out   tD9_x16;
    iPROC_OUT_VID_CE    : in    tD1_x16;                -- clock enable aligned with iPROC_OUT_VID_DATA
    iPROC_OUT_VID_DATA  : in    tD96_x16;               -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
    iPROC_OUT_VID_ALPHA : in    tD48_x16;               -- 10b for SD/HD/3G; 40b for 4K (48b for 12b accuracny in future)
    iPROC_OUT_VID_FVH   : in    tD3_x16;                -- output fvh, aligned with oVID_DATA
    iPROC_OUT_VID_FROZEN: in    tD1_x16;                -- indicate video frozen state by FS, to mute output audio
    -- audio   
    iAUD_CLK            : in    tD1_x16;
    iAUD_VALID          : in    tD1_x16;
    iAUD_CHAN           : in    tD4_x16;
    iAUD_DATA           : in    tD24_x16;
    iAUD_CUVZ           : in    tD4_x16;
     --Metadata Input from proc_buff
    iMETA_CLK           : in    tD1_x16;    
    iMETA_VALID         : in    tD1_x16;            
    iMETA_DATA          : in    tD8_x16;
    iMETA_DCNT          : in    tD11_x16; 
    ------------------------------------------------------------
    -- Video
    ------------------------------------------------------------
    -- major router outputs
    iVID_CLK            : in    tD1_x32;
    iVID_CLK_EN         : in    tD1_x32;                -- 27M/74M/148M
    oVID_CLK_EN         : out   tD1_x32;                -- bypass from iPROC_CLK_EN when clock xfer is disabled
    oVID_DATA           : out   tD96_x32;               -- 10b for SD; 20b for HD/3G; 80b for 4K
    oVID_FVH            : out   tD3_x32;
    oVID_STD            : out   tD9_x32;
    iVID_SRC_SEL        : in    tD5_x32;                -- source selection from proc channel to output video channel
    -- secondary router outputs (for IPG product)
    iVID2_CLK           : in    tD1_x32;
    iVID2_CLK_EN        : in    tD1_x32;                -- 27M/74M/148M
    oVID2_CLK_EN        : out   tD1_x32;                -- bypass from iPROC_CLK_EN when clock xfer is disabled
    oVID2_DATA          : out   tD96_x32;               -- 10b for SD; 20b for HD/3G; 80b for 4K
    oVID2_FVH           : out   tD3_x32;
    oVID2_STD           : out   tD9_x32;
    iVID2_SRC_SEL       : in    tD5_x32;                -- source selection from proc channel to output video channel
    
    -- HDMI2.0 Audio output
    oHDMI20_AUD_VALID   : out   std_logic;
    oHDMI20_AUD_CHAN    : out   std_logic_vector(3 downto 0);
    oHDMI20_AUD_DATA    : out   std_logic_vector(27 downto 0);
    
    ------------------------------------------------------------
    -- Discrete Audio
    ------------------------------------------------------------    
    -- AES audio output
    iAES_PROC_OUT_SEL   : in    tD4_x8;
    iAES_CHAN_SRC_SEL   : in    tD3_x8;
    oAES_OUT            : out   tD1_x8;
    -- I2S audio routing
    iI2S_PROC_OUT_SEL   : in    tD4_x8;
    iI2S_CHAN_SRC_SEL   : in    tD3_x8;
    -- Headphone audio routing
    iHP_PROC_OUT_SEL    : in    std_logic_vector(3 downto 0);
    iHP_PAIR_SRC_SEL    : in    std_logic_vector(2 downto 0);
    
    iAUD_TX_CONV_EN     : in    std_logic;
    oI2S_MCLK           : out   tD1_x16;  
    oI2S_BCLK           : out   tD1_x16;  
    oI2S_LRCLK          : out   tD1_x16;  
    oI2S_SDATA          : out   tD1_x16;
    
    -- st2110 audio
    iSFP1_TX_SRC        : in    tD5_x8;  
    oSFP1_TX_AUD_CLK    : out   tD1_x8;
    oSFP1_TX_AUD_VALID  : out   tD1_x8;
    oSFP1_TX_AUD_CHAN   : out   tD4_x8;
    oSFP1_TX_AUD_DATA   : out   tD24_x8;
    oSFP1_TX_AUD_CUVZ   : out   tD4_x8;
    
    iSFP2_TX_SRC        : in    tD5_x8;  
    oSFP2_TX_AUD_CLK    : out   tD1_x8;
    oSFP2_TX_AUD_VALID  : out   tD1_x8;
    oSFP2_TX_AUD_CHAN   : out   tD4_x8;
    oSFP2_TX_AUD_DATA   : out   tD24_x8;
    oSFP2_TX_AUD_CUVZ   : out   tD4_x8;   
    
    -- Color infomation
    oCOLOR_INFO         : out   tD4_x16;            -- b[3:2]:Colorimetry;  b[1:0]:Transfer Characteristics;
    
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
end vam_proc_out;

architecture rtl of vam_proc_out is
    
    -- Source of Output Router
    -- 1-16 : proc channel 1-16 (20b format, for SD/HD/3G only)
    -- 17-24: reserved for x-conversion channel (20b format, for SD/HD/3G only)
    -- 28   : UHD proc channel 1 (96b format)
    -- 29   : UHD proc channel 5 (96b format)
    -- 30   : UHD proc channel 9 (96b format)
    -- 31   : UHD proc channel 13(96b format)
    constant cRT_VID_IN_CH_EN   : std_logic_vector(31 downto 0):=(  (gPROC_OUT_4K_EN(12) and gPROC_OUT_CH_EN(12)) &
                                                                    (gPROC_OUT_4K_EN(8) and gPROC_OUT_CH_EN(8)) &
                                                                    (gPROC_OUT_4K_EN(4) and gPROC_OUT_CH_EN(4)) & 
                                                                    (gPROC_OUT_4K_EN(0) and gPROC_OUT_CH_EN(0)) & 
                                                                    x"000" & gPROC_OUT_CH_EN );
                                                                  
    signal vid_ce               : tD1_x16;
    signal vid_data             : tD96_x16;
    signal vid_fvh              : tD3_x16;
    signal vid_std              : tD9_x16; 
    
    signal vid_ce_pout          : tD1_x16;
    signal vid_data_pout        : tD96_x16;
    signal vid_fvh_pout         : tD3_x16;
    signal vid_follow_ext       : tD1_x16;
    signal vid_ce_ext           : tD1_x16;
    signal vid_fvh_ext          : tD3_x16;
    signal vid_ce_int           : tD1_x16;
    signal vid_fvh_int          : tD3_x16;
    
    signal graphic_mode         : tD1_x4;
    signal vid_mix_en           : tD1_x4;
    signal vid_mix_std          : tD9_x4;
    signal vid_mix_ce           : tD1_x4;
    signal vid_mix_fvh          : tD3_x4;
    signal vid_mix_bg           : tD20_x4;
    signal vid_mix_fill         : tD20_x4;
    signal vid_mix_key          : tD20_x4;
    signal vid_mix_fvh_out      : tD3_x4;
    signal vid_mix_data_out     : tD20_x4;
    signal vid_mix_fill_out     : tD20_x4;
    signal vid_mix_key_out      : tD20_x4;
    signal vid_mix_bg_out       : tD20_x4;
    
    signal ql2si_en_grp1        : std_logic;
    signal ql2si_vid_std_grp1   : std_logic_vector(8 downto 0);
    signal ql2si_vid_ce_grp1    : std_logic;
    signal ql2si_vid_fvh_grp1   : std_logic_vector(2 downto 0);
    signal ql2si_vid_data_grp1  : tD20_x4;
    signal ql2si_en_grp2        : std_logic;
    signal ql2si_vid_std_grp2   : std_logic_vector(8 downto 0);
    signal ql2si_vid_ce_grp2    : std_logic;
    signal ql2si_vid_fvh_grp2   : std_logic_vector(2 downto 0);
    signal ql2si_vid_data_grp2  : tD20_x4;
    signal ql2si_en_grp3        : std_logic;
    signal ql2si_vid_std_grp3   : std_logic_vector(8 downto 0);
    signal ql2si_vid_ce_grp3    : std_logic;
    signal ql2si_vid_fvh_grp3   : std_logic_vector(2 downto 0);
    signal ql2si_vid_data_grp3  : tD20_x4;
    
    signal ql2si_en_grp4        : std_logic;
    signal ql2si_vid_std_grp4   : std_logic_vector(8 downto 0);
    signal ql2si_vid_ce_grp4    : std_logic;
    signal ql2si_vid_fvh_grp4   : std_logic_vector(2 downto 0);
    signal ql2si_vid_data_grp4  : tD20_x4;
    
    signal vid_demul_ce         : tD1_x16;
    signal vid_demul_data       : tD96_x16;
    signal vid_demul_fvh        : tD3_x16;
    signal vid_demul_std        : tD9_x16;

    signal rt_vid_ce            : tD1_x32;
    signal rt_vid_data          : tD96_x32;
    signal rt_vid_fvh           : tD3_x32;
    signal rt_vid_std           : tD9_x32;
    
    signal emb_aud_en           : tD4_x16;
    signal emb_vid_clk          : tD1_x16;
    signal emb_vid_ce           : tD1_x16;
    signal emb_vid_data         : tD20_x16;
    signal emb_vid_fvh          : tD3_x16;
    signal emb_vid_std          : tD9_x16;
    
    signal emb_vid_ce_out       : tD1_x16;
    signal emb_vid_data_out     : tD20_x16;
    signal emb_vid_fvh_out      : tD3_x16;  
    
    signal meta_vid_ce_out      : tD1_x16;
    signal meta_vid_data_out    : tD20_x16; 
    signal meta_vid_fvh_out     : tD3_x16;
    
    signal sdi_vid_std          : tD9_x16;   
    signal sdi_vid_ce           : tD1_x16;
    signal sdi_info_din         : tD20_x16;
    signal sdi_info_dout        : tD20_x16;
    signal proc_out_vpld        : tD32_x16;
    signal proc_out_chan        : tD4_x16;
    signal proc_out_chan_ql     : tD4_x16;
    signal proc_out_ql_en       : tD1_x16;
    signal proc_out_ql2si       : tD1_x16;
    signal proc_out_trsf        : tD2_x16;
    signal proc_out_color       : tD2_x16;
    signal buf_out_color        : tD4_x16;
    signal buf_color_trsf       : tD2_x16;
    signal buf_color_clrmtry    : tD2_x16;
    signal buf_color_trsf_ql    : tD2_x16;
    signal buf_color_clrmtry_ql : tD2_x16;
    signal sdi_tx_vpld          : tD32_x16;
    signal sdi_out_ce           : tD1_x16;
    signal sdi_out_data         : tD96_x16;
    signal sdi_out_fvh          : tD3_x16;
                
    signal proc_out_vid_ce1     : std_logic;
    signal proc_out_vid_data1   : std_logic_vector(95 downto 0);
    signal proc_out_vid_dataY1  : std_logic_vector(9 downto 0);
    signal proc_out_vid_dataC1  : std_logic_vector(9 downto 0);
    signal proc_out_vid_fvh1    : std_logic_vector(2 downto 0);
    signal proc_out_data_err1   : std_logic_vector(4 downto 0);
    
    attribute mark_debug        : string;
--    attribute mark_debug of proc_out_vid_ce1    : signal is "true";
--    attribute mark_debug of proc_out_vid_dataY1 : signal is "true";
--    attribute mark_debug of proc_out_vid_dataC1 : signal is "true";
--    attribute mark_debug of proc_out_vid_fvh1   : signal is "true";
--    attribute mark_debug of proc_out_data_err1  : signal is "true";
    
begin
    
    -----------------------------------------------------------
    -- Video Processing
    -----------------------------------------------------------
    vid_proc_grp: for i in 0 to 15 generate
    vid_proc_ch: if (gPROC_OUT_CH_EN(i)='1' and gPROC_OUT_VID_EN(i)='1') generate
        
        proc_out_vid_inst: entity work.proc_out_vid
        generic map(
            gSUPPORT_4K         => gPROC_OUT_4K_EN(i)
            )
        port map(
            -- General
            iSYS_RESET          => iSYS_RESET,
            iPROC_CLK150M       => iPROC_CLK150M,           -- proc clock 150MHz or higher
            iPROC_VID_CE        => iPROC_VID_CE,            -- video clock enable for each standard running under iPROC_CLK150M 
            iVID_PPS_IN         => iVID_PPS_IN,             -- b0 for integer rate; b1 for fractional rate 
            -- Controls & Status
            iVID_STD            => iPROC_OUT_CTRL_x16(i).vid_std,
            iVID_PHASE_LINE     => iPROC_OUT_CTRL_x16(i).vid_phase_line,
            iVID_PHASE_PIXEL    => iPROC_OUT_CTRL_x16(i).vid_phase_pixel,
            iVID_CLIP_EN        => iPROC_OUT_CTRL_x16(i).vid_clip_en,
            iCHECK_FAIL_FLAG    => iCHECK_FAIL_FLAG,        -- licensed
            -- External Timing
            iVID_FOLLOW_EXT     => vid_follow_ext(i),       -- '1' to use external timing for this proc channel
            iVID_CE_EXT         => vid_ce_ext(i),           -- external timing
            iVID_FVH_EXT        => vid_fvh_ext(i),
            oVID_CE_INT         => vid_ce_int(i),           -- internal timing
            oVID_FVH_INT        => vid_fvh_int(i),
            -- Interface between frame buffer
            oPROC_OUT_VID_CLK   => oPROC_OUT_VID_CLK(i),
            oPROC_OUT_VID_CE    => oPROC_OUT_VID_CE(i),     -- 13M5/74M/148M
            oPROC_OUT_VID_FVH   => oPROC_OUT_VID_FVH(i),
            oPROC_OUT_VID_STD   => oPROC_OUT_VID_STD(i),
            iPROC_OUT_VID_CE    => iPROC_OUT_VID_CE(i),
            iPROC_OUT_VID_DATA  => iPROC_OUT_VID_DATA(i),
            iPROC_OUT_VID_ALPHA => iPROC_OUT_VID_ALPHA(i),
            iPROC_OUT_VID_FVH   => iPROC_OUT_VID_FVH(i),
            -- Video Output
            oVID_CE             => vid_ce_pout(i),               -- 27M/74M/148M
            oVID_DATA           => vid_data_pout(i),
            oVID_FVH            => vid_fvh_pout(i)
        );

    end generate vid_proc_ch;
    end generate vid_proc_grp;

    -----------------------------------------------------------
    -- Video Mixer
    -----------------------------------------------------------
    vid_mixer_grp: for i in 0 to 3 generate
        
        vid_mixer_grp_en: if gPROC_OUT_MIX_EN(4*i)='1' generate
        
            -- timing alignement for all signal bus inner a mixer group
            follow_timing_ctrl: for j in 0 to 3 generate
                vid_follow_ext(4*i+j)   <= iPROC_OUT_CTRL_x16(4*i).vid_mix_en;
                vid_ce_ext(4*i+j)       <= vid_ce_int(4*i);
                vid_fvh_ext(4*i+j)      <= vid_fvh_int(4*i);
            end generate follow_timing_ctrl;
            
            graphic_mode(i) <= iPROC_OUT_CTRL_x16(4*i).vid_graph_mode;
            vid_mix_en(i)   <= iPROC_OUT_CTRL_x16(4*i).vid_mix_en;
            vid_mix_std(i)  <= iPROC_OUT_CTRL_x16(4*i).vid_std;
            vid_mix_ce(i)   <= vid_ce_pout(4*i);
            vid_mix_fvh(i)  <= vid_fvh_pout(4*i);
            vid_mix_bg(i)   <= vid_data_pout(4*i+0)(19 downto 0);
            vid_mix_fill(i) <= vid_data_pout(4*i+1)(19 downto 0);
            vid_mix_key(i)  <= vid_data_pout(4*i+2)(19 downto 0);
            
            graphic_mixer_inst: entity work.graphic_mixer
            port map(
                iVID_STD            => vid_mix_std(i),
                iVID_CLK            => iPROC_CLK150M,
                iVID_CE             => vid_mix_ce(i),
                iVID_FVH_IN         => vid_mix_fvh(i),
                iVID_BG_IN          => vid_mix_bg(i),
                iVID_FILL_IN        => vid_mix_fill(i),
                iVID_KEY_IN         => vid_mix_key(i),
                oVID_FVH_OUT        => vid_mix_fvh_out(i),
                oVID_MIX_OUT        => vid_mix_data_out(i),
                oVID_BG_OUT         => vid_mix_bg_out(i),
                oVID_FILL_OUT       => vid_mix_fill_out(i),
                oVID_KEY_OUT        => vid_mix_key_out(i)
            );
            
            process(iPROC_CLK150M)
            begin
                if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                    if (graphic_mode(i)='1') then
                        -- output assignments: channel 1 - mixer out; channel 2 - fill out; channel 3 - key out; channel 4 - background out
                        for j in 0 to 3 loop
                            vid_ce(4*i+j)   <= vid_mix_ce(i);
                            vid_fvh(4*i+j)  <= vid_mix_fvh_out(i);
                        end loop;
                        if (vid_mix_en(i)='1') then
                            vid_data(4*i+0) <= conv_std_logic_vector(0,96-20) & vid_mix_data_out(i);
                        else
                            vid_data(4*i+0) <= conv_std_logic_vector(0,96-20) & vid_mix_bg_out(i);
                        end if;
                        vid_data(4*i+1)     <= conv_std_logic_vector(0,96-20) & vid_mix_fill_out(i);
                        vid_data(4*i+2)     <= conv_std_logic_vector(0,96-20) & vid_mix_key_out(i);
                        vid_data(4*i+3)     <= conv_std_logic_vector(0,96-20) & vid_mix_bg_out(i);
                    else
                        for j in 0 to 3 loop
                            vid_ce(4*i+j)   <= vid_ce_pout(4*i+j);
                            vid_fvh(4*i+j)  <= vid_fvh_pout(4*i+j);
                            vid_data(4*i+j) <= vid_data_pout(4*i+j);
                        end loop;
                    end if;
                end if;
            end process;
        end generate vid_mixer_grp_en;
        
        vid_mixer_grp_dis: if gPROC_OUT_MIX_EN(4*i)='0' generate
            signal_pass_out: for j in 0 to 3 generate
                vid_follow_ext(4*i+j)   <= '0';
                vid_ce(4*i+j)           <= vid_ce_pout(4*i+j);
                vid_fvh(4*i+j)          <= vid_fvh_pout(4*i+j);
                vid_data(4*i+j)         <= vid_data_pout(4*i+j);
            end generate signal_pass_out;
        end generate vid_mixer_grp_dis;
        
    end generate vid_mixer_grp;
    
    -----------------------------------------------------------
    -- Quad Link 2SI De-multiplexing
    -----------------------------------------------------------
    quad_link_2si_grp1: if (gPROC_OUT_CH_EN(0)='1' and gPROC_OUT_4K_EN(0)='1') generate 
        quad_link_2si_demultiplex_inst: entity work.quad_link_2si_demultiplex
        port map(
            iVID_CLK        => iPROC_CLK150M,                           -- all the input channels should be drived by the same clock 
            iMODE_SQ0_SI1   => iPROC_OUT_CTRL_x16(0).quad_link_sq0si1,  -- SQ mode (0) or 2SI mode (1) 
            ------------------------------------------------------------
            -- Input
            ------------------------------------------------------------
            iUHD_CE         => vid_ce(0),
            iUHD_DATA       => vid_data(0),  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            iUHD_FVH        => vid_fvh(0),
            iUHD_STD        => iPROC_OUT_CTRL_x16(0).vid_std,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_STD        => ql2si_vid_std_grp1,
            oVID_CE         => ql2si_vid_ce_grp1,
            oVID_FVH        => ql2si_vid_fvh_grp1,       
            oVID_DATA       => ql2si_vid_data_grp1,                        -- Y & C
            ------------------------------------------------------------
            -- Debug
            ------------------------------------------------------------
            oDEBUG_OUT      => open
        );
    end generate quad_link_2si_grp1;

    quad_link_2si_grp2: if (gPROC_OUT_CH_EN(4)='1' and gPROC_OUT_4K_EN(4)='1') generate 
        quad_link_2si_demultiplex_inst: entity work.quad_link_2si_demultiplex
        port map(
            iVID_CLK        => iPROC_CLK150M,                           -- all the input channels should be drived by the same clock
            iMODE_SQ0_SI1   => iPROC_OUT_CTRL_x16(4).quad_link_sq0si1,  -- SQ mode (0) or 2SI mode (1)  
            ------------------------------------------------------------
            -- Input
            ------------------------------------------------------------
            iUHD_CE         => vid_ce(4),
            iUHD_DATA       => vid_data(4),  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            iUHD_FVH        => vid_fvh(4),
            iUHD_STD        => iPROC_OUT_CTRL_x16(4).vid_std,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_STD        => ql2si_vid_std_grp2,
            oVID_CE         => ql2si_vid_ce_grp2,
            oVID_FVH        => ql2si_vid_fvh_grp2,       
            oVID_DATA       => ql2si_vid_data_grp2,                        -- Y & C
            ------------------------------------------------------------
            -- Debug
            ------------------------------------------------------------
            oDEBUG_OUT      => open
        );
    end generate quad_link_2si_grp2;

    quad_link_2si_grp3: if (gPROC_OUT_CH_EN(8)='1' and gPROC_OUT_4K_EN(8)='1') generate 
        quad_link_2si_demultiplex_inst: entity work.quad_link_2si_demultiplex
        port map(
            iVID_CLK        => iPROC_CLK150M,                           -- all the input channels should be drived by the same clock
            iMODE_SQ0_SI1   => iPROC_OUT_CTRL_x16(8).quad_link_sq0si1,  -- SQ mode (0) or 2SI mode (1) 
            ------------------------------------------------------------
            -- Input
            ------------------------------------------------------------
            iUHD_CE         => vid_ce(8),
            iUHD_DATA       => vid_data(8),  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            iUHD_FVH        => vid_fvh(8),
            iUHD_STD        => iPROC_OUT_CTRL_x16(8).vid_std,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_STD        => ql2si_vid_std_grp3,
            oVID_CE         => ql2si_vid_ce_grp3,
            oVID_FVH        => ql2si_vid_fvh_grp3,       
            oVID_DATA       => ql2si_vid_data_grp3,                        -- Y & C
            ------------------------------------------------------------
            -- Debug
            ------------------------------------------------------------
            oDEBUG_OUT      => open
        );
    end generate quad_link_2si_grp3;
    
    quad_link_2si_grp4: if (gPROC_OUT_CH_EN(12)='1' and gPROC_OUT_4K_EN(12)='1') generate 
        quad_link_2si_demultiplex_inst: entity work.quad_link_2si_demultiplex
        port map(
            iVID_CLK        => iPROC_CLK150M,                           -- all the input channels should be drived by the same clock
            iMODE_SQ0_SI1   => iPROC_OUT_CTRL_x16(12).quad_link_sq0si1,  -- SQ mode (0) or 2SI mode (1) 
            ------------------------------------------------------------
            -- Input
            ------------------------------------------------------------
            iUHD_CE         => vid_ce(12),
            iUHD_DATA       => vid_data(12),  -- Y0 & Cb0 & Y1 & Cr0 & Y2 & Cb2 & Y3 & Cr2
            iUHD_FVH        => vid_fvh(12),
            iUHD_STD        => iPROC_OUT_CTRL_x16(12).vid_std,
            ------------------------------------------------------------
            -- Outputs
            ------------------------------------------------------------
            oVID_STD        => ql2si_vid_std_grp4,
            oVID_CE         => ql2si_vid_ce_grp4,
            oVID_FVH        => ql2si_vid_fvh_grp4,       
            oVID_DATA       => ql2si_vid_data_grp4,                        -- Y & C
            ------------------------------------------------------------
            -- Debug
            ------------------------------------------------------------
            oDEBUG_OUT      => open
        );
    end generate quad_link_2si_grp4;
    
    ql2si_en_grp1   <= iPROC_OUT_CTRL_x16(0).quad_link_enable;  -- adopt identical method for SQD and 2SI
    ql2si_en_grp2   <= iPROC_OUT_CTRL_x16(4).quad_link_enable;  -- adopt identical method for SQD and 2SI
    ql2si_en_grp3   <= iPROC_OUT_CTRL_x16(8).quad_link_enable;  -- adopt identical method for SQD and 2SI
    ql2si_en_grp4   <= iPROC_OUT_CTRL_x16(12).quad_link_enable;  -- adopt identical method for SQD and 2SI
    vid_demul_multiplexing: for i in 0 to 3 generate
        -- channel 1-4
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (ql2si_en_grp1='0') then
                    vid_demul_ce(i)     <= vid_ce(i);
                    vid_demul_data(i)   <= vid_data(i);
                    vid_demul_fvh(i)    <= vid_fvh(i);
                    vid_demul_std(i)    <= iPROC_OUT_CTRL_x16(i).vid_std;
                else
                    vid_demul_ce(i)     <= ql2si_vid_ce_grp1;
                    vid_demul_data(i)   <= conv_std_logic_vector(0,96-20) & ql2si_vid_data_grp1(i);
                    vid_demul_fvh(i)    <= ql2si_vid_fvh_grp1;
                    vid_demul_std(i)    <= ql2si_vid_std_grp1;
                end if;
            end if;
        end process;
        -- channel 5-8
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (ql2si_en_grp2='0') then
                    vid_demul_ce(i+4)   <= vid_ce(i+4);
                    vid_demul_data(i+4) <= vid_data(i+4);
                    vid_demul_fvh(i+4)  <= vid_fvh(i+4);
                    vid_demul_std(i+4)  <= iPROC_OUT_CTRL_x16(i+4).vid_std;
                else
                    vid_demul_ce(i+4)   <= ql2si_vid_ce_grp2;
                    vid_demul_data(i+4) <= conv_std_logic_vector(0,96-20) & ql2si_vid_data_grp2(i);
                    vid_demul_fvh(i+4)  <= ql2si_vid_fvh_grp2;
                    vid_demul_std(i+4)  <= ql2si_vid_std_grp2;
                end if;
            end if;
        end process;
        -- channel 9-12
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (ql2si_en_grp3='0') then
                    vid_demul_ce(i+8)   <= vid_ce(i+8);
                    vid_demul_data(i+8) <= vid_data(i+8);
                    vid_demul_fvh(i+8)  <= vid_fvh(i+8);
                    vid_demul_std(i+8)  <= iPROC_OUT_CTRL_x16(i+8).vid_std;
                else
                    vid_demul_ce(i+8)   <= ql2si_vid_ce_grp3;
                    vid_demul_data(i+8) <= conv_std_logic_vector(0,96-20) & ql2si_vid_data_grp3(i);
                    vid_demul_fvh(i+8)  <= ql2si_vid_fvh_grp3;
                    vid_demul_std(i+8)  <= ql2si_vid_std_grp3;
                end if;
            end if;
        end process;
        -- channel 13-16
        process(iPROC_CLK150M)
        begin
            if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
                if (ql2si_en_grp4='0') then    
                    vid_demul_ce(i+12)      <= vid_ce(i+12);
                    vid_demul_data(i+12)    <= vid_data(i+12);
                    vid_demul_fvh(i+12)     <= vid_fvh(i+12);
                    vid_demul_std(i+12)     <= iPROC_OUT_CTRL_x16(i+12).vid_std;
                else
                    vid_demul_ce(i+12)   <= ql2si_vid_ce_grp4;
                    vid_demul_data(i+12) <= conv_std_logic_vector(0,96-20) & ql2si_vid_data_grp4(i);
                    vid_demul_fvh(i+12)  <= ql2si_vid_fvh_grp4;
                    vid_demul_std(i+12)  <= ql2si_vid_std_grp4;
                end if;                
            end if;
        end process;
    end generate;
    
    -----------------------------------------------------------
    -- Audio Embedding
    -----------------------------------------------------------   
    set_emb_vid:for i in 0 to 15 generate        
        emb_vid_clk(i)      <= iPROC_CLK150M;
        emb_vid_ce(i)       <= vid_demul_ce(i);
        emb_vid_data(i)     <= vid_demul_data(i)(19 downto 0);
        emb_vid_fvh(i)      <= vid_demul_fvh(i); 
        emb_vid_std(i)      <= vid_demul_std(i);
    end generate set_emb_vid;   
    
    proc_out_aud_inst : entity work.proc_out_aud
    generic map(
        gPROC_OUT_EN        => gPROC_OUT_CH_EN,
        gPROC_AUD_EN        => gPROC_OUT_AUD_EN,
        gAUD_MUTE_EN        => gPROC_OUT_AUD_MUTE,
        gAUD_EMB_EN         => gPROC_OUT_AUD_MUX,
        gAES_OUT_EN         => gAES_OUT_EN,
        gI2S_OUT_EN         => gI2S_OUT_EN
    )
    port map(
        -- Video Input
        iVID_CLK            => emb_vid_clk,
        iVID_CLK_EN         => emb_vid_ce,                -- 27M/74M/148M
        iVID_DATA           => emb_vid_data,               -- 10b for SD; 20b for HD/3G; 80b for 4K
        iVID_STD            => emb_vid_std,    
        --Audio clock
        iAUD_CLK            => iAUD_CLK,                --Audio Clock - Must be locked to video clock    
        --Audio Input from proc_buff         
        iAUD_VALID          => iAUD_VALID,                -- Audio Sample Valid
        iAUD_CHAN           => iAUD_CHAN,                -- Audio Channel 0 to F, AudCh(3)=LRclk
        iAUD_DATA           => iAUD_DATA,
        iAUD_CUVZ           => iAUD_CUVZ,
        -- Controls Register
        iPROC_OUT_CTRL_x16  => iPROC_OUT_CTRL_x16,
        iAUD_FORCE_MUTE     => iPROC_OUT_VID_FROZEN,
        iAES_PROC_OUT_SEL   => iAES_PROC_OUT_SEL,     
        iAES_CHAN_SRC_SEL   => iAES_CHAN_SRC_SEL,
        iI2S_PROC_OUT_SEL   => iI2S_PROC_OUT_SEL,
        iI2S_CHAN_SRC_SEL   => iI2S_CHAN_SRC_SEL, 
        
        -- hdmi audio routing follow video routing
        iHDMI13_PROC_OUT_SEL => iVID_SRC_SEL(13)(3 downto 0),  
        iHDMI20_PROC_OUT_SEL => iVID_SRC_SEL(14),
        
        iHP_PROC_OUT_SEL    => iHP_PROC_OUT_SEL,
        iHP_PAIR_SRC_SEL    => iHP_PAIR_SRC_SEL,
        -- Video Output with Embeded Audio 
        oVID_CE             => emb_vid_ce_out,                      -- 27M/74M/148M
        oVID_FVH            => emb_vid_fvh_out,
        oVID_DATA           => emb_vid_data_out,
        
        -- HDMI2.0 audio output
        oHDMI20_AUD_VALID   => oHDMI20_AUD_VALID,
        oHDMI20_AUD_CHAN    => oHDMI20_AUD_CHAN,
        oHDMI20_AUD_DATA    => oHDMI20_AUD_DATA,
        
        -- AES audio output
        oAES_OUT            => oAES_OUT,
        -- I2S audio output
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
        oSFP2_TX_AUD_CUVZ   => oSFP2_TX_AUD_CUVZ
    );
    -----------------------------------------------------------
    -- Metadata Embedding
    -----------------------------------------------------------
    proc_out_meta_inst:entity work.proc_out_meta
    generic map(
        gPROC_OUT_EN        => gPROC_OUT_CH_EN,
        gPROC_META_EN       => gPROC_OUT_META_EN
    )
    port map(
        -- Video Input
        iVID_CLK            => emb_vid_clk,        -- video clock
        iVID_CE             => emb_vid_ce_out,        -- 27M/74M/148M
        iVID_FVH            => emb_vid_fvh_out,        -- video FHV signal
        iVID_DATA           => emb_vid_data_out,       -- 10b for SD; 20b for HD/3G;
        iVID_STD            => emb_vid_std,   
        --Metadata Input from proc_buff
        iMETA_CLK           => iMETA_CLK,         
        iMETA_VALID         => iMETA_VALID,           
        iMETA_DATA          => iMETA_DATA,
        iMETA_DCNT          => iMETA_DCNT,
        -- Controls
        iPROC_OUT_CTRL_x16  => iPROC_OUT_CTRL_x16,
        -- Color infomation
        oCOLOR_INFO         => buf_out_color,
        -- Video Output with Embeded Metadata 
        oVID_CE             => meta_vid_ce_out,     -- 27M/74M/148M
        oVID_FVH            => meta_vid_fvh_out,    -- video FHV signal
        oVID_DATA           => meta_vid_data_out    -- 10b for SD; 20b for HD/3G;
    );    
    oCOLOR_INFO <= buf_out_color;
    
    -----------------------------------------------------------
    -- SDI Info Insertion
    -----------------------------------------------------------
    -- when SFP is enabled (VOIP option), the info of VPLD/LN/CRC are inserted at Proc Out path
    sdi_info_ins_grp: for i in 0 to 15 generate
    sdi_info_ins_ch: if (gPROC_OUT_CH_EN(i)='1' and gPROC_OUT_INFO_EN(i)='1') generate        
        
        sdi_vid_std(i)      <= emb_vid_std(i);
        sdi_vid_ce(i)       <= meta_vid_ce_out(i);
        sdi_info_din(i)     <= meta_vid_data_out(i);
    
        -- quad link flag
        proc_out_chan(i)    <= conv_std_logic_vector(i,4);
        proc_out_chan_ql(i) <= proc_out_chan(i)(3 downto 2) & "00";    -- the quad link format is determined by the settings of proc out channel 1/5/9
        proc_out_ql_en(i)   <= iPROC_OUT_CTRL_x16(conv_integer(proc_out_chan_ql(i))).quad_link_enable;
        proc_out_ql2si(i)   <= proc_out_ql_en(i) and iPROC_OUT_CTRL_x16(conv_integer(proc_out_chan_ql(i))).quad_link_sq0si1;
        -- st352m video paylaod (refer to SMPTE 425-5)
        buf_color_clrmtry(i)    <= buf_out_color(i)(3 downto 2);
        buf_color_trsf(i)       <= buf_out_color(i)(1 downto 0);
        buf_color_clrmtry_ql(i) <= buf_out_color(conv_integer(proc_out_chan_ql(i)))(3 downto 2);
        buf_color_trsf_ql(i)    <= buf_out_color(conv_integer(proc_out_chan_ql(i)))(1 downto 0);
        
        proc_out_trsf(i)    <= --buf_color_trsf_ql(i) when proc_out_ql_en(i)='1' else  --not unsepecified
                               --buf_color_trsf(i)    when proc_out_ql_en(i)='0' else  --not unsepecified 
                               iPROC_OUT_CTRL_x16(conv_integer(proc_out_chan_ql(i))).st352m_trsf_chrctr when proc_out_ql_en(i)='1' else 
                               iPROC_OUT_CTRL_x16(i).st352m_trsf_chrctr;
        proc_out_color(i)   <= --buf_color_clrmtry_ql(i) when proc_out_ql_en(i)='1' else
                               --buf_color_clrmtry(i)    when proc_out_ql_en(i)='0' else
                               iPROC_OUT_CTRL_x16(conv_integer(proc_out_chan_ql(i))).st352m_colorimetry when proc_out_ql_en(i)='1' else 
                               iPROC_OUT_CTRL_x16(i).st352m_colorimetry;
                
        proc_out_vpld(i)    <= vidStd_smpte352m_vpld(sdi_vid_std(i))(31 downto 24) &    -- Byte 1
                               vidStd_smpte352m_vpld(sdi_vid_std(i))(23 downto 22) & proc_out_trsf(i) & vidStd_smpte352m_vpld(sdi_vid_std(i))(19 downto 16) &   -- Byte 2, bit 5 and bit 4 for Transfer Characteristics  
                               vidStd_smpte352m_vpld(sdi_vid_std(i))(15 downto 14) & proc_out_color(i) & vidStd_smpte352m_vpld(sdi_vid_std(i))(11 downto 8) &   -- Byte 3, bit 5 and bit 4 for Colorimetry
                               vidStd_smpte352m_vpld(sdi_vid_std(i))(7 downto 0);       -- Byte 4                  
        sdi_tx_vpld(i)      <= (x"97" & proc_out_vpld(i)(23 downto 8) & proc_out_chan(i)(1 downto 0) & proc_out_vpld(i)(5 downto 0)) when proc_out_ql2si(i)='1' else proc_out_vpld(i); 
        
        sdi_tx_info: entity work.sdi_tx_top
        generic map(
            gEDH_EN     => '0',
            gVPLD       => '1',
            gLINE_NUM   => '1',
            gCRC        => '1',
            gSDI_PHY    => '0'
        )
        port map(
            -- Video Interface
            iVID_STD    => std_conv_4k_to_3g(sdi_vid_std(i)),
            iVID_VPLD   => sdi_tx_vpld(i),      -- msb:lsb => byte 1:4
            iVID_CLK    => iPROC_CLK150M,
            iVID_CLK_EN => sdi_vid_ce(i),       -- 148M/74M/27M
            iVID_DATA   => sdi_info_din(i),     -- high 10b for SD
            oVID_CLK_EN => sdi_out_ce(i),
            oVID_DATA   => sdi_info_dout(i)
        );
        
        sdi_tx_fvh: entity work.video_info
        generic map(
            gSD_BUS_20b => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
            )
        port map(
            iSTD_4K     => '0',
            iSTD_SD     => vidStd_is_rate_SD(sdi_vid_std(i)),
            iCLK        => iPROC_CLK150M,
            iCLK_EN     => sdi_out_ce(i),         -- 27M(13.5MHz)/74M/148M
            iVID_IN     => conv_std_logic_vector(0,96-20) & sdi_info_dout(i),
            iALPHA_IN   => (others=>'0'),
            oVID_OUT    => sdi_out_data(i),
            oALPHA_OUT  => open,
            oVID_YnC    => open,
            oVID_TRS    => open,
            oVID_FVH    => sdi_out_fvh(i)
        );
        
    end generate sdi_info_ins_ch;
    end generate sdi_info_ins_grp;
                
    -----------------------------------------------------------
    -- Video Multiplex and Clock Domain Transfer
    -----------------------------------------------------------
    -- Source of Output Router
    -- 1-16 : proc channel 1-16 (20b format, for SD/HD/3G only)
    -- 17-24: reserved for x-conversion channel (20b format, for SD/HD/3G only)
    -- 28   : UHD proc channel 1 (96b format)
    -- 29   : UHD proc channel 5 (96b format)
    -- 30   : UHD proc channel 9 (96b format)
    -- 31   : UHD proc channel 12 (96b format)
    rt_source_1to16: for i in 0 to 15 generate
        rt_vid_ce(i)                <= meta_vid_ce_out(i)   when gPROC_OUT_INFO_EN(i)='0' else sdi_out_ce(i);
        rt_vid_data(i)(19 downto 0) <= meta_vid_data_out(i) when gPROC_OUT_INFO_EN(i)='0' else sdi_out_data(i)(19 downto 0);
        rt_vid_fvh(i)               <= meta_vid_fvh_out(i)  when gPROC_OUT_INFO_EN(i)='0' else sdi_out_fvh(i);                
        rt_vid_std(i)               <= emb_vid_std(i)       when gPROC_OUT_INFO_EN(i)='0' else sdi_vid_std(i);       
    end generate rt_source_1to16; 
    
    rt_vid_ce(28)   <= vid_ce(0);
    rt_vid_data(28) <= vid_data(0);
    rt_vid_fvh(28)  <= vid_fvh(0);
    rt_vid_std(28)  <= iPROC_OUT_CTRL_x16(0).vid_std;
    rt_vid_ce(29)   <= vid_ce(4);
    rt_vid_data(29) <= vid_data(4);
    rt_vid_fvh(29)  <= vid_fvh(4);
    rt_vid_std(29)  <= iPROC_OUT_CTRL_x16(4).vid_std;   
    rt_vid_ce(30)   <= vid_ce(8);
    rt_vid_data(30) <= vid_data(8);
    rt_vid_fvh(30)  <= vid_fvh(8);
    rt_vid_std(30)  <= iPROC_OUT_CTRL_x16(8).vid_std;   
    rt_vid_ce(31)   <= vid_ce(12);
    rt_vid_data(31) <= vid_data(12);
    rt_vid_fvh(31)  <= vid_fvh(12);
    rt_vid_std(31)  <= iPROC_OUT_CTRL_x16(12).vid_std;   
                     
    proc_out_router_inst: entity work.proc_out_router
    generic map(
        gVID_IN_CH_EN       => cRT_VID_IN_CH_EN,
        gVID_OUT_CH_EN      => gVID_OUT_EN,
        gVID_OUT_XFER_EN    => gVID_OUT_XFER_EN
        )
    port map(
        -- Proc Input
        iCLK150M            => iPROC_CLK150M,
        iPROC_CLK_EN        => rt_vid_ce,
        iPROC_DATA          => rt_vid_data,
        iPROC_FVH           => rt_vid_fvh,
        iPROC_STD           => rt_vid_std,
        -- Video Outputs
        iVID_SRC            => iVID_SRC_SEL,    -- source selection
        iVID_CLK            => iVID_CLK,
        iVID_CLK_EN         => iVID_CLK_EN,
        oVID_CLK_EN         => oVID_CLK_EN,     -- bypass from iPROC_CLK_EN when clock xfer is disabled
        oVID_DATA           => oVID_DATA,
        oVID_FVH            => oVID_FVH,
        oVID_STD            => oVID_STD
    );
    
    proc_out_router2_inst: entity work.proc_out_router
    generic map(
        gVID_IN_CH_EN       => cRT_VID_IN_CH_EN,
        gVID_OUT_CH_EN      => gVID2_OUT_EN,
        gVID_OUT_XFER_EN    => gVID2_OUT_XFER_EN
        )
    port map(
        -- Proc Input
        iCLK150M            => iPROC_CLK150M,
        iPROC_CLK_EN        => rt_vid_ce,
        iPROC_DATA          => rt_vid_data,
        iPROC_FVH           => rt_vid_fvh,
        iPROC_STD           => rt_vid_std,
        -- Video Outputs
        iVID_SRC            => iVID2_SRC_SEL,    -- source selection
        iVID_CLK            => iVID2_CLK,
        iVID_CLK_EN         => iVID2_CLK_EN,
        oVID_CLK_EN         => oVID2_CLK_EN,     -- bypass from iPROC_CLK_EN when clock xfer is disabled
        oVID_DATA           => oVID2_DATA,
        oVID_FVH            => oVID2_FVH,
        oVID_STD            => oVID2_STD
    );
    
    -----------------------------------------------------------
    -- UHD Quad Link Signals
    -----------------------------------------------------------
    -- the following buses are always quad link style for UHD format, including SQD and 2SI mode
    oUHD1_SQD_MODE  <= not iPROC_OUT_CTRL_x16(0).quad_link_sq0si1;
    uhd_bus1: for i in 0 to 3 generate
        oUHD1_PRES(i)   <= '1';
        oUHD1_STD(i)    <= rt_vid_std(i);
        oUHD1_CE(i)     <= rt_vid_ce(i);
        oUHD1_DATA(i)   <= rt_vid_data(i)(19 downto 0);
    end generate uhd_bus1;

    oUHD2_SQD_MODE  <= not iPROC_OUT_CTRL_x16(4).quad_link_sq0si1;
    uhd_bus2: for i in 0 to 3 generate
        oUHD2_PRES(i)   <= '1';
        oUHD2_STD(i)    <= rt_vid_std(i+4);
        oUHD2_CE(i)     <= rt_vid_ce(i+4);
        oUHD2_DATA(i)   <= rt_vid_data(i+4)(19 downto 0);
    end generate uhd_bus2;
    
    oUHD3_SQD_MODE  <= not iPROC_OUT_CTRL_x16(8).quad_link_sq0si1;
    uhd_bus3: for i in 0 to 3 generate
        oUHD3_PRES(i)   <= '1';
        oUHD3_STD(i)    <= rt_vid_std(i+8);
        oUHD3_CE(i)     <= rt_vid_ce(i+8);
        oUHD3_DATA(i)   <= rt_vid_data(i+8)(19 downto 0);
    end generate uhd_bus3;
    
    oUHD4_SQD_MODE  <= not iPROC_OUT_CTRL_x16(12).quad_link_sq0si1;
    uhd_bus4: for i in 0 to 3 generate
        oUHD4_PRES(i)   <= '1';
        oUHD4_STD(i)    <= rt_vid_std(i+12);
        oUHD4_CE(i)     <= rt_vid_ce(i+12);
        oUHD4_DATA(i)   <= rt_vid_data(i+12)(19 downto 0);
    end generate uhd_bus4;
    
    -----------------------------------------------------------
    -- debug
    -----------------------------------------------------------
    sd_10b_to_20b_conv:entity work.sd_10to20b_fvh
    port map(
        iCONV_EN    => vid_std(1)(5),
        iCLK_VID    => iPROC_CLK150M,
        iCLK_EN     => vid_ce(1),
        iVID_DATA   => vid_data(1),
        iVID_FVH    => vid_fvh(1),
        oVID_DEN    => proc_out_vid_ce1,
        oVID_DATA   => proc_out_vid_data1,
        oVID_FVH    => proc_out_vid_fvh1
    );
    proc_out_vid_dataY1 <= proc_out_vid_data1(19 downto 10);
    proc_out_vid_dataC1 <= proc_out_vid_data1(9 downto 0);
    
    tsg_tstcnt_check_inst:entity work.tsg_tstcnt_check
    port map (
        iVID_CLK    => iPROC_CLK150M,
        iVID_CLK_EN => proc_out_vid_ce1,            -- 13M5/74M/148M
        iVID_DATA   => (proc_out_vid_dataY1 & proc_out_vid_dataC1),    -- b[19:10] for Y, b[9:0] for C
        iVID_ALPHA  => proc_out_vid_dataY1,         -- alpha
        iVID_FVH    => proc_out_vid_fvh1,           -- low of H for horizontal active area 
        iERR_CLR    => '0',                         -- active high to clear the error status
        oDATA_ERR   => open,
        oDATA_ERR_s => proc_out_data_err1
    );
                                 
end rtl;
