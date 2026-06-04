-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  KZ      2017/08/22  Initial Draft
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity register_timestamp is
port (
    iTS_CLK         : in    std_logic;
    iTS_1MS         : in    std_logic;
    iREG_CLK        : in    std_logic;
    oREG_TS_MS      : out   std_logic_vector(15 downto 0);
    oREG_TS_S       : out   std_logic_vector(15 downto 0)
);
end register_timestamp;

architecture RTL of register_timestamp is

    signal ts_1ms_extcnt    : std_logic_vector(4 downto 0);
    
    signal ts_1ms_d1        : std_logic;
    signal ts_1ms_d2        : std_logic;
    signal ts_1ms_up        : std_logic;
    signal ts_1s_inc        : std_logic;
    signal ts_1ms_cnt       : std_logic_vector(9 downto 0);
    signal ts_1s_cnt        : std_logic_vector(15 downto 0);
    
begin

    process(iTS_CLK)
    begin
        if (iTS_CLK'event and iTS_CLK='1') then
            if (iTS_1MS='1') then
                ts_1ms_extcnt   <= (others=>'1');
            elsif (ts_1ms_extcnt(ts_1ms_extcnt'high)='1') then
                ts_1ms_extcnt   <= ts_1ms_extcnt - '1';
            end if;
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            ts_1ms_d1   <= ts_1ms_extcnt(ts_1ms_extcnt'high);
            ts_1ms_d2   <= ts_1ms_d1;
            ts_1ms_up   <= ts_1ms_d1 and (not ts_1ms_d2);
        end if;
    end process;
    
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (ts_1ms_up='1') then
                if (ts_1ms_cnt=conv_std_logic_vector(998,10)) then
                    ts_1s_inc   <= '1';
                else
                    ts_1s_inc   <= '0';
                end if;
            end if;
        end if;
    end process;
         
    process(iREG_CLK)
    begin
        if (iREG_CLK'event and iREG_CLK='1') then
            if (ts_1ms_up='1') then
                if (ts_1s_inc='1') then          
                    ts_1ms_cnt  <= (others=>'0');
                    ts_1s_cnt   <= ts_1s_cnt + '1';
                else
                    ts_1ms_cnt  <= ts_1ms_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    oREG_TS_MS  <= "000000" & ts_1ms_cnt;
    oREG_TS_S   <= ts_1s_cnt;

end RTL;