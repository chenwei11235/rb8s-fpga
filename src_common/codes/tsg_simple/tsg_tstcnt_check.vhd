
--*******************************************************************************************************************
--  Description:
--      Check the data validity for tsg_simple block in test counter mode
--      Note: The SD bus must be 20b width with 13.5MHz clock enable
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/04  ZK          First draft
--  1.2     2018/01/10  ZK          Add port oDATA_ERR_s
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity tsg_tstcnt_check is
port (
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;                       -- 13M5/74M/148M
    iVID_DATA   : in    std_logic_vector(19 downto 0);  -- b[19:10] for Y, b[9:0] for C
    iVID_ALPHA  : in    std_logic_vector(9 downto 0);   -- alpha
    iVID_FVH    : in    std_logic_vector(2 downto 0);   -- low of H for horizontal active area 
    iERR_CLR    : in    std_logic;                       -- active high to clear the error status
    oDATA_ERR   : out   std_logic_vector(4 downto 0);   -- latched data error flag 
    oDATA_ERR_s : out   std_logic_vector(4 downto 0)    -- real time data error flag
);
end tsg_tstcnt_check;

architecture RTL of tsg_tstcnt_check is
    
    signal vid_fvh_d1           : std_logic_vector(2 downto 0);
    signal f_bit                : std_logic;
    signal v_bit                : std_logic;
    signal h_bit                : std_logic;
    signal v_bit_d1             : std_logic;
    signal h_bit_d1             : std_logic;
    signal f_bit_last           : std_logic;
    signal s_interlace          : std_logic;
    signal frame_start          : std_logic;
    signal line_start           : std_logic;
    
    signal std_scan             : integer range 0 to 4;
    signal std_scan_next        : integer range 0 to 4;
    signal line_cnt             : std_logic_vector(10 downto 0);
    type tLINE_INFO is array (0 to 4) of std_logic_vector(10 downto 0);
    signal line_cnt_top         : tLINE_INFO;
    signal frame_start_line     : tLINE_INFO;
    signal frame_end_line       : tLINE_INFO;
 
    signal active_start         : std_logic;
    signal active_area          : std_logic;
    signal cb0_cr1              : std_logic;
    signal vid_pixel_cnt        : std_logic_vector(6 downto 0);
    signal vid_line_cnt         : std_logic_vector(10 downto 0);
    signal vid_line_flag        : std_logic;
    signal vid_frm_cnt          : std_logic_vector(2 downto 0);

    signal active_start_d1      : std_logic;
    signal active_area_d1       : std_logic;
    signal pixel_cnt_first_err  : std_logic;
    signal pixel_cnt_inc_err    : std_logic;
    signal line_cnt_err         : std_logic;
    signal vid_frm_cnt_curr     : std_logic_vector(2 downto 0);
    signal frm_cnt_err          : std_logic;
    signal alpha_data_err       : std_logic;
    signal data_err             : std_logic_vector(4 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of iVID_CLK_EN         : signal is "true";
--    attribute mark_debug of iVID_DATA           : signal is "true";
--    attribute mark_debug of iVID_FVH            : signal is "true";
--    attribute mark_debug of s_interlace         : signal is "true";
--    attribute mark_debug of frame_start         : signal is "true";
--    attribute mark_debug of line_start          : signal is "true";
--    attribute mark_debug of std_scan            : signal is "true";
--    attribute mark_debug of line_cnt            : signal is "true";
    
--    attribute mark_debug of active_start        : signal is "true";
--    attribute mark_debug of active_area         : signal is "true";
--    attribute mark_debug of cb0_cr1             : signal is "true";
--    attribute mark_debug of vid_pixel_cnt       : signal is "true";
--    attribute mark_debug of vid_line_cnt        : signal is "true";
--    attribute mark_debug of vid_line_flag       : signal is "true";
--    attribute mark_debug of vid_frm_cnt         : signal is "true";
--    attribute mark_debug of vid_frm_cnt_curr    : signal is "true";
    
--    attribute mark_debug of active_start_d1     : signal is "true";
--    attribute mark_debug of active_area_d1      : signal is "true";
--    attribute mark_debug of pixel_cnt_first_err : signal is "true";
--    attribute mark_debug of pixel_cnt_inc_err   : signal is "true";
--    attribute mark_debug of line_cnt_err        : signal is "true";
--    attribute mark_debug of frm_cnt_err         : signal is "true";
    
--    attribute mark_debug of data_err            : signal is "true";
                    
begin

    ---------------------------------------------
    --  Video Standard Detection
    ---------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_fvh_d1  <= iVID_FVH;
            end if;
        end if;
    end process;
    f_bit   <= iVID_FVH(2);
    v_bit   <= iVID_FVH(1);
    h_bit   <= iVID_FVH(0);
    v_bit_d1<= vid_fvh_d1(1);
    h_bit_d1<= vid_fvh_d1(0);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                -- interlace video standard detection
                if (v_bit='0' and v_bit_d1='1') then    -- active video
                    f_bit_last  <= f_bit;
                    s_interlace <= f_bit_last xor f_bit;
                end if;
            end if;
        end if;
    end process;
    frame_start <= (not v_bit_d1) and v_bit and (not (s_interlace xor f_bit));  -- asserted at EAV
    line_start  <= (not h_bit_d1) and h_bit;    -- EAV
    
    -- video standard detection
    std_scan_next   <= 0 when std_scan=4 else std_scan+1;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (frame_start='1') then
                    if (line_cnt=frame_end_line(std_scan)) then     -- correct standard
                        if (std_scan=3 or std_scan=4) then  -- 1080i or 1080p
                            if (s_interlace='1') then
                                std_scan    <= 3;
                                line_cnt    <= frame_start_line(3);
                            else
                                std_scan    <= 4;
                                line_cnt    <= frame_start_line(4);
                            end if;
                        else
                            std_scan    <= std_scan;
                            line_cnt    <= frame_start_line(std_scan);
                        end if;
                    else                                            -- incorrect standard
                        std_scan    <= std_scan_next;
                        line_cnt    <= frame_start_line(std_scan_next);
                    end if;
                elsif (line_start='1') then
                    if (line_cnt=line_cnt_top(std_scan)) then
                        line_cnt    <= conv_std_logic_vector(1,11);
                    else
                        line_cnt    <= line_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    line_cnt_top(0)     <= conv_std_logic_vector(525,11);   -- 525i
    line_cnt_top(1)     <= conv_std_logic_vector(625,11);   -- 625i
    line_cnt_top(2)     <= conv_std_logic_vector(750,11);   -- 720p
    line_cnt_top(3)     <= conv_std_logic_vector(1125,11);  -- 1080i/1080psf
    line_cnt_top(4)     <= conv_std_logic_vector(1125,11);  -- 1080p
    frame_start_line(0) <= conv_std_logic_vector(1,11);     -- 525i
    frame_start_line(1) <= conv_std_logic_vector(624,11);   -- 625i
    frame_start_line(2) <= conv_std_logic_vector(746,11);   -- 720p
    frame_start_line(3) <= conv_std_logic_vector(1124,11);  -- 1080i/1080psf
    frame_start_line(4) <= conv_std_logic_vector(1122,11);  -- 1080p
    frame_end_line(0)   <= conv_std_logic_vector(525,11);   -- 525i
    frame_end_line(1)   <= conv_std_logic_vector(623,11);   -- 625i
    frame_end_line(2)   <= conv_std_logic_vector(745,11);   -- 720p
    frame_end_line(3)   <= conv_std_logic_vector(1123,11);  -- 1080i/1080psf
    frame_end_line(4)   <= conv_std_logic_vector(1121,11);  -- 1080p
    
    ---------------------------------------------
    --  Data Validity
    ---------------------------------------------
    --  Y:  b9=not b8
    --      b[8:2]= pixel_cnt_mod128
    --      b[1:0]= 00b
    --  Cb: b9=not b8
    --      b[8:2]= line counter (LSB 7b)
    --      b[1:0]= 00b
    --  Cr: b9=not b8
    --      b[8:6]= frame_cnt_mod8
    --      b[5:2]= line counter (MSB 4b)
    --      b[1:0]= 00b
    
    active_start    <= (not h_bit) and h_bit_d1;    -- SAV
    active_area     <= (not h_bit) and (not v_bit);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (active_start='1') then
                    cb0_cr1 <= '1';     -- aligned with iVID_DATA
                else
                    cb0_cr1 <= not cb0_cr1;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (active_area='1') then
                    vid_pixel_cnt   <= iVID_DATA(18 downto 12);
                    if (cb0_cr1='0') then
                        vid_line_cnt(6 downto 0)    <= iVID_DATA(8 downto 2);
                        vid_line_flag               <= '0';
                    else
                        vid_line_cnt(10 downto 7)   <= iVID_DATA(5 downto 2);
                        vid_line_flag               <= '1';
                        vid_frm_cnt                 <= iVID_DATA(8 downto 6);
                    end if;
                end if;
            end if;
        end if;     
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                active_start_d1 <= active_start;
                active_area_d1  <= active_area;
                
                if (active_start_d1='1' and active_area_d1='1') then
                    if (vid_pixel_cnt="0000000") then
                        pixel_cnt_first_err <= '0';
                    else
                        pixel_cnt_first_err <= '1';
                    end if;
                else
                    pixel_cnt_first_err <= '0';
                end if;
                
                if (active_area_d1='1' and active_area='1') then
                    if (iVID_DATA(18 downto 12)=(vid_pixel_cnt+'1')) then
                        pixel_cnt_inc_err   <= '0';
                    else
                        pixel_cnt_inc_err   <= '1';
                    end if;
                else
                    pixel_cnt_inc_err   <= '0';
                end if;
                
                if (active_area_d1='1' and vid_line_flag='1') then
                    if (vid_line_cnt=line_cnt) then
                        line_cnt_err    <= '0';
                    else
                        line_cnt_err    <= '1';
                    end if;
                else
                    line_cnt_err    <= '0';
                end if;
                
                if (frame_start='1') then
                    vid_frm_cnt_curr    <= vid_frm_cnt + '1';
                end if;
                if (active_area_d1='1' and vid_line_flag='1') then
                    if (vid_frm_cnt=vid_frm_cnt_curr) then
                        frm_cnt_err     <= '0';
                    else
                        frm_cnt_err     <= '1';
                    end if;
                else
                    frm_cnt_err    <= '0';
                end if;
                
                if (active_area='1') then
                    if (iVID_ALPHA=iVID_DATA(19 downto 10)) then
                        alpha_data_err  <= '0';
                    else
                        alpha_data_err  <= '1';
                    end if;
                else
                    alpha_data_err  <= '0';
                end if;
            end if;
        end if;
    end process;
    data_err    <= alpha_data_err & frm_cnt_err & line_cnt_err & pixel_cnt_inc_err & pixel_cnt_first_err;
    oDATA_ERR_s <= data_err;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            err_latch: for i in 0 to 4 loop
                if (iERR_CLR='1') then
                    oDATA_ERR(i)    <= '0';
                elsif (data_err(i)='1') then
                    oDATA_ERR(i)    <= '1';
                end if;
            end loop;
        end if;
    end process;
    
end RTL;





