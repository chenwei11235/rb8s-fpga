library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity bin2gray is
generic (SIZE: integer := 8);
port
( din: in std_logic_vector (SIZE-1 downto 0) := (others => '0');
  dout: out std_logic_vector (SIZE-1 downto 0) := (others => '0')
);
end bin2gray;

architecture rtl of bin2gray is

  signal bt: std_logic_vector(SIZE downto 0) := (others => '0');

begin

    bt <= '0' & din;
    b2g: for i in 0 to SIZE-1 generate
        dout(i) <= bt(i+1) xor bt(i);
    end generate b2g;
  
end rtl;
