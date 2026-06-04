--
--	Video Bit Extension - Standard Independent
--
--          
--

--	-- Video Bit Extension
--	component BitExtnd
--	port (
--		clk    : in  std_logic;
--		Din    : in  std_logic_vector (19 downto 0);
--		DinEn  : in  std_logic;
--		Dout   : out std_logic_vector (19 downto 0)
--	);
--	end component;


library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity BitExtnd is 
port (
		clk    : in  std_logic;
		Din    : in  std_logic_vector (19 downto 0);
		DinEn  : in  std_logic;
		Dout   : out std_logic_vector (19 downto 0)
	);
end BitExtnd;


architecture A of BitExtnd is

	type D11x20array is array (0 to 10) of std_logic_vector(19 downto 0);

	signal sDinEnCnt         : std_logic_vector(3 downto 0);
	signal sTxCnt            : std_logic_vector(3 downto 0);
	signal sTXin             : D11x20array;
	signal sBuf              : D11x20array;

begin

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDinEnCnt <= (others=>'0');
				sTxCnt    <= sDinEnCnt;
			else
				sDinEnCnt <= sDinEnCnt + 1;
			end if;
		end if;
	end process;

	with sTxCnt select
	sTXin(0)  <= Din                                                                                        when "0000",
	             Din(9) & Din(9) & Din(8) & Din(8) & Din(7) & Din(7) & Din(6) & Din(6) & Din(5) & Din(5) & 
	             Din(4) & Din(4) & Din(3) & Din(3) & Din(2) & Din(2) & Din(1) & Din(1) & Din(0) & Din(0)    when "0001",
	             Din(1) & Din(1) & Din(1) & Din(1) & Din(1) & Din(1) & Din(1) & Din(1) & Din(1) & Din(0) & 
	             Din(0) & Din(0) & Din(0) & Din(0) & Din(0) & Din(0) & Din(0) & Din(0) & Din(0) & Din(0)    when others;

	with sTxCnt select
	sTXin(1)  <= Din(19) & Din(19) & Din(18) & Din(18) & Din(17) & Din(17) & Din(16) & Din(16) & Din(15) & Din(15) & 
	             Din(14) & Din(14) & Din(13) & Din(13) & Din(12) & Din(12) & Din(11) & Din(11) & Din(10) & Din(10)   when "0001",
	             Din(3)  & Din(3)  & Din(3)  & Din(3)  & Din(3)  & Din(3)  & Din(3)  & Din(2)  & Din(2)  & Din(2)  & 
	             Din(2)  & Din(2)  & Din(2)  & Din(2)  & Din(2)  & Din(2)  & Din(2)  & Din(2)  & Din(1)  & Din(1)    when others;

	sTXin(2)  <= Din(5) & Din(5) & Din(5) & Din(5) & Din(5) & Din(4) & Din(4) & Din(4) & Din(4) & Din(4) & 
	             Din(4) & Din(4) & Din(4) & Din(4) & Din(4) & Din(4) & Din(3) & Din(3) & Din(3) & Din(3);

	sTXin(3)  <= Din(7) & Din(7) & Din(7) & Din(6) & Din(6) & Din(6) & Din(6) & Din(6) & Din(6) & Din(6) & 
	             Din(6) & Din(6) & Din(6) & Din(6) & Din(5) & Din(5) & Din(5) & Din(5) & Din(5) & Din(5);

	sTXin(4)  <= Din(9) & Din(8) & Din(8) & Din(8) & Din(8) & Din(8) & Din(8) & Din(8) & Din(8) & Din(8) & 
	             Din(8) & Din(8) & Din(7) & Din(7) & Din(7) & Din(7) & Din(7) & Din(7) & Din(7) & Din(7);

	sTXin(5)  <= Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & Din(10) & 
	             Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9)  & Din(9);

	sTXin(6)  <= Din(12) & Din(12) & Din(12) & Din(12) & Din(12) & Din(12) & Din(12) & Din(12) & Din(11) & Din(11) & 
	             Din(11) & Din(11) & Din(11) & Din(11) & Din(11) & Din(11) & Din(11) & Din(11) & Din(11) & Din(10);

	sTXin(7)  <= Din(14) & Din(14) & Din(14) & Din(14) & Din(14) & Din(14) & Din(13) & Din(13) & Din(13) & Din(13) & 
	             Din(13) & Din(13) & Din(13) & Din(13) & Din(13) & Din(13) & Din(13) & Din(12) & Din(12) & Din(12);

	sTXin(8)  <= Din(16) & Din(16) & Din(16) & Din(16) & Din(15) & Din(15) & Din(15) & Din(15) & Din(15) & Din(15) & 
	             Din(15) & Din(15) & Din(15) & Din(15) & Din(15) & Din(14) & Din(14) & Din(14) & Din(14) & Din(14);

	sTXin(9)  <= Din(18) & Din(18) & Din(17) & Din(17) & Din(17) & Din(17) & Din(17) & Din(17) & Din(17) & Din(17) & 
	             Din(17) & Din(17) & Din(17) & Din(16) & Din(16) & Din(16) & Din(16) & Din(16) & Din(16) & Din(16);

	sTXin(10) <= Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & Din(19) & 
	             Din(19) & Din(18) & Din(18) & Din(18) & Din(18) & Din(18) & Din(18) & Din(18) & Din(18) & Din(18);

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sBuf(10) <= sTXin(10);
				sBuf(9)  <= sTXin(9);
				sBuf(8)  <= sTXin(8);
				sBuf(7)  <= sTXin(7);
				sBuf(6)  <= sTXin(6);
				sBuf(5)  <= sTXin(5);
				sBuf(4)  <= sTXin(4);
				sBuf(3)  <= sTXin(3);
				sBuf(2)  <= sTXin(2);
				sBuf(1)  <= sTXin(1);
				sBuf(0)  <= sTXin(0);
			else
				sBuf(9) <= sBuf(10);
				sBuf(8) <= sBuf(9);
				sBuf(7) <= sBuf(8);
				sBuf(6) <= sBuf(7);
				sBuf(5) <= sBuf(6);
				sBuf(4) <= sBuf(5);
				sBuf(3) <= sBuf(4);
				sBuf(2) <= sBuf(3);
				sBuf(1) <= sBuf(2);
				sBuf(0) <= sBuf(1);
			end if;
		end if;
	end process;

	Dout <= sBuf(0);

end A;



