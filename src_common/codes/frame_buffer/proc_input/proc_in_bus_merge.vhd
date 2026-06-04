--*******************************************************************************************************************
-- Description:
-- 
--      Align the data to a DDR burst width for every video line
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/11/02  ZK          Initial version
--  1.2     2017/12/06  ZK          Optimize the address calculation
--  1.3     2018/01/22  ZK          Enlarge data_buffer and request 24 data at one time to improve the DDR performance
--  1.4     2018/01/26  ZK          Increase gALMOST_EMPTY_OFFSET to 5 of data_buffer to avoid underflow issue
--                                  Enlarege appd_cnt to 31
--  1.5     2018/02/02  ZK          Support Quad Link SQ mode
--  1.6     2018/02/26  ZK          Correct the timing of aud_dvalid and add control port iAUD_PAGE_EN
--  1.7     2018/03/07  ZK          Add some debug codes for validating audio storaging
--  1.8     2018/03/27  ZK          Support interleave mode for interleace standard
--                                  Modify the addr calculation method for SQ mode which benifits for video phase nonalignment
--  1.9     2018/05/29  ZK          Modify merge_bus_waddr to end of memory at iVID_END point when audio is disabled, otherwise
--                                    the other three channels will cause audio pop noise at Quad Link SQ format. 
-- 1.10     2018/09/26  ZK          Support Quad Link SQ to HD converter mode (iBUFF_I_MODE="11")
-- 1.11     2018/11/08  ZK          Add iBUFF_SQD2HD port instead of using iBUFF_I_MODE="11" for UHD2HD conversion function
-- 1.12     2018/12/13  ZK          Decrease the of gALMOST_FULL_OFFSET data_buffer to request more data at one time
-- 1.13     2018/12/14  ligx        Add write metadata
-- 1.14     2019/02/24  ZK          Correct the SQD2HD mechanism for 1080i input and the "interlace mode" must be "field"
-- 1.15     2019/03/12  ZK          Modify address control mechanism for SQD mode (use one 4K proc channel same as 2SI) 
-- 1.16     2019/08/13  ZK          Support adjust video/audio delay 
-- 1.17     2019/11/12  ligx        Support customer ANC metadata
---                                 Insert metadata in field 1 only for interleave and block buffer mode
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_in_bus_merge is
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Video
    iVID_CLK        : in    std_logic;
    iVID_DVALID     : in    std_logic;                      -- storage data valid
    iVID_DATA       : in    std_logic_vector(511 downto 0);
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD_I      : in    std_logic;                      -- '1' video is interlace standard
    iVID_END        : in    std_logic;                      -- active high (hold as long as HANC area)
    iVID_PAGE_NUM   : in    std_logic_vector(3 downto 0);   -- the page number that the video storage machine should write into DDR
    -- Audio
    iAUD_PRES       : in    std_logic_vector(15 downto 0);  -- audio channel presence
    iAUD_DVALID     : in    std_logic;
    iAUD_DATA       : in    std_logic_vector(511 downto 0);
    iAUD_ADJ_CTRL   : in    std_logic_vector(7 downto 0);   -- audio timing adjustment, b[7] enable; b[4] polarity, b[3:0] value
    -- Metadata
    iMETA_DAVLID    : in    std_logic;
    iMETA_DATA      : in    std_logic_vector(511 downto 0);
    iMETA_DATA_INDEX: in    std_logic_vector(4 downto 0);
    -- Buffer Configurations
    iBUFF_SQD2HD    : in    std_logic;                      -- '1' for UHD2HD mode
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);   -- 00:Interleave, 01:Block, 10:Field
    iBUFF_QUAD_SQ   : in    std_logic;                      -- '1' quad link SQ format
    iBUFF_START_ADDR: in    std_logic_vector(27 downto 0);
    iBUFF_MAX_PAGE  : in    std_logic_vector(3 downto 0);   -- max page number (frame or field)
    iBUFF_PAGE_SIZE : in    std_logic_vector(23 downto 0);
    iVID_PAGE_SIZE  : in    std_logic_vector(23 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);
    iAUD_PAGE_EN    : in    std_logic;
    iAUD_PAGE_SIZE  : in    std_logic_vector(15 downto 0);
    iMETA_PAGE_EN   : in    std_logic;
    iMETA_PAGE_SIZE : in    std_logic_vector(15 downto 0);
    -- DDR APP Interface
    iAPP_CLK        : in    std_logic;
    oAPP_WR_REQ     : out   std_logic;
    iAPP_WR_ACK     : in    std_logic;
    oAPP_WR_ADDR    : out   std_logic_vector(27 downto 0);
    oAPP_WR_DATA    : out   std_logic_vector(511 downto 0);
    -- Bandwidth Error
    oERR_BANDWIDTH  : out   std_logic
);
end proc_in_bus_merge;

