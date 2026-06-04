-----------------------------------------------------------------------------------------
-- Description
--      Pipeline Delay  
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/08/17  Copy from RB6 project
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity pipe_delay is
generic (
    gBUS_WID    : integer := 10;
    gDELAYS     : integer := 4
);
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- bus delay
    iDIN_BUS    : in    std_logic_vector(gBUS_WID-1 downto 0);
    oDOUT_BUS   : out   std_logic_vector(gBUS_WID-1 downto 0);
    -- bit delay
    iDIN_BIT    : in    std_logic;
    oDOUT_BIT   : out   std_logic
);
end pipe_delay;

architecture rtl of pipe_delay is

    type tDELAY_LINE is array (0 to gDELAYS-1) of std_logic_vector(gBUS_WID-1 downto 0);
    signal delay_line       : tDELAY_LINE;
    signal delay_bit        : std_logic_vector(0 to gDELAYS-1);

begin

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if iCLK_EN='1' then
                delay_line(1 to gDELAYS-1)  <= delay_line(0 to gDELAYS-2);
                delay_line(0)               <= iDIN_BUS;
                
                delay_bit(1 to gDELAYS-1)   <= delay_bit(0 to gDELAYS-2);
                delay_bit(0)                <= iDIN_BIT;
            end if;
        end if;
    end process;

    oDOUT_BUS   <= delay_line(gDELAYS-1);
    oDOUT_BIT   <= delay_bit(gDELAYS-1);

end rtl;

