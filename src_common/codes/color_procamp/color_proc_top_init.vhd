-----------------------------------------------------------------------------------------
-- Description
--      color_proc_top_init
--  
-----------------------------------------------------------------------------------------
-- Rev  Author     Date         Changes
-- ---- ------     ----------   ---------------------------------------------------
-- 1.1  WYK        2020/03/06   Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity color_proc_top_init is
Port 
( 
    iCLK27M      		: in    std_logic;
    oMATH_RAM_CLK       : out   std_logic;
    oMATH_INIT_RST      : out   std_logic
);
end color_proc_top_init;

architecture Behavioral of color_proc_top_init is

    signal math_ram_clk         : std_logic;
--    signal math_ram_clk_1us     : std_logic;
    signal math_ram_clk_1ms     : std_logic;
    signal math_ram_clk_1s      : std_logic;
    signal sys_slf_rst_n        : std_logic;
    signal sys_rst_cnt          : std_logic_vector(7 downto 0);
    signal math_ram_init        : std_logic;
    signal math_ram_init_cnt    : std_logic_vector(2 downto 0);
    signal math_ram_rst         : std_logic;
    signal math_init_rst        : std_logic;


begin

    -- chrome key init
    math_ram_clk    <= iCLK27M;     -- just use a low speed clock
    oMATH_RAM_CLK   <= math_ram_clk;
    sys_timer: entity work.clock_timer
    port map(
        iRESET          => '0',
        iREFCLK         => math_ram_clk,
        iREFCLK_1M_DIV  => conv_std_logic_vector(27-1,10),
        oTIMER_1US      => open,
        oTIMER_1MS      => math_ram_clk_1ms,
        oTIMER_1S       => math_ram_clk_1s
    );
    
    process(math_ram_clk)
    begin
       if (math_ram_clk'event and math_ram_clk='1') then
           if (math_ram_clk_1ms='1') then
               if (sys_slf_rst_n='0') then
                   sys_rst_cnt <= sys_rst_cnt + '1';
               end if;
           end if;
       end if;
    end process;
    sys_slf_rst_n   <= '1' when sys_rst_cnt = conv_std_logic_vector(100,8) else '0';  -- reset (active low) assert 100ms after power up

    process(math_ram_clk)
    begin
        if (math_ram_clk'event and math_ram_clk='1') then
            if (sys_slf_rst_n='0') then
                math_ram_init_cnt   <= (others=>'0');
            elsif (math_ram_init='1' and math_ram_clk_1s='1') then
                math_ram_init_cnt   <= math_ram_init_cnt + '1';
            end if;
        end if;
    end process;
    math_ram_init   <= '1' when math_ram_init_cnt/="110" else '0';
    math_ram_rst    <= math_ram_init;

    process(math_ram_clk)
    begin
        if (math_ram_clk'event and math_ram_clk='1') then
            math_init_rst   <= math_ram_rst;
        end if;
    end process; 
    oMATH_INIT_RST  <= math_init_rst;
    

end Behavioral;
