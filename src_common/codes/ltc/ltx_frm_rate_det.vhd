--*******************************************************************************************************************
-- Description:
--      detect frame rate of ltc in
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/12/04  ligx          Initial version 
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity ltx_frm_rate_det is
generic (
    gT1US_DIV   : std_logic_vector(7 downto 0)  := x"96"    --150
);
Port ( 
    iSYS_CLK    : in    std_logic;
    iSYS_RST    : in    std_logic;
    
    iLTC_VALID  : in    std_logic;
    oLTC_FR     : out   std_logic_vector(1 downto 0)    ----ltc frame rate: 00:23/24; 01:25; 10:29/30;
 );
end ltx_frm_rate_det;

architecture Behavioral of ltx_frm_rate_det is
    signal clk_cnt      : std_logic_vector(7 downto 0);
    signal t_1us        : std_logic;
    signal t_us_cnt     : std_logic_vector(23 downto 0);
    signal ltc_val_d1   : std_logic;
    signal ltc_val_d2   : std_logic;
    signal ltc_val_up   : std_logic;
    signal ltc_frame_rate: std_logic_vector(1 downto 0);    
    
begin

--------------------timer-----------------
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK='1') then
            ltc_val_d1  <= iLTC_VALID;
            ltc_val_d2  <= ltc_val_d1;            
        end if;
    end process;
    ltc_val_up  <= not ltc_val_d2 and ltc_val_d1;
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK='1') then
            if(iSYS_RST='1') or (ltc_val_up='1') then
                clk_cnt  <= (others=>'0');
            elsif(clk_cnt = gT1US_DIV-1) then
                clk_cnt  <= (others=>'0');
                t_1us   <= '1';
            else
                clk_cnt  <= clk_cnt + '1';
                t_1us   <= '0';
            end if;           
        end if;
    end process;    
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK='1') then
            if(iSYS_RST='1') or (ltc_val_up='1') then
                t_us_cnt    <= (others=>'0');
            elsif(t_1us='1') then
                t_us_cnt    <= t_us_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK='1') then
            if(ltc_val_up = '1') then
                if(t_us_cnt > x"A028")  then    --23/24
                    ltc_frame_rate <= "00";
                elsif(t_us_cnt > x"9858") then  --25
                    ltc_frame_rate <= "01";
                elsif(t_us_cnt > x"80e8") then  --29/30
                    ltc_frame_rate <= "10";
                end if;
            end if;
        end if;
    end process;
    oLTC_FR <= ltc_frame_rate;
    
end Behavioral;
