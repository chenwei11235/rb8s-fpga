--crc-ccitt polynomial diagram: parrallel domain logic implementation
library ieee;
use ieee.std_logic_1164.all;

entity edh_dcrc_hrs is
port( 
    clk27       : in std_logic;
    clk_en      : in std_logic;
    din_d1      : in std_logic_vector(9 downto 0);
    d_d2        : out std_logic_vector(15 downto 0)
    );
end edh_dcrc_hrs;

architecture a of edh_dcrc_hrs is

signal dins_d1  : std_logic_vector(1 downto 0);

begin

dins_d1 <= "11" when din_d1(9 downto 2)= "11111111" else din_d1(1 downto 0);

process
begin
   wait until clk27'event and clk27='1';
   if clk_en='1' then
        d_d2(0)<=din_d1(6) xor din_d1(2);
        d_d2(1)<=din_d1(7) xor din_d1(3) xor dins_d1(0);
        d_d2(2)<=din_d1(8) xor din_d1(4) xor dins_d1(1) xor dins_d1(0);
        d_d2(3)<=din_d1(9) xor din_d1(5) xor din_d1(2) xor dins_d1(1);

        d_d2(4)<=din_d1(3);
        d_d2(5)<=din_d1(4) xor dins_d1(0);
        d_d2(6)<=din_d1(5) xor dins_d1(1) xor dins_d1(0);
        d_d2(7)<=din_d1(6) xor din_d1(2) xor dins_d1(1);
                
        d_d2(8)<=din_d1(7) xor din_d1(3) xor din_d1(2);
        d_d2(9)<=din_d1(8) xor din_d1(4) xor din_d1(3) xor dins_d1(0);
        d_d2(10)<=din_d1(9) xor din_d1(5) xor din_d1(4) xor dins_d1(1) xor dins_d1(0);
        d_d2(11)<=din_d1(5) xor dins_d1(1);

        d_d2(12)<=din_d1(6) xor din_d1(2);
        d_d2(13)<=din_d1(7) xor din_d1(3);
        d_d2(14)<=din_d1(8) xor din_d1(4) xor dins_d1(0);
        d_d2(15)<=din_d1(9) xor din_d1(5) xor dins_d1(1);
   end if;
end process;
end a;
