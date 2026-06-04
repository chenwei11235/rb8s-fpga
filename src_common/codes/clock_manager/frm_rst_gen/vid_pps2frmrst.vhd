
--*******************************************************************************************************************
--  Description:
--      Generate Video Frame Reset signal based on PPS
--      The tolerance is +/- 4 clocks
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/13  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;

entity vid_pps2frmrst is
generic(
    gPHASE_WND  : integer:=4;       -- phase window to tolerate the jitter of iPPS_IN
    gSD_BUS_20b : std_logic:='1'    -- '1' for 20b SD (iVID_CE is 13.5MHz)
    );
port (
    iPPS_IN     : in    std_logic_vector(1 downto 0);   -- b0 for integer rate; b1 for fractional rate
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_STD    : in    std_logic_vector(8 downto 0);
    oVID_FRST   : out   std_logic                       -- one clock (with clock enable) high
);
end vid_pps2frmrst;

architecture RTL of vid_pps2frmrst is

    signal vid_rate_int     : std_logic;
    signal vid_std_sd       : std_logic;
    signal vid_std_4k       : std_logic;
    signal pps_in_mux       : std_logic;
    signal pps_in_d1        : std_logic;
    signal pps_in_d2        : std_logic;
    signal pps_in_d3        : std_logic;
    signal pps_in_up        : std_logic;
    
    signal pixel_cnt        : std_logic_vector(12 downto 0);
    signal line_cnt         : std_logic_vector(11 downto 0);
    signal pixel_cnt_top    : std_logic_vector(12 downto 0);
    signal line_cnt_top     : std_logic_vector(11 downto 0);
    
    signal vid_start_wnd    : std_logic;
    signal phase_relock_en  : std_logic;
    signal vid_frst         : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of pps_in_up       : signal is "true";
--    attribute mark_debug of pixel_cnt       : signal is "true";
--    attribute mark_debug of line_cnt        : signal is "true";
--    attribute mark_debug of vid_start_wnd   : signal is "true";
--    attribute mark_debug of phase_relock_en : signal is "true";
--    attribute mark_debug of vid_frst        : signal is "true";
            
begin
    
    vid_rate_int    <= vidStd_is_framerate_whole(iVID_STD);
    vid_std_sd      <= vidStd_is_rate_SD(iVID_STD);
    vid_std_4k      <= vidStd_is_rate_6Gb(iVID_STD) or vidStd_is_rate_12Gb(iVID_STD);
    pixel_cnt_top   <= (('0' & get_line_smpl_num(iVID_STD)(12 downto 1))-'1') when (vid_std_sd='1' and gSD_BUS_20b='1') else
                       (("00" & get_line_smpl_num(iVID_STD)(12 downto 2))-'1') when (vid_std_4k='1') else   -- for 4K, the video bus is 4 pixels under one iVID_CE
                       (get_line_smpl_num(iVID_STD)-'1');
    line_cnt_top    <= (get_frame_line_num(iVID_STD) - '1');

    -- video PPS
    pps_in_mux      <= iPPS_IN(0) when vid_rate_int='1' else iPPS_IN(1);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                pps_in_d1   <= pps_in_mux;
                pps_in_d2   <= pps_in_d1;
                pps_in_d3   <= pps_in_d2;
                pps_in_up   <= pps_in_d2 and (not pps_in_d3);
            end if;
        end if;
    end process;
    
    -- pixel/line counter
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (phase_relock_en='1') then
                    pixel_cnt   <= conv_std_logic_vector(gPHASE_WND+2,13);
                    line_cnt    <= (others=>'0');
                else
                    if (pixel_cnt=pixel_cnt_top) then
                        pixel_cnt   <= (others=>'0');
                        if (line_cnt=line_cnt_top) then
                            line_cnt<= (others=>'0');
                        else
                            line_cnt<= line_cnt + '1';
                        end if;
                    else
                        pixel_cnt   <= pixel_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    -- tolerance window
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then   
                if (line_cnt=conv_std_logic_vector(0,12)) then
                    if (pixel_cnt=conv_std_logic_vector(0,13)) then
                        vid_start_wnd   <= '1';
                    elsif (pixel_cnt=conv_std_logic_vector(2*gPHASE_WND+1,13)) then
                        vid_start_wnd   <= '0';
                    end if;
                else
                    vid_start_wnd   <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- relock flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                phase_relock_en <= pps_in_up and (not vid_start_wnd);
            end if;
        end if;
    end process;
    
    -- frame start flag
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (line_cnt=conv_std_logic_vector(0,12) and  pixel_cnt=conv_std_logic_vector(gPHASE_WND,13)) then
                    vid_frst    <= '1';
                else
                    vid_frst    <= '0';
                end if;
            end if;
        end if;
    end process;
    oVID_FRST   <= vid_frst;
    
end RTL;    
