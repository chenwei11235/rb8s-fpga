-----------------------------------------------------------------------------------------
-- Description:
--
--      Generate "Pseudo-Random Binary Sequence" codes
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/26  Initial Draft
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity prbs_20bit is
port (
    iCLK            : in    std_logic; 
    iCLK_EN         : in    std_logic;
    oPRBS_DATA      : out   std_logic_vector (19 downto 0)
 );
end prbs_20bit;
              
architecture rtl of prbs_20bit is

    signal prbs_q   : std_logic_vector(22 downto 0):= "001" & x"23456";

    signal rst      : std_logic;
    signal rst_cnt  : std_logic_vector(2 downto 0);

begin

    -- generate a rst pulse at power up
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (rst='1') then
                rst_cnt <= rst_cnt + '1';
            end if;
        end if;
    end process;
    rst <= '0' when rst_cnt="101" else '1';
    
    process(iCLK)
        variable d  : std_logic_vector(22 downto 0);
    begin
        if rising_edge(iCLK) then
            if (rst='1') then
                prbs_q  <= "001" & x"23456";
            elsif (iCLK_EN = '1') then
                d   := prbs_q;
                for i in 0 to 19 loop -- loop to calculate 20 bits in parallel per clock.
                    d   := d(21 downto 0) & (d(22) xor d(17));
                end loop;
                prbs_q  <= d;
            end if;
        end if;
    end process;
  
    oPRBS_DATA <= prbs_q(19 downto 0);
  
end rtl;

