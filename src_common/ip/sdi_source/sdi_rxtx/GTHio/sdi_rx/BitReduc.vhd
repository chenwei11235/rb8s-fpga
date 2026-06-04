--
--	Video Bit Reduction - Standard Independent
--
--	Configurations
--	- VidClk = 148M5 or 148M3
--	- Async 148M Data at 11x Oversampling					- SD
--	- Sync  148M Data at  1x Oversampling					- 3G
--	- Sync  148M Data at  2x Oversampling					- 1G5 (disabled)
--	- Sync   74M Data at  1x Oversampling With DinEn Active	- 1G5
--
--	- RefClkSel(2 downto 1) - 000 = 1G5
--	                        - 010 = 3G0
--	                        - 1XX = SD
--	- RefClkSel(0)          - 1/0 = 148M5/148M3
--
--


--	-- Video Bit Reduction
--	component BitReduc
--	port (
--		clk        : in  std_logic;
--		RefClkSel  : in  std_logic_vector(2 downto 0);
--		Din        : in  std_logic_vector(19 downto 0);
--		DinEn      : in  std_logic;
--		Dout       : out std_logic_vector(19 downto 0);
--		DoutEn     : out std_logic;
--		Dbg        : out std_logic_vector(3 downto 0)
--	);
--	end component;


library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity BitReduc is 
port (
		clk        : in  std_logic;
		RefClkSel  : in  std_logic_vector(2 downto 0);
		Din        : in  std_logic_vector(19 downto 0);
		DinEn      : in  std_logic;
		Dout       : out std_logic_vector(19 downto 0);
		DoutEn     : out std_logic;
		Dbg        : out std_logic_vector(3 downto 0)
	);
end BitReduc;


architecture A of BitReduc is

	signal sDinNeg1          : std_logic;
	signal sDin              : std_logic_vector(79 downto 0);
	signal sXOR              : std_logic_vector(79 downto 0);
	signal s2xOvr            : std_logic;
	signal s11xOvr           : std_logic;
	signal sRdBuf            : std_logic_vector(21 downto 0);
	signal sRdVal            : std_logic;
	signal sRdState          : std_logic_vector(3 downto 0);
	signal sWrState          : std_logic_vector(3 downto 0);
	signal sRdInc0a          : std_logic_vector(9 downto 0);
	signal sRdInc0b          : std_logic_vector(9 downto 0);
	signal sRdInc0           : std_logic_vector(9 downto 0);
	signal sRdInc1a          : std_logic_vector(9 downto 0);
	signal sRdInc1b          : std_logic_vector(9 downto 0);
	signal sRdInc1           : std_logic_vector(9 downto 0);
	signal sRdInc2a          : std_logic_vector(9 downto 0);
	signal sRdInc2b          : std_logic_vector(9 downto 0);
	signal sRdInc2           : std_logic_vector(9 downto 0);
	signal s2xData           : std_logic_vector(19 downto 0);
	signal sD2xEn            : std_logic;
	signal sDout2xEn         : std_logic;
	signal s11xData          : std_logic_vector(19 downto 0);
	signal sDout11xEn        : std_logic;
	signal sDen              : std_logic;
	signal sDout             : std_logic_vector(19 downto 0);
	signal sRdInc0x          : std_logic;
	signal sRdInc2x          : std_logic;
	signal sRdInc2_9         : std_logic;

begin

	-----------------------------------------------------------------------
	-- Data Input Latches
	-----------------------------------------------------------------------
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin(79 downto 60) <= Din;
				sDin(59 downto 40) <= sDin(79 downto 60);
				sDin(39 downto 20) <= sDin(59 downto 40);
				sDin(19 downto  0) <= sDin(39 downto 20);
				sDinNeg1           <= sDin(19);
			end if;
		end if;
	end process;


	-----------------------------------------------------------------------
	-- Data Bit Edge Detection
	-----------------------------------------------------------------------
	XORGEN: for i in 1 to 79 generate
		sXOR(i) <= sDin(i) xor sDin(i-1);
	end generate;
	sXOR(0) <= sDin(0) xor sDinNeg1;