architecture rtl of proc_in_bus_merge is
    
    signal vid_page_num         : std_logic_vector(3 downto 0);
    signal aud_page_num         : std_logic_vector(3 downto 0);
    signal vid_end_dly          : std_logic;
    signal reset                : std_logic;
    signal aud_dvalid_latch     : std_logic;
    signal aud_dvalid           : std_logic;
    signal metadata_dvalid      : std_logic;
    
    signal fvh_d1               : std_logic_vector(2 downto 0);
    signal field2_first_line    : std_logic;
    signal vid_act_eav          : std_logic;
    
    signal curr_st_addr_vid     : std_logic_vector(27 downto 0);
    signal curr_st_addr_aud     : std_logic_vector(27 downto 0);
    signal curr_st_addr_meta    : std_logic_vector(27 downto 0);
    signal adj_st_addr_aud      : std_logic_vector(27 downto 0);
    signal vid_buff_addr        : std_logic_vector(27 downto 0);
    signal aud_buff_addr_st     : std_logic_vector(27 downto 0);
    signal aud_buff_addr        : std_logic_vector(27 downto 0);
    signal meta_buff_addr       : std_logic_vector(27 downto 0);
    signal vid_valid_cnt        : std_logic_vector(8 downto 0);
    signal sq2hd_addr_odd       : std_logic_vector(27 downto 0);
    signal sq2hd_addr_even      : std_logic_vector(27 downto 0);
    signal sq2hd_line_id        : std_logic;
    
    signal appd_packet          : std_logic;
    signal appd_cnt             : std_logic_vector(4 downto 0);
    signal aud_sample_cnt       : std_logic_vector(11 downto 0);
    signal aud_dvalid_assert    : std_logic;
    signal meta_dvalid_assert   : std_logic;
    signal merge_bus_wen        : std_logic;
    signal merge_bus_waddr      : std_logic_vector(27 downto 0);
    signal merge_bus_wdata      : std_logic_vector(511 downto 0);
    
    signal fifo_wr_en           : std_logic;
    signal fifo_wr_data         : std_logic_vector(539 downto 0);
    signal fifo_rd_en           : std_logic;
    signal fifo_rd_data         : std_logic_vector(539 downto 0);
    signal fifo_full            : std_logic;
    signal fifo_alfull          : std_logic;
    signal fifo_empty           : std_logic;
    signal fifo_alempty         : std_logic;
    signal fifo_alfull_d1       : std_logic;
    signal fifo_alfull_rclk     : std_logic;
    signal app_wr_req           : std_logic;
    
    signal fifo_oflow           : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of iVID_DVALID         : signal is "true";
--    attribute mark_debug of iVID_FVH            : signal is "true";
--    attribute mark_debug of iVID_END            : signal is "true";
    
--    attribute mark_debug of iAUD_DVALID         : signal is "true";
--    attribute mark_debug of aud_dvalid_latch    : signal is "true";
--    attribute mark_debug of aud_dvalid          : signal is "true";
--    attribute mark_debug of aud_sample_cnt      : signal is "true";
    
