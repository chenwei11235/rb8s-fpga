
--*******************************************************************************************************************
-- Description:
--      Video & Audio & Metadata Frame buffer 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/26  ZK          Initial version
--  1.2     2018/01/09  ZK          Remove the oBANDWIDTH_ERR port in vam_frame_buffer_in and vam_frame_buffer_out
--  1.3     2018/02/05  ZK          Support Quad Link SQ mode at both input side and output side
--  1.4     2018/02/26  ZK          Add ports for proc input audio bus
--  1.5     2018/03/01  ZK          Add ports for proc output audio bus  
--	1.6		2018/04/26	ligx		Add input/output buffer_timing_mul_ch9to12 
--                                  Add iPROC_IN_STD_MATCH port
--  1.7     2018/06/11  ZK          Add buffer share function
--  1.8     2018/09/19  ZK          Add register vid_force_black
--  1.9     2018/11/08  ZK          Add port iBUFF_SQD2HD_x16/iBUFF_SQD2HD
--  1.10    2018/11/09  ZK          Disable vid_force_black when the to-share channel is input
--  1.11    2018/12/13  ZK          Add parameter gIN_ALPHA_SUPPORT
--  1.12    2018/12/14  ligx        Add port LTC
--  1.13    2019/01/31  ZK          Add iPROC_IN_COLOR_INFO
--  1.14    2019/02/26  ZK          Support passing VANC
--  1.15    2019/03/01  ZK          Add logic to support FS processing
--  1.16    2019/03/06  ZK          Add gIPG_MODE and change gBUFFER_ACT_EXT to one bit width
--                                  Separate iPROC_BUFF_CTRL_x16 to iPROC_IN_BUFF_CTRL_x16 and iPROC_OUT_BUFF_CTRL_x16
--  1.17    2019/03/12  ZK          Remove unused external timing signals of proc input by new SQD processing mechanism
--  1.18    2019/04/15  ZK          Connect signal "proc_out_buff_hold_flag_ext"
--  1.19    2019/08/13  ZK          Support adjust video/audio delay
--  1.20    2019/11/12  ligx        Support customer ANC metadata
--  1.21    2019/12/09  WYK         not IPG(IPAK) module: force to '1' for video lost frame buffer normal run
--  1.22    2020/04/14  ligx        Add ATC related ports
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.vam_proc_pkg.all;
use work.ATC_Gen_pkg.all;

entity vam_frame_buffer is
generic(
    -- input buffer
    gIN_BUFFER_EN       : std_logic_vector(15 downto 0):=x"FFFF";
    gIN_4K_SUPPORT      : std_logic_vector(15 downto 0):=x"0000";
    gIN_ALPHA_SUPPORT   : std_logic_vector(15 downto 0):=x"0000";
    gIN_METADATA_EN     : std_logic_vector(15 downto 0):=x"0000";   -- note: the first 512b metadata buffer is always enabled
    -- output buffer
    gOUT_BUFFER_EN      : std_logic_vector(15 downto 0):=x"FFFF";
    gOUT_4K_SUPPORT     : std_logic_vector(15 downto 0):=x"0000";
    gOUT_4K_ALPHA       : std_logic_vector(15 downto 0):=x"0000";
    gOUT_RGB_SUPPORT    : std_logic_vector(15 downto 0):=x"0000";
    gOUT_METADATA_EN    : std_logic_vector(15 downto 0):=x"0000";
    -- special features
    gIPG_MODE           : std_logic:='0';
    gBUFFER_ACT_EXT     : std_logic:='0'
    );
