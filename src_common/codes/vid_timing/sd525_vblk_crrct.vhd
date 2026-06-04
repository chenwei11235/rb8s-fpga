-----------------------------------------------------------------------------------------
-- Description
--      Vertical blanking correction for SD525 format
--      gVBLK_MODE='0': crop active area to 480 lines (240 lines per field)
--      gVBLK_MODE='1': extend active area to 487 lines (244 line for field 1, 243 lines for field 2) 
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/04/13  Initial Draft
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity sd525_vblk_crrct is
generic(
    gVBLK_MODE  : std_logic:='1';
    gDATA_WIDTH : integer:=20
    );
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_DATA   : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_DATA   : out   std_logic_vector(gDATA_WIDTH-1 downto 0)
    );
end sd525_vblk_crrct;

architecture rtl of sd525_vblk_crrct is

    signal vid_f_d0         : std_logic; 
    signal vid_v_d0         : std_logic;
    signal vid_h_d0         : std_logic;
    signal vid_f_d1         : std_logic;
    signal vid_v_d1         : std_logic;
    signal vid_h_d1         : std_logic;
    signal vid_v_up         : std_logic;
    signal vid_v_dn         : std_logic;
    signal vid_h_up         : std_logic;
    signal act_line_cnt     : std_logic_vector(8 downto 0);
    signal std_sd525        : std_logic;
    signal act_size_field1  : std_logic_vector(7 downto 0);
    signal act_size_field2  : std_logic_vector(7 downto 0);
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
    signal vid_data_d1      : std_logic_vector(gDATA_WIDTH-1 downto 0);
    signal vid_data_out     : std_logic_vector(gDATA_WIDTH-1 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_CE     : signal is "true";
--    attribute mark_debug of iVID_FVH    : signal is "true";
--    attribute mark_debug of iVID_DATA   : signal is "true";
--    attribute mark_debug of vid_f_d1    : signal is "true";
--    attribute mark_debug of vid_v_d1    : signal is "true";
--    attribute mark_debug of vid_h_d1    : signal is "true";
--    attribute mark_debug of vid_v_up    : signal is "true";
--    attribute mark_debug of vid_v_dn    : signal is "true";
--    attribute mark_debug of vid_h_up    : signal is "true";
--    attribute mark_debug of act_line_cnt: signal is "true";
--    attribute mark_debug of std_sd525   : signal is "true";
--    attribute mark_debug of oVID_FVH    : signal is "true";
--    attribute mark_debug of oVID_DATA   : signal is "true";
      
begin
    
    vid_f_d0    <= iVID_FVH(2);
    vid_v_d0    <= iVID_FVH(1);
    vid_h_d0    <= iVID_FVH(0);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_f_d1    <= vid_f_d0;
                vid_v_d1    <= vid_v_d0;
                vid_h_d1    <= vid_h_d0;
            end if;
        end if;
    end process;
    vid_v_up    <= vid_v_d0 and (not vid_v_d1);
    vid_v_dn    <= (not vid_v_d0) and vid_v_d1;
    vid_h_up    <= vid_h_d0 and (not vid_h_d1);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (vid_v_dn='1') then  -- start of active area
                    act_line_cnt    <= (others=>'0');
                elsif (act_line_cnt(8)='0' and vid_h_up='1') then
                    act_line_cnt    <= act_line_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    -- standard detection
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (vid_v_up='1') then  -- end of active area
                    std_sd525   <= not act_line_cnt(8); -- active area is less than 256 lines
                end if;
            end if;
        end if;
    end process;
    
    -- active area
    act_size_field1 <= conv_std_logic_vector(240,8) when gVBLK_MODE='0' else conv_std_logic_vector(244,8);
    act_size_field2 <= conv_std_logic_vector(240,8) when gVBLK_MODE='0' else conv_std_logic_vector(243,8);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_data_d1 <= iVID_DATA; 
                if (std_sd525='0') then
                    vid_fvh_out <= iVID_FVH;
                    vid_data_out<= iVID_DATA;
                else
                    if (vid_f_d1='0' and act_line_cnt(8)='0' and (act_line_cnt(7 downto 0)<act_size_field1)) then
                        vid_fvh_out(1)  <= '0';
                    elsif (vid_f_d1='1' and act_line_cnt(8)='0' and (act_line_cnt(7 downto 0)<act_size_field2)) then
                        vid_fvh_out(1)  <= '0';
                    else
                        vid_fvh_out(1)  <= '1';
                    end if;
                    vid_fvh_out(0)  <= vid_h_d1;
                    vid_fvh_out(2)  <= vid_f_d1;
                    vid_data_out    <= vid_data_d1;
                end if;
            end if;
        end if;
    end process;
    oVID_FVH    <= vid_fvh_out;
    oVID_DATA   <= vid_data_out;            
                
end rtl;
