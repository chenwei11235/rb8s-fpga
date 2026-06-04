
--*******************************************************************************************************************
-- Description:
--      Video & Audio & Metadata Frame buffer (Input Side)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/26  ZK          Initial version 
--  1.2     2018/01/03  ZK          Add function buff_hold_last
--  1.3     2018/01/09  ZK          Add err_flags in oBUFF_STATUS
--  1.4     2018/01/25  ZK          Add module video_storage_mapping_4k
--  1.5     2018/02/05  ZK          Support Quad Link SQ mode
--  1.6     2018/02/22  ZK          Add module audio_storage_mapping and ports for audio bus
--  1.7     2018/03/20  ZK          Make vid_end always follow vid_end_int
--                                  Add feedback for vid_page_num
--  1.8     2018/03/27  ZK          Fix frame nonaligned problem for SQ mode
--  1.9     2018/11/08  ZK          Add port iBUFF_SQD2HD
--  1.10    2018/12/13  ZK          Add parameter gALPHA_SUPPORT 
--  1.11    2018/12/14  ligx        Add metadata_storage_mapping
--  1.12    2019/01/31  ZK          Add iCOLOR_INFO
--  1.13    2019/02/26  ZK          Support passing VANC
--  1.14    2019/03/01  ZK          Add iVID_PRES port in proc_interrupt
--  1.15    2019/03/12  ZK          Remove "follow external timing" mechanism in SQD mode
--  1.16    2019/08/07  ZK          Support dynamically enable/disable the VANC extension for ST2110
--  1.17    2019/08/13  ZK          Support adjust video/audio delay
--  1.18    2019/11/12  ligx        Support customer ANC metadat 
--  1.19    2019/12/09  WYK         not IPG(IPAK) module: force to '1' for video lost frame buffer normal run
--  1.20    2020/03/30  ligx        Removed gMETADATA_EN control
--  1.21    2020/04/07  ligx        Add ATC port
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.vam_proc_pkg.all;
use work.ATC_Gen_pkg.all;

entity vam_frame_buffer_in is
generic(
    g4K_SUPPORT         : std_logic:='0';                       -- '1' to enable 4K Conversion
    gALPHA_SUPPORT      : std_logic:='0';                       -- '1' to enable alpha channel
    gMETADATA_EN        : std_logic:='0';                       -- '1' to enable metadata capture
    gACTIVE_EXTEND      : std_logic:='0'                        -- '1' to extend the active video area
    );
port (
    -- General Reset
    iRESET              : in    std_logic;
    -- Control & Status
    iBUFF_SQD2HD        : in    std_logic;                      -- '1' for UHD2HD mode
    iBUFF_CTRL          : in    tPROC_BUFF_CTRL;
    oBUFF_STATUS        : out   tPROC_BUFF_STATUS;
    -- Buffer Timing
    iVID_END_EXT        : in    std_logic;                      -- external buffer timing used when buff_quad_sq='1'
    iVID_PAGE_NUM_EXT   : in    std_logic_vector(3 downto 0);
    iHOST_INTERRUPT_EXT : in    std_logic;
    iHOST_PAGE_NUM_EXT  : in    std_logic_vector(3 downto 0);
    oVID_END_INT        : out   std_logic;                      -- internal buffer timing to other buffer channels
    oVID_PAGE_NUM_INT   : out   std_logic_vector(3 downto 0);
    oHOST_INTERRUPT_INT : out   std_logic;
    oHOST_PAGE_NUM_INT  : out   std_logic_vector(3 downto 0);
    -- Video
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;                      -- 13M5/74M/148M
    iVID_DATA           : in    std_logic_vector(95 downto 0);  -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
    iVID_ALPHA          : in    std_logic_vector(47 downto 0);  -- video alpha (12b accuracny in future)
    iVID_FVH            : in    std_logic_vector(2 downto 0);
    iVID_PRES           : in    std_logic;
    iVID_STD            : in    std_logic_vector(8 downto 0);
    -- Audio (audio signals all running in iVID_CLK)
    iAUD_VALID          : in    std_logic;
    iAUD_CHAN           : in    std_logic_vector(3 downto 0);
    iAUD_DATA           : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ           : in    std_logic_vector(3 downto 0);
    iAUD_PRES           : in    std_logic_vector(15 downto 0);  -- audio presence for each channel
    iAUD_ADJ_CTRL       : in    std_logic_vector(7 downto 0);   -- audio timing adjustment, b[7] enable; b[4] polarity, b[3:0] value
    -- Metadata
    iCUS_ANC_PRES       : in    std_logic;
    iCUS_ANC_CS_ERR     : in    std_logic;
    iCUS_ANC_DVALID     : in    std_logic;
    iCUS_ANC_DC_FLAG    : in    std_logic;
    iCUS_ANC_DATA       : in    std_logic_vector(7 downto 0);
    iG_TIMESTAMP        : in    std_logic_vector(63 downto 0);  -- global time stamp
    iLTC_VALID          : in    std_logic;
    iLTC_PRES           : in    std_logic;
    iLTC_DATA           : in    tTimeCode_Ext;
    iATC_VALID          : in    std_logic;
    iATC_PRES           : in    std_logic;
    iATC_DATA           : in    tTimeCode_Ext;
    iCOLOR_INFO         : in    std_logic_vector(3 downto 0);
    -- DDR APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   std_logic;
    iAPP_WR_ACK         : in    std_logic;
    oAPP_WR_ADDR        : out   std_logic_vector(27 downto 0);
    oAPP_WR_DATA        : out   std_logic_vector(511 downto 0)
);
end vam_frame_buffer_in;