port (
    ------------------------------------------------------------
    -- General
    ------------------------------------------------------------
    iSYS_RESET          : in    std_logic;
    ------------------------------------------------------------
    -- Controls & Status
    ------------------------------------------------------------
    iBUFF_SQD2HD_x16    : in    tD1_x16;                -- for input buffer only, used for UHD2HD mode when UHD is SQD mode
    iBUFF_IN_CTRL_x16   : in    tPROC_BUFF_CTRL_x16;
    iBUFF_OUT_CTRL_x16  : in    tPROC_BUFF_CTRL_x16;
    oBUFF_STATUS_x16    : out   tPROC_BUFF_STATUS_x16;
    ------------------------------------------------------------
    -- Proc Input
    ------------------------------------------------------------
    -- Video
    iPROC_IN_VID_CLK    : in    tD1_x16;
    iPROC_IN_VID_CE     : in    tD1_x16;                -- 13M5/74M/148M
    iPROC_IN_VID_DATA   : in    tD96_x16;               -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
    iPROC_IN_VID_ALPHA  : in    tD48_x16;               -- video alpha (12b accuracny in future)
    iPROC_IN_VID_FVH    : in    tD3_x16; 
    iPROC_IN_VID_PRES   : in    tD1_x16;
    iPROC_IN_VID_STD    : in    tD9_x16;
    iPROC_IN_STD_MATCH  : in    tD1_x16;
    iPROC_IN_COLOR_INFO : in    tD4_x16;
    -- Audio (audio signals all running in iVID_CLK)
    iPROC_IN_AUD_VALID  : in    tD1_x16;
    iPROC_IN_AUD_CHAN   : in    tD4_x16;
    iPROC_IN_AUD_DATA   : in    tD24_x16;
    iPROC_IN_AUD_CUVZ   : in    tD4_x16;
    iPROC_IN_AUD_PRES   : in    tD16_x16;
    iPROC_IN_AUD_ADJ    : in    tD8_x16;    -- audio timing adjustment, b[7] enable; b[4] polarity, b[3:0] value
    -- Metadata
        -- customer ANC
    iCUS_ANC_PRES       : in    tD1_x16;
    iCUS_ANC_CS_ERR     : in    tD1_x16;
    iCUS_ANC_DVALID     : in    tD1_x16;
    iCUS_ANC_DC_FLAG    : in    tD1_x16;
    iCUS_ANC_DATA       : in    tD8_x16;
        -- timestamp
    iGLOBAL_TIMESTAMP   : in    std_logic_vector(63 downto 0);  -- global time stamp
        -- LTC
    iLTC_IN_VALID       : in    std_logic;
    iLTC_IN_PRES        : in    std_logic;
    iLTC_IN_DATA        : in    tTimeCode_Ext;
    
        -- ATC
    iATC_IN_VALID       : in    tD1_x16;
    iATC_IN_PRES        : in    tD1_x16;
    iATC_IN_DATA        : in    tTimeCode_Ext_x16;
    ------------------------------------------------------------
    -- Proc Output
    ------------------------------------------------------------
    -- Video
    iPROC_OUT_VID_CLK   : in    tD1_x16;
    iPROC_OUT_VID_CE    : in    tD1_x16;                -- 13M5/74M/148M
    iPROC_OUT_VID_FVH   : in    tD3_x16;
    iPROC_OUT_VID_STD   : in    tD9_x16;
    oPROC_OUT_VID_DATA  : out   tD96_x16;               -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
    oPROC_OUT_VID_ALPHA : out   tD48_x16;               -- 10b for SD/HD/3G; 40b for 4K (48b for 12b accuracny in future) 
    oPROC_OUT_VID_FVH   : out   tD3_x16;                -- output fvh, aligned with oVID_DATA
    -- Audio
    iPROC_OUT_AUD_CLK   : in    tD1_x16;               -- should be 49.152MHz
    oPROC_OUT_AUD_VALID : out   tD1_x16;
    oPROC_OUT_AUD_CHAN  : out   tD4_x16;
    oPROC_OUT_AUD_DATA  : out   tD24_x16;
    oPROC_OUT_AUD_CUVZ  : out   tD4_x16;
    -- Metadata (under iPROC_OUT_VID_CLK domain)
    oPROC_OUT_META_VALID: out   tD1_x16;
    oPROC_OUT_META_DATA : out   tD8_x16;
    oPROC_OUT_META_DCNT : out   tD11_x16;               -- support max 2048 bytes
    ------------------------------------------------------------
    -- APP Interface
    ------------------------------------------------------------
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   tD1_x16;
    iAPP_WR_ACK         : in    tD1_x16;
    oAPP_WR_ADDR        : out   tD28_x16;
    oAPP_WR_DATA        : out   tD512_x16;
    oAPP_RD_REQ         : out   tD1_x16;
    iAPP_RD_ACK         : in    tD1_x16;
    oAPP_RD_ADDR        : out   tD28_x16;
    iAPP_RD_VALID_128b  : in    tD1_x16;
    iAPP_RD_DATA_128b   : in    tD128_x16;
    iAPP_RD_MCNT_128b   : in    tD2_x16
);
end vam_frame_buffer;

