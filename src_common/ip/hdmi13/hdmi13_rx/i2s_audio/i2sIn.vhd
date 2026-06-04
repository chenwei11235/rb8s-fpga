--
--  I2SIN.VHD
--

--	-- I2SIN Component
--	component I2SIN
--	port(
--		clk48M   : in  std_logic;                           -- 48 MHz Clock (Async wrt Data)
--		DataIn   : in  std_logic;                           -- I2S Data Input
--		LRclkIn  : in  std_logic;                           -- I2S Data LRclk (0=Left/1=Right)
--		BclkIn   : in  std_logic;                           -- I2S Data Bit Clock
--		DinPres  : out std_logic;                           -- I2S Data Present
--		DataOut  : out std_logic_vector(23 downto 0);       -- Data
--		Cbit     : out std_logic;                           -- C Bit
--		Ubit     : out std_logic;                           -- U Bit
--		Vbit     : out std_logic;                           -- V Bit
--		Zbit     : out std_logic;                           -- Z Bit
--		LRch     : out std_logic;                           -- LR Channel
--		Valid    : out std_logic                            -- Valid
--	);
--	end component;


library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity I2SIN is port (
	clk48M   : in  std_logic;
	DataIn   : in  std_logic;
	LRclkIn  : in  std_logic;
	BclkIn   : in  std_logic;
	DinPres  : out std_logic;
	DataOut  : out std_logic_vector(23 downto 0);
	Cbit     : out std_logic;
	Ubit     : out std_logic;
	Vbit     : out std_logic;
	Zbit     : out std_logic;
	LRch     : out std_logic;
	Valid    : out std_logic
);
end I2SIN;


architecture A of I2SIN is

	signal sLRclkIn        : std_logic;
	signal sLRclkIn1d      : std_logic;
	signal sDataIn1d       : std_logic;
	signal sDataIn2d       : std_logic;
	signal sBCLK_1d        : std_logic;
    signal sBCLK_2d        : std_logic;
	signal sShiftEn        : std_logic;
	signal sNewData        : std_logic;
    signal sDataIn         : std_logic_vector(31 downto 0);
	signal sDataErr        : std_logic;
	signal sCnt            : std_logic_vector(13 downto 0);
	signal sCntErr         : std_logic_vector(1 downto 0);
	signal sCntRst         : std_logic;
	
	attribute mark_debug        : string;
--    attribute mark_debug of sShiftEn          : signal is "true"; 
--    attribute mark_debug of sNewData          : signal is "true"; 
--    attribute mark_debug of sDataErr          : signal is "true"; 
--    attribute mark_debug of sCntRst          : signal is "true"; 
--    attribute mark_debug of sDataIn          : signal is "true";
	
begin

	-- Data Shift Control
	process ( CLK48M )
	begin
		if ( CLK48M'event and CLK48M='1' ) then
			sLRclkIn   <= LRclkIn;
			sLRclkIn1d <= sLRclkIn;
			sNewData   <= sLRclkIn xor sLRclkIn1d;
			
			sBCLK_1d    <= BclkIn;
            sBCLK_2d    <= sBCLK_1d;
            
            sDataIn1d   <= DataIn;
            sDataIn2d   <= sDataIn1d;
		end if;
	end process;
    sShiftEn   <= sBCLK_1d and not(sBCLK_2d);
    
	-- Valid Input Data
	process ( CLK48M )
	begin
		if ( CLK48M'event and CLK48M='1' ) then
			if ( sNewData='1' and sDataErr='0' ) then
				sCnt <= (others=>'0');
			else
				sCnt <= sCnt + 1;
			end if;
		end if;
	end process;
	sCntRst <= '1' when sCnt(13 downto 0)="111111111111" else '0';
	process ( CLK48M )
	begin
		if ( CLK48M'event and CLK48M='1' ) then
			if ( sNewData='1' or sCntRst='1' ) then
				if ( sCntRst='1' ) then
					sCntErr <= (others=>'1');
				elsif ( sDataErr='1' ) then
					sCntErr <= sCntErr - 1;
				end if;
			end if;
		end if;
	end process;
	sDataErr <= '0' when sCntErr="00" else '1';
	DinPres  <= not(sDataErr);

	-- Data Input
    process ( CLK48M )
    begin
        if ( CLK48M'event and CLK48M='1' ) then
            if(sShiftEn = '1')  then	  
                sDataIn <= sDataIn(30 downto 0) & sDataIn2d;
            end if;
        end if;
	end process;

	-- Data and Bits Output
	process (CLK48M)
	begin
		if ( CLK48M'event and CLK48M='1' ) then
			if ( sNewData='1' and sDataErr='0' ) then
				DataOut <= sDataIn(30 downto 7);
				LRch    <= not(sLRclkIn);
				Cbit    <= sDataIn(6);
				Ubit    <= sDataIn(5);
				Vbit    <= sDataIn(4);
				Zbit    <= sDataIn(3);
			end if;
			Valid <= sNewData and not(sDataErr);
		end if;
	end process;

end A;

