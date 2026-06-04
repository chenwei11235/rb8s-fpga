
--*******************************************************************************************************************
-- Description:
--      Active Area Extend
--      Extend mode 0: Extend the area from Switch Line to end of active video area as Active Area
--      Extend mode 1: Recover to standardized Active Area
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/02/26  ZK          Initial version
--  1.2     2019/08/07  ZK          Support dynamically enable/disable the VANC extension for ST2110 
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity active_area_extend is
generic(
    gDATA_WIDTH     : integer:=144
    );
port (
    -- General Control
    iEXT_EN         : in    std_logic;  -- enable VANC extension
    iEXT_MODE       : in    std_logic;  -- see description in the header
    -- Video
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_CLK        : in    std_logic;
    iVID_CE         : in    std_logic;
    iVID_DATA       : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    -- Extend Output
    oVID_DATA       : out   std_logic_vector(gDATA_WIDTH-1 downto 0);
    oVID_ALPHA      : out   std_logic_vector(47 downto 0);
    oVID_FVH_EXT    : out   std_logic_vector(2 downto 0)
);
end active_area_extend;

architecture rtl of active_area_extend is 

    signal vid_std_i        : std_logic;
    signal vid_fvh_d0       : std_logic_vector(2 downto 0);
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_fvh_d2       : std_logic_vector(2 downto 0);
    signal vid_data_d1      : std_logic_vector(gDATA_WIDTH-1 downto 0);
    signal vid_data_d2      : std_logic_vector(gDATA_WIDTH-1 downto 0);
    signal f_bit            : std_logic;
    signal v_bit_up         : std_logic;
    signal v_bit_up_d1      : std_logic;
    signal h_bit_up         : std_logic;
    signal vid_frm_header   : std_logic;
    
    signal line_cnt         : std_logic_vector(11 downto 0);
    signal line_cnt_start   : std_logic_vector(11 downto 0);
    signal line_cnt_top     : std_logic_vector(11 downto 0);
    signal line_cnt_switch1 : std_logic_vector(11 downto 0);
    signal line_cnt_switch2 : std_logic_vector(11 downto 0);
    signal line_cnt_active1 : std_logic_vector(11 downto 0);
    signal line_cnt_active2 : std_logic_vector(11 downto 0);
    signal v_bit_ext        : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of vid_fvh_d2      : signal is "true";
--    attribute mark_debug of vid_data_d2     : signal is "true";
--    attribute mark_debug of f_bit           : signal is "true";
--    attribute mark_debug of v_bit_up        : signal is "true";
--    attribute mark_debug of v_bit_up_d1     : signal is "true";
--    attribute mark_debug of h_bit_up        : signal is "true";
--    attribute mark_debug of vid_frm_header  : signal is "true";
--    attribute mark_debug of line_cnt        : signal is "true";
--    attribute mark_debug of v_bit_ext       : signal is "true";
                   
begin
    
    vid_std_i   <= get_vid_std_i(iVID_STD);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= vid_fvh_d0;
            end if;
        end if;
    end process;
    vid_fvh_d0      <= iVID_FVH;
    f_bit           <= vid_fvh_d0(2);
    v_bit_up        <= vid_fvh_d0(1) and (not vid_fvh_d1(1));
    h_bit_up        <= vid_fvh_d0(0) and (not vid_fvh_d1(0));
    vid_frm_header  <= v_bit_up and (not (f_bit xor vid_std_i));
    
    line_cnt_start  <= get_frame_start_line(iVID_STD);
    line_cnt_top    <= get_frame_line_num(iVID_STD);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (vid_frm_header='1') then
                    line_cnt    <= line_cnt_start;
                elsif (h_bit_up='1') then
                    if (line_cnt=line_cnt_top) then
                        line_cnt    <= conv_std_logic_vector(1,12);
                    else
                        line_cnt    <= line_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    --                      line of V up    Switch Line     line of V dn    Extended Lines
    -- 525i (area 1)        1               10              20              10
    --      (area 2)        264             273             283             10
    -- 625i (area 1)        624             6               23              17
    --      (area 2)        311             319             336             17
    -- 1080i(area 1)        1124            7 (-> 6)        21              14 (->15)
    --      (area 2)        561             569             584             15
    -- 720p                 746             7               26              19
    -- 1080p                1122            7               42              35
    -- 2160p                2244            14              84              70
    
    line_cnt_switch1    <= conv_std_logic_vector(10,12) when iVID_STD(5)='1' and iVID_STD(0)='0' else   -- 525i
                           conv_std_logic_vector(6,12)  when iVID_STD(5)='1' and iVID_STD(0)='1' else   -- 625i
                           conv_std_logic_vector(6,12)  when iVID_STD(4)='1' else                       -- 1080i
                           conv_std_logic_vector(7,12)  when iVID_STD(8)='0' else                       -- 720p/1080p
                           conv_std_logic_vector(14,12);                                                -- 2160p
    line_cnt_switch2    <= conv_std_logic_vector(273,12) when iVID_STD(5)='1' and iVID_STD(0)='0' else  -- 525i
                           conv_std_logic_vector(319,12)  when iVID_STD(5)='1' and iVID_STD(0)='1' else -- 625i
                           conv_std_logic_vector(569,12);                                               -- 1080i
    line_cnt_active1    <= get_field1_v_dn_line(iVID_STD);
    line_cnt_active2    <= get_field2_v_dn_line(iVID_STD);    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                v_bit_up_d1 <= v_bit_up;
                if (v_bit_up_d1='1') then
                    v_bit_ext   <= '1';
                else
                    if (iEXT_MODE='0') then
                        if (line_cnt=line_cnt_switch1 or line_cnt=line_cnt_switch2) then
                            v_bit_ext   <= '0';
                        end if;
                    else
                        if (line_cnt=line_cnt_active1 or line_cnt=line_cnt_active2) then
                            v_bit_ext   <= '0';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    -- pipe line delay
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d2  <= vid_fvh_d1;
                vid_data_d1 <= iVID_DATA;
                vid_data_d2 <= vid_data_d1;
                oVID_DATA   <= vid_data_d2;
                if (iEXT_EN='1') then
                    oVID_FVH_EXT<= vid_fvh_d2(2) & v_bit_ext & vid_fvh_d2(0);
                else
                    oVID_FVH_EXT<= vid_fvh_d2;
                end if;
            end if;
        end if;
    end process;
    
end rtl;