architecture rtl of vam_frame_buffer is

    signal buff_in_rst                  : tD1_x16;
    signal proc_in_buff_status          : tPROC_BUFF_STATUS_x16;
    signal proc_in_vid_end_ext          : tD1_x16;
    signal proc_in_vid_page_num_ext     : tD4_x16;
    signal proc_in_host_interrupt_ext   : tD1_x16;
    signal proc_in_host_page_num_ext    : tD4_x16;
    signal proc_in_vid_end_int          : tD1_x16;
    signal proc_in_vid_page_num_int     : tD4_x16;
    signal proc_in_host_interrupt_int   : tD1_x16;
    signal proc_in_host_page_num_int    : tD4_x16;
    signal proc_in_fs_vid_pres          : tD1_x16;
    
    signal buff_out_rst                 : tD1_x16;
    signal proc_out_buff_ctrl           : tPROC_BUFF_CTRL_x16;
    signal proc_out_buff_status         : tPROC_BUFF_STATUS_x16;
    signal proc_out_share_in0_out1      : tD1_x16;
    signal proc_out_vid_pres_ext        : tD1_x16;
    signal proc_out_vid_end_ext         : tD1_x16;
    signal proc_out_vid_page_num_ext    : tD4_x16;
    signal proc_out_buff_hold_flag_ext  : tD1_x16;
    signal proc_out_host_interrupt_ext  : tD1_x16;
    signal proc_out_host_page_num_ext   : tD4_x16;
    signal proc_out_vid_end_int         : tD1_x16;
    signal proc_out_vid_page_num_int    : tD4_x16;
    signal proc_out_buff_hold_flag_int  : tD1_x16;
    signal proc_out_host_interrupt_int  : tD1_x16;
    signal proc_out_host_page_num_int   : tD4_x16;
            