--    attribute mark_debug of field2_first_line   : signal is "true";
--    attribute mark_debug of vid_act_eav         : signal is "true";
--    attribute mark_debug of vid_valid_cnt       : signal is "true";
--    attribute mark_debug of vid_buff_addr       : signal is "true";
--    attribute mark_debug of aud_buff_addr_st    : signal is "true";
--    attribute mark_debug of aud_buff_addr       : signal is "true";
--    attribute mark_debug of meta_buff_addr      : signal is "true";
       
--    attribute mark_debug of appd_packet         : signal is "true";
--    attribute mark_debug of appd_cnt            : signal is "true";
--    attribute mark_debug of aud_dvalid_assert   : signal is "true";
--    attribute mark_debug of meta_dvalid_assert  : signal is "true";
--    attribute mark_debug of metadata_dvalid     : signal is "true";
--   attribute mark_debug of iMETA_DAVLID        : signal is "true";
--    attribute mark_debug of iMETA_PAGE_EN       : signal is "true";
--    attribute mark_debug of merge_bus_wen       : signal is "true";
--    attribute mark_debug of merge_bus_waddr     : signal is "true";
--    attribute mark_debug of merge_bus_wdata     : signal is "true";
    
--    -- debug for audio storage
--    signal aud_data_smpl0       : std_logic_vector(15 downto 0);
--    signal aud_data_smpl1       : std_logic_vector(15 downto 0);
--    signal aud_data_last        : std_logic_vector(15 downto 0);
--    signal aud_data_first       : std_logic_vector(15 downto 0);
--    signal aud_sample_cnt_q     : std_logic_vector(11 downto 0);
--    signal aud_sample_inc_q     : std_logic_vector(15 downto 0);
--    signal aud_data_first_flag  : std_logic;
--    signal check_audio_data     : std_logic;
--    signal aud_data_inc_err     : std_logic;
--    signal aud_cross_page_err   : std_logic;
--    signal aud_sample_num_err   : std_logic;
    
--    attribute mark_debug of aud_data_smpl0      : signal is "true";
--    attribute mark_debug of aud_data_smpl1      : signal is "true";
--    attribute mark_debug of aud_data_last       : signal is "true";
--    attribute mark_debug of aud_data_first      : signal is "true";
--    attribute mark_debug of aud_sample_cnt_q    : signal is "true";
--    attribute mark_debug of aud_sample_inc_q    : signal is "true";
--    attribute mark_debug of aud_data_first_flag : signal is "true";
--    attribute mark_debug of check_audio_data    : signal is "true";
--    attribute mark_debug of aud_data_inc_err    : signal is "true";
--    attribute mark_debug of aud_cross_page_err  : signal is "true";
--    attribute mark_debug of aud_sample_num_err  : signal is "true";
        
