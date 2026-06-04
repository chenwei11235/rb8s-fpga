
--*******************************************************************************************************************
--  Description:
--      Generate PPS signal based on video frame reset
--      Note: the downstream module MUST have tolerance window by using this PPS signal
--            if the iCLK_148M is 148.35MHz, then the PPS signal is 1.001s
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/13  ZK          First draft
--  1.2     2019/01/23  ZK          Align freerun PPS to video PPS when sync is available
--  1.3     2019/04/05  ZK          Optimize the mechanism to avoid discontinuity of pps_freerun to pps_refvid
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity vid_pps_gen is
port (
    iCLK_148M       : in    std_logic;      -- 148.5MHz or 148.35MHz
    iFREE_RUN       : in    std_logic;      -- '1' to set PPS freerun
    iREF_FVH        : in    std_logic_vector(2 downto 0);
    iREF_STD        : in    std_logic_vector(8 downto 0);
    oPPS_OUT        : out   std_logic
);
end vid_pps_gen;

architecture RTL of vid_pps_gen is

    signal ref_std_i        : std_logic;
    signal ref_frm_cnt_top  : std_logic_vector(5 downto 0);
                       
    signal ref_v_d1         : std_logic;
    signal ref_v_d2         : std_logic;
    signal ref_v_dn         : std_logic;
    signal ref_f_d1         : std_logic;
    signal ref_f_dly        : std_logic_vector(15 downto 0);
    signal ref_f_in         : std_logic;
    signal ref_frm_start    : std_logic;
    signal ref_frm_cnt      : std_logic_vector(5 downto 0);
    signal pps_refvid       : std_logic;
    signal pps_refvid_d1    : std_logic;
    signal pps_refvid_up    : std_logic;
    
    signal free_run_en      : std_logic;
    signal free_run_rst     : std_logic;                    
    signal free_pixel_cnt   : std_logic_vector(11 downto 0);
    signal free_line_flag   : std_logic;
    signal free_line_cnt    : std_logic_vector(10 downto 0);
    signal free_frame_flag  : std_logic;
    signal free_frm_start   : std_logic;
    signal free_frm_cnt     : std_logic_vector(5 downto 0);
    signal free_pps_flag    : std_logic;
    signal pps_freerun      : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of ref_v_d1        : signal is "true";
--    attribute mark_debug of ref_f_d1        : signal is "true";
--    attribute mark_debug of ref_v_dn        : signal is "true";
--    attribute mark_debug of ref_f_in        : signal is "true";
--    attribute mark_debug of ref_frm_start   : signal is "true";
--    attribute mark_debug of ref_frm_cnt     : signal is "true";
--    attribute mark_debug of pps_refvid      : signal is "true";
--    attribute mark_debug of pps_refvid_up   : signal is "true";
    
--    attribute mark_debug of free_run_en     : signal is "true";
--    attribute mark_debug of free_run_rst    : signal is "true";
--    attribute mark_debug of free_pixel_cnt  : signal is "true";
--    attribute mark_debug of free_line_flag  : signal is "true";
--    attribute mark_debug of free_line_cnt   : signal is "true";
--    attribute mark_debug of free_frame_flag : signal is "true";
--    attribute mark_debug of free_frm_start  : signal is "true";
--    attribute mark_debug of free_frm_cnt    : signal is "true";
--    attribute mark_debug of free_pps_flag   : signal is "true";
--    attribute mark_debug of pps_freerun     : signal is "true";
    
--    attribute mark_debug of oPPS_OUT        : signal is "true";
        
