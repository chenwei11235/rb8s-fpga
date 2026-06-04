
--*****************************************************************************************
--   Description: 
--      simple version for CUVZ Insertion
--      C bit is overwritten manually
--      U bit is cleared
--      V bit is passed out from input
--      Z bit is generated in internal
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  ZK          Initial version                      
--*****************************************************************************************

library ieee;
use ieee.std_logic_1164.all;

package cuvzdata64pkg is
	type D64x2array is array (0 to 63) of std_logic_vector(1 downto 0);
end cuvzdata64pkg;

LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.std_logic_unsigned.all;

library work;
use work.cuvzdata64pkg.all;

entity cuvzdata64_simple is
port (
    iClk48Mdn   : in  std_logic;
    iZFrmRst    : in  std_logic;
    inPCMvalue  : in  std_logic_vector(63 downto 0);
    SmplRate    : in  std_logic_vector(1 downto 0);
    iMaxWrdLen  : in  std_logic_vector(63 downto 0);
    iEncWrdLen  : in  std_logic_vector(63 downto 0);
    inSmplLock  : in  std_logic;
    iSmplScal   : in  std_logic;
    iAlgnTnLvl  : in  D64x2array;

    iAudDatIn   : in  std_logic_vector(23 downto 0);
    iAudvBitIn  : in  std_logic;
    iAudChIn    : in  std_logic_vector(5 downto 0);
    iAudValIn   : in  std_logic;

    oAudDatOut  : out std_logic_vector(23 downto 0);
    oAudVBitOut : out std_logic;
    oAudCBitOut : out std_logic;
    oAudUBitOut : out std_logic;
    oAudZBitOut : out std_logic;
    oAudChOut   : out std_logic_vector(5 downto 0);
    oAudValOut  : out std_logic
    );  
end cuvzdata64_simple;


architecture a of cuvzdata64_simple is
    
    signal sAudDatIn    : std_logic_vector(23 downto 0);
    signal sAudChIn     : std_logic_vector(5 downto 0);
    signal sAudValIn    : std_logic;
    signal sAudvBitIn   : std_logic;
    
    signal sValidF      : std_logic;
    signal sLastBit     : std_logic;
    signal sZFrmRst     : std_logic;
    signal sBit         : std_logic_vector(7 downto 0);
    signal sZBit        : std_logic;
    
    signal sSR0         : std_logic;
    signal sSR1         : std_logic;
    signal sSR2         : std_logic;
    signal sSR3         : std_logic;
    signal sMaxWrdLen   : std_logic;
    signal sEncWrdLen   : std_logic;
    signal sAlgnTnLvl   : std_logic_vector(1 downto 0);
    signal snPCMout     : std_logic;
    signal sCRCdata     : std_logic_vector(7 downto 0);
    
    signal sValid1d     : std_logic;
    signal sValid2d     : std_logic;
    signal sValid3d     : std_logic;
    signal sValid4d     : std_logic;
    signal sAudCBitOut  : std_logic;
    
    component DualRam
    generic(
        RAM_TYPE        : string;
        DEPTH_LOG2      : integer;
        WIDTH           : integer
        );
    port (
        iWR_CLK         : in    std_logic;
        iWR_EN          : in    std_logic;
        iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK         : in    std_logic;
        iRD_EN          : in    std_logic;
        iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
        
    );
    end component;
    signal crc_memory_wen   : std_logic;
    signal crc_memory_din   : std_logic_vector(7 downto 0);
    signal crc_memory_dout  : std_logic_vector(7 downto 0);
    
    attribute keep  : string;
    attribute keep of sBit      : signal is "true";
    attribute keep of sCRCdata  : signal is "true";
    attribute keep of sValid1d  : signal is "true";
    attribute keep of sValid2d  : signal is "true";
    attribute keep of sValid3d  : signal is "true";
    attribute keep of sValid4d  : signal is "true";
    attribute keep of sAudChIn  : signal is "true"; 
    
