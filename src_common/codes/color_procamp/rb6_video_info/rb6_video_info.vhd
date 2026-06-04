-----------------------------------------------------------------------------------------
-- Description
--      Generate video timing flags
--      5 clocks (with enable) fixed delay
--
--          oVID_YnC: 00/01/10/11 => Cb/Y0/Cr/Y1 (for SD)
--                    bit(0): 0/1 => Cb/Cr (for HD)
--                                   Y0/Y1
--          oVID_TRS: one-clock high aligned with 0x3FF
--          oVID_FVH: F/V is altered after EAV
--                    H is the flag for Active Video area (Low Active)
--          oVID_PIC: toggled every other frame at line 1    
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/09  Initial Draft
-- 1.2  KZ          2016/10/08  Update the descriptions
-- 1.3  KZ          2017/11/27  Correct the standard recognization between 1080i and 1080p
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity rb6_video_info is
port (
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;                      -- 27M/74M/148M
    iVID_IN     : in    std_logic_vector(19 downto 0);  -- low 10b for SD
    oVID_OUT    : out   std_logic_vector(19 downto 0);
    oVID_YnC    : out   std_logic_vector(1 downto 0);
    oVID_TRS    : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_PIC    : out   std_logic
    );
end rb6_video_info;

architecture rtl of rb6_video_info is

    component Timing_Slicer
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;
        iVid_din        : in    std_logic_vector (9 downto 0);    -- Y/C for HD
        oY1C0           : out   std_logic;
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    
    signal vid_din_d0   : std_logic_vector(19 downto 0);
    signal trs_f_d0     : std_logic;
    signal trs_v_d0     : std_logic;
    signal trs_h_d0     : std_logic;
    signal trs_fvh      : std_logic_vector(2 downto 0);
    signal trs_h_d1     : std_logic;
    signal trs_flag     : std_logic;
    signal ync          : std_logic_vector(1 downto 0);
    
    type tDATA20_DLY is array (4 downto 0) of std_logic_vector(19 downto 0);
    type tDATA3_DLY  is array (4 downto 0) of std_logic_vector(2 downto 0);
    type tDATA2_DLY  is array (4 downto 0) of std_logic_vector(1 downto 0);
    signal vid_din_dly  : tDATA20_DLY;
    signal ync_dly      : tDATA2_DLY;    
    signal trs_fvh_dly  : tDATA3_DLY;

    signal f_bit        : std_logic;
    signal v_bit        : std_logic;
    signal v_bit_d1     : std_logic;
    signal h_bit        : std_logic;
    signal h_bit_d1     : std_logic;
    signal f_bit_last   : std_logic;
    signal s_interlace  : std_logic;
    signal frame_start  : std_logic;
    signal line_start   : std_logic;
    
    signal std_scan     : integer range 0 to 4;
    signal std_scan_next: integer range 0 to 4;
    signal line_cnt     : std_logic_vector(10 downto 0);
    signal pic_toggle   : std_logic;
    
    type tLINE_INFO is array (0 to 4) of std_logic_vector(10 downto 0);
    signal line_cnt_top     : tLINE_INFO;
    signal frame_start_line : tLINE_INFO;
    signal frame_end_line   : tLINE_INFO;
    
    attribute keep      : string;
    attribute keep of s_interlace   : signal is "true";
    attribute keep of std_scan      : signal is "true";                                     
    attribute keep of line_cnt      : signal is "true";
    
begin
    
    vid_din_d0  <= iVID_IN;
    timing_inst:Timing_Slicer
    port map(
        iVid_Clk        => iCLK,
        iVid_din_en     => iCLK_EN,
        iVid_din        => vid_din_d0(9 downto 0),  -- Y/C for HD
        oY1C0           => open,
        oCb0Cr1         => open,
        oTRS_F          => trs_f_d0,
        oTRS_V          => trs_v_d0,
        oTRS_H          => trs_h_d0,
        oDL_Ch          => open
    );
    trs_fvh <= trs_f_d0 & trs_v_d0 & trs_h_d0;
    
    -- TRS Flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                trs_h_d1    <= trs_h_d0;
                trs_flag    <= trs_h_d0 xor trs_h_d1;
            end if;
        end if;
    end process;
    
    -- YnC Flag
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (trs_flag='1') then
                    ync <= "10";
                else
                    ync <= ync + '1';
                end if;
            end if;
        end if;
    end process;
    
    -- Pipe Line Delay
    -- trs_flag is supposed to be aligned with 0x3FF word, it is necessary to delay 5 clocks
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                ync_dly     <= ync_dly(3 downto 0) & ync;
                trs_fvh_dly <= trs_fvh_dly(3 downto 0) & trs_fvh;
                vid_din_dly <= vid_din_dly(3 downto 0) & vid_din_d0;
            end if;
        end if;
    end process;
    oVID_OUT    <= vid_din_dly(4);
    oVID_YnC    <= ync_dly(4);
    oVID_TRS    <= trs_flag;
    oVID_FVH(2) <= trs_fvh_dly(0)(2);
    oVID_FVH(1) <= trs_fvh_dly(0)(1);
    oVID_FVH(0) <= trs_fvh_dly(0)(0) or trs_fvh_dly(4)(0);  -- active video flag (active low)
                
    -- PIC Flag (Toggle Over Every Video Frame at Line 1)
    f_bit   <= trs_fvh(2);
    v_bit   <= trs_fvh(1);
    h_bit   <= trs_fvh(0);
    v_bit_d1<= trs_fvh_dly(0)(1);
    h_bit_d1<= trs_fvh_dly(0)(0);
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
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
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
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
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (line_start='1' and line_cnt=line_cnt_top(std_scan)) then
                    pic_toggle  <= not pic_toggle;
                end if;
            end if;
        end if;
    end process;
    oVID_PIC    <= pic_toggle;

    
end rtl;
