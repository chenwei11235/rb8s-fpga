
--*******************************************************************************************************************
-- Description:
--      Video & Audio & Metadata Frame buffer (Output Side)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/26  ZK          Initial version
--  1.2     2018/01/03  ZK          Add function buff_hold_last
--  1.3     2018/01/10  ZK          Add err_flags in oBUFF_STATUS
--  1.4     2018/02/01  ZK          Assign the higher bits of oVID_DATA bus for 4K formats
--  1.5     2018/02/05  ZK          Support Quad Link SQ mode 
--  1.6     2018/03/01  ZK          Add ports for audio proc out bus and add module proc_out_strg2aud
--                                  Re-assign the err_flags to including debug info of video, audio and metadata
--  1.7     2018/03/20  ZK          Add feedback for vid_page_num
--  1.8     2018/03/27  ZK          Add parameter pVID_LINE_NUM for interleave buffer mode
--  1.9     2018/06/11  ZK          Add parameter pBUFF_SHARE_EN
--  1.10    2018/09/19  ZK          Add iFROCE_BLACK in proc_out_strg2vid
--  1.11    2019/02/26  ZK          Support passing VANC
--  1.12    2019/03/01  ZK          Support FS processing to freeze or black output when input video is lost
--  1.13    2019/03/06  ZK          Assign host_interrupt from vid_switch_wnd_fs when sharing input channel 
--  1.14    2019/03/08  ZK          Connect vid_page_frozen to status feedback
--  1.15    2019/03/12  ZK          Remove "follow external timing" mechanism in SQD mode
--  1.16    2019/04/15  ZK          Reset audio path by "buffer hold" flag to avoid garbage data when re-start playing
--  1.17    2019/06/03  ZK          Support video frame delay in proc_interrupt_fs
--  1.18    2019/08/07  ZK          Support dynamically enable/disable the VANC extension for ST2110 
--  1.19    2019/11/12  ligx        Support customer ANC metadata
--  1.20    2019/12/16  WYK         Add audio_mute_disable
--  1.21	2020/01/03	WYK			Change the generate about vid_page_frozen
--  1.22	2020/01/16	WYK			Add the signal audio_hold_pulse for seek
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.vam_proc_pkg.all;

entity vam_frame_buffer_out is
generic(
    g4K_SUPPORT         : std_logic:='0';
    g4K_ALPHA           : std_logic:='0';
    gRGB_SUPPORT        : std_logic:='0';
    gMETADATA_EN        : std_logic:='0';   -- '1' to enable metadata buffer (consums more DDR bandwidth and BRAM)
    gACTIVE_EXTEND      : std_logic:='0'    -- '1' to extend the active video area
);
port (
    -- General Reset
    iRESET              : in    std_logic;
    -- Control & Status
    iBUFF_CTRL          : in    tPROC_BUFF_CTRL;
    oBUFF_STATUS        : out   tPROC_BUFF_STATUS;
    -- Buffer Timing
    iSHARE_IN0_OUT1     : in    std_logic;                      -- shared channel direction
    iVID_PRES_EXT       : in    std_logic;                      -- external video presence
    iVID_END_EXT        : in    std_logic;                      -- external buffer timing
    iVID_PAGE_NUM_EXT   : in    std_logic_vector(3 downto 0);
    iBUFF_HOLD_FLAG_EXT : in    std_logic;
    iHOST_INTERRUPT_EXT : in    std_logic;
    iHOST_PAGE_NUM_EXT  : in    std_logic_vector(3 downto 0);
    oVID_END_INT        : out   std_logic;                      -- internal buffer timing to other buffer channels
    oVID_PAGE_NUM_INT   : out   std_logic_vector(3 downto 0);
    oBUFF_HOLD_FLAG_INT : out   std_logic;
    oHOST_INTERRUPT_INT : out   std_logic;
    oHOST_PAGE_NUM_INT  : out   std_logic_vector(3 downto 0);
    -- Video
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;                      -- 13M5/74M/148M
    iVID_FVH            : in    std_logic_vector(2 downto 0);
    iVID_STD            : in    std_logic_vector(8 downto 0);
    oVID_DATA           : out   std_logic_vector(95 downto 0);  -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
    oVID_ALPHA          : out   std_logic_vector(47 downto 0);  -- 10b for SD/HD/3G; 40b for 4K (48b for 12b accuracny in future)
    oVID_FVH            : out   std_logic_vector(2 downto 0);   -- output fvh, aligned with oVID_DATA
    -- Audio      
    iAUD_CLK            : in    std_logic;                      -- should be 49.152MHz
    oAUD_VALID          : out   std_logic;
    oAUD_CHAN           : out   std_logic_vector(3 downto 0);
    oAUD_DATA           : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ           : out   std_logic_vector(3 downto 0);
    -- Metadata (under iVID_CLK clock)
    oMETA_VALID         : out   std_logic;
    oMETA_DATA          : out   std_logic_vector(7 downto 0);
    oMETA_DCNT          : out   std_logic_vector(10 downto 0);      -- support max 2048 bytes
    -- DDR APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(27 downto 0);
    iAPP_RD_VALID_128b  : in    std_logic;
    iAPP_RD_DATA_128b   : in    std_logic_vector(127 downto 0);
    iAPP_RD_MCNT_128b   : in    std_logic_vector(1 downto 0)
);
end vam_frame_buffer_out;