begin
    -- Latch In
	process(iClk48Mdn)
	begin
		if(iClk48Mdn'event and iClk48Mdn='1') then
            if (iAudValIn='1') then
                sAudDatIn   <= iAudDatIn;
                sAudChIn    <= iAudChIn;
                sAudValIn   <= '1';
                sAudvBitIn  <= iAudvBitIn;
            else
                sAudValIn   <= '0';
            end if;
        end if;
    end process;
    
	-- Z Bit Generation
	process(iClk48Mdn)
	begin
		if(iClk48Mdn'event and iClk48Mdn='1') then
			if (sValidF='1') then
				if ( sLastBit='1' or sZFrmRst='1' or iZFrmRst='1' ) then
					sBit <= "00000000";
				else
					sBit <= sBit + 1;
				end if;
				sZFrmRst <= '0';		
			elsif ( iZFrmRst='1' ) then
				sZFrmRst <= '1';		
			end if;
		end if;
	end process;
	sValidF     <= sAudValIn and not (sAudChIn(5) or sAudChIn(4) or sAudChIn(3) or sAudChIn(2) or sAudChIn(1) or sAudChIn(0));
	sLastBit    <= sBit(7) and not(sBit(6)) and sBit(5) and sBit(4) and sBit(3) and sBit(2) and sBit(1) and sBit(0);   -- 191
	sZBit       <= not( sBit(7) or sBit(6) or sBit(5) or sBit(4) or sBit(3) or sBit(2) or sBit(1) or sBit(0) );

	-- Output C Bit Modification
	sSR3        <= SmplRate(1) and not(SmplRate(0));
	sSR2        <= SmplRate(1) xor SmplRate(0);
	sSR1        <= SmplRate(1) and SmplRate(0);
	sSR0        <= not(SmplRate(1) or SmplRate(0));
	sMaxWrdLen  <= iMaxWrdLen(conv_integer(sAudChIn));
	sEncWrdLen  <= iEncWrdLen(conv_integer(sAudChIn));
	sAlgnTnLvl  <= iAlgnTnLvl(conv_integer(sAudChIn));
    snPCMout    <= inPCMvalue(conv_integer(sAudChIn));
    
	process(iClk48Mdn)
	begin
		if(iClk48Mdn'event and iClk48Mdn = '1') then
            sValid1d  <= sAudValIn;
			sValid2d  <= sValid1d;
			sValid3d  <= sValid2d;
            sValid4d  <= sValid3d;
			if (sValid2d='1') then
                case sBit is
                when x"00"  =>  -- (Byte 0, Bit 0): Use of Channel Status block 
                    sAudCBitOut <= '1';
                when x"01"  =>  -- (Byte 0, Bit 1): Audio/Nonaudio Use
                    sAudCBitOut <= snPCMout;
                when x"05"  =>  -- (Byte 0, Bits 2 to 4): Audio Signal Emphasis
                    sAudCBitOut <= inSmplLock;
                when x"06"  =>  -- (Byte 0, Bits 6&7): Sampling Frequency
                    sAudCBitOut <= sSR3;
                when x"07"  =>
                    sAudCBitOut <= sSR2;
                    
                when x"10"  =>  --(Byte 2, Bits 0 to 2): Use of auxiliary sample bits
                    sAudCBitOut <= '0';
                when x"11"  =>  
                    sAudCBitOut <= '0';
                when x"12"  =>  
                    sAudCBitOut <= sMaxWrdLen;
                when x"13"  =>  --(Byte 2, Bits 3 to 5): Encoded audio sample word length of transmitted signal 
                    sAudCBitOut <= '1';
                when x"14"  =>  
                    sAudCBitOut <= '0';
                when x"15"  =>  
                    sAudCBitOut <= sEncWrdLen;
                when x"16"  =>  -- (Byte 2, Bits 6 to 7):  Indication of alignment level
                    sAudCBitOut <= sAlgnTnLvl(0);
                when x"17"  =>  
                    sAudCBitOut <= sAlgnTnLvl(1); 
                
                when x"23"  =>  -- (Byte 4, Bits 3 to 6):   Sampling frequency
                    sAudCBitOut <= sSR1;
                when x"24"  =>
                    sAudCBitOut <= sSR0;
                when x"25"  =>  
                    sAudCBitOut <= '0';
                when x"26"  =>  
                    sAudCBitOut <= '0';
                when x"27"  => -- (Byte 4, Bit 7): 
                    sAudCBitOut <= iSmplScal;
                    
                when x"B8"  => -- (Byte 23, Bits 0 to 7): Channel status data CRC character (CRCC)
                    sAudCBitOut <= sCRCdata(7);
                when x"B9"  =>
                    sAudCBitOut <= sCRCdata(6);
                when x"BA"  =>
                    sAudCBitOut <= sCRCdata(5);
                when x"BB"  =>
                    sAudCBitOut <= sCRCdata(4);
                when x"BC"  =>
                    sAudCBitOut <= sCRCdata(3);
                when x"BD"  =>
                    sAudCBitOut <= sCRCdata(2);
                when x"BE"  =>
                    sAudCBitOut <= sCRCdata(1);
                when x"BF"  =>
                    sAudCBitOut <= sCRCdata(0);
                    
                when others =>
                    sAudCBitOut <= '0';
                end case;
                    
			end if;
		end if;
	end process;

	-- CRC Calculation
    process(iClk48Mdn)
	begin
		if(iClk48Mdn'event and iClk48Mdn = '1') then
            if (sValid1d='1') then      -- read out CRC
                sCRCdata    <= crc_memory_dout;
            elsif (sValid3d='1') then   -- calculate CRC data
                sCRCdata(0) <=                 sCRCdata(7) xor sAudCBitOut;
                sCRCdata(1) <= sCRCdata(0);
                sCRCdata(2) <= sCRCdata(1) xor sCRCdata(7) xor sAudCBitOut;
                sCRCdata(3) <= sCRCdata(2) xor sCRCdata(7) xor sAudCBitOut;
                sCRCdata(4) <= sCRCdata(3) xor sCRCdata(7) xor sAudCBitOut;
                sCRCdata(5) <= sCRCdata(4);
                sCRCdata(6) <= sCRCdata(5);
                sCRCdata(7) <= sCRCdata(6);
            end if;
            
            if (sValid4d='1') then
                if (sBit=x"BF") then
                    crc_memory_din  <= "11111111";  -- reset
                    crc_memory_wen  <= '1';
                elsif (sBit(7 downto 3)/="10111") then
                    crc_memory_din  <= sCRCdata;
                    crc_memory_wen  <= '1';
                end if;
            else
                crc_memory_wen  <= '0';
            end if;
        end if;
    end process;
    
    CRC_MEMORY:DualRam
    generic map(
        RAM_TYPE        => "block",
        DEPTH_LOG2      => 6,
        WIDTH           => 8
        )
    port map (
        iWR_CLK         => iClk48Mdn,
        iWR_EN          => crc_memory_wen,
        iWR_ADDR        => sAudChIn,
        iWR_DATA        => crc_memory_din,
        
        iRD_CLK         => iClk48Mdn,
        iRD_EN          => sAudValIn,
        iRD_ADDR        => sAudChIn,
        oRD_DATA        => crc_memory_dout
        
    );

	-- Output Data Latch
	process(iClk48Mdn)
	begin
		if(iClk48Mdn'event and iClk48Mdn = '1') then
			if( sValid3d='1' ) then
				oAudChOut   <= sAudChIn;
				oAudDatOut  <= sAudDatIn;
				oAudVBitOut <= sAudvBitIn;
				oAudCBitOut <= sAudCBitOut;
				oAudUBitOut <= '0'; -- clear user bit
				oAudZBitOut <= sZBit;
            end if;
		end if;
	end process;
    oAudValOut  <= sValid3d;    -- special timing requirement for par2ser64

end a;