architecture rtl of vam_frame_buffer_in is
    
    signal pSTRG_FORMAT         : std_logic_vector(3 downto 0);
    signal pSTRG_DEPTH          : std_logic_vector(1 downto 0);
    signal pBUFF_MAX_PAGE       : std_logic_vector(3 downto 0);
    signal pBUFF_SEQ_LENGTH     : std_logic_vector(3 downto 0);
    signal pBUFF_I_MODE         : std_logic_vector(1 downto 0);
    signal pBUFF_QUAD_SQ        : std_logic;
    signal pBUFF_START_ADDR     : std_logic_vector(27 downto 0);
    signal pBUFF_PAGE_SIZE      : std_logic_vector(23 downto 0);
    signal pVID_PAGE_SIZE       : std_logic_vector(23 downto 0);
    signal pVID_LINE_SIZE       : std_logic_vector(11 downto 0);
    signal pAUD_PAGE_EN         : std_logic;
    signal pAUD_PAGE_SIZE       : std_logic_vector(15 downto 0);
    signal pMETA_PAGE_EN        : std_logic;
    signal pMETA_PAGE_SIZE      : std_logic_vector(15 downto 0);
    signal pAUD_SMPL_NUM        : std_logic_vector(11 downto 0);
    signal buff_hold_en         : std_logic;
    signal buff_hold_page       : std_logic_vector(7 downto 0);
    signal vanc_ext_en          : std_logic;
    
    signal sVID_DATA_t          : std_logic_vector(143 downto 0);
    signal sVID_DATA            : std_logic_vector(95 downto 0);
    signal sVID_ALPHA           : std_logic_vector(47 downto 0);
    signal sVID_FVH             : std_logic_vector(2 downto 0);
    signal frm_buf_rst          : std_logic;
    signal vid_std_4k           : std_logic;
    signal vid_std_i            : std_logic;
    signal vid_data_20b         : std_logic_vector(19 downto 0);
    signal vid_alpha_20b        : std_logic_vector(9 downto 0);
    signal vid_fvh_20b          : std_logic_vector(2 downto 0);
    signal strg_dvalid_20b      : std_logic;
    signal strg_data_20b        : std_logic_vector(511 downto 0);
    signal strg_fvh_20b         : std_logic_vector(2 downto 0);
    signal vid_data_4k          : std_logic_vector(19 downto 0);
    signal vid_alpha_4k         : std_logic_vector(9 downto 0);
    signal vid_fvh_4k           : std_logic_vector(2 downto 0);
    signal strg_dvalid_4k       : std_logic;
    signal strg_data_4k         : std_logic_vector(511 downto 0);
    signal strg_fvh_4k          : std_logic_vector(2 downto 0);
    signal strg_dvalid          : std_logic;
    signal strg_data            : std_logic_vector(511 downto 0);
    signal strg_fvh             : std_logic_vector(2 downto 0);
    signal strg_data_Y0         : std_logic_vector(7 downto 0);
    signal strg_data_C0         : std_logic_vector(7 downto 0);
    signal vid_end_int          : std_logic;
    signal vid_page_num_int     : std_logic_vector(3 downto 0);
    signal host_interrupt_int   : std_logic;
    signal host_page_num_int    : std_logic_vector(3 downto 0);  
    signal vid_end              : std_logic;
    signal vid_page_num         : std_logic_vector(3 downto 0); 
    signal host_interrupt       : std_logic;
    signal host_page_num        : std_logic_vector(3 downto 0);  
                
    signal strg_aud_dvalid      : std_logic;
    signal strg_aud_data        : std_logic_vector(511 downto 0);
    
    signal strg_meta_dvalid     : std_logic;
    signal strg_meta_data       : std_logic_vector(511 downto 0);
    signal strg_meta_data_index : std_logic_vector(4 downto 0);
    
    signal err_bandwidth        : std_logic;
    
    
    