architecture rtl of vam_frame_buffer_out is

    signal pSTRG_FORMAT         : std_logic_vector(3 downto 0);
    signal pSTRG_DEPTH          : std_logic_vector(1 downto 0);
    signal pBUFF_MAX_PAGE       : std_logic_vector(3 downto 0);
    signal pBUFF_SEQ_LENGTH     : std_logic_vector(3 downto 0);
    signal pBUFF_I_MODE         : std_logic_vector(1 downto 0);
    signal pBUFF_QUAD_SQ        : std_logic;
    signal pBUFF_SHARE_EN       : std_logic;
    signal pBUFF_START_ADDR     : std_logic_vector(27 downto 0);
    signal pBUFF_PAGE_SIZE      : std_logic_vector(23 downto 0);
    signal pVID_PAGE_SIZE       : std_logic_vector(23 downto 0);
    signal pVID_LINE_SIZE       : std_logic_vector(11 downto 0);
    signal pVID_LINE_NUM        : std_logic_vector(10 downto 0);
    signal pAUD_PAGE_EN         : std_logic;
    signal pAUD_PAGE_SIZE       : std_logic_vector(15 downto 0);
    signal pMETA_PAGE_EN        : std_logic;
    signal pMETA_PAGE_SIZE      : std_logic_vector(15 downto 0);
    signal pAUD_SMPL_NUM        : std_logic_vector(11 downto 0);
    signal buff_hold_en         : std_logic;
    signal buff_hold_page       : std_logic_vector(7 downto 0);
    signal audio_mute_disable   : std_logic;
    
    signal audio_hold_pulse         : std_logic;
    signal audio_hold_pulse_d1      : std_logic;
    signal audio_hold_pulse_d2      : std_logic;
    signal audio_hold_flag_delay    : std_logic;
    signal audio_hold_flag          : std_logic;
    signal audio_one_frame_en       : std_logic;
    
    signal fs_lov_mode          : std_logic_vector(1 downto 0);
    signal fs_vid_frm_delay     : std_logic_vector(3 downto 0);
    signal vanc_ext_en          : std_logic;
    
    signal sVID_FVH_EXT         : std_logic_vector(2 downto 0);
    signal frm_buf_rst          : std_logic;
    signal vid_std_4k           : std_logic;
    signal vid_std_i            : std_logic;
    
    signal buff_hold_flag_int   : std_logic;
    signal vid_end_int          : std_logic;
    signal vid_page_num_int     : std_logic_vector(3 downto 0);
    signal host_interrupt_int   : std_logic;
    signal host_page_num_int    : std_logic_vector(3 downto 0);
    signal vid_end_fs           : std_logic;
    signal vid_page_num_fs      : std_logic_vector(3 downto 0);
    signal vid_page_frozen_fs   : std_logic;
    signal vid_switch_wnd_fs    : std_logic;
    signal vid_end              : std_logic;
    signal vid_page_num         : std_logic_vector(3 downto 0);
    signal vid_page_frozen      : std_logic;
    signal host_interrupt       : std_logic;
    signal host_page_num        : std_logic_vector(3 downto 0);
    
    signal vid_force_black      : std_logic;
    signal vid_buff_ready       : std_logic;
    signal vid_buff_rst         : std_logic;
    signal aud_buff_ready       : std_logic;
    signal aud_buff_rst         : std_logic;
    signal meta_buff_ready      : std_logic;
    signal meta_buff_rst        : std_logic;
    signal vid_buff_dvalid      : std_logic;
    signal aud_buff_dvalid      : std_logic;
    signal meta_buff_dvalid     : std_logic;
    signal app_vam_rd_data      : std_logic_vector(127 downto 0);
    signal app_vam_rd_mcnt      : std_logic_vector(1 downto 0);
    signal rd_engine_debug_out  : std_logic_vector(31 downto 0);
    
    signal vid_out_data192b     : std_logic_vector(191 downto 0); 
    signal vid_out_fvh          : std_logic_vector(2 downto 0);
    signal err_flags_vid        : std_logic_vector(15 downto 0);
    
    signal err_flags_aud        : std_logic_vector(15 downto 0);
    
    -- debug
    signal vid_out_dataY        : std_logic_vector(9 downto 0);
    signal vid_out_dataC        : std_logic_vector(9 downto 0);
    signal vid_out_dataY0       : std_logic_vector(7 downto 0);
    signal vid_out_dataC0       : std_logic_vector(7 downto 0);
    signal vid_out_dataY1       : std_logic_vector(7 downto 0);
    signal vid_out_dataC1       : std_logic_vector(7 downto 0);
    signal vid_out_dataY2       : std_logic_vector(7 downto 0);
    signal vid_out_dataC2       : std_logic_vector(7 downto 0);
    signal vid_out_dataY3       : std_logic_vector(7 downto 0);
    signal vid_out_dataC3       : std_logic_vector(7 downto 0);
    signal vid_out_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_lncnt            : std_logic_vector(11 downto 0);
                        
