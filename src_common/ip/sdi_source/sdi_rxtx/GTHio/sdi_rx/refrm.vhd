--
--	Video Reframer - Standard Independent
--
--	2 Video Clock Delay
--          
--

--	-- Video Reframer
--	component Refrm
--	port (
--		clk        : in  std_logic;
--		Din        : in  std_logic_vector (19 downto 0);
--		DinEn      : in  std_logic;
--		Dout       : out std_logic_vector (19 downto 0);
--		Dbg        : out std_logic_vector(3 downto 0)
--	);
--	end component;


library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity Refrm is
port (
		clk        : in  std_logic;
		Din        : in  std_logic_vector (19 downto 0);
		DinEn      : in  std_logic;
		Dout       : out std_logic_vector (19 downto 0);
		Dbg        : out std_logic_vector(3 downto 0)
	);
end Refrm;


architecture A of Refrm is

	signal sDinCnt            : std_logic_vector(3 downto 0);
	signal sDinSD             : std_logic;
    signal sDin               : std_logic_vector(39 downto 0);
    signal sXORin             : std_logic_vector(19 downto 0);
    signal sXORdin            : std_logic_vector(19 downto 0);
    signal sXOR               : std_logic_vector(75 downto 0);
    signal sXORd              : std_logic_vector(75 downto 0);
	signal sXORlow            : std_logic_vector(17 downto 0);
	signal sXORhigh           : std_logic_vector(19 downto 0);
	signal sXORedgeLow        : std_logic_vector(19 downto 0);
	signal sDinSelBlk         : std_logic_vector(9 downto 0);
	signal sDinSelA           : std_logic_vector(19 downto 0);
	signal sDinSel            : std_logic_vector(19 downto 0);
	signal sDinSelRdy         : std_logic_vector(4 downto 0);
	signal sDinSelEn          : std_logic;
	signal sSel               : std_logic_vector(19 downto 0);
	signal sC0                : std_logic_vector(19 downto 0);
	signal sC1                : std_logic_vector(19 downto 0);
	signal sC2                : std_logic_vector(19 downto 0);
	signal sC3                : std_logic_vector(19 downto 0);
	signal sC4                : std_logic_vector(19 downto 0);
    signal sCval              : std_logic_vector (4 downto 0);

