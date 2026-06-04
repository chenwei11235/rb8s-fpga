
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/10/19  ZK          First draft
--  1.2     2017/12/07  ZK          Extend iREFCLK_1M_DIV to 10b
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity clock_timer is
port (
    iRESET          : in    std_logic;                      -- low-to-high to reset
    iREFCLK         : in    std_logic;
    iREFCLK_1M_DIV  : in    std_logic_vector(9 downto 0);   -- value to divide iREFCLK to 1MHz
    oTIMER_1US      : out   std_logic;                      -- one iREFCLK high
    oTIMER_1MS      : out   std_logic;                      -- one iREFCLK high
    oTIMER_1S       : out   std_logic                       -- one iREFCLK high
);
end clock_timer;


architecture RTL of clock_timer is
    
------------------------------------------------------------------------------
-- Signals
------------------------------------------------------------------------------
    attribute keep  : string;
    
    signal reset_d1     : std_logic;
    signal reset_d2     : std_logic;
    signal reset_up     : std_logic;
    signal timer_1us    : std_logic;
    signal refclk_cnt_us: std_logic_vector(9 downto 0);
    signal timer_1ms    : std_logic;
    signal refclk_cnt_ms: std_logic_vector(9 downto 0);
    signal timer_1s     : std_logic;
    signal refclk_cnt_s : std_logic_vector(9 downto 0);
    
begin

    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            reset_d1    <= iRESET;
            reset_d2    <= reset_d1;
            reset_up    <= reset_d1 and (not reset_d2);
        end if;
    end process;
        
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            if (reset_up='1') then
                refclk_cnt_us   <= (others=>'0');
            elsif (timer_1us='1') then
                refclk_cnt_us   <= (others=>'0');
            else
                refclk_cnt_us   <= refclk_cnt_us + '1';
            end if;
        end if;
    end process;
    timer_1us   <= '1' when refclk_cnt_us=iREFCLK_1M_DIV else '0'; 
    oTIMER_1US  <= timer_1us;
 
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            if (reset_up='1') then
                refclk_cnt_ms   <= (others=>'0');
            elsif (timer_1us='1') then
                if (refclk_cnt_ms=conv_std_logic_vector(1000-1,10)) then
                    refclk_cnt_ms   <= (others=>'0');
                    timer_1ms       <= '1';
                else
                    refclk_cnt_ms   <= refclk_cnt_ms + '1';
                    timer_1ms       <= '0';
                end if;
            else
                timer_1ms       <= '0';
            end if;
        end if;
    end process;
    oTIMER_1MS  <= timer_1ms;
    
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            if (reset_up='1') then
                refclk_cnt_s    <= (others=>'0');
            elsif (timer_1ms='1') then
                if (refclk_cnt_s=conv_std_logic_vector(1000-1,10)) then
                    refclk_cnt_s    <= (others=>'0');
                    timer_1s        <= '1';
                else
                    refclk_cnt_s    <= refclk_cnt_s + '1';
                    timer_1s        <= '0';
                end if;
            else
                timer_1s        <= '0';
            end if;
        end if;
    end process;
    oTIMER_1S   <= timer_1s;
  
    
end RTL;
