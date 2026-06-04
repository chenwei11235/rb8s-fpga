-- ====================================
-- Convert gray code to binary

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity gray2bin is
generic ( SIZE : integer := 8);
port
( din: in std_logic_vector (SIZE-1 downto 0);
  dout: out std_logic_vector (SIZE-1 downto 0));
end gray2bin;

architecture rtl of gray2bin is

  signal din_d: std_logic_vector (SIZE-1 downto 0) := (others => '0');

begin

    din_d(SIZE-1) <= din(SIZE-1);
    g2b: for i in SIZE-2 downto 0 generate
        din_d(i) <= din(i) xor din_d(i+1);
    end generate;
    dout    <= din_d;
    
end;