begin
    
    buffer_status_mux: for i in 0 to 15 generate
        oBUFF_STATUS_x16(i) <= proc_out_buff_status(i) when gIPG_MODE='1' else
                               proc_in_buff_status(i) when iBUFF_IN_CTRL_x16(i).buff_mode/="11" else
                               proc_out_buff_status(i); -- use output status when buffer is output or bi-direction
    end generate buffer_status_mux;
    
    ---------------------------------------------------------------------
    -- Input Buffer
    ---------------------------------------------------------------------
    proc_in_buffer_grp: for i in 0 to 15 generate
    proc_in_buffer_ch: if gIN_BUFFER_EN(i)='1' generate
    
        buff_in_rst(i)  <= '1' when (iSYS_RESET='1' or iBUFF_IN_CTRL_x16(i).buff_mode="00" or iBUFF_IN_CTRL_x16(i).buff_mode="11") else '0';    -- buffer disabled or output mode
        
        vam_frame_buffer_in_inst: entity work.vam_frame_buffer_in
        generic map(
            g4K_SUPPORT         => gIN_4K_SUPPORT(i),           -- '1' to enable 4K Conversion
            gALPHA_SUPPORT      => gIN_ALPHA_SUPPORT(i),        -- '1' to enable alpha channel
            gMETADATA_EN        => gIN_METADATA_EN(i),          -- '1' to enable metadata capture
            gACTIVE_EXTEND      => gBUFFER_ACT_EXT              -- '1' to extend the active video area 
            )
        port map(
            -- General Reset
            iRESET              => buff_in_rst(i),
            -- Control & Status
            iBUFF_SQD2HD        => iBUFF_SQD2HD_x16(i),         -- '1' for UHD2HD mode
            iBUFF_CTRL          => iBUFF_IN_CTRL_x16(i),
            oBUFF_STATUS        => proc_in_buff_status(i),
            -- Buffer Timing
            iVID_END_EXT        => proc_in_vid_end_ext(i),
            iVID_PAGE_NUM_EXT   => proc_in_vid_page_num_ext(i),
            iHOST_INTERRUPT_EXT => proc_in_host_interrupt_ext(i),
            iHOST_PAGE_NUM_EXT  => proc_in_host_page_num_ext(i),
            oVID_END_INT        => proc_in_vid_end_int(i),
            oVID_PAGE_NUM_INT   => proc_in_vid_page_num_int(i),
            oHOST_INTERRUPT_INT => proc_in_host_interrupt_int(i),
            oHOST_PAGE_NUM_INT  => proc_in_host_page_num_int(i),
            -- Video
            iVID_CLK            => iPROC_IN_VID_CLK(i),
            iVID_CE             => iPROC_IN_VID_CE(i),          -- 13M5/74M/148M
            iVID_DATA           => iPROC_IN_VID_DATA(i),        -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
            iVID_ALPHA          => iPROC_IN_VID_ALPHA(i),       -- video alpha (12b accuracny in future)
            iVID_FVH            => iPROC_IN_VID_FVH(i),
            iVID_PRES           => proc_in_fs_vid_pres(i),
            iVID_STD            => iPROC_IN_VID_STD(i),
            -- Audio (audio signals all running in iVID_CLK)
            iAUD_VALID          => iPROC_IN_AUD_VALID(i),
            iAUD_CHAN           => iPROC_IN_AUD_CHAN(i),
            iAUD_DATA           => iPROC_IN_AUD_DATA(i),
            iAUD_CUVZ           => iPROC_IN_AUD_CUVZ(i),
            iAUD_PRES           => iPROC_IN_AUD_PRES(i),    -- audio presence for each channel
            iAUD_ADJ_CTRL       => iPROC_IN_AUD_ADJ(i),-- audio timing adjustment, b[7] enable; b[4] polarity, b[3:0] value
            -- Metadata
            iCUS_ANC_PRES       => iCUS_ANC_PRES(i),
            iCUS_ANC_CS_ERR     => iCUS_ANC_CS_ERR(i),
            iCUS_ANC_DVALID     => iCUS_ANC_DVALID(i),
            iCUS_ANC_DC_FLAG    => iCUS_ANC_DC_FLAG(i),
            iCUS_ANC_DATA       => iCUS_ANC_DATA(i),
            iG_TIMESTAMP        => iGLOBAL_TIMESTAMP,  -- global time stamp
            iLTC_VALID          => iLTC_IN_VALID,
            iLTC_PRES           => iLTC_IN_PRES,
            iLTC_DATA           => iLTC_IN_DATA,
            iATC_VALID          => iATC_IN_VALID(i),
            iATC_PRES           => iATC_IN_PRES(i),
            iATC_DATA           => iATC_IN_DATA(i),
            iCOLOR_INFO         => iPROC_IN_COLOR_INFO(i),
            -- DDR APP Interface
            iAPP_CLK            => iAPP_CLK,
            oAPP_WR_REQ         => oAPP_WR_REQ(i),
            iAPP_WR_ACK         => iAPP_WR_ACK(i),
            oAPP_WR_ADDR        => oAPP_WR_ADDR(i),
            oAPP_WR_DATA        => oAPP_WR_DATA(i)
        );
        
    end generate proc_in_buffer_ch;
    end generate proc_in_buffer_grp;
                        
    ---------------------------------------------------------------------
    -- Output Buffer
    ---------------------------------------------------------------------
    proc_out_buffer_grp: for i in 0 to 15 generate
    proc_out_buffer_ch: if gOUT_BUFFER_EN(i)='1' generate
    
        buff_out_rst(i) <= '1' when (iSYS_RESET='1' or iBUFF_OUT_CTRL_x16(i).buff_mode="00" or iBUFF_OUT_CTRL_x16(i).buff_mode="10") else '0';    -- buffer disabled or input mode
        -- when buffer shared function is enabled, the following controls should follow the target channel
        process(iPROC_OUT_VID_CLK(i))
        begin
            if (iPROC_OUT_VID_CLK(i)'event and iPROC_OUT_VID_CLK(i)='1') then
                proc_out_buff_ctrl(i)   <= iBUFF_OUT_CTRL_x16(i);
                if (gIPG_MODE='1' or iBUFF_OUT_CTRL_x16(i).buff_share_en='0') then
                    proc_out_buff_ctrl(i).buff_debug_ctrl   <= iBUFF_OUT_CTRL_x16(i).buff_debug_ctrl;
                    proc_out_buff_ctrl(i).aud_page_en       <= iBUFF_OUT_CTRL_x16(i).aud_page_en;
                    proc_out_buff_ctrl(i).meta_page_en      <= iBUFF_OUT_CTRL_x16(i).meta_page_en;
                    proc_out_buff_ctrl(i).vid_force_black   <= iBUFF_OUT_CTRL_x16(i).vid_force_black;
                else
                    proc_out_buff_ctrl(i).buff_debug_ctrl   <= iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).buff_debug_ctrl; -- page hold
                    proc_out_buff_ctrl(i).aud_page_en       <= iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).aud_page_en;
                    proc_out_buff_ctrl(i).meta_page_en      <= iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).meta_page_en;
                    proc_out_buff_ctrl(i).vid_force_black   <= iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).vid_force_black and 
                                                               iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).buff_mode(0);    -- only follow when the target channel is configured as output
                end if;
            end if;
        end process;
        
        vam_frame_buffer_out_inst: entity work.vam_frame_buffer_out
        generic map(
            g4K_SUPPORT         => gOUT_4K_SUPPORT(i),
            g4K_ALPHA           => gOUT_4K_ALPHA(i),
            gRGB_SUPPORT        => gOUT_RGB_SUPPORT(i),
            gMETADATA_EN        => gOUT_METADATA_EN(i),     -- '1' to enable metadata buffer (consums more DDR bandwidth and BRAM)
            gACTIVE_EXTEND      => gBUFFER_ACT_EXT          -- '1' to extend the active video area 
        )
        port map(
            -- General Reset
            iRESET              => buff_out_rst(i),
            -- Control & Status
            iBUFF_CTRL          => proc_out_buff_ctrl(i),
            oBUFF_STATUS        => proc_out_buff_status(i),
            -- Buffer Timing
            iSHARE_IN0_OUT1     => proc_out_share_in0_out1(i),  -- shared channel direction
            iVID_PRES_EXT       => proc_out_vid_pres_ext(i),
            iVID_END_EXT        => proc_out_vid_end_ext(i),
            iVID_PAGE_NUM_EXT   => proc_out_vid_page_num_ext(i),
            iBUFF_HOLD_FLAG_EXT => proc_out_buff_hold_flag_ext(i),
            iHOST_INTERRUPT_EXT => proc_out_host_interrupt_ext(i),
            iHOST_PAGE_NUM_EXT  => proc_out_host_page_num_ext(i),
            oVID_END_INT        => proc_out_vid_end_int(i),     -- internal buffer timing to other buffer channels
            oVID_PAGE_NUM_INT   => proc_out_vid_page_num_int(i),
            oBUFF_HOLD_FLAG_INT => proc_out_buff_hold_flag_int(i),
            oHOST_INTERRUPT_INT => proc_out_host_interrupt_int(i),
            oHOST_PAGE_NUM_INT  => proc_out_host_page_num_int(i),
            -- Video
            iVID_CLK            => iPROC_OUT_VID_CLK(i),
            iVID_CE             => iPROC_OUT_VID_CE(i),                 -- 13M5/74M/148M
            iVID_FVH            => iPROC_OUT_VID_FVH(i),
            iVID_STD            => iPROC_OUT_VID_STD(i),
            oVID_DATA           => oPROC_OUT_VID_DATA(i),               -- 20b for SD/HD/3G; 80b for 4K (96b for 12b accuracny in future) 
            oVID_ALPHA          => oPROC_OUT_VID_ALPHA(i),              -- video alpha (12b accuracny in future)
            oVID_FVH            => oPROC_OUT_VID_FVH(i),                -- output fvh, aligned with oVID_DATA
            -- Audio      
            iAUD_CLK            => iPROC_OUT_AUD_CLK(i),                -- should be 49.152MHz
            oAUD_VALID          => oPROC_OUT_AUD_VALID(i),
            oAUD_CHAN           => oPROC_OUT_AUD_CHAN(i),
            oAUD_DATA           => oPROC_OUT_AUD_DATA(i),
            oAUD_CUVZ           => oPROC_OUT_AUD_CUVZ(i),
            -- Metadata (under iVID_CLK clock)
            oMETA_VALID         => oPROC_OUT_META_VALID(i),
            oMETA_DATA          => oPROC_OUT_META_DATA(i),
            oMETA_DCNT          => oPROC_OUT_META_DCNT(i),  -- support max 2048 bytes
            -- DDR APP Interface
            iAPP_CLK            => iAPP_CLK,
            oAPP_RD_REQ         => oAPP_RD_REQ(i),
            iAPP_RD_ACK         => iAPP_RD_ACK(i),
            oAPP_RD_ADDR        => oAPP_RD_ADDR(i),
            iAPP_RD_VALID_128b  => iAPP_RD_VALID_128b(i),
            iAPP_RD_DATA_128b   => iAPP_RD_DATA_128b(i),
            iAPP_RD_MCNT_128b   => iAPP_RD_MCNT_128b(i)
        );
    
    end generate proc_out_buffer_ch;
    end generate proc_out_buffer_grp;
    
    
    buffer_out_timing_mul: for i in 0 to 15 generate

        proc_in_fs_vid_pres(i)  <=  (iPROC_IN_VID_PRES(i) and iPROC_IN_STD_MATCH(i)) when gIPG_MODE = '1'else
                                    '1';

        process(iPROC_OUT_VID_CLK(i))
        begin
            if (iPROC_OUT_VID_CLK(i)'event and iPROC_OUT_VID_CLK(i)='1') then
                -- share enable and the shared channel is input buffer
                if (gIPG_MODE='1' or 
                   (iBUFF_OUT_CTRL_x16(i).buff_share_en='1' and iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).buff_mode(0)='0')) then
                    proc_out_share_in0_out1(i)      <= '0';
                    proc_out_vid_pres_ext(i)        <= proc_in_fs_vid_pres(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                    proc_out_buff_hold_flag_ext(i)  <= '0';
                    proc_out_vid_end_ext(i)         <= proc_in_vid_end_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));        --proc_out_vid_end_int((i));
                    proc_out_vid_page_num_ext(i)    <= proc_in_vid_page_num_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));   --proc_out_vid_page_num_int((i));
                    proc_out_host_interrupt_ext(i)  <= '0';     --proc_out_host_interrupt_int((i));
                    proc_out_host_page_num_ext(i)   <= "0000";  --proc_out_host_page_num_int((i));
                -- share enable and the shared channel is output buffer
                elsif (iBUFF_OUT_CTRL_x16(i).buff_share_en='1' and iBUFF_OUT_CTRL_x16(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan)).buff_mode(0)='1') then
                    proc_out_share_in0_out1(i)      <= '1';
                    proc_out_vid_pres_ext(i)        <= '1';
                    proc_out_buff_hold_flag_ext(i)  <= proc_out_buff_hold_flag_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                    proc_out_vid_end_ext(i)         <= proc_out_vid_end_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                    proc_out_vid_page_num_ext(i)    <= proc_out_vid_page_num_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                    proc_out_host_interrupt_ext(i)  <= '0';     --proc_out_host_interrupt_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                    proc_out_host_page_num_ext(i)   <= "0000";  --proc_out_host_page_num_int(conv_integer(iBUFF_OUT_CTRL_x16(i).buff_share_chan));
                end if;
            end if;
        end process;
   end generate buffer_out_timing_mul;
            
end rtl;
