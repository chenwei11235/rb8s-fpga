
--*******************************************************************************************************************
--  Description:
--      AXIS bandwidth calculation based on 10000 clocks (for 10GE eth port, the result is Mbps)
-- 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/07/11  ZK          Averaging 64 results 
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity axis_bandwidth is
port (
    iAXIS_CLK       : in    std_logic;
    iAXIS_TVALID    : in    std_logic;
    iAXIS_TREADY    : in    std_logic;
    oAXIS_BW        : out   std_logic_vector(13 downto 0)   -- active number every 10000 clocks
);
end axis_bandwidth;

architecture RTL of axis_bandwidth is

    signal axis_dur_cnt     : std_logic_vector(13 downto 0);
    signal axis_dur_last    : std_logic;
    signal axis_en          : std_logic;
    signal axis_bw_cnt      : std_logic_vector(13 downto 0);
    signal axis_bw_rslt_cnt : std_logic_vector(5 downto 0);
    signal axis_bw_cnt_sum  : std_logic_vector(19 downto 0);
    signal axis_dur_last_d1 : std_logic;
    signal axis_bw_cnt_q    : std_logic_vector(13 downto 0);
        
begin
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (axis_dur_cnt=conv_std_logic_vector(10000-2,14)) then
                axis_dur_last   <= '1';
            else
                axis_dur_last   <= '0';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (axis_dur_last='1') then
                axis_dur_cnt    <= (others=>'0');
            else
                axis_dur_cnt    <= axis_dur_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            axis_en <= iAXIS_TVALID and iAXIS_TREADY;
        end if;
    end process;

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (axis_dur_last='1') then
                axis_bw_cnt     <= (others=>'0');
            elsif (axis_en='1') then
                axis_bw_cnt     <= axis_bw_cnt + '1';
            end if;
        end if;
    end process;
    
    -- averaging 64 results
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (axis_dur_last='1') then
                axis_bw_rslt_cnt    <= axis_bw_rslt_cnt + '1';
                if (axis_bw_rslt_cnt="000000") then
                    axis_bw_cnt_sum <= ("000000" & axis_bw_cnt);
                else
                    axis_bw_cnt_sum <= axis_bw_cnt_sum + ("000000" & axis_bw_cnt);
                end if;
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            axis_dur_last_d1    <= axis_dur_last;
            if (axis_dur_last_d1='1' and axis_bw_rslt_cnt="111111") then
                axis_bw_cnt_q   <= axis_bw_cnt_sum(19 downto 6);
            end if;
        end if;
    end process;
    oAXIS_BW    <= axis_bw_cnt_q;
                  
end RTL;





