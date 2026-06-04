--*******************************************************************************************************************
-- Description:
--      该模块用于产生插入辅助数据的起始位置的标识位 （oSPACE_START）
--      为节省资源，该模块有以下限制：
--          1. 只考虑插入在Horizontal Active Area （即SAV后）
--          2. 默认为SAV后无任何其它辅助数据。如果有，则会被本模块的数据覆盖掉。
--      
--      辅助数据插入行的范围：
--      Standards   field 1     field 2
--      525i:       11 - 19     264 - 272
--      625i:       7 - 22      314 - 329
--      720p:       8 - 25          NA   
--      1080i:      8 - 20      564 - 576
--      1080p/4K:   8 - 41          NA
--      注：4K格式时，无论12G或者四线，辅助数据均只插在link 1 video stream中（即1080p格式）
--
--      处理延时： 1 clock （with iVID_CE）
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/XX/XX  XX          Initial version        
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity meta_space is
port (
    -- video timing
    iVID_CLK    : in    std_logic;                      -- video clock
    iVID_CE     : in    std_logic;                      -- 27M/74M/148M
    iVID_FVH    : in    std_logic_vector(2 downto 0);   -- video FHV signal, Falling of H should be aligned to the first active video pixel
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- 10b for SD; 20b for HD/3G;
    iVID_STD    : in    std_logic_vector(8 downto 0);   -- video standard
    -- controls
    iEMB_EN     : in    std_logic;                      -- frame-accurated control for enabling metdata insertion
    iEMB_FIELD  : in    std_logic;                      -- '0' insert in field one; '1' insert in both fields
    iEMB_LINE   : in    std_logic_vector(5 downto 0);   -- specify the metadata location,for both fields when iMETA_EMB_FIELD='1' 
    -- flag out
    oSPACE_START: out   std_logic;  -- one clock high to indicate where the first data of ANC packet (TRS 0x000) should be located
    oVID_FVH    : out   std_logic_vector(2 downto 0);   -- delayed output, aligned to oSPACE_START
    oVID_DATA   : out   std_logic_vector(19 downto 0)   -- delayed output, aligned to oSPACE_START
);
end meta_space;

architecture rtl of meta_space is    

    signal vid_std_i        : std_logic;
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal h_bit_up         : std_logic;
    signal v_bit_up         : std_logic;
    signal vid_frm_st       : std_logic;
    signal horz_act_st      : std_logic;
    
    signal vid_line_top     : std_logic_vector(11 downto 0);
    signal vid_line_cnt     : std_logic_vector(11 downto 0);
    signal vid_line_cnt_f2  : std_logic_vector(11 downto 0);
    signal emb_line         : std_logic_vector(11 downto 0);
    
    signal emb_space_field1 : std_logic;
    signal emb_space_field2 : std_logic;
    signal space_start      : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CE         : signal is "true";
--    attribute mark_debug of oSPACE_START    : signal is "true";
--    attribute mark_debug of oVID_FVH        : signal is "true";
--    attribute mark_debug of oVID_DATA       : signal is "true";
--    attribute mark_debug of vid_line_cnt    : signal is "true";
--    attribute mark_debug of emb_space_field1: signal is "true";
--    attribute mark_debug of emb_space_field2: signal is "true";
    
begin
    
    vid_std_i   <= get_vid_std_i(iVID_STD);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH;
            end if;
        end if;
    end process;
    h_bit_up        <= iVID_FVH(0) and (not vid_fvh_d1(0)); -- EAV
    v_bit_up        <= iVID_FVH(1) and (not vid_fvh_d1(1));
    vid_frm_st      <= v_bit_up and (not (iVID_FVH(2) xor vid_std_i));
    horz_act_st     <= (not iVID_FVH(0)) and vid_fvh_d1(0); -- horizontal area start
    
    -- video line number
    vid_line_top    <= get_frame_line_num(iVID_STD);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (vid_frm_st='1') then
                    vid_line_cnt    <= get_frame_start_line(iVID_STD);
                elsif (h_bit_up='1') then
                    if (vid_line_cnt=vid_line_top) then
                        vid_line_cnt    <= conv_std_logic_vector(1,12);
                    else
                        vid_line_cnt    <= vid_line_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    vid_line_cnt_f2 <= field2_line_number(iVID_STD,vid_line_cnt);
    emb_line        <= "000000" & iEMB_LINE;
    
    -- location flag for field 1 and field 2
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (vid_line_cnt=emb_line) then
                    emb_space_field1    <= '1';
                else
                    emb_space_field1    <= '0';
                end if;
                
                if (vid_line_cnt_f2=emb_line and vid_std_i='1' and iEMB_FIELD='1') then
                    emb_space_field2    <= '1';
                else
                    emb_space_field2    <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- since vid_line_cnt alteras at EAV while space_start is only considered at horizaontal active area (after SAV),
    -- therefore it is not necessary to worry about the processing delay for generating emb_space_field1 and emb_space_field2
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                space_start     <= iEMB_EN and horz_act_st and (emb_space_field1 or emb_space_field2);
            end if;
        end if;
    end process;
    oSPACE_START    <= space_start;
    
    -- one clock delayed to aligned to oSPACE_START
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH    <= iVID_FVH;
                oVID_DATA   <= iVID_DATA;
            end if;
        end if;
    end process;
        
end rtl;