begin
    
    -- Video Standard
    -- b4: interlace format
    -- b[3:0]: frame rate -- 0x2 = 23fps
                          -- 0x3 = 24fps
                          -- 0x5 = 25fps
                          -- 0x6 = 29fps
                          -- 0x7 = 30fps
                          -- 0x9 = 50fps
                          -- 0xA = 59fps
                          -- 0xB = 60fps    
    ref_std_i       <= iREF_STD(4);
    ref_frm_cnt_top <= conv_std_logic_vector(24-1,6) when iREF_STD(3 downto 0)=x"2" or iREF_STD(3 downto 0)=x"3" else
                       conv_std_logic_vector(25-1,6) when iREF_STD(3 downto 0)=x"5"else
                       conv_std_logic_vector(30-1,6) when iREF_STD(3 downto 0)=x"6" or iREF_STD(3 downto 0)=x"7" else
                       conv_std_logic_vector(50-1,6) when iREF_STD(3 downto 0)=x"9" else
                       conv_std_logic_vector(60-1,6) when iREF_STD(3 downto 0)=x"A" or iREF_STD(3 downto 0)=x"B" else
                       (others=>'0');
                       
    ---------------------------------------------------------
    -- Video PPS
    ---------------------------------------------------------
    -- for interlaced standard, PPS asserted at V falling edge and F='0'; 
    -- for progressive standard, PPS asserted at V falling edge
    -- Note: for LMH1981, the F alters to '1' at V falling edge in field 1, which is opposited to SDI.
    --       To handle different scenarios, F bit is delayed several clocks therefore for LMH1981 
    --       the F is still '0' at V falling edge
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            ref_v_d1    <= iREF_FVH(1);
            ref_v_d2    <= ref_v_d1;
            ref_v_dn    <= (not ref_v_d1) and ref_v_d2;
            
            ref_f_d1    <= iREF_FVH(2);
            ref_f_dly   <= ref_f_dly(ref_f_dly'high-1 downto 0) & ref_f_d1;
            ref_f_in    <= ref_f_dly(ref_f_dly'high);
        end if;
    end process;
    
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (ref_std_i='1') then
                ref_frm_start   <= ref_v_dn and (not ref_f_in);
            else
                ref_frm_start   <= ref_v_dn;
            end if;
        end if;
    end process;
 
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (ref_frm_start='1') then
                if (ref_frm_cnt=ref_frm_cnt_top) then
                    ref_frm_cnt <= (others=>'0');
                    pps_refvid  <= '1';
                else
                    ref_frm_cnt <= ref_frm_cnt + '1';
                    pps_refvid  <= '0';
                end if;
            end if;
        end if;
    end process;
                           
    ---------------------------------------------------------
    -- Freerun PPS
    ---------------------------------------------------------
    -- if iCLK_148M is 148.5MHz, then the PPS is 1s
    -- if iCLK_148M is 148.35MHz, then the PPS is 1.001s
    -- divide_cnt=2200x1125x60 
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            free_run_en     <= iFREE_RUN;
            pps_refvid_d1   <= pps_refvid;
        end if;
    end process;
    pps_refvid_up   <= pps_refvid and (not pps_refvid_d1);
    free_run_rst    <= (not free_run_en) and pps_refvid_up;
        
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (free_run_rst='1') then
                free_pixel_cnt  <=conv_std_logic_vector(2,12);
            elsif (free_line_flag='1') then
                free_pixel_cnt  <= (others=>'0');
            else
                free_pixel_cnt  <= free_pixel_cnt + '1';
            end if;
        end if;
    end process;
    free_line_flag  <= '1' when free_pixel_cnt=conv_std_logic_vector(2200-1,12) else '0';
    
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (free_run_rst='1') then
                free_line_cnt   <= (others=>'0');
            elsif (free_line_flag='1') then
                if (free_frame_flag='1') then
                    free_line_cnt   <= (others=>'0');
                else
                    free_line_cnt   <= free_line_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    free_frame_flag <= '1' when free_line_cnt=conv_std_logic_vector(1125-1,11) else '0';

    free_frm_start  <= free_line_flag and free_frame_flag;
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (free_run_rst='1') then
                free_frm_cnt<= (others=>'0');
            elsif (free_frm_start='1') then
                if (free_pps_flag='1') then
                    free_frm_cnt<= (others=>'0');
                else
                    free_frm_cnt<= free_frm_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    free_pps_flag   <= '1' when free_frm_cnt=conv_std_logic_vector(60-1,6) else '0';
    
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (free_frm_cnt=conv_std_logic_vector(0,6)) then
                pps_freerun <= '1';
            else
                pps_freerun <= '0';
            end if;
        end if;
    end process;
    
    ---------------------------------------------------------
    -- Multiplexing
    ---------------------------------------------------------
    process(iCLK_148M)
    begin
        if (iCLK_148M'event and iCLK_148M='1') then
            if (iFREE_RUN='1') then
                oPPS_OUT    <= pps_freerun;
            else
                oPPS_OUT    <= pps_refvid;
            end if;
        end if;
    end process;
        
end RTL;
