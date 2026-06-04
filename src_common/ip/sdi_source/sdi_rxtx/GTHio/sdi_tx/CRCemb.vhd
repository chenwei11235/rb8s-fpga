-----------------------------------------------------------------------------------------
--   Description: 
--          HDTV CRC Embedding (standard independant)
--          CRC Calculation and Embedder
--          4 Video Clock Delay
--
--  Rev     Author      Date            Changes
-----------------------------------------------------------------------------------------
--  1.1     ZK          2018/04/27    	Copy from ACO project
--  1.2     ZK          2018/07/05      Add port iVidMod for detecting SD standard
--                                      Add gDL_EN to remove CRC modules for link B
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity CRCemb is 
generic(
    gDL_EN  : std_logic:='0'    -- '1' to support DL standard
    );
port (
    iVidMod: in  std_logic_vector(1 downto 0);   -- "00" HD; "01" SD; "10" 3G
    clk    : in  std_logic;
    Din    : in  std_logic_vector (19 downto 0);
    DinEn  : in  std_logic;
    Dout   : out std_logic_vector (19 downto 0)
	);
end CRCemb;

architecture A of CRCemb is

	-- CRC Calculation Component
	component HDCRC 
	port (
		clk   : in  std_logic;
		Din   : in  std_logic_vector(9 downto 0);
		en    : in  std_logic;
		rst   : in  std_logic;
		Dout  : out std_logic_vector(17 downto 0)
	);
	end component;

	signal sBypass       : std_logic;
	signal sLow          : std_logic;
	signal sHigh         : std_logic;
	signal sZeros        : std_logic_vector(3 downto 0);
	signal sOnes         : std_logic_vector(5 downto 0);
	signal sFlag         : std_logic;
	signal sFlagSL       : std_logic;
	signal sFlagDL       : std_logic;
	signal sSAV          : std_logic_vector(1 downto 0);
	signal sEAV          : std_logic_vector(10 downto 0);
	signal sVbit         : std_logic;
	signal sVbit1d       : std_logic;
	signal sFbit         : std_logic;
	signal sHbit         : std_logic;
	signal sDLvid        : std_logic;
	signal sDLvidCh      : std_logic;
	signal sFrmRst       : std_logic;

	signal sCRC_rst      : std_logic;
	signal sCRCen        : std_logic;
	signal sCRC_en       : std_logic;
	signal sDin          : std_logic_vector(19 downto 0);
	signal sDin1d        : std_logic_vector(19 downto 0);
	signal sDin2d        : std_logic_vector(19 downto 0);
	signal sYCRC0        : std_logic_vector(17 downto 0);
	signal sYCRC1        : std_logic_vector(17 downto 0);
	signal sCCRC0        : std_logic_vector(17 downto 0);
	signal sCCRC1        : std_logic_vector(17 downto 0);
	signal sCRC00add     : std_logic;
	signal sCRC01add     : std_logic;
	signal sCRC10add     : std_logic;
	signal sCRC11add     : std_logic;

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
				sEAV     <= sEAV(9 downto 0) & (sFlag and Din(16));      -- 1xx1xxxxxx for eav
				sSAV     <= sSAV(0) & (sFlag and not Din(16));           -- 1xx0xxxxxx for sav
				sFlagDL  <= gDL_EN and sZeros(0) and sZeros(1) and sZeros(2) and sZeros(3) and sOnes(4) and sOnes(5) and Din(19);
				if ( sFlag='1' ) then
					sFbit <= Din(18);      -- F=0 during field 1,      F=1 during field 2
					sVbit <= Din(17);      -- V=0 during active video, V=1 during vertical blank
					sHbit <= Din(16);      -- H=0 during active video, H=1 during horizontal blank
				end if;
				sVbit1d  <= sVbit;
			end if;      
		end if;
	end process;
	sFlagSL <= sZeros(0) and sZeros(1) and sOnes(2) and Din(19);
	sFlag   <= sFlagSL or sFlagDL;
	sFrmRst <= not(sFbit) and sVbit1d and not(sVbit);

	-- Check For DL Video And DL Video Channel
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if ( sFlagDL='1' ) then
					sDLvid <= '1';
				elsif ( sFlagSL='1' ) then
					sDLvid <= '0';
				end if;
				if ( sFlag='1' ) then
					sDLvidCh <= '0';
				else
					sDLvidCh <= sDLvidCh xor sDLvid;
				end if;
			end if;
		end if;
	end process;

	-- CRC Reset
	sCRC_rst <= sSAV(0) and DinEn;

	-- CRC Enable
	process (clk)
	begin
		if ( clk'event and clk = '1' ) then
			if ( DinEn='1' ) then
				if( sSAV(1) = '1' ) then
					sCRCen <= '1';
				elsif( (sEAV(3) and not(sDLvid))='1' or sEAV(5)='1' ) then
					sCRCen <= '0';
				end if;
			end if;      
		end if;      
	end process;
	sCRC_en <= sCRCen and DinEn and not(sDLvidCh);

   -- Delay Latches
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				sDin     <= Din;
				sDin1d   <= sDin;
				sDin2d   <= sDin1d;
			end if;      
		end if;      
	end process;

	-- CRC Calculation For Y Data
	Y0CRC : HDCRC 
	port map (
		clk     => clk,
		Din     => sDin1d(19 downto 10),
		en      => sCRC_en,
		rst     => sCRC_rst,
		Dout    => sYCRC0
	); 
	Y1CRC : HDCRC 
	port map (
		clk     => clk,
		Din     => sDin(19 downto 10),
		en      => sCRC_en,
		rst     => sCRC_rst,
		Dout    => sYCRC1
	); 

	-- CRC Calculation For C Data
	C0CRC : HDCRC 
	port map (
		clk     => clk,
		Din     => sDin1d(9 downto 0),
		en      => sCRC_en,
		rst     => sCRC_rst,
		Dout    => sCCRC0
	); 
	C1CRC : HDCRC 
	port map (
		clk     => clk,
		Din     => sDin(9 downto 0),
		en      => sCRC_en,
		rst     => sCRC_rst,
		Dout    => sCCRC1
	); 

	-- Data Output MUX
	sCRC00add <= sEAV(5) when sDLvid='0' else sEAV(7);
	sCRC01add <= sEAV(6) when sDLvid='0' else sEAV(9);
	sCRC10add <= '0'     when sDLvid='0' else sEAV(8);
	sCRC11add <= '0'     when sDLvid='0' else sEAV(10);
	process (clk)
	begin
		if ( clk'event and clk='1' ) then
			if ( DinEn='1' ) then
				if( sCRC00add='1' and sBypass='0' ) then
					Dout <= (not sYCRC0(8))  & sYCRC0(8 downto 0)  & (not sCCRC0(8))  & sCCRC0(8 downto 0);
				elsif ( sCRC10add='1' and sBypass='0' ) then
					Dout <= (not sYCRC1(8))  & sYCRC1(8 downto 0)  & (not sCCRC1(8))  & sCCRC1(8 downto 0);
				elsif ( sCRC01add='1' and sBypass='0' ) then
					Dout <= (not sYCRC0(17)) & sYCRC0(17 downto 9) & (not sCCRC0(17)) & sCCRC0(17 downto 9);
				elsif ( sCRC11add='1' and sBypass='0' ) then
					Dout <= (not sYCRC1(17)) & sYCRC1(17 downto 9) & (not sCCRC1(17)) & sCCRC1(17 downto 9);
				else
					Dout <= sDin2d;
				end if;
			end if;
		end if;
	end process;

end A;



