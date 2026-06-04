--
--	Video Descrambler - Standard Independent
--
--          
--

--	-- Video Descrambler
--	component Descramb
--	port (
--		clk    : in  std_logic;
--		Din    : in  std_logic_vector (19 downto 0);
--		DinEn  : in  std_logic;
--		Dout   : out std_logic_vector (19 downto 0)
--	);
--	end component;


library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity Descramb is 
port (
		clk    : in  std_logic;
		Din    : in  std_logic_vector (19 downto 0);
		DinEn  : in  std_logic;
		Dout   : out std_logic_vector (19 downto 0)
	);
end Descramb;


architecture A of Descramb is

	signal sDin      : std_logic_vector(19 downto 0);
	signal sDin0d    : std_logic_vector(19 downto 11);
	signal sDin1d    : std_logic_vector(19 downto 0);
	signal sDin2d19  : std_logic;

begin

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin <= Din;
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin0d(11) <= sDin(11);
				sDin0d(12) <= sDin(12);
				sDin0d(13) <= sDin(13);
				sDin0d(14) <= sDin(14);
				sDin0d(15) <= sDin(15);
				sDin0d(16) <= sDin(16);
				sDin0d(17) <= sDin(17);
				sDin0d(18) <= sDin(18);
				sDin0d(19) <= sDin(19);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin1d(0)  <= sDin(0) xor sDin0d(15) xor sDin0d(11);
				sDin1d(1)  <= sDin(1) xor sDin0d(16) xor sDin0d(12);
				sDin1d(2)  <= sDin(2) xor sDin0d(17) xor sDin0d(13);
				sDin1d(3)  <= sDin(3) xor sDin0d(18) xor sDin0d(14);
				sDin1d(4)  <= sDin(4) xor sDin0d(19) xor sDin0d(15);

				sDin1d(5)  <= sDin(5)  xor sDin(0)  xor sDin0d(16);
				sDin1d(6)  <= sDin(6)  xor sDin(1)  xor sDin0d(17);
				sDin1d(7)  <= sDin(7)  xor sDin(2)  xor sDin0d(18);
				sDin1d(8)  <= sDin(8)  xor sDin(3)  xor sDin0d(19);

				sDin1d(9)  <= sDin(9)  xor sDin(4)  xor sDin(0);
				sDin1d(10) <= sDin(10) xor sDin(5)  xor sDin(1);
				sDin1d(11) <= sDin(11) xor sDin(6)  xor sDin(2);
				sDin1d(12) <= sDin(12) xor sDin(7)  xor sDin(3);
				sDin1d(13) <= sDin(13) xor sDin(8)  xor sDin(4);
				sDin1d(14) <= sDin(14) xor sDin(9)  xor sDin(5);
				sDin1d(15) <= sDin(15) xor sDin(10) xor sDin(6);
				sDin1d(16) <= sDin(16) xor sDin(11) xor sDin(7);
				sDin1d(17) <= sDin(17) xor sDin(12) xor sDin(8);
				sDin1d(18) <= sDin(18) xor sDin(13) xor sDin(9);
				sDin1d(19) <= sDin(19) xor sDin(14) xor sDin(10);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin2d19 <= sDin1d(19);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				Dout(0)  <= sDin1d(0)  xor sDin2d19;
				Dout(1)  <= sDin1d(1)  xor sDin1d(0);
				Dout(2)  <= sDin1d(2)  xor sDin1d(1);
				Dout(3)  <= sDin1d(3)  xor sDin1d(2);
				Dout(4)  <= sDin1d(4)  xor sDin1d(3);
				Dout(5)  <= sDin1d(5)  xor sDin1d(4);
				Dout(6)  <= sDin1d(6)  xor sDin1d(5);
				Dout(7)  <= sDin1d(7)  xor sDin1d(6);
				Dout(8)  <= sDin1d(8)  xor sDin1d(7);
				Dout(9)  <= sDin1d(9)  xor sDin1d(8);
				Dout(10) <= sDin1d(10) xor sDin1d(9);
				Dout(11) <= sDin1d(11) xor sDin1d(10);
				Dout(12) <= sDin1d(12) xor sDin1d(11);
				Dout(13) <= sDin1d(13) xor sDin1d(12);
				Dout(14) <= sDin1d(14) xor sDin1d(13);
				Dout(15) <= sDin1d(15) xor sDin1d(14);
				Dout(16) <= sDin1d(16) xor sDin1d(15);
				Dout(17) <= sDin1d(17) xor sDin1d(16);
				Dout(18) <= sDin1d(18) xor sDin1d(17);
				Dout(19) <= sDin1d(19) xor sDin1d(18);
			end if;
		end if;
	end process;

end A;