--    attribute mark_debug        : string;
--    attribute mark_debug of strg_dvalid         : signal is "true";
--    attribute mark_debug of strg_fvh            : signal is "true";
--    attribute mark_debug of strg_data_Y0        : signal is "true";
--    attribute mark_debug of strg_data_C0        : signal is "true";
--    attribute mark_debug of vid_end_int         : signal is "true";
--    attribute mark_debug of vid_page_num_int    : signal is "true";
--    attribute mark_debug of iVID_END_EXT        : signal is "true";
--    attribute mark_debug of iVID_PAGE_NUM_EXT   : signal is "true";
--    attribute mark_debug of vid_end             : signal is "true";
--    attribute mark_debug of vid_page_num        : signal is "true";
--    attribute mark_debug of host_interrupt      : signal is "true";
--    attribute mark_debug of host_page_num       : signal is "true";
                   
begin
    
    pSTRG_FORMAT        <= (iBUFF_CTRL.strg_format(3 downto 1) & '0') when gALPHA_SUPPORT='0' else iBUFF_CTRL.strg_format;  -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    pSTRG_DEPTH         <= iBUFF_CTRL.strg_depth;       -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    pBUFF_MAX_PAGE      <= iBUFF_CTRL.buff_max_page;    -- max page number (frame or field)
    pBUFF_SEQ_LENGTH    <= iBUFF_CTRL.buff_seq_length;  -- delay number for read side (host side), used as video delay and sequency length
    pBUFF_I_MODE        <= iBUFF_CTRL.buff_i_mode;      -- 00:Interleave, 01:Block, 10:Field
    pBUFF_QUAD_SQ       <= iBUFF_CTRL.buff_quad_sq;     -- '1' quad link SQ format
    pBUFF_START_ADDR    <= iBUFF_CTRL.buff_start_addr;
    pBUFF_PAGE_SIZE     <= iBUFF_CTRL.buff_page_size;
    pVID_PAGE_SIZE      <= iBUFF_CTRL.vid_page_size;
    pVID_LINE_SIZE      <= iBUFF_CTRL.vid_line_size;
    pAUD_PAGE_EN        <= iBUFF_CTRL.aud_page_en;
    pAUD_PAGE_SIZE      <= iBUFF_CTRL.aud_page_size;
    pMETA_PAGE_EN       <= iBUFF_CTRL.meta_page_en;
    pMETA_PAGE_SIZE     <= iBUFF_CTRL.meta_page_size;
    buff_hold_en        <= iBUFF_CTRL.buff_debug_ctrl(31);
    buff_hold_page      <= iBUFF_CTRL.buff_debug_ctrl(7 downto 0);
    vanc_ext_en         <= iBUFF_CTRL.vanc_ext_en;
             
    frm_buf_rst         <= iRESET or iBUFF_CTRL.buffer_rst;
    vid_std_4k          <= vidStd_is_rate_12Gb(iVID_STD) or vidStd_is_rate_6Gb(iVID_STD);
    vid_std_i           <= get_vid_std_i(iVID_STD);
    
    oBUFF_STATUS.host_interrupt     <= host_interrupt;
    oBUFF_STATUS.err_flags(0)       <= err_bandwidth;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (host_interrupt='1') then
                oBUFF_STATUS.host_page_num  <= host_page_num;    
                oBUFF_STATUS.vid_page_num   <= vid_page_num;
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------
    -- Video
    ----------------------------------------------------------
    active_area_extended: if gACTIVE_EXTEND='1' generate
        active_area_extend_inst: entity work.active_area_extend
        generic map(
            gDATA_WIDTH     => 144
            )
        port map(
            -- General Control
            iEXT_EN         => vanc_ext_en, -- enable VANC extension
            iEXT_MODE       => '0',
            -- Video
            iVID_STD        => iVID_STD,
            iVID_CLK        => iVID_CLK,
            iVID_CE         => iVID_CE,
            iVID_DATA       => (iVID_DATA & iVID_ALPHA),
            iVID_FVH        => iVID_FVH,
            -- Extend Output
            oVID_DATA       => sVID_DATA_t,
            oVID_FVH_EXT    => sVID_FVH
        );
        sVID_DATA   <= sVID_DATA_t(143 downto 48);
        sVID_ALPHA  <= sVID_DATA_t(47 downto 0);
    end generate active_area_extended;
    
    active_area_normal: if gACTIVE_EXTEND='0' generate
        sVID_DATA   <= iVID_DATA;
        sVID_ALPHA  <= iVID_ALPHA;
        sVID_FVH    <= iVID_FVH;
    end generate active_area_normal;
    
    -- SD/HD/3G Processing
    vid_data_20b    <= sVID_DATA(19 downto 0);
    vid_alpha_20b   <= sVID_ALPHA(9 downto 0);
    vid_fvh_20b     <= sVID_FVH;
    
    -- currently iVID_PRES and iVID_STD are useless, the module works only based on iVID_FVH
    video_storage_mapping_20b_inst: entity work.video_storage_mapping_20b
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CE,                 -- 13.5MHz for SD, 74M for HD, 148M for 3G (must always be available during HANC)
        iVID_DATA       => vid_data_20b,            -- Y & C for all standards, embedded sync is not necessary
        iVID_ALPHA      => vid_alpha_20b,           -- Alpha channel, for each pixel
        iVID_FVH        => vid_fvh_20b,             -- start of line, one clock_en pulse, aligned with the first horizontal active pixel
        iVID_PRES       => '1',                     -- video presence
        iVID_STD        => (others=>'0'),           -- video standard
        -- Control
        iSTRG_FORMAT    => pSTRG_FORMAT,            -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
        iSTRG_DEPTH     => pSTRG_DEPTH,             -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
        -- Outputs
        oSTRG_DVALID    => strg_dvalid_20b,             -- storage data valid
        oSTRG_DATA      => strg_data_20b,
        oSTRG_FVH       => strg_fvh_20b
    );
    
    storage_include_4k: if (g4K_SUPPORT='1') generate
        video_storage_mapping_4k_inst: entity work.video_storage_mapping_4k
        port map(
            -- Clock
            iVID_CLK        => iVID_CLK,
            -- Inputs
            iVID_CLK_EN     => iVID_CE,         -- 74M for 4K30fps or lower, 148M for 4K50fps or higher
            iVID_DATA       => sVID_DATA,       -- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2
            iVID_ALPHA      => sVID_ALPHA,      -- Alpha channel, for each pixel
            iVID_FVH        => sVID_FVH,        -- start of line, one clock_en pulse, aligned with the first horizontal active pixel
            iVID_PRES       => '1',             -- video presence
            iVID_STD        => iVID_STD,        -- video standard
            -- Control
            iSTRG_FORMAT    => pSTRG_FORMAT,    -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
            iSTRG_DEPTH     => pSTRG_DEPTH,     -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
            -- Outputs
            oSTRG_DVALID    => strg_dvalid_4k,  -- storage data valid
            oSTRG_DATA      => strg_data_4k,
            oSTRG_FVH       => strg_fvh_4k
        );
            
        -- Multiplexing
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_std_4k='1') then
                    strg_dvalid <= strg_dvalid_4k;
                    strg_data   <= strg_data_4k;
                    strg_fvh    <= strg_fvh_4k;
                else
                    strg_dvalid <= strg_dvalid_20b;
                    strg_data   <= strg_data_20b;
                    strg_fvh    <= strg_fvh_20b;
                end if;
            end if;
        end process;
    end generate storage_include_4k;
    
    storage_no_4k: if (g4K_SUPPORT='0') generate
        strg_dvalid <= strg_dvalid_20b;
        strg_data   <= strg_data_20b;
        strg_fvh    <= strg_fvh_20b;
    end generate storage_no_4k;
    strg_data_Y0    <= strg_data(15 downto 8);  -- only suitable for YUV422 8 bit
    strg_data_C0    <= strg_data(7 downto 0);  -- only suitable for YUV422 8 bit
    
    ----------------------------------------------------------
    -- Audio
    ----------------------------------------------------------
    audio_storage_mapping_inst: entity work.audio_storage_mapping
    port map (
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iAUD_VALID      => iAUD_VALID,
        iAUD_CHAN       => iAUD_CHAN,
        iAUD_DATA       => iAUD_DATA,
        iAUD_CUVZ       => iAUD_CUVZ,
        -- Outputs
        oSTRG_DVALID    => strg_aud_dvalid,                      -- storage data valid
        oSTRG_DATA      => strg_aud_data
    );
    
    ----------------------------------------------------------
    -- Metadata
    ----------------------------------------------------------
    --metadata_enable: if gMETADATA_EN='1' generate    
        metadata_storage_mapping_inst: entity work.metadata_storage_mapping
        port map(
            -- Clock
            iVID_CLK        => iVID_CLK,
            iVID_FVH        => strg_fvh,
            -- Customer ANC
            iCUS_ANC_PRES   => iCUS_ANC_PRES,
            iCUS_ANC_CS_ERR => iCUS_ANC_CS_ERR,
            iCUS_ANC_DVALID => iCUS_ANC_DVALID,
            iCUS_ANC_DC_FLAG=> iCUS_ANC_DC_FLAG,
            iCUS_ANC_DATA   => iCUS_ANC_DATA,
            -- Global time stamp
            iTIMESTAMP      => iG_TIMESTAMP,
            -- LTC Inputs
            iLTC_VALID      => iLTC_VALID,
            iLTC_PRES       => iLTC_PRES,
            iLTC_DATA       => iLTC_DATA,            
            -- ATC Inputs
            iATC_VALID      => iATC_VALID,
            iATC_PRES       => iATC_PRES,
            iATC_DATA       => iATC_DATA,
            -- Color Info
            iCOLOR_INFO     => iCOLOR_INFO,
            
            -- Outputs
            oSTRG_DVALID    => strg_meta_dvalid,           -- storage data valid
            oSTRG_DATA      => strg_meta_data,
            oSTRG_DATA_INDEX=> strg_meta_data_index
        );
    --end generate metadata_enable;
    
    ----------------------------------------------------------
    -- Interrupt
    ----------------------------------------------------------           
    proc_in_interrupt_inst:entity work.proc_interrupt
    generic map(
        gPROC_IN0_OUT1  => '0'
     )
        port map(
        -- Reset
        iRESET          => frm_buf_rst,         -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Video Clock and Timing
        iVID_PRES       => iVID_PRES,           -- not IPG(IPAK) module: force to '1' for video lost frame buffer normal run
        iVID_CLK        => iVID_CLK,
        iVID_FVH        => strg_fvh,
        iVID_STD_I      => vid_std_i,           -- '1' video is interlace standard
        -- Control
        iBUFF_MAX_PAGE  => pBUFF_MAX_PAGE,      -- max page number (frame or field)
        iBUFF_RD_DELAY  => pBUFF_SEQ_LENGTH,    -- delay number for read side (host side), used as video delay and sequency length
        iBUFF_I_MODE    => pBUFF_I_MODE,        -- 00:Interleave, 01:Block, 10:Field
        iBUFF_HOLD_EN   => buff_hold_en,        -- buffer freeze enable
        iBUFF_HOLD_PAGE => buff_hold_page,      -- buffer freeze page
        -- Outputs (to video storage machine)
        oVID_END        => vid_end_int,         -- one clock active high
        oVID_PAGE_NUM   => vid_page_num_int,    -- the page number that the video storage machine should write into DDR    
        -- Outputs (to host)
        oHOST_INTERRUPT => host_interrupt_int,  -- active high (hold as long as HANC area)
        oHOST_PAGE_NUM  => host_page_num_int,   -- the page number that the host should read out from DDR
        -- Debugs
        oDEBUG          => open
    );
    -- follow exteranl timing (buffer) for quad link SQ format
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_end         <= vid_end_int;
            vid_page_num    <= vid_page_num_int;
            host_interrupt  <= host_interrupt_int;
            host_page_num   <= host_page_num_int;
        end if;
    end process;
    oVID_END_INT        <= vid_end_int;
    oVID_PAGE_NUM_INT   <= vid_page_num_int;
    oHOST_INTERRUPT_INT <= host_interrupt_int;
    oHOST_PAGE_NUM_INT  <= host_page_num_int;
     
    ----------------------------------------------------------
    -- Video & Audio & Metadata Merging
    ----------------------------------------------------------         
    proc_in_bus_merge_inst: entity work.proc_in_bus_merge
    port map(
        -- Reset
        iRESET          => frm_buf_rst,                 -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Video
        iVID_CLK        => iVID_CLK,
        iVID_DVALID     => strg_dvalid,                 -- storage data valid
        iVID_DATA       => strg_data,
        iVID_FVH        => strg_fvh,
        iVID_STD_I      => vid_std_i,                   -- '1' video is interlace standard
        iVID_END        => vid_end,                     -- active high (hold as long as HANC area)
        iVID_PAGE_NUM   => vid_page_num,                -- the page number that the video storage machine should write into DDR
        -- Audio
        iAUD_PRES       => iAUD_PRES,                   -- audio channel presence
        iAUD_DVALID     => strg_aud_dvalid,
        iAUD_DATA       => strg_aud_data,
        iAUD_ADJ_CTRL   => iAUD_ADJ_CTRL,       -- audio timing adjustment, b[7] enable; b[4] polarity, b[3:0] value
        -- Metadata
        iMETA_DAVLID    => strg_meta_dvalid,
        iMETA_DATA      => strg_meta_data,
        iMETA_DATA_INDEX=> strg_meta_data_index,
        -- Buffer Configurations
        iBUFF_SQD2HD    => iBUFF_SQD2HD,            -- '1' for UHD2HD mode
        iBUFF_I_MODE    => pBUFF_I_MODE,            -- 00:Interleave, 01:Block, 10:Field
        iBUFF_QUAD_SQ   => pBUFF_QUAD_SQ,           -- '1' quad link SQ format
        iBUFF_START_ADDR=> pBUFF_START_ADDR,
        iBUFF_MAX_PAGE  => pBUFF_MAX_PAGE,          -- max page number (frame or field)
        iBUFF_PAGE_SIZE => pBUFF_PAGE_SIZE,
        iVID_PAGE_SIZE  => pVID_PAGE_SIZE,
        iVID_LINE_SIZE  => pVID_LINE_SIZE,
        iAUD_PAGE_EN    => pAUD_PAGE_EN,
        iAUD_PAGE_SIZE  => pAUD_PAGE_SIZE,
        iMETA_PAGE_EN   => pMETA_PAGE_EN,
        iMETA_PAGE_SIZE => pMETA_PAGE_SIZE,
        -- DDR APP Interface
        iAPP_CLK        => iAPP_CLK,
        oAPP_WR_REQ     => oAPP_WR_REQ,
        iAPP_WR_ACK     => iAPP_WR_ACK,
        oAPP_WR_ADDR    => oAPP_WR_ADDR,
        oAPP_WR_DATA    => oAPP_WR_DATA,
        -- Debugs
        oERR_BANDWIDTH  => err_bandwidth
    );  
    
end rtl;
