--crc-ccitt polynomial diagram: parrallel domain logic implementation
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity edh_crc_hrs  is 
port(
    clk27       : in std_logic;
    clk_en      : in std_logic;
    en_window_d2: in std_logic;
    crc_reset   : in std_logic;
    d_d2        : in std_logic_vector(15 downto 0);
    parity      : out std_logic_vector(2 downto 0);
    crc         : out std_logic_vector(15 downto 0)
    );
end edh_crc_hrs;

architecture a of edh_crc_hrs is
signal crc_i: std_logic_vector(15 downto 0);

begin

process
begin
wait until clk27'event and clk27='1';
    if clk_en='1' then
        if crc_reset ='1' then
            crc_i <= (others => '0');
        elsif en_window_d2='1' then
            crc_i(0)<=crc_i(10) xor crc_i(6) xor crc_i(2) xor d_d2(0);
            crc_i(1)<=crc_i(11) xor crc_i(7) xor crc_i(3) xor crc_i(0) xor d_d2(1);
            crc_i(2)<=crc_i(12) xor crc_i(8) xor crc_i(4) xor crc_i(1) xor crc_i(0) xor d_d2(2);
            crc_i(3)<=crc_i(13) xor crc_i(9) xor crc_i(5) xor crc_i(2) xor crc_i(1) xor d_d2(3);

            crc_i(4)<=crc_i(14) xor crc_i(3) xor d_d2(4);
            crc_i(5)<=crc_i(15) xor crc_i(4) xor crc_i(0) xor d_d2(5);
            crc_i(6)<=crc_i(5) xor crc_i(1) xor crc_i(0) xor d_d2(6);
            crc_i(7)<=crc_i(6) xor crc_i(2) xor crc_i(1) xor d_d2(7);
                
            crc_i(8)<=crc_i(7) xor crc_i(3) xor crc_i(2) xor d_d2(8);
            crc_i(9)<=crc_i(8) xor crc_i(4) xor crc_i(3) xor crc_i(0) xor d_d2(9);
            crc_i(10)<=crc_i(9) xor crc_i(5) xor crc_i(4) xor crc_i(1) xor crc_i(0) xor d_d2(10);
            crc_i(11)<=crc_i(5) xor crc_i(1) xor d_d2(11);

            crc_i(12)<=crc_i(6) xor crc_i(2) xor d_d2(12);
            crc_i(13)<=crc_i(7) xor crc_i(3) xor d_d2(13);
            crc_i(14)<=crc_i(8) xor crc_i(4) xor crc_i(0) xor d_d2(14);
            crc_i(15)<=crc_i(9) xor crc_i(5) xor crc_i(1) xor d_d2(15);
         end if;
    end if;
end process;

        parity(2)<= not (crc_i(15) xor crc_i(14) xor crc_i(13) xor crc_i(12));
        parity(1)<= crc_i(11) xor crc_i(10) xor crc_i(9) xor crc_i(8) xor crc_i(7) xor crc_i(6);
        parity(0)<= crc_i(5) xor crc_i(4) xor crc_i(3) xor crc_i(2) xor crc_i(1) xor crc_i(0);

        crc <=crc_i;
end a;
