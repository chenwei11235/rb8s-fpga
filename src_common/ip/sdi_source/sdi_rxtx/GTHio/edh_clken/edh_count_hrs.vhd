
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;


entity edh_count_hrs is
port(     
    clk27           : in std_logic;
    clk_en          : in std_logic;
    eav_d2          : in std_logic;
    fld1_strt_d2    : in std_logic;
    p1n0            : in std_logic;        
    hcount_d2       : out std_logic_vector(10 downto 0);
    vcount_d2       : out std_logic_vector(9 downto 0)
    );
end edh_count_hrs;

architecture a of edh_count_hrs is

    signal hcount_i     : std_logic_vector(10 downto 0);
    signal vcount_i     : std_logic_vector(9 downto 0);
    signal h1715        : std_logic;
    signal h1727        : std_logic;
    signal h_topcnt     : std_logic;
    signal v524         : std_logic;
    signal v624         : std_logic;
    signal v_topcnt     : std_logic;

begin

    h1715 <= '1' when hcount_i = "11010110011" else '0';
    h1727 <= '1' when hcount_i = "11010111111" else '0';
    h_topcnt <= h1715 when p1n0='0' else h1727;

    h_counter: process
    begin
    wait until clk27'event and clk27='1';  
        if clk_en='1' then
            if (eav_d2 or h_topcnt)='1' then
                hcount_i <= (others =>'0');
            else
                hcount_i <= hcount_i + 1;
            end if;
        end if;
    end process;

    v524 <= '1' when vcount_i = "1000001100" else '0';
    v624 <= '1' when vcount_i = "1001110000" else '0';
    v_topcnt <= v524 when p1n0='0' else v624;

    v_counter: process
    begin
    wait until clk27'event and clk27='1';
        if clk_en='1' then
            if (eav_d2 or h_topcnt)='1' then
                if (fld1_strt_d2 or v_topcnt)='1' then
                    vcount_i <= (others =>'0');
                else
                    vcount_i <= vcount_i + 1;
                end if;
            end if;
        end if;
    end process;

   hcount_d2 <= hcount_i;
   vcount_d2 <= vcount_i;

end a;