begin
    
    -- Audio Delay Module
    audio_adjust_ctrl_inst: entity work.audio_adjust_ctrl
    port map(
        -- Control
        iAUD_ADJ_EN     => iAUD_ADJ_CTRL(7),
        iAUD_ADJ_POL    => iAUD_ADJ_CTRL(4),            -- delay polarity, '0' advance audio; '1' delay audio
        iAUD_ADJ_FRAME  => iAUD_ADJ_CTRL(3 downto 0),   -- audio adjust number in frame  
        -- Video Timing
        iVID_CLK        => iVID_CLK,
        iVID_FVH        => iVID_FVH,
        iVID_STD_I      => iVID_STD_I,
        iVID_END        => iVID_END,
        iVID_PAGE_NUM   => iVID_PAGE_NUM,
        -- Buffer Configuration
        iBUFF_MAX_PAGE  => iBUFF_MAX_PAGE,      -- max page number (frame or field)
        iBUFF_I_MODE    => iBUFF_I_MODE,        -- 00:Interleave, 01:Block, 10:Field
        -- Output
        oVID_PAGE_NUM   => vid_page_num,
        oAUD_PAGE_NUM   => aud_page_num,
        oVID_END_DLY    => vid_end_dly
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iRESET='1') then
                reset   <= '1';
            elsif (vid_end_dly='1') then
                reset   <= '0';
            end if;
        end if;
    end process;
    
    -- iAUD_DVALID could be asserted at the same time when vid_end_dly is asserted
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_dly='1' and iAUD_DVALID='1') then
                aud_dvalid_latch<= '1';
            else
                aud_dvalid_latch<= '0';
            end if;
            
            -- aud_dvalid is one or two clocks delayed to iAUD_DVALID
            if (iAUD_PAGE_EN='1') then
                aud_dvalid  <= (iAUD_DVALID and (not vid_end_dly)) or aud_dvalid_latch;
            else
                aud_dvalid  <= '0';
            end if;
            
            -- for interlaced video standard in interleave or block buffer mode, capture the metadata only in field 1
            if (iMETA_PAGE_EN='1') then
                if (iVID_STD_I='1' and iBUFF_I_MODE/="10") then     -- interleave or block buffer mode
                    metadata_dvalid <= iMETA_DAVLID and (not iVID_FVH(2));
                else
                    metadata_dvalid <= iMETA_DAVLID;
                end if;
            else
                metadata_dvalid <= '0';
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            fvh_d1  <= iVID_FVH;
            if (iVID_FVH(2)='1' and fvh_d1(2)='0') then -- assert at rising edge of F
                field2_first_line   <= '1';
            elsif (iVID_FVH(0)='1' and fvh_d1(0)='0') then  -- clear at EAV
                field2_first_line   <= '0';
            end if;
            -- EAV in the active area (rising edge of H, mask the first active EAV)
            if (iVID_FVH(0)='1' and fvh_d1(0)='0' and iVID_FVH(1)='0' and fvh_d1(1)='0') then
                vid_act_eav    <= '1';
            else
                vid_act_eav    <= '0';
            end if;
        end if;
    end process;
                
    -- Address Calculation
    curr_st_addr_vid    <= iBUFF_START_ADDR + iBUFF_PAGE_SIZE * vid_page_num;
    curr_st_addr_aud    <= curr_st_addr_vid + iVID_PAGE_SIZE;
    curr_st_addr_meta   <= curr_st_addr_aud + iAUD_PAGE_SIZE;
    adj_st_addr_aud     <= iBUFF_START_ADDR + iBUFF_PAGE_SIZE * aud_page_num + iVID_PAGE_SIZE;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_dly='1') then      -- this flag is asserted at 2 lines later of V rising edge
                vid_buff_addr   <= curr_st_addr_vid;
                aud_buff_addr_st<= adj_st_addr_aud; --curr_st_addr_aud;
                aud_buff_addr   <= adj_st_addr_aud; --curr_st_addr_aud;    -- because it is increased by iAUD_DVALID, therefore reset same as aud_buff_addr_st
                meta_buff_addr  <= curr_st_addr_meta;
                vid_valid_cnt   <= (others=>'0');
                -- used for SQ2HD converter mode
                sq2hd_line_id   <= '0';
                sq2hd_addr_odd  <= curr_st_addr_vid;
                if (iBUFF_QUAD_SQ='1') then -- SQD mode
                    sq2hd_addr_even <= curr_st_addr_vid + iVID_LINE_SIZE * conv_std_logic_vector(1080,11);
                elsif (iVID_STD_I='1' and iBUFF_I_MODE="10") then  -- UHD2HD is 1080i and capturing in field mode
                    sq2hd_addr_even <= curr_st_addr_vid + iVID_LINE_SIZE * conv_std_logic_vector(270,10);
                else                                                -- when UHD2HD is 1080p
                    sq2hd_addr_even <= curr_st_addr_vid + iVID_LINE_SIZE * conv_std_logic_vector(540,10);
                end if;
            else
                if (iBUFF_SQD2HD='1' or iBUFF_QUAD_SQ='1') then  -- SQ2HD converter mode or SQD mode
                    if (vid_act_eav='1') then
                        sq2hd_line_id   <= not sq2hd_line_id;
                        if (sq2hd_line_id='0') then -- end of odd line, calculate the next odd line address, load the address for even line
                            sq2hd_addr_odd  <= sq2hd_addr_odd + iVID_LINE_SIZE;
                            vid_buff_addr   <= sq2hd_addr_even;
                        else                        -- end of even line, calculate the next even line address, load the address for odd line
                            sq2hd_addr_even <= sq2hd_addr_even + iVID_LINE_SIZE;
                            vid_buff_addr   <= sq2hd_addr_odd;
                        end if;
                    elsif (iVID_DVALID='1') then
                        vid_buff_addr   <= vid_buff_addr + "1000";
                    end if;
                elsif (iVID_STD_I='1' and iBUFF_I_MODE="00") then  -- interlace storage mode
                    if (field2_first_line='1') then
                        vid_buff_addr   <= curr_st_addr_vid + iVID_LINE_SIZE;
                    elsif (vid_act_eav='1') then
                        vid_buff_addr   <= vid_buff_addr + iVID_LINE_SIZE;
                    elsif (iVID_DVALID='1') then
                        vid_buff_addr   <= vid_buff_addr + "1000";
                    end if;
                else    -- other format
                    if (iVID_DVALID='1') then
                        vid_buff_addr   <= vid_buff_addr + "1000";
                    end if;
                end if;
                
                if (iAUD_DVALID='1') then
                    aud_buff_addr   <= aud_buff_addr + "1000";
                end if;
                
            end if;
        end if;
    end process;
    
    -- bus merage
    -- add audio header
    -- append extra packets (512B)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_dly='1') then      
                -- when this asserted, definitely there is no any other data (audio data is already delayed)
                if (iAUD_PAGE_EN='1') then
                    merge_bus_waddr <= aud_buff_addr_st;
                else    -- when audio is disabled, the address is set to end of the DDR memory, used for command appending purpose
                    merge_bus_waddr <= x"FFFFFC0";
                end if;
                merge_bus_wen       <= '1';
                merge_bus_wdata     <= (others=>'0');
                merge_bus_wdata(11 downto 0)    <= aud_sample_cnt;
                merge_bus_wdata(31 downto 16)   <= iAUD_PRES;
                aud_sample_cnt      <= (others=>'0');
                appd_packet         <= '1';
                appd_cnt            <= (others=>'0');
            elsif (appd_packet='1') then    -- append extra packets at end, to make sure all the data within current frame could be pushed out
                merge_bus_wen   <= '1';
                appd_cnt        <= appd_cnt + '1';
                if (appd_cnt="11111") then
                    appd_packet <= '0';
                end if;
                if (aud_dvalid='1') then    -- hold aud_dvalid flag, it is expected at most there is only one aud_dvalid during the append state
                    aud_dvalid_assert   <= '1';
                end if;
            else    -- there is enough interval among each type of valid, the worst case is at 4K YUVA10b that the min internal between two iVID_DVALID are three clocks 
                if (iVID_DVALID='1') then
                    merge_bus_wen       <= '1';
                    merge_bus_waddr     <= vid_buff_addr;
                    merge_bus_wdata     <= iVID_DATA;
                    aud_dvalid_assert   <= aud_dvalid;
                    meta_dvalid_assert  <= metadata_dvalid;
                elsif (aud_dvalid='1' or aud_dvalid_assert='1') then
                    aud_dvalid_assert   <= '0';
                    merge_bus_wen       <= '1';
                    merge_bus_waddr     <= aud_buff_addr;
                    merge_bus_wdata     <= iAUD_DATA;
                    meta_dvalid_assert  <= metadata_dvalid or meta_dvalid_assert;
                    aud_sample_cnt      <= aud_sample_cnt + '1';
                elsif (metadata_dvalid='1' or meta_dvalid_assert='1') then
                    meta_dvalid_assert  <= '0';
                    merge_bus_wen       <= '1';
                    merge_bus_waddr     <= meta_buff_addr + (iMETA_DATA_INDEX & "000");
                    merge_bus_wdata     <= iMETA_DATA;
                else
                    merge_bus_wen       <= '0';
                end if;
            end if;
        end if;
    end process;
    
    fifo_wr_en  <= merge_bus_wen;
    fifo_wr_data<= merge_bus_waddr & merge_bus_wdata;
    fifo_rd_en  <= iAPP_WR_ACK;
    data_buffer: entity work.async_fifo_firstfall
    generic map(
        gRAM_TYPE               => "block",
        gFIFO_DEPTH_LOG2        => 8,               -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        gFIFO_WIDTH             => (28+512),      
        gALMOST_FULL_OFFSET     => (2**8-32),       -- offset to full status
        gALMOST_EMPTY_OFFSET    => 5                -- offset to empty status
    )
    port map(
        iRST            => reset,                   -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iVID_CLK,         
        iWR_EN          => fifo_wr_en,          
        iWR_DIN         => fifo_wr_data,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => fifo_rd_en,    
        oRD_DOUT        => fifo_rd_data,
        
        oFULL           => fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => fifo_alempty
    );
    -- request
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            fifo_alfull_d1  <= fifo_alfull; -- latch the alfull flag under write clock to eliminate the glitch from combinational logic
        end if;
    end process;
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            fifo_alfull_rclk<= fifo_alfull_d1;
            if (fifo_alempty='1') then
                app_wr_req  <= '0';
            elsif (fifo_alfull_rclk='1') then
                app_wr_req  <= '1';
            end if;
        end if;
    end process;
    oAPP_WR_REQ     <= app_wr_req;
    oAPP_WR_ADDR    <= fifo_rd_data(539 downto 512);
    oAPP_WR_DATA    <= fifo_rd_data(511 downto 0);
    
    -- Error Detection
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (reset='1') then
                fifo_oflow  <= '0';
            elsif (fifo_full='1' and fifo_wr_en='1') then
                fifo_oflow  <= '1';
            end if;
        end if;
    end process;
    oERR_BANDWIDTH  <= fifo_oflow;
    
