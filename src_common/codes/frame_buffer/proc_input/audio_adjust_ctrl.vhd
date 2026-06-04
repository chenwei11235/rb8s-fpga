--*******************************************************************************************************************
-- Description:
--
--      Adjust video or audio page number to delay video or audio
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/12  ZK          Initial version
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity audio_adjust_ctrl is
port (
    -- Control
    iAUD_ADJ_EN     : in    std_logic;
    iAUD_ADJ_POL    : in    std_logic;                      -- delay polarity, '0' delay video; '1' delay audio
    iAUD_ADJ_FRAME  : in    std_logic_vector(3 downto 0);   -- audio adjust number in frame  
    -- Video Timing
    iVID_CLK        : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD_I      : in    std_logic;
    iVID_END        : in    std_logic;
    iVID_PAGE_NUM   : in    std_logic_vector(3 downto 0);
    -- Buffer Configuration
    iBUFF_MAX_PAGE  : in    std_logic_vector(3 downto 0);   -- max page number (frame or field)
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);   -- 00:Interleave, 01:Block, 10:Field
    -- Output
    oVID_PAGE_NUM   : out   std_logic_vector(3 downto 0);   -- adjusted video page number
    oAUD_PAGE_NUM   : out   std_logic_vector(3 downto 0);   -- adjusted audio page number
    oVID_END_DLY    : out   std_logic
);
end audio_adjust_ctrl;

architecture rtl of audio_adjust_ctrl is

    signal vid_f_d1             : std_logic;
    signal vid_v_d1             : std_logic;
    signal vid_v_d2             : std_logic;
    signal vid_v_up             : std_logic;
    signal vid_start            : std_logic;
    signal vid_end_d1           : std_logic;
    signal vid_end_d2           : std_logic;
    signal vid_end_d3           : std_logic;
    
    signal aud_adj_pol_frame    : std_logic_vector(4 downto 0);
    signal aud_adj_pol_frame_d1 : std_logic_vector(4 downto 0);
    signal aud_adj_stable_cnt   : std_logic_vector(2 downto 0);
    signal aud_adj_pol_flt      : std_logic;
    signal aud_adj_frm_flt      : std_logic_vector(3 downto 0);
    signal aud_adj_value        : std_logic_vector(4 downto 0);
    signal aud_adj_out_range    : std_logic;
    
    signal buf_page_over        : std_logic;
    signal buf_page_sum         : std_logic_vector(4 downto 0); 
    signal buf_page_num_ext     : std_logic_vector(4 downto 0);
    signal vid_page_num         : std_logic_vector(3 downto 0);
    signal aud_page_num         : std_logic_vector(3 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of iAUD_ADJ_EN         : signal is "true";
--    attribute mark_debug of iAUD_ADJ_POL        : signal is "true";
--    attribute mark_debug of iAUD_ADJ_FRAME      : signal is "true";
--    attribute mark_debug of iVID_FVH            : signal is "true";
--    attribute mark_debug of iVID_END            : signal is "true";
--    attribute mark_debug of iVID_PAGE_NUM       : signal is "true";
--    attribute mark_debug of iBUFF_MAX_PAGE      : signal is "true";
--    attribute mark_debug of iBUFF_I_MODE        : signal is "true";
    
--    attribute mark_debug of vid_start           : signal is "true";
--    attribute mark_debug of aud_adj_stable_cnt  : signal is "true";
--    attribute mark_debug of aud_adj_pol_flt     : signal is "true";
--    attribute mark_debug of aud_adj_frm_flt      : signal is "true";
--    attribute mark_debug of aud_adj_value       : signal is "true";
--    attribute mark_debug of aud_adj_out_range   : signal is "true";
--    attribute mark_debug of buf_page_over       : signal is "true";
--    attribute mark_debug of buf_page_num_ext    : signal is "true";
--    attribute mark_debug of vid_page_num        : signal is "true";
--    attribute mark_debug of aud_page_num        : signal is "true";
            
begin

    -- Latch in and Anti-Shaking (4 frames stable)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_f_d1    <= iVID_FVH(2);
            vid_v_d1    <= iVID_FVH(1);
            vid_v_d2    <= vid_v_d1;
            vid_v_up    <= vid_v_d1 and (not vid_v_d2);
            vid_start   <= vid_v_up and (not (vid_f_d1 xor iVID_STD_I));
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_start='1') then
                aud_adj_pol_frame   <= iAUD_ADJ_POL & iAUD_ADJ_FRAME;
                aud_adj_pol_frame_d1<= aud_adj_pol_frame;
                if (aud_adj_pol_frame/=aud_adj_pol_frame_d1) then
                    aud_adj_stable_cnt  <= (others=>'0');
                elsif (aud_adj_stable_cnt(2)='0') then
                    aud_adj_stable_cnt  <= aud_adj_stable_cnt + '1';
                end if;
                
                if (aud_adj_stable_cnt(2)='1') then
                    aud_adj_pol_flt <= aud_adj_pol_frame_d1(4);
                    aud_adj_frm_flt <= aud_adj_pol_frame_d1(3 downto 0);
                end if;
            end if;
        end if;
    end process;
    -- convert to field number for field mode in interlaced video standard
    aud_adj_value       <= (aud_adj_frm_flt & '0') when (iVID_STD_I='1' and iBUFF_I_MODE="10") else ('0' & aud_adj_frm_flt);
    aud_adj_out_range   <= '1' when aud_adj_value>('0' & iBUFF_MAX_PAGE) else '0';
    
    -- video/audio page number calculation
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_end_d1  <= iVID_END;
            vid_end_d2  <= vid_end_d1;
            vid_end_d3  <= vid_end_d2;
        end if;
    end process;
    oVID_END_DLY    <= vid_end_d3;
    
    buf_page_sum    <= ('0' & iVID_PAGE_NUM) + aud_adj_value;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_END='1') then
                if (buf_page_sum>('0' & iBUFF_MAX_PAGE)) then
                    buf_page_over   <= '1';
                else
                    buf_page_over   <= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_d1='1') then
                if (buf_page_over='0') then
                    buf_page_num_ext<= ('0' & iVID_PAGE_NUM) + aud_adj_value ;
                else
                    buf_page_num_ext<= ('0' & iVID_PAGE_NUM) + aud_adj_value - "00001" -('0' & iBUFF_MAX_PAGE) ;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_d2='1') then
                if (iAUD_ADJ_EN='0' or aud_adj_out_range='1') then
                    vid_page_num    <= iVID_PAGE_NUM;
                    aud_page_num    <= iVID_PAGE_NUM;
                else
                    if (aud_adj_pol_flt='0') then   -- delay video
                        vid_page_num    <= buf_page_num_ext(3 downto 0);
                        aud_page_num    <= iVID_PAGE_NUM;
                    else                            -- delay audio
                        vid_page_num    <= iVID_PAGE_NUM;
                        aud_page_num    <= buf_page_num_ext(3 downto 0);
                    end if;
                end if;
            end if;
        end if;
    end process;
    oVID_PAGE_NUM   <= vid_page_num;
    oAUD_PAGE_NUM   <= aud_page_num;     
            
end rtl;