begin

	-- Input Data - SD Detection
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDinCnt <= "0000";
				sDinSD  <= sDinCnt(3) or sDinCnt(2);
			else
				sDinCnt <= sDinCnt + 1;
			end if;
		end if;
	end process;

	-- Input Data Latches
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin(39 downto 20) <= Din;
				sDin(19 downto 0)  <= sDin(39 downto 20);
			end if;
		end if;
	end process;

	-- Input Data XOR
	XORGEN: for i in 0 to 19 generate
		sXORin(i)  <= sDin(i+6) xor sDin(i+5);
		sXORdin(i) <= sDin(i+5);
	end generate;
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sXOR  <= sXORin  & sXOR(75 downto 20);
				sXORd <= sXORdin & sXORd(75 downto 20);
			end if;
		end if;
	end process;

	-- Low Nibbles
	XORLOGEN: for i in 0 to 17 generate
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sXORlow(i) <= not(sXOR((i*4)+7) or sXOR((i*4)+6) or sXOR((i*4)+5) or sXOR((i*4)+4));
			end if;
		end if;
	end process;
	end generate;

	-- High Nibbles, High to Low Transition
	XORHIGEN: for i in 0 to 4 generate
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sXORhigh((i*4)+0) <= sXOR((i*4)+20) and not(sXOR((i*4)+23) or sXOR((i*4)+22) or sXOR((i*4)+21)) and not(sXORd((i*4)+21));
				sXORhigh((i*4)+1) <= sXOR((i*4)+21) and not(sXOR((i*4)+23) or sXOR((i*4)+22) or sXOR((i*4)+20)) and not(sXORd((i*4)+22));
				sXORhigh((i*4)+2) <= sXOR((i*4)+22) and not(sXOR((i*4)+23) or sXOR((i*4)+21) or sXOR((i*4)+20)) and not(sXORd((i*4)+23));
				sXORhigh((i*4)+3) <= sXOR((i*4)+23) and not(sXOR((i*4)+22) or sXOR((i*4)+21) or sXOR((i*4)+20)) and not(sXORd((i*4)+24));
			end if;
		end if;
	end process;
	end generate;

	-- Low Outside Edges (For SD Only)
	XOREDGEGEN: for i in 0 to 4 generate
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sXORedgeLow((i*4)+0) <= not(sXOR((i*4)+41) or sXOR((i*4)+40) or sXOR((i*4)+15) or sXOR((i*4)+14) or sXOR((i*4)+13));
				sXORedgeLow((i*4)+1) <= not(sXOR((i*4)+42) or sXOR((i*4)+41) or sXOR((i*4)+40) or sXOR((i*4)+15) or sXOR((i*4)+14));
				sXORedgeLow((i*4)+2) <= not(sXOR((i*4)+15));
				sXORedgeLow((i*4)+3) <= not(sXOR((i*4)+44));
			end if;
		end if;
	end process;
	end generate;

	-- Data Word Selection
	DINSELGEN: for i in 0 to 4 generate
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDinSelBlk(i)   <= sXORlow(i+8) and sXORlow(i+7) and sXORlow(i+6) and sXORlow(i+5) and sXORlow(i+3);
				sDinSelBlk(i+5) <= sXORlow(i+13) and sXORlow(i+12) and sXORlow(i+2) and sXORlow(i+1) and sXORlow(i+0);
				if ( sDinSD='1' ) then
					sDinSelA((i*4)+0) <=                  sXORhigh((i*4)+0)  and sXORedgeLow((i*4)+0);
					sDinSelA((i*4)+1) <=                  sXORhigh((i*4)+1)  and sXORedgeLow((i*4)+1);
					sDinSelA((i*4)+2) <= sXORlow(i+9) and sXORhigh((i*4)+2)  and sXORedgeLow((i*4)+2);
					sDinSelA((i*4)+3) <= sXORlow(i+9) and sXORhigh((i*4)+3)  and sXORedgeLow((i*4)+3);
				else
					sDinSelA((i*4)+0) <= sXORhigh((i*4)+0) and sXORlow(i+11) and sXORlow(i+10) and sXORlow(i+9);
					sDinSelA((i*4)+1) <= sXORhigh((i*4)+1) and sXORlow(i+11) and sXORlow(i+10) and sXORlow(i+9);
					sDinSelA((i*4)+2) <= sXORhigh((i*4)+2) and sXORlow(i+11) and sXORlow(i+10) and sXORlow(i+9);
					sDinSelA((i*4)+3) <= sXORhigh((i*4)+3) and sXORlow(i+11) and sXORlow(i+10) and sXORlow(i+9);
				end if;
			end if;
		end if;
	end process;
	end generate;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if ( sDinSD='1' ) then
					sDinSel(0)    <= sDinSelA(0)  and sDinSelBlk(0);
					sDinSel(1)    <= sDinSelA(1)  and sDinSelBlk(0);
					sDinSel(2)    <= sDinSelA(2)  and sDinSelBlk(0);
					sDinSel(3)    <= sDinSelA(3)  and sDinSelBlk(0);
					sDinSel(4)    <= sDinSelA(4)  and sDinSelBlk(1);
					sDinSel(5)    <= sDinSelA(5)  and sDinSelBlk(1);
					sDinSel(6)    <= sDinSelA(6)  and sDinSelBlk(1);
					sDinSel(7)    <= sDinSelA(7)  and sDinSelBlk(1);
					sDinSel(8)    <= sDinSelA(8)  and sDinSelBlk(2);
					sDinSel(9)    <= sDinSelA(9)  and sDinSelBlk(2);
					sDinSel(10)   <= sDinSelA(10) and sDinSelBlk(2);
					sDinSel(11)   <= sDinSelA(11) and sDinSelBlk(2);
					sDinSel(12)   <= sDinSelA(12) and sDinSelBlk(3);
					sDinSel(13)   <= sDinSelA(13) and sDinSelBlk(3);
					sDinSel(14)   <= sDinSelA(14) and sDinSelBlk(3);
					sDinSel(15)   <= sDinSelA(15) and sDinSelBlk(3);
					sDinSel(16)   <= sDinSelA(16) and sDinSelBlk(4);
					sDinSel(17)   <= sDinSelA(17) and sDinSelBlk(4);
					sDinSel(18)   <= sDinSelA(18) and sDinSelBlk(4);
					sDinSel(19)   <= sDinSelA(19) and sDinSelBlk(4);
					sDinSelRdy(0) <= (sDinSelA(3)  or sDinSelA(2)  or sDinSelA(1)  or sDinSelA(0))  and sDinSelBlk(0);
					sDinSelRdy(1) <= (sDinSelA(7)  or sDinSelA(6)  or sDinSelA(5)  or sDinSelA(4))  and sDinSelBlk(1);
					sDinSelRdy(2) <= (sDinSelA(11) or sDinSelA(10) or sDinSelA(9)  or sDinSelA(8))  and sDinSelBlk(2);
					sDinSelRdy(3) <= (sDinSelA(15) or sDinSelA(14) or sDinSelA(13) or sDinSelA(12)) and sDinSelBlk(3);
					sDinSelRdy(4) <= (sDinSelA(19) or sDinSelA(18) or sDinSelA(17) or sDinSelA(16)) and sDinSelBlk(4);
				else
					sDinSel(10)   <= sDinSelA(0)  and sDinSelBlk(0) and sDinSelBlk(5);
					sDinSel(11)   <= sDinSelA(1)  and sDinSelBlk(0) and sDinSelBlk(5);
					sDinSel(12)   <= sDinSelA(2)  and sDinSelBlk(0) and sDinSelBlk(5);
					sDinSel(13)   <= sDinSelA(3)  and sDinSelBlk(0) and sDinSelBlk(5);
					sDinSel(14)   <= sDinSelA(4)  and sDinSelBlk(1) and sDinSelBlk(6);
					sDinSel(15)   <= sDinSelA(5)  and sDinSelBlk(1) and sDinSelBlk(6);
					sDinSel(16)   <= sDinSelA(6)  and sDinSelBlk(1) and sDinSelBlk(6);
					sDinSel(17)   <= sDinSelA(7)  and sDinSelBlk(1) and sDinSelBlk(6);
					sDinSel(18)   <= sDinSelA(8)  and sDinSelBlk(2) and sDinSelBlk(7);
					sDinSel(19)   <= sDinSelA(9)  and sDinSelBlk(2) and sDinSelBlk(7);
					sDinSel(0)    <= sDinSelA(10) and sDinSelBlk(2) and sDinSelBlk(7);
					sDinSel(1)    <= sDinSelA(11) and sDinSelBlk(2) and sDinSelBlk(7);
					sDinSel(2)    <= sDinSelA(12) and sDinSelBlk(3) and sDinSelBlk(8);
					sDinSel(3)    <= sDinSelA(13) and sDinSelBlk(3) and sDinSelBlk(8);
					sDinSel(4)    <= sDinSelA(14) and sDinSelBlk(3) and sDinSelBlk(8);
					sDinSel(5)    <= sDinSelA(15) and sDinSelBlk(3) and sDinSelBlk(8);
					sDinSel(6)    <= sDinSelA(16) and sDinSelBlk(4) and sDinSelBlk(9);
					sDinSel(7)    <= sDinSelA(17) and sDinSelBlk(4) and sDinSelBlk(9);
					sDinSel(8)    <= sDinSelA(18) and sDinSelBlk(4) and sDinSelBlk(9);
					sDinSel(9)    <= sDinSelA(19) and sDinSelBlk(4) and sDinSelBlk(9);
					sDinSelRdy(0) <= (sDinSelA(3)  or sDinSelA(2)  or sDinSelA(1)  or sDinSelA(0))  and sDinSelBlk(0) and sDinSelBlk(5);
					sDinSelRdy(1) <= (sDinSelA(7)  or sDinSelA(6)  or sDinSelA(5)  or sDinSelA(4))  and sDinSelBlk(1) and sDinSelBlk(6);
					sDinSelRdy(2) <= (sDinSelA(11) or sDinSelA(10) or sDinSelA(9)  or sDinSelA(8))  and sDinSelBlk(2) and sDinSelBlk(7);
					sDinSelRdy(3) <= (sDinSelA(15) or sDinSelA(14) or sDinSelA(13) or sDinSelA(12)) and sDinSelBlk(3) and sDinSelBlk(8);
					sDinSelRdy(4) <= (sDinSelA(19) or sDinSelA(18) or sDinSelA(17) or sDinSelA(16)) and sDinSelBlk(4) and sDinSelBlk(9);
				end if;
			end if;
		end if;
	end process;

	-- Latch And Hold Result
	sDinSelEn <= sDinSelRdy(4) or sDinSelRdy(3) or sDinSelRdy(2) or sDinSelRdy(1) or sDinSelRdy(0);
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if ( sDinSelEn='1' ) then
					sSel <= sDinSel;
				end if;
			end if;
		end if;
	end process;

	-- Data Output MUX
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				case sSel(3 downto 0) is
					when  "0001" =>
						sC0 <= sDin(19 downto 0);
					when  "0010" =>
						sC0 <= sDin(20 downto 1);
					when  "0100" =>
						sC0 <= sDin(21 downto 2);
					when  others =>
						sC0 <= sDin(22 downto 3);
				end case;
				sCval(0) <= sSel(3) or sSel(2) or sSel(1) or sSel(0);

				case sSel(7 downto 4) is
					when  "0001" =>
						sC1 <= sDin(23 downto 4);
					when  "0010" =>
						sC1 <= sDin(24 downto 5);
					when  "0100" =>
						sC1 <= sDin(25 downto 6);
					when  others =>
						sC1 <= sDin(26 downto 7);
				end case;
				sCval(1) <= sSel(7) or sSel(6) or sSel(5) or sSel(4);

				case sSel(11 downto 8) is
					when  "0001" =>
						sC2 <= sDin(27 downto 8);
					when  "0010" =>
						sC2 <= sDin(28 downto 9);
					when  "0100" =>
						sC2 <= sDin(29 downto 10);
					when  others =>
						sC2 <= sDin(30 downto 11);
				end case;
				sCval(2) <= sSel(11) or sSel(10) or sSel(9) or sSel(8);

				case sSel(15 downto 12) is
					when  "0001" =>
						sC3 <= sDin(31 downto 12);
					when  "0010" =>
						sC3 <= sDin(32 downto 13);
					when  "0100" =>
						sC3 <= sDin(33 downto 14);
					when  others =>
						sC3 <= sDin(34 downto 15);
				end case;
				sCval(3) <= sSel(15) or sSel(14) or sSel(13) or sSel(12);

				case sSel(19 downto 16) is
					when  "0001" =>
						sC4 <= sDin(35 downto 16);
					when  "0010" =>
						sC4 <= sDin(36 downto 17);
					when  "0100" =>
						sC4 <= sDin(37 downto 18);
					when  others =>
						sC4 <= sDin(38 downto 19);
				end case;
				sCval(4) <= sSel(19) or sSel(18) or sSel(17) or sSel(16);
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				case sCval is
					when  "00001" =>
						Dout <= sC0;
					when  "00010" =>
						Dout <= sC1;
					when  "00100" =>
						Dout <= sC2;
					when  "01000" =>
						Dout <= sC3;
					when  "10000" =>
						Dout <= sC4;
					when  others =>
						Dout <= (others=>'0');
				end case;
			end if;
		end if;
	end process;

	-- Debug
	Dbg(0) <= sDinSelEn;
	Dbg(1) <= '0';
	Dbg(2) <= '0';
	Dbg(3) <= '0';

end A;