--    -----------------------------------------------------
--    -- Debug for audio data
--    -----------------------------------------------------
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (vid_end_dly='0' and appd_packet='0' and iVID_DVALID='0' and (aud_dvalid='1' or aud_dvalid_assert='1')) then
--                aud_data_smpl0  <= iAUD_DATA(23 downto 8);
--                aud_data_smpl1  <= aud_data_smpl0;
--            end if;
--        end if;
--    end process;
                        
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (vid_end_dly='1') then
--                -- at this moment, merge_bus_wdata should be the audio data, no video data.
--                aud_data_last       <= merge_bus_wdata(23 downto 8);
--                aud_sample_cnt_q    <= aud_sample_cnt;
--                aud_sample_inc_q    <= merge_bus_wdata(23 downto 8) - aud_data_first;
--            end if;
            
--            if (vid_end_dly='1') then
--                aud_data_first_flag <= '1';
--                check_audio_data    <= '0';
--            elsif (appd_packet='0' and (aud_dvalid='1' or aud_dvalid_assert='1')) then  -- the first audio data
--                aud_data_first_flag <= '0';
--                if (aud_data_first_flag='1') then
--                    aud_data_first  <= iAUD_DATA(23 downto 8);
--                    check_audio_data<= '1';
--                else
--                    check_audio_data<= '0';
--                end if;
--            else
--                check_audio_data    <= '0';
--            end if;
--        end if;
--    end process;
    
--    process(iVID_CLK)
--    begin
--        if (iVID_CLK'event and iVID_CLK='1') then
--            if (aud_data_smpl0/=(aud_data_smpl1+'1')) then
--                aud_data_inc_err    <= '1';
--            else
--                aud_data_inc_err    <= '0';
--            end if;
            
--            if (check_audio_data='1') then
--                if (aud_data_first/=(aud_data_last+'1')) then
--                    aud_cross_page_err  <= '1';
--                else
--                    aud_cross_page_err  <= '0';
--                end if;
--            else
--                aud_cross_page_err  <= '0';
--            end if;
            
--            if (check_audio_data='1') then
--                if (("0000" & aud_sample_cnt_q)/=(aud_sample_inc_q + '1')) then
--                    aud_sample_num_err  <= '1';
--                else
--                    aud_sample_num_err  <= '0';
--                end if;
--            else
--                aud_sample_num_err  <= '0';
--            end if;
--        end if;
--    end process;
    
end rtl;
