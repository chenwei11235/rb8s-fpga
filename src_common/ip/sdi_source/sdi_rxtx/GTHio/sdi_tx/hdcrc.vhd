--
--	CRC for HDTV 292M
--	The polynomial is: X18 + X5+ X4+ X0, LSB first
--
--

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity HDCRC is
	port(
		clk   : in  std_logic;
		Din   : in  std_logic_vector(9 downto 0);
		en    : in  std_logic;
		rst   : in  std_logic;
		Dout  : out std_logic_vector(17 downto 0)
	);
	end HDCRC;

architecture A of HDCRC is

	signal sCRC  : std_logic_vector(17 downto 0);

begin

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( rst='1' ) then
				sCRC <= (others=>'0');
			elsif ( en='1' ) then
				sCRC(0)  <=                                  sCRC(10);
				sCRC(1)  <=                                  sCRC(11);
				sCRC(2)  <=                                  sCRC(12);
				sCRC(3)  <=            Din(0)            xor sCRC(13) xor sCRC(0);
				sCRC(4)  <= Din(0) xor Din(1)            xor sCRC(14) xor sCRC(1) xor sCRC(0);
				sCRC(5)  <= Din(1) xor Din(2)            xor sCRC(15) xor sCRC(2) xor sCRC(1);
				sCRC(6)  <= Din(2) xor Din(3)            xor sCRC(16) xor sCRC(3) xor sCRC(2);
				sCRC(7)  <= Din(3) xor Din(4)            xor sCRC(17) xor sCRC(4) xor sCRC(3);
				sCRC(8)  <= Din(4) xor Din(5) xor Din(0) xor sCRC(0)  xor sCRC(5) xor sCRC(4);
				sCRC(9)  <= Din(5) xor Din(6) xor Din(1) xor sCRC(1)  xor sCRC(6) xor sCRC(5);
				sCRC(10) <= Din(6) xor Din(7) xor Din(2) xor sCRC(2)  xor sCRC(7) xor sCRC(6);
				sCRC(11) <= Din(7) xor Din(8) xor Din(3) xor sCRC(3)  xor sCRC(8) xor sCRC(7);
				sCRC(12) <= Din(8) xor Din(9) xor Din(4) xor sCRC(4)  xor sCRC(9) xor sCRC(8);
				sCRC(13) <= Din(9) xor            Din(5) xor sCRC(5)              xor sCRC(9);
				sCRC(14) <=                       Din(6) xor sCRC(6);
				sCRC(15) <=                       Din(7) xor sCRC(7);
				sCRC(16) <=                       Din(8) xor sCRC(8);
				sCRC(17) <=                       Din(9) xor sCRC(9);
			end if;
		end if;
	end process;

    Dout <= sCRC;

end A;