--    attribute mark_debug        : string;
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of vid_end         : signal is "true";
--    attribute mark_debug of vid_out_dataY   : signal is "true";
--    attribute mark_debug of vid_out_dataC   : signal is "true";
--    attribute mark_debug of vid_out_dataY0  : signal is "true";
--    attribute mark_debug of vid_out_dataC0  : signal is "true";
--    attribute mark_debug of vid_out_dataY1  : signal is "true";
--    attribute mark_debug of vid_out_dataC1  : signal is "true";
--    attribute mark_debug of vid_out_dataY2  : signal is "true";
--    attribute mark_debug of vid_out_dataC2  : signal is "true";
--    attribute mark_debug of vid_out_dataY3  : signal is "true";
--    attribute mark_debug of vid_out_dataC3  : signal is "true";
--    attribute mark_debug of vid_out_fvh     : signal is "true";
--    attribute mark_debug of vid_lncnt       : signal is "true";
--    attribute mark_debug of vid_end             : signal is "true";
--    attribute mark_debug of vid_page_num        : signal is "true";
--    attribute mark_debug of host_interrupt      : signal is "true";
--    attribute mark_debug of host_page_num       : signal is "true";
        
begin

    pSTRG_FORMAT        <= iBUFF_CTRL.strg_format;      -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    pSTRG_DEPTH         <= iBUFF_CTRL.strg_depth;       -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    pBUFF_MAX_PAGE      <= iBUFF_CTRL.buff_max_page;    -- max page number (frame or field)
    pBUFF_SEQ_LENGTH    <= iBUFF_CTRL.buff_seq_length;  -- delay number for read side (host side), used as video delay and sequency length
    pBUFF_I_MODE        <= iBUFF_CTRL.buff_i_mode;      -- 00:Interleave, 01:Block, 10:Field
    pBUFF_QUAD_SQ       <= iBUFF_CTRL.buff_quad_sq;     -- '1' quad link SQ format
    pBUFF_SHARE_EN      <= iBUFF_CTRL.buff_share_en;    -- '1' used shared buffer following another channel
    pBUFF_START_ADDR    <= iBUFF_CTRL.buff_start_addr;
    pBUFF_PAGE_SIZE     <= iBUFF_CTRL.buff_page_size;
    pVID_PAGE_SIZE      <= iBUFF_CTRL.vid_page_size;
    pVID_LINE_SIZE      <= iBUFF_CTRL.vid_line_size;
    pVID_LINE_NUM       <= iBUFF_CTRL.vid_line_num;
    pAUD_PAGE_EN        <= iBUFF_CTRL.aud_page_en and ((not vid_page_frozen) or audio_one_frame_en);
    pAUD_PAGE_SIZE      <= iBUFF_CTRL.aud_page_size;
    pMETA_PAGE_EN       <= iBUFF_CTRL.meta_page_en;
    pMETA_PAGE_SIZE     <= iBUFF_CTRL.meta_page_size;
    pAUD_SMPL_NUM       <= iBUFF_CTRL.aud_smpl_num;
    buff_hold_en        <= iBUFF_CTRL.buff_debug_ctrl(31);
    audio_hold_pulse    <= iBUFF_CTRL.buff_debug_ctrl(9);
    audio_mute_disable  <= iBUFF_CTRL.buff_debug_ctrl(8);
    buff_hold_page      <= iBUFF_CTRL.buff_debug_ctrl(7 downto 0);
    fs_lov_mode         <= iBUFF_CTRL.fs_lov_mode;
    fs_vid_frm_delay    <= iBUFF_CTRL.fs_vid_frm_delay;
    vanc_ext_en         <= iBUFF_CTRL.vanc_ext_en;
    
    frm_buf_rst         <= iRESET or iBUFF_CTRL.buffer_rst;
    vid_std_4k          <= iVID_STD(8) and g4K_SUPPORT;
    vid_std_i           <= get_vid_std_i(iVID_STD);
 
  	process(iVID_CLK)
    begin
       if (iVID_CLK'event and iVID_CLK='1') then
           audio_hold_pulse_d1 <= audio_hold_pulse;
           audio_hold_pulse_d2 <= audio_hold_pulse_d1;
           if(iRESET='1')then
               audio_hold_flag_delay <= '0';
           elsif(audio_hold_pulse_d1='0' and audio_hold_pulse='1')then
               audio_hold_flag_delay <= '1';
           elsif(vid_end='1')then
               audio_hold_flag_delay <= '0';
           else        
               audio_hold_flag_delay <= audio_hold_flag_delay;
           end if;
       end if;
    end process;
    
    process(iVID_CLK)
    begin
       if (iVID_CLK'event and iVID_CLK='1') then    
           if(iRESET='1')then
               audio_hold_flag <= '0';
           elsif(vid_end='1')then    
               if(audio_hold_flag_delay = '1')then 
                   audio_hold_flag <= '1';
               else    
                   audio_hold_flag <= '0';
               end if;
           else
               audio_hold_flag <= audio_hold_flag;
           end if;
       end if;
    end process;    
    audio_one_frame_en <= audio_hold_flag;
 
    oBUFF_STATUS.host_interrupt     <= host_interrupt;
    oBUFF_STATUS.vid_page_frozen    <= vid_page_frozen and (not audio_one_frame_en);
    oBUFF_STATUS.err_flags(7 downto 0)  <= err_flags_vid(7 downto 0);
    oBUFF_STATUS.err_flags(15 downto 8) <= rd_engine_debug_out(11 downto 8) & err_flags_aud(3 downto 0);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (host_interrupt='1') then
                oBUFF_STATUS.host_page_num  <= host_page_num;    
                oBUFF_STATUS.vid_page_num   <= vid_page_num;
            end if;
        end if;
    end process;
    
    active_area_extended: if gACTIVE_EXTEND='1' generate
        active_area_extend_inst: entity work.active_area_extend
        port map(
            -- General control
            iEXT_EN         => vanc_ext_en, -- enable VANC extension
            iEXT_MODE       => '0',
            -- Video
            iVID_STD        => iVID_STD,
            iVID_CLK        => iVID_CLK,
            iVID_CE         => iVID_CE,
            iVID_DATA       => (others=>'0'),
            iVID_FVH        => iVID_FVH,
            -- Extend Output
            oVID_DATA       => open,
            oVID_FVH_EXT    => sVID_FVH_EXT
        );
    end generate active_area_extended;
    
    active_area_normal: if gACTIVE_EXTEND='0' generate
        sVID_FVH_EXT    <= iVID_FVH;
    end generate active_area_normal;
    
    proc_out_interrupt_inst:entity work.proc_interrupt
    generic map(
        gPROC_IN0_OUT1  => '1'
    )
    port map(
        -- Reset
        iRESET          => frm_buf_rst,                 -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Video Clock and Timing
        iVID_PRES       => '1',
        iVID_CLK        => iVID_CLK,
        iVID_FVH        => sVID_FVH_EXT,
        iVID_STD_I      => vid_std_i,                   -- '1' video is interlace standard
        -- Control
        iBUFF_MAX_PAGE  => pBUFF_MAX_PAGE,              -- max page number (frame or field)
        iBUFF_RD_DELAY  => pBUFF_SEQ_LENGTH,            -- delay number for read side (host side), used as video delay and sequency length
        iBUFF_I_MODE    => pBUFF_I_MODE,                -- 00:Interleave, 01:Block, 10:Field
        iBUFF_HOLD_EN   => buff_hold_en,                -- buffer freeze enable
        iBUFF_HOLD_PAGE => buff_hold_page,              -- buffer freeze page
        oBUFF_HOLD_FLAG => buff_hold_flag_int,          -- indicate buffer is hold, to mute output audio
        -- Outputs (to video storage machine)
        oVID_END        => vid_end_int,                 -- one clock active high
        oVID_PAGE_NUM   => vid_page_num_int,            -- the page number that the video storage machine should write into DDR    
        -- Outputs (to host)
        oHOST_INTERRUPT => host_interrupt_int,          -- active high (hold as long as HANC area)
        oHOST_PAGE_NUM  => host_page_num_int,           -- the page number that the host should read out from DDR
        -- Debugs
        oDEBUG          => open
    );
    
    proc_interrupt_fs_inst: entity work.proc_interrupt_fs
    port map(
        -- Reset
        iRESET          => frm_buf_rst,                     -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Source State
        iSRC_VID_PRES   => iVID_PRES_EXT,
        iSRC_VID_END    => iVID_END_EXT,
        iSRC_PAGE_NUM   => iVID_PAGE_NUM_EXT,
        -- Video Clock and Timing
        iVID_CLK        => iVID_CLK,
        iVID_FVH        => sVID_FVH_EXT,
        iVID_STD_I      => vid_std_i,                   -- '1' video is interlace standard
        -- Control
        iBUFF_MAX_PAGE  => pBUFF_MAX_PAGE,              -- max page number (frame or field)
        iBUFF_I_MODE    => pBUFF_I_MODE,                -- 00:Interleave, 01:Block, 10:Field
        iBUFF_HOLD_EN   => buff_hold_en,                -- buffer freeze enable
        iBUFF_HOLD_PAGE => buff_hold_page,              -- buffer freeze page
        iVID_FRM_DELAY  => fs_vid_frm_delay,            -- video delay value in frame
        -- Outputs (to video storage machine)
        oVID_END        => vid_end_fs,                  -- one clock active high
        oVID_PAGE_NUM   => vid_page_num_fs,             -- the page number that the video storage machine should write into DDR
        oVID_PAGE_FROZEN=> vid_page_frozen_fs,
        oVID_SWITCH_WND => vid_switch_wnd_fs,
        -- Debugs
        oDEBUG          => open
    );
    
    -- follow exteranl timing (buffer) for quad link SQ format
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (pBUFF_SHARE_EN='1' and iSHARE_IN0_OUT1='1') then
                vid_end         <= iVID_END_EXT;
                vid_page_num    <= iVID_PAGE_NUM_EXT;
                vid_page_frozen <= iBUFF_HOLD_FLAG_EXT;
                host_interrupt  <= iHOST_INTERRUPT_EXT;  -- not useful
                host_page_num   <= iHOST_PAGE_NUM_EXT;   -- not useful
            elsif (pBUFF_SHARE_EN='1' and iSHARE_IN0_OUT1='0') then
                vid_end         <= vid_end_fs;
                vid_page_num    <= vid_page_num_fs;
                vid_page_frozen <= vid_page_frozen_fs;
                host_interrupt  <= vid_switch_wnd_fs;   -- only used for clean switch mechanism in IPG project
                host_page_num   <= "0000";              -- not useful
            else
                vid_end         <= vid_end_int;
                vid_page_num    <= vid_page_num_int;
                vid_page_frozen <= buff_hold_flag_int;
                host_interrupt  <= host_interrupt_int;
                host_page_num   <= host_page_num_int;
            end if;
        end if;
    end process;
    oVID_END_INT        <= vid_end_int;
    oVID_PAGE_NUM_INT   <= vid_page_num_int;
    oBUFF_HOLD_FLAG_INT <= buff_hold_flag_int;
    oHOST_INTERRUPT_INT <= host_interrupt_int;
    oHOST_PAGE_NUM_INT  <= host_page_num_int;
            
    proc_out_rd_engine_inst: entity work.proc_out_rd_engine
    port map(
        -- Reset
        iRESET          => frm_buf_rst,                 -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Clock & Timing
        iVID_CLK        => iVID_CLK,
        iVID_END        => vid_end,                     -- active high
        iVID_PAGE_NUM   => vid_page_num,                -- the page number that the video storage machine should write into DDR
        -- Info
        iVID_STD_I      => vid_std_i,                   -- '1' video is interlace standard
        iAUD_SMPL_NUM   => pAUD_SMPL_NUM,               -- normal audio sample number per page
        iBUFF_I_MODE    => pBUFF_I_MODE,                -- 00:Interleave, 01:Block, 10:Field 
        iBUFF_QUAD_SQ   => pBUFF_QUAD_SQ,               -- '1' quad link SQ format
        iBUFF_START_ADDR=> pBUFF_START_ADDR,
        iBUFF_PAGE_SIZE => pBUFF_PAGE_SIZE,
        iVID_PAGE_SIZE  => pVID_PAGE_SIZE,
        iVID_LINE_SIZE  => pVID_LINE_SIZE,
        iVID_LINE_NUM   => pVID_LINE_NUM,
        iAUD_PAGE_SIZE  => pAUD_PAGE_SIZE,
        iMETA_PAGE_SIZE => pMETA_PAGE_SIZE,    
        -- Video
        iVID_BUFF_READY => vid_buff_ready,
        oVID_BUFF_RST   => vid_buff_rst,
        -- Audio
        iAUD_BUFF_EN    => pAUD_PAGE_EN,
        iAUD_BUFF_READY => aud_buff_ready,
        oAUD_BUFF_RST   => aud_buff_rst,
        -- Metadata
        iMETA_BUFF_EN   => pMETA_PAGE_EN,
        iMETA_BUFF_READY=> meta_buff_ready,
        oMETA_BUFF_RST  => meta_buff_rst,
        -- DDR APP Interface
        iAPP_CLK        => iAPP_CLK,
        oAPP_RD_REQ     => oAPP_RD_REQ,
        iAPP_RD_ACK     => iAPP_RD_ACK,
        oAPP_RD_ADDR    => oAPP_RD_ADDR,
        iAPP_RD_VALID   => iAPP_RD_VALID_128b,
        iAPP_RD_DATA    => iAPP_RD_DATA_128b, 
        iAPP_RD_MCNT    => iAPP_RD_MCNT_128b,
        -- Stripped Output
        oAPP_VID_DVALID => vid_buff_dvalid,
        oAPP_AUD_DVALID => aud_buff_dvalid,
        oAPP_META_DVALID=> meta_buff_dvalid,
        oAPP_RD_DATA    => app_vam_rd_data, 
        oAPP_RD_MCNT    => app_vam_rd_mcnt,     -- indicate the order of the 128b-data in a DDR burst    
        -- Debugs
        oDEBUG          => rd_engine_debug_out
    );
    
    ---------------------------------------------------------
    -- Video Path
    ---------------------------------------------------------
    vid_force_black     <= '1' when (iBUFF_CTRL.vid_force_black='1' or (fs_lov_mode="01" and vid_page_frozen='1')) else '0';    
    proc_out_strg2vid_inst:entity work.proc_out_strg2vid
    generic map(
        g4K_SUPPORT     => g4K_SUPPORT,
        g4K_ALPHA       => g4K_ALPHA,
        gRGB_SUPPORT    => gRGB_SUPPORT,
        gACTIVE_EXTEND  => gACTIVE_EXTEND   -- '1' to extend the active video area
    )
    port map(
        --- Reset
        iRESET          => frm_buf_rst,         -- this reset is necessary every time the buffer state is changed, including configurations and video status
        iFROCE_BLACK    => vid_force_black,
        iVANC_EXT       => vanc_ext_en,
        -- Interface Between Read Engine
        oVID_BUFF_READY => vid_buff_ready,      -- iVID_CLK domain
        iVID_BUFF_RST   => vid_buff_rst,        -- iVID_CLK domain
        iAPP_CLK        => iAPP_CLK,
        iAPP_VID_DVALID => vid_buff_dvalid,     -- iAPP_CLK domain
        iAPP_VID_DATA   => app_vam_rd_data,     -- iAPP_CLK domain
        iAPP_VID_MCNT   => app_vam_rd_mcnt,
        -- Video Clock & Timing
        iVID_CLK        => iVID_CLK,
        iVID_CLK_EN     => iVID_CE,
        iVID_FVH        => sVID_FVH_EXT,
        iVID_STD        => iVID_STD,
        iVID_LINE_SIZE  => pVID_LINE_SIZE,      -- video line size counted in byte
        iSTRG_FORMAT    => pSTRG_FORMAT,        -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
        iSTRG_DEPTH     => pSTRG_DEPTH,         -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
        oVID_DATA       => vid_out_data192b,
        oVID_FVH        => vid_out_fvh,
        -- Error Flags
        oERR_FLAGS      => err_flags_vid
    );
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH    <= vid_out_fvh;
                if (vid_std_4k='0') then
                    oVID_DATA(19 downto 0)  <= vid_out_data192b(39 downto 30) & vid_out_data192b(29 downto 20);
                    oVID_ALPHA(9 downto 0)  <= vid_out_data192b(9 downto 0);
                    
                else    -- for 4K, currently no RGB support
                    oVID_DATA   <= vid_out_data192b(191 downto 168) & vid_out_data192b(155 downto 132) & 
                                   vid_out_data192b(119 downto 96) & vid_out_data192b(83 downto 60);
                    oVID_ALPHA  <= vid_out_data192b(47 downto 0);
                end if; 
            end if;
        end if;
    end process;
    -- for SD/HD/3G
    vid_out_dataY   <= vid_out_data192b(39 downto 30);
    vid_out_dataC   <= vid_out_data192b(29 downto 20);
    -- for 4K
    vid_out_dataY0  <= vid_out_data192b(191 downto 184);
    vid_out_dataC0  <= vid_out_data192b(179 downto 172);
    vid_out_dataY1  <= vid_out_data192b(155 downto 148);
    vid_out_dataC1  <= vid_out_data192b(143 downto 136);
    vid_out_dataY2  <= vid_out_data192b(119 downto 112);
    vid_out_dataC2  <= vid_out_data192b(107 downto 100);
    vid_out_dataY3  <= vid_out_data192b(83 downto 76);
    vid_out_dataC3  <= vid_out_data192b(71 downto 64);
    -- vid_lncnt, for debug only
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_out_fvh_d1  <= vid_out_fvh;
                if (vid_out_fvh(1)='1' and vid_out_fvh_d1(1)='0') then       -- rising of v bit
                    vid_lncnt   <= conv_std_logic_vector(1,12);
                elsif (vid_out_fvh(0)='1' and vid_out_fvh_d1(0)='0') then    -- rising of h bit
                    vid_lncnt   <= vid_lncnt + '1';
                end if;
            end if;
        end if;
    end process;

    ---------------------------------------------------------
    -- Audio Path
    ---------------------------------------------------------  
    proc_out_strg2aud_inst: entity work.proc_out_strg2aud
    port map(
        --- Reset
        iRESET          => frm_buf_rst,                          -- this reset is necessary every time the buffer state is changed, including configurations and video status
        -- Interface Between Read Engine
        oAUD_BUFF_READY => aud_buff_ready,
        iAUD_BUFF_RST   => aud_buff_rst,   
        iAPP_CLK        => iAPP_CLK,
        iAPP_AUD_DVALID => aud_buff_dvalid,
        iAPP_AUD_DATA   => app_vam_rd_data,
        iAPP_AUD_MCNT   => app_vam_rd_mcnt,
        -- Audio Clock & Data        
        iAUD_CLK        => iAUD_CLK,                          -- should be 49.152MHz
        oAUD_VALID      => oAUD_VALID,
        oAUD_CHAN       => oAUD_CHAN,
        oAUD_DATA       => oAUD_DATA,
        oAUD_CUVZ       => oAUD_CUVZ,
        -- Error Flags
        oERR_FLAGS      => err_flags_aud
    );
    
    ---------------------------------------------------------
    -- Metadata Path
    ---------------------------------------------------------
    metadata_enable: if gMETADATA_EN='1' generate 
        proc_out_strg2meta_inst: entity work.proc_out_strg2meta
        port map(
            -- Interface Between Read Engine
            oMETA_BUFF_READY    => meta_buff_ready,     -- under iVID_CLK domain
            iMETA_BUFF_RST      => meta_buff_rst,       -- buffer reset asserted every video frame (vid_end), under iVID_CLK domain
            iAPP_CLK            => iAPP_CLK,
            iAPP_META_DVALID    => meta_buff_dvalid,
            iAPP_META_DATA      => app_vam_rd_data, 
            iAPP_META_MCNT      => app_vam_rd_mcnt,
            -- Metadata Outputs
            iVID_CLK            => iVID_CLK,
            oMETA_VALID         => oMETA_VALID,
            oMETA_DATA          => oMETA_DATA,
            oMETA_DCNT          => oMETA_DCNT           -- support max 2048 bytes
        );
    end generate metadata_enable;
    
    metadata_disable: if gMETADATA_EN='0' generate 
        meta_buff_ready <= '0';
        oMETA_VALID     <= '0';
    end generate metadata_disable;
     
end rtl;
