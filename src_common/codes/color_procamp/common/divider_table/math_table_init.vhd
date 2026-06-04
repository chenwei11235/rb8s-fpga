-----------------------------------------------------------------------------------------
-- Description
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2017/04/02  Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.divider_table_pkg.all;

entity math_table_init is
port(
    iRST            : in    std_logic;
    iRAM_CLK        : in    std_logic;
    oDIV_RAM_WEN    : out   std_logic;
    oDIV_RAM_WADDR  : out   std_logic_vector(9 downto 0);
    oDIV_RAM_WDATA  : out   std_logic_vector(17 downto 0);
    oHUE_RAM_WEN    : out   std_logic;
    oHUE_RAM_WADDR  : out   std_logic_vector(10 downto 0);
    oHUE_RAM_WDATA  : out   std_logic_vector(12 downto 0)
);
end math_table_init;

architecture rtl of math_table_init is

--    type tHUE_MOD6_TABLE is array (0 to (360*4-1)) of std_logic_vector(12 downto 0);
--    type tDIVIDER_TABLE is array (0 to 1023) of std_logic_vector(17 downto 0);
    signal ram_addr     : std_logic_vector(10 downto 0);
    signal init_cnt     : std_logic_vector(2 downto 0):="000";
    signal init_done    : std_logic:='0';
    signal ram_addr_d1  : std_logic_vector(10 downto 0);
    signal init_done_d1 : std_logic:='0';
    
    constant cVECTOR1   : std_logic_vector(10 downto 0):=(others=>'1');

begin
    
    process(iRAM_CLK)
    begin
        if (iRAM_CLK'event and iRAM_CLK='1') then
            if (iRST='1') then
                init_cnt    <= (others=>'0');
                ram_addr    <= ram_addr + '1';
            elsif (init_done='0') then
                ram_addr    <= ram_addr + '1';
                if (ram_addr=cVECTOR1) then
                    init_cnt<= init_cnt + '1';
                end if;
            end if;
        end if; 
    end process;
    init_done   <= '1' when init_cnt="101" else '0';

    process(iRAM_CLK)
    begin
        if (iRAM_CLK'event and iRAM_CLK='1') then
            ram_addr_d1 <= ram_addr;
            init_done_d1<= init_done;
            if (iRST='1') then
                oDIV_RAM_WEN    <= '1';
                oDIV_RAM_WADDR  <= ram_addr_d1(9 downto 0);
                oDIV_RAM_WDATA  <= (others=>'0');
            elsif (init_done_d1='0') then
                oDIV_RAM_WEN    <= '1';
                oDIV_RAM_WADDR  <= ram_addr_d1(9 downto 0);
                oDIV_RAM_WDATA  <= cDIVIDER_TABLE(conv_integer(ram_addr_d1(9 downto 0)));
            else
                oDIV_RAM_WEN    <= '0';
            end if;
        end if; 
    end process;
 
    process(iRAM_CLK)
    begin
        if (iRAM_CLK'event and iRAM_CLK='1') then
            if (iRST='1') then
                oHUE_RAM_WEN    <= '1';
                oHUE_RAM_WADDR  <= ram_addr_d1;
                oHUE_RAM_WDATA  <= (others=>'0');
            elsif (init_done_d1='0') then
                oHUE_RAM_WEN    <= '1';
                oHUE_RAM_WADDR  <= ram_addr_d1;
                oHUE_RAM_WDATA  <= cHUE_MOD6_TABLE(conv_integer(ram_addr_d1));
            else
                oHUE_RAM_WEN    <= '0';
            end if;
        end if; 
    end process;
           
end rtl;

