-----------------------------------------------------------------------------------------
--   Description: 
--      Line Number Embedding (multi-frame rates)
--      2 Video Clock Delay
--
--  Rev     Author      Date            Changes
-----------------------------------------------------------------------------------------
--  1.1     ZK          2018/04/27    	Copy from ACO project
--  1.2     ZK          2018/07/05      Add port iVidMod for detecting SD standard
--  1.3     XXXX        2020/12/12      Extend Din/Dout bit witdth to 80 bit for 4K to embed ln in all link
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity LineEmb is port 
	( 
		iVidMod: in  std_logic_vector(1 downto 0);   -- "00" HD; "01" SD; "10" 3G
		clk    : in  std_logic;
		Din    : in  std_logic_vector (79 downto 0);
		DinEn  : in  std_logic;
		Dout   : out std_logic_vector (79 downto 0)
	);
end LineEmb;

architecture A of LineEmb is

	signal sBypass       : std_logic;
	signal sLow          : std_logic;
	signal sHigh         : std_logic;
	signal sZeros        : std_logic_vector(3 downto 0);
	signal sOnes         : std_logic_vector(5 downto 0);
	signal sFlag         : std_logic;
	signal sFlagSL       : std_logic;
	signal sFlagDL       : std_logic;
	signal sSAV          : std_logic_vector(4 downto 0);
	signal sEAV          : std_logic_vector(4 downto 0);
	signal sVbit         : std_logic;
	signal sVbit1d       : std_logic;
	signal sFbit         : std_logic;
	signal sHbit         : std_logic;
	signal sDLvid        : std_logic;
	signal sDin          : std_logic_vector(79 downto 0);
	signal sLN0          : std_logic_vector(9 downto 0);
	signal sLN1          : std_logic_vector(9 downto 0);
	signal sLineNo       : std_logic_vector(10 downto 0);
	signal sLineNoRst    : std_logic;
	signal sVfrmRst      : std_logic_vector(3 downto 0);
	signal sRstLine      : std_logic_vector(10 downto 0);
	signal sVcount       : std_logic_vector(10 downto 0);
	signal sVlines       : std_logic_vector(10 downto 0);
	signal sLineRst      : std_logic_vector(10 downto 0);
	signal sInterlace    : std_logic;
	signal sI1P0         : std_logic;
	signal sLN0add       : std_logic;
	signal sLN1add       : std_logic;

begin

	-- Bypass Detection For SDI
	sBypass    <= '1' when iVidMod="01" else '0';

	-- SAV / EAV Detection
	with Din(19 downto 12) select
	sLow <= '1' when "00000000",
	        '0' when others;

	with Din(19 downto 12) select
	sHigh <= '1' when "11111111",
	         '0' when others;

	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sZeros   <= sZeros(2 downto 0) & sLow;
				sOnes    <= sOnes(4 downto 0)  & sHigh;
				sEAV     <= sEAV(3 downto 0) & (sFlag and Din(16));      -- 1xx1xxxxxx for eav
				sSAV     <= sSAV(3 downto 0) & (sFlag and not Din(16));  -- 1xx0xxxxxx for sav
				sFlagDL  <= sZeros(0) and sZeros(1) and sZeros(2) and sZeros(3) and sOnes(4) and sOnes(5) and Din(19);
				if ( sFlag='1' ) then
					sFbit <= Din(18);      -- F=0 during field 1,      F=1 during field 2
					sVbit <= Din(17);      -- V=0 during active video, V=1 during vertical blank
					sHbit <= Din(16);      -- H=0 during active video, H=1 during horizontal blank
				end if;
				sVbit1d  <= sVbit;
				sVfrmRst <= sVfrmRst(2 downto 0) & (not(sFbit) and sVbit1d and not(sVbit));
			end if;
		end if;
	end process;
	sFlagSL <= sZeros(0) and sZeros(1) and sOnes(2) and Din(19);
	sFlag   <= sFlagSL or sFlagDL;

	-- Check For DL Video
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if ( sFlagDL='1' ) then
					sDLvid <= '1';
				elsif ( sFlagSL='1' ) then
					sDLvid <= '0';
				end if;
			end if;
		end if;
	end process;

	-- Check For Interlace or Progressive Format
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if( sVfrmRst(3)='1' ) then
					sI1P0      <= '0';
					sInterlace <= sI1P0;
				elsif( sFbit='1' ) then
					sI1P0      <= '1';
				end if;
			end if;
		end if;
	end process;

	-- Count Vertical Lines
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if( sVfrmRst(3)='1' ) then
					sVcount <= "00000000001";
					sVlines <= sVcount;
				elsif( sEAV(4) = '1' ) then
					sVcount <= sVcount + 1;
				end if;
			end if;
		end if;
	end process;

	-- Standard Dependent Line Reference
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sLineRst <= sLineNo xor sVlines;
				if( sLineRst="00000000000" ) then
					sLineNoRst <= '1';
				else
					sLineNoRst <= '0';
				end if;      
				if( sVlines="10001100101" ) then
					if( sInterlace='1' ) then
						sRstLine <= "00000010110";     -- 1080i,1035i
					else
						sRstLine <= "00000101011";     -- 1080p
					end if;
				elsif( sVlines="10011100010" ) then
					if( sInterlace='1' ) then
						sRstLine <= "00001010010";     -- 1080i 295M
					else
						sRstLine <= "00010100010";     -- 1080p 295M
					end if;
				elsif( (sVlines="01011101110") and (sInterlace = '0') ) then
					sRstLine <= "00000011011";     -- 720p
				end if;
			end if;
		end if;
	end process;

	-- Set Line Number
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if( sVfrmRst(3)='1' ) then
					sLineNo <= sRstLine;
				elsif( sEAV(4)='1' ) then
					if( sLineNoRst='1' ) then
						sLineNo <= "00000000001";
					else
						sLineNo <= sLineNo + 1;
					end if;
				end if;
			end if;
		end if;
	end process;

	-- Generate sLN0 and sLN1
	sLN0 <= (not sLineNo(6)) & sLineNo(6 downto 0) & "00";
	sLN1 <= "1000" & sLineNo(10 downto 7) & "00";

	-- Data Delay Latches
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin <= Din;
			end if;
		end if;
	end process;

	-- Data Output MUX
	sLN0add <= sEAV(1) when sDLvid='0' else (sEAV(1) or sEAV(2));
	sLN1add <= sEAV(2) when sDLvid='0' else (sEAV(3) or sEAV(4));
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if( sLN0add='1' and sBypass='0' ) then
					Dout <= sLN0 & sLN0 & sLN0 & sLN0 & sLN0 & sLN0 & sLN0 & sLN0;
				elsif ( sLN1add='1' and sBypass='0' ) then
					Dout <= sLN1 & sLN1 & sLN1 & sLN1 &sLN1 & sLN1 & sLN1 & sLN1;
				else
					Dout <= sDin;	
				end if;
			end if;
		end if;
	end process;

end A;



