-----------------------------------------------------------------------------------------
--Description:
-- ChEn must start of LSB
-- Rev  Author          Date            Changes
-- ---- -------------- ---------- ------------------------------------------------------
-- 1.0  ligx            2018/04/09      First Draft
-- 1.1  ligx            2018/04/12      remove CLK48M in port
-----------------------------------------------------------------------------------------


library ieee;                       
use ieee.std_logic_1164.all;        
use ieee.std_logic_unsigned.all;    


entity aser2par_x16 is 
generic ( ChEn    : std_logic_vector(7 downto 0) :="11111111");
port (
    iCLK150M   : in std_logic;
	BCLK       : in  std_logic;
	LRCLK      : in  std_logic;
	SD         : in  std_logic_vector(7 downto 0);
	CHout      : out std_logic_vector(3 downto 0);
	Dout       : out std_logic_vector(23 downto 0);
	Cbit       : out std_logic;
	Ubit       : out std_logic;
	Vbit       : out std_logic;
	Zbit       : out std_logic;
	Valid      : out std_logic
);
end aser2par_x16;


architecture A of aser2par_x16 is

	type DATAarray is array (0 to 7) of std_logic_vector(23 downto 0);

	-- I2SIN Component
	component I2SIN
	port(
		clk48M   : in  std_logic;                           -- 48 MHz Clock (Async wrt Data)
		DataIn   : in  std_logic;                           -- I2S Data Input
		LRclkIn  : in  std_logic;                           -- I2S Data LRclk (0=Left/1=Right)
		BclkIn   : in  std_logic;                           -- I2S Data Bit Clock
		DinPres  : out std_logic;                           -- I2S Data Present
		DataOut  : out std_logic_vector(23 downto 0);       -- Data
		Cbit     : out std_logic;                           -- C Bit
		Ubit     : out std_logic;                           -- U Bit
		Vbit     : out std_logic;                           -- V Bit
		Zbit     : out std_logic;                           -- Z Bit
		LRch     : out std_logic;                           -- LR Channel
		Valid    : out std_logic                            -- Valid
	);
	end component;

	signal sCnt         : std_logic_vector(8 downto 0);
	signal sI2SValid    : std_logic_vector(7 downto 0);
	signal sValid	    : std_logic_vector(7 downto 0);
	signal sDataOut     : DATAarray;
	signal sDinPres	    : std_logic_vector(7 downto 0);
	signal sCbit	    : std_logic_vector(7 downto 0);
	signal sUbit	    : std_logic_vector(7 downto 0);
	signal sVbit	    : std_logic_vector(7 downto 0);
	signal sZbit	    : std_logic_vector(7 downto 0);
	
	signal sValid_d1	    : std_logic_vector(7 downto 0);    
    signal chan_sel         : std_logic_vector(2 downto 0);	
	signal sLRch	        : std_logic_vector(7 downto 0);	
	signal sLR_CLK_d1      : std_logic;
	signal sLR_CLK_d2      : std_logic;
    
    attribute mark_debug        : string;
--    attribute mark_debug of sI2SValid          : signal is "true"; 
--    attribute mark_debug of sLRch          : signal is "true"; 
--    attribute mark_debug of sLR_CLK_d1    : signal is "true"; 
--    attribute mark_debug of sCnt          : signal is "true"; 
--    attribute mark_debug of CHout          : signal is "true";
--    attribute mark_debug of sValid_d1       : signal is "true"; 
begin	
	-- Serial Input Data
	InDat: for i in 0 to 7 generate 		
		InDatEn1: if ( ChEn(i)='1' ) generate
			I2Sinput: I2SIN
			port map (
				clk48M   => iCLK150M,
				DataIn   => SD(i),
				LRclkIn  => LRCLK,
				BclkIn   => BCLK,
				DinPres  => sDinPres(i),
				DataOut  => sDataOut(i),
				Cbit     => sCbit(i),
				Ubit     => sUbit(i),
				Vbit     => sVbit(i),
				Zbit     => sZbit(i),
				LRch     => sLRch(i),
				Valid    => sI2SValid(i)
			);			
		end generate;
	end generate;
    
    --generate output timing
    process (iCLK150M)
    begin
       if ( iCLK150M'event and iCLK150M='1' ) then  
           sLR_CLK_d1      <= sLRch(0);
           sLR_CLK_d2      <= sLR_CLK_d1;                   
           if(sI2SValid(0) = '1') then                
               sCnt    <= (others=>'0');
           elsif(sCnt  /= "111111111") then  --not reach 512
               sCnt <= sCnt + 1;
           end if;
       end if;
    end process;
    
	-- Valid Trigger From I2S Input
	ValidData: for i in 0 to 7 generate 
		process (iCLK150M)
		begin
			if ( iCLK150M'event and iCLK150M='1' ) then
				if ( ChEn(i)='1') then					
				    sValid(i)   <= sI2SValid(i);                                     
				    if(sLR_CLK_d1 /= sLR_CLK_d2) then
				        sValid_d1(i)    <= sValid(i);   
				    end if;
				end if;
			end if;
		end process;
	end generate;
	    
    chan_sel    <= sCnt(8 downto 6);    
    process (iCLK150M)
    begin
        if ( iCLK150M'event and iCLK150M='1' ) then 
            if(sCnt(5 downto 0) = "00010") then           
                Valid       <= sValid_d1(0);
                CHout       <= sLRch(0) & chan_sel;
                Dout        <= sDataOut(conv_integer(chan_sel));
                Cbit        <= sCbit(conv_integer(chan_sel));
                Ubit        <= sUbit(conv_integer(chan_sel));
                Vbit        <= sVbit(conv_integer(chan_sel));
                Zbit        <= sZbit(conv_integer(chan_sel));
            else
                Valid       <= '0';
            end if;
        end if;
    end process;
end A;


