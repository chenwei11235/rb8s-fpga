--
--	Video Scrambler - Standard Independent
--
--	5 Video Clock Delay
--          
--

--	-- Video Scrambler
--	component Scramb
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


entity Scramb is 
port (
		clk    : in  std_logic;
		Din    : in  std_logic_vector (19 downto 0);
		DinEn  : in  std_logic;
		Dout   : out std_logic_vector (19 downto 0)
	);
end Scramb;


architecture A of Scramb is

	signal sDin      : std_logic_vector(19 downto 0);
	signal sDin1d    : std_logic_vector(19 downto 0);
	signal sDin2d    : std_logic_vector(19 downto 0);
	signal sDin3d    : std_logic_vector(19 downto 0);
	signal sDout     : std_logic_vector(19 downto 0);
	signal sDin3d15  : std_logic;

begin

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin(0)  <= Din(0);
				sDin(1)  <= Din(1);
				sDin(2)  <= Din(2);
				sDin(3)  <= Din(3);
				sDin(4)  <= Din(4);
				sDin(5)  <= Din(5)  xor Din(0);
				sDin(6)  <= Din(6)  xor Din(1);
				sDin(7)  <= Din(7)  xor Din(2);
				sDin(8)  <= Din(8)  xor Din(3);
				sDin(9)  <= Din(9)  xor Din(4)  xor Din(0);
				sDin(10) <= Din(10) xor Din(5)  xor Din(1)  xor Din(0);
				sDin(11) <= Din(11) xor Din(6)  xor Din(2)  xor Din(1);
				sDin(12) <= Din(12) xor Din(7)  xor Din(3)  xor Din(2);
				sDin(13) <= Din(13) xor Din(8)  xor Din(4)  xor Din(3);
				sDin(14) <= Din(14) xor Din(9)  xor Din(5)  xor Din(4);
				sDin(15) <= Din(15) xor Din(10) xor Din(6)  xor Din(5) xor Din(0);
				sDin(16) <= Din(16) xor Din(11) xor Din(7)  xor Din(6) xor Din(1);
				sDin(17) <= Din(17) xor Din(12) xor Din(8)  xor Din(7) xor Din(2);
				sDin(18) <= Din(18) xor Din(13) xor Din(9)  xor Din(8) xor Din(3) xor Din(0);
				sDin(19) <= Din(19) xor Din(14) xor Din(10) xor Din(9) xor Din(4) xor Din(1) xor Din(0);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin1d(0)  <= sDin(0)  xor sDin1d(15) xor sDin1d(11);
				sDin1d(1)  <= sDin(1)  xor sDin1d(16) xor sDin1d(12);
				sDin1d(2)  <= sDin(2)  xor sDin1d(17) xor sDin1d(13);
				sDin1d(3)  <= sDin(3)  xor sDin1d(18) xor sDin1d(14);
				sDin1d(4)  <= sDin(4)  xor sDin1d(19) xor sDin1d(15);
				sDin1d(5)  <= sDin(5)  xor sDin1d(15) xor sDin1d(11) xor sDin1d(16);
				sDin1d(6)  <= sDin(6)  xor sDin1d(16) xor sDin1d(12) xor sDin1d(17);
				sDin1d(7)  <= sDin(7)  xor sDin1d(17) xor sDin1d(13) xor sDin1d(18);
				sDin1d(8)  <= sDin(8)  xor sDin1d(18) xor sDin1d(14) xor sDin1d(19);
				sDin1d(9)  <= sDin(9)  xor sDin1d(19) xor sDin1d(11);
				sDin1d(10) <= sDin(10) xor sDin1d(15) xor sDin1d(12) xor sDin1d(11);
				sDin1d(11) <= sDin(11) xor sDin1d(16) xor sDin1d(13) xor sDin1d(12);
				sDin1d(12) <= sDin(12) xor sDin1d(17) xor sDin1d(14) xor sDin1d(13);
				sDin1d(13) <= sDin(13) xor sDin1d(18) xor sDin1d(15) xor sDin1d(14);
				sDin1d(14) <= sDin(14) xor sDin1d(19) xor sDin1d(16) xor sDin1d(15);
				sDin1d(15) <= sDin(15) xor sDin1d(15) xor sDin1d(11) xor sDin1d(16) xor sDin1d(17);
				sDin1d(16) <= sDin(16) xor sDin1d(16) xor sDin1d(12) xor sDin1d(17) xor sDin1d(18);
				sDin1d(17) <= sDin(17) xor sDin1d(17) xor sDin1d(13) xor sDin1d(18) xor sDin1d(19);
				sDin1d(18) <= sDin(18) xor sDin1d(18) xor sDin1d(15) xor sDin1d(14) xor sDin1d(19) xor sDin1d(11);
				sDin1d(19) <= sDin(19) xor sDin1d(19) xor sDin1d(16) xor sDin1d(11) xor sDin1d(12);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin2d(0)  <= sDin1d(0);
				sDin2d(1)  <= sDin1d(1)  xor sDin1d(0);
				sDin2d(2)  <= sDin1d(2)  xor sDin1d(1)  xor sDin1d(0);
				sDin2d(3)  <= sDin1d(3)  xor sDin1d(2)  xor sDin1d(1)  xor sDin1d(0);
				sDin2d(4)  <= sDin1d(4);
				sDin2d(5)  <= sDin1d(5)  xor sDin1d(4);
				sDin2d(6)  <= sDin1d(6)  xor sDin1d(5)  xor sDin1d(4);
				sDin2d(7)  <= sDin1d(7)  xor sDin1d(6)  xor sDin1d(5)  xor sDin1d(4);
				sDin2d(8)  <= sDin1d(8);
				sDin2d(9)  <= sDin1d(9)  xor sDin1d(8);
				sDin2d(10) <= sDin1d(10) xor sDin1d(9)  xor sDin1d(8);
				sDin2d(11) <= sDin1d(11) xor sDin1d(10) xor sDin1d(9)  xor sDin1d(8);
				sDin2d(12) <= sDin1d(12);
				sDin2d(13) <= sDin1d(13) xor sDin1d(12);
				sDin2d(14) <= sDin1d(14) xor sDin1d(13) xor sDin1d(12);
				sDin2d(15) <= sDin1d(15) xor sDin1d(14) xor sDin1d(13) xor sDin1d(12);
				sDin2d(16) <= sDin1d(16);
				sDin2d(17) <= sDin1d(17) xor sDin1d(16);
				sDin2d(18) <= sDin1d(18) xor sDin1d(17) xor sDin1d(16);
				sDin2d(19) <= sDin1d(19) xor sDin1d(18) xor sDin1d(17) xor sDin1d(16);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin3d(0)  <= sDin2d(0);
				sDin3d(1)  <= sDin2d(1);
				sDin3d(2)  <= sDin2d(2);
				sDin3d(3)  <= sDin2d(3);
				sDin3d(4)  <= sDin2d(4)  xor sDin2d(3);
				sDin3d(5)  <= sDin2d(5)  xor sDin2d(3);
				sDin3d(6)  <= sDin2d(6)  xor sDin2d(3);
				sDin3d(7)  <= sDin2d(7)  xor sDin2d(3);
				sDin3d(8)  <= sDin2d(8)  xor sDin2d(7)  xor sDin2d(3);
				sDin3d(9)  <= sDin2d(9)  xor sDin2d(7)  xor sDin2d(3);
				sDin3d(10) <= sDin2d(10) xor sDin2d(7)  xor sDin2d(3);
				sDin3d(11) <= sDin2d(11) xor sDin2d(7)  xor sDin2d(3);
				sDin3d(12) <= sDin2d(12) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(13) <= sDin2d(13) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(14) <= sDin2d(14) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(15) <= sDin2d(15) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(16) <= sDin2d(16) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(17) <= sDin2d(17) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(18) <= sDin2d(18) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d(19) <= sDin2d(19) xor sDin2d(11) xor sDin2d(7) xor sDin2d(3);
				sDin3d15   <= sDin2d(15);
			end if;
		end if;
	end process;

	GEN1: for i in 0 to 15 generate
		process (clk)
		begin
			if ( clk'event and clk='1' ) then
				if ( DinEn='1' ) then
					sDout(i) <= sDin3d(i) xor sDout(19);
				end if;
			end if;
		end process;
	end generate;
	GEN2: for i in 16 to 19 generate
		process (clk)
		begin
			if ( clk'event and clk='1' ) then
				if ( DinEn='1' ) then
					sDout(i) <= sDin3d(i) xor sDin3d15 xor sDout(19);
				end if;
			end if;
		end process;
	end generate;
	Dout <= sDout;

end A;