--	-----------------------------------------------------------------------
--	-- 2x Oversampling Data Recovery
--	-----------------------------------------------------------------------
--	s2xOvr  <= not(RefClkSel(2)) and not(RefClkSel(1));
--
--	process (clk)
--	begin
--		if ( clk'event and clk='1' ) then
--			if ( DinEn='1' ) then
--				sD2xEn <= not(sD2xEn);
--				if ( sD2xEn='1' ) then
--					s2xData <= sDin(38) & sDin(36) & sDin(34) & sDin(32) & sDin(30) & sDin(28) & sDin(26) & sDin(24) & sDin(22) & sDin(20) &
--					           sDin(18) & sDin(16) & sDin(14) & sDin(12) & sDin(10) & sDin(8)  & sDin(6)  & sDin(4)  & sDin(2)  & sDin(0); 
--				end if;
--			end if;
--		end if;
--	end process;
--	sDout2xEn <= DinEn and sD2xEn;


	-----------------------------------------------------------------------
	-- 11x Oversampling Data Recovery
	-----------------------------------------------------------------------
	s11xOvr <= RefClkSel(2);

	RDINCGEN: for i in 0 to 9 generate
		process (clk)
		begin
			if ( clk'event and clk='1' ) then
				if ( DinEn='1' ) then
					sRdInc0a(i) <= sXOR(2*i+39) or sXOR(2*i+38) or sXOR(2*i+37);
					sRdInc0b(i) <= sXOR(2*i+50) or sXOR(2*i+49) or sXOR(2*i+48);
					sRdInc1a(i) <= sXOR(2*i+44) or sXOR(2*i+43) or sXOR(2*i+42) or sXOR(2*i+41) or sXOR(2*i+40);
					sRdInc1b(i) <= sXOR(2*i+55) or sXOR(2*i+54) or sXOR(2*i+53) or sXOR(2*i+52) or sXOR(2*i+51);
					sRdInc2a(i) <= sXOR(2*i+47) or sXOR(2*i+46) or sXOR(2*i+45);
					sRdInc2b(i) <= sXOR(2*i+58) or sXOR(2*i+57) or sXOR(2*i+56);
				end if;
			end if;
		end process;
		sRdInc0(i) <= sRdInc0a(i) or sRdInc0b(i);
		sRdInc1(i) <= sRdInc1a(i) or sRdInc1b(i);
		sRdInc2(i) <= sRdInc2a(i) or sRdInc2b(i);
	end generate;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				case sRdState is
					when  "0000" =>
						if ( sRdInc0(0)='1' ) then
							sRdState <= "0000";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(0)='1' ) then
							sRdState <= "0010";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0001";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0001" =>
						if ( sRdInc0(1)='1' ) then
							sRdState <= "0001";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(1)='1' ) then
							sRdState <= "0011";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0010";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0010" =>
						if ( sRdInc0(2)='1' ) then
							sRdState <= "0010";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(2)='1' ) then
							sRdState <= "0100";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0011";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0011" =>
						if ( sRdInc0(3)='1' ) then
							sRdState <= "0011";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(3)='1' ) then
							sRdState <= "0101";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0100";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0100" =>
						if ( sRdInc0(4)='1' ) then
							sRdState <= "0100";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(4)='1' ) then
							sRdState <= "0110";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0101";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0101" =>
						if ( sRdInc0(5)='1' ) then
							sRdState <= "0101";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(5)='1' ) then
							sRdState <= "0111";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0110";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0110" =>
						if ( sRdInc0(6)='1' ) then
							sRdState <= "0110";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(6)='1' ) then
							sRdState <= "1000";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0111";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "0111" =>
						if ( sRdInc0(7)='1' ) then
							sRdState <= "0111";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(7)='1' ) then
							sRdState <= "1001";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "1000";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "1000" =>
						if ( sRdInc0(8)='1' ) then
							sRdState <= "1000";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
						elsif ( sRdInc2(8)='1' ) then
							sRdState <= "1010";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "1001";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
					when  "1001" =>
						if ( sRdInc0(9)='1' ) then
							sRdState <= "1001";
							sRdInc0x <= '1';
							sRdInc2x <= '0';
--						elsif ( sRdInc2(9)='1' ) then
--							sRdState <= "1010";
--							sRdInc0x <= '0';
--							sRdInc2x <= '0';
						else
							sRdState <= "1010";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
						sRdInc2_9 <= sRdInc2(9);
					when  others =>
						if ( sRdInc2_9='1' ) then
							sRdState <= "0001";
							sRdInc0x <= '0';
							sRdInc2x <= '1';
						else
							sRdState <= "0000";
							sRdInc0x <= '0';
							sRdInc2x <= '0';
						end if;
						sRdInc2_9 <= '0';
				end case;
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				case sRdState is
					when  "0000" =>
						sRdBuf <= sDin(21 downto  0);
						sRdVal <= '1';
					when  "0001" =>
						sRdBuf <= sDin(23 downto  2);
						sRdVal <= '1';
					when  "0010" =>
						sRdBuf <= sDin(25 downto  4);
						sRdVal <= '1';
					when  "0011" =>
						sRdBuf <= sDin(27 downto  6);
						sRdVal <= '1';
					when  "0100" =>
						sRdBuf <= sDin(29 downto  8);
						sRdVal <= '1';
					when  "0101" =>
						sRdBuf <= sDin(31 downto 10);
						sRdVal <= '1';
					when  "0110" =>
						sRdBuf <= sDin(33 downto 12);
						sRdVal <= '1';
					when  "0111" =>
						sRdBuf <= sDin(35 downto 14);
						sRdVal <= '1';
					when  "1000" =>
						sRdBuf <= sDin(37 downto 16);
						sRdVal <= '1';
					when  "1001" =>
						sRdBuf <= sDin(39 downto 18);
						sRdVal <= '1';
					when  others =>
						sRdVal <= '0';
				end case;
			end if;
		end if;
	end process;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' and sRdVal='1' ) then
				if ( sWrState="1001" ) then
					sWrState <= "0000";
				else
					sWrState <= sWrState + 1;
				end if;
			end if;
		end if;
	end process;
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' and sRdVal='1' ) then
				case sWrState is
					when  "0000" =>
						s11xData(1 downto 0)   <= sRdBuf(16) & sRdBuf(5);
					when  "0001" =>
						s11xData(3 downto 2)   <= sRdBuf(16) & sRdBuf(5);
					when  "0010" =>
						s11xData(5 downto 4)   <= sRdBuf(16) & sRdBuf(5);
					when  "0011" =>
						s11xData(7 downto 6)   <= sRdBuf(16) & sRdBuf(5);
					when  "0100" =>
						s11xData(9 downto 8)   <= sRdBuf(16) & sRdBuf(5);
					when  "0101" =>
						s11xData(11 downto 10) <= sRdBuf(16) & sRdBuf(5);
					when  "0110" =>
						s11xData(13 downto 12) <= sRdBuf(16) & sRdBuf(5);
					when  "0111" =>
						s11xData(15 downto 14) <= sRdBuf(16) & sRdBuf(5);
					when  "1000" =>
						s11xData(17 downto 16) <= sRdBuf(16) & sRdBuf(5);
					when  "1001" =>
						s11xData(19 downto 18) <= sRdBuf(16) & sRdBuf(5);
					when  others =>
						null;
				end case;
			end if;
		end if;
	end process;
	sDout11xEn <= DinEn and sRdVal and not(sWrState(3)) and not(sWrState(2)) and not(sWrState(1)) and not(sWrState(0));


	-----------------------------------------------------------------------
	-- Data Output
	-----------------------------------------------------------------------
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( s11xOvr='1' ) then
				sDen <= sDout11xEn;
				if ( sDout11xEn='1' ) then
					sDout <= s11xData;
				end if;
--			elsif ( s2xOvr='1' ) then
--				sDen <= sDout2xEn;
--				if ( sDout2xEn='1' ) then
--					sDout <= s2xData;
--				end if;
			else
				sDen <= DinEn;
				if ( DinEn='1' ) then
					sDout <= sDin(19 downto 0);
				end if;
			end if;
		end if;
	end process;

	DoutEn <= sDen;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( sDen='1' ) then
				Dout <= sDout;
			end if;
		end if;
	end process;


	-----------------------------------------------------------------------
	-- Debug
	-----------------------------------------------------------------------
	Dbg(0) <= '0';
	Dbg(1) <= '0';
	Dbg(2) <= '0';
	Dbg(3) <= '0';


end A;



