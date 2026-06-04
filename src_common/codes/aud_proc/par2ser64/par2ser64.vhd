
--*****************************************************************************************
--   Description: Convert 64 mono audio channels in parallel TDM format
--                into 32 stereo serial outputs in I2S or AES formats
--   Limitations: There are some specific requirements to input timing
--
--                - ch_in Must reach to 111111b to trigger sBufLatch
--                - Each TDM slot must be equally distributed, that is,
--                  successive valid_in pulses must come every 16 48MHz
--                  clock cycles
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  ZK          Initial version
--  1.2     2018/03/22  ZK          Modify the description                      
--*****************************************************************************************

library ieee;
use ieee.std_logic_1164.all;

package par2ser64pkg is
    type array32x28 is array (0 to 31) of std_logic_vector(27 downto 0);
    type array32x29 is array (0 to 31) of std_logic_vector(28 downto 0);
    type array32x27 is array (0 to 31) of std_logic_vector(26 downto 0);
end par2ser64pkg;
package body par2ser64pkg is
end par2ser64pkg;

library ieee;
use     ieee.std_logic_1164.all;
use     ieee.std_logic_unsigned.all;

library work;
use work.par2ser64pkg.all;

entity par2ser64 is
generic ( 
    I2Sen       : std_logic_vector(31 downto 0) :="11111111111111111111111111111111";
    AESen       : std_logic_vector(31 downto 0) :="11111111111111111111111111111111");
port(
    clk48m      : in    std_logic;
    SmplRate    : in    std_logic_vector(1 downto 0);
    valid_in    : in    std_logic;
    ch_in       : in    std_logic_vector(5 downto 0);
    data_in     : in    std_logic_vector(23 downto 0);
    Cbit_in     : in    std_logic;
    Ubit_in     : in    std_logic;
    Vbit_in     : in    std_logic;
    Zbit_in     : in    std_logic;
    LRclk       : out   std_logic;
    Bclk        : out   std_logic;
    Mclk        : out   std_logic;
    I2S         : out   std_logic_vector(31 downto 0);
    AES         : out   std_logic_vector(31 downto 0)
);
end;

architecture a of par2ser64 is

    signal  sDataIn        : std_logic_vector(27 downto 0);
    signal  sInbuf         : array32x28;
    signal  sI2Sbuf        : array32x29;
    signal  sAESbuf        : array32x27;
    signal  sBufLatch      : std_logic;
    signal  sShiftEn       : std_logic;
    signal  sLRclk         : std_logic;
    signal  sMclkCntRst    : std_logic;
    signal  sMclk32        : std_logic;
    signal  sMclkCnt       : std_logic_vector(2 downto 0);
    signal  sRateCnt       : std_logic_vector(3 downto 0);
    signal  sHalfBitCnt    : std_logic_vector(5 downto 0);
    signal  sHalfBitCntEn  : std_logic;
    signal  sZbit          : std_logic_vector(31 downto 0);
    signal  sAESPreAmb     : std_logic;
    signal  sPrtyBit       : std_logic;
    signal  sPreEdge       : std_logic_vector(31 downto 0);
    signal  sParity        : std_logic_vector(31 downto 0);
    signal  sAES           : std_logic_vector(31 downto 0);

begin

	-- Timing and Control Signals
	process (clk48m)
	begin
		if ( clk48m'event and clk48m='1' ) then
			sLRclk    <= not(ch_in(5));
			sBufLatch <= valid_in and ch_in(4) and ch_in(3) and ch_in(2) and ch_in(1) and ch_in(0);
			if ( sHalfBitCntEn='1' or sBufLatch='1' ) then
				sRateCnt <= SmplRate & "11";
			else
				sRateCnt <= sRateCnt - 1;
			end if;
		end if;
	end process;
	sHalfBitCntEn <= not(sRateCnt(3) or sRateCnt(2) or sRateCnt(1) or sRateCnt(0));

	process (clk48m)
	begin
		if ( clk48m'event and clk48m='1' ) then
			if ( sBufLatch='1' ) then
				sHalfBitCnt <= "000000";
			elsif( sHalfBitCntEn='1' ) then
				sHalfBitCnt <= sHalfBitCnt + 1;
			end if;
		end if;
	end process;
	sShiftEn <= sHalfBitCntEn and sHalfBitCnt(0);

	-- LRCLK and BCLK Generation
	LRclk <= sLRclk;
	Bclk  <= sHalfBitCnt(0);

	-- MCLK Generation
	process (clk48m)
	begin
		if ( clk48m'event and clk48m='1' ) then
			if ( sBufLatch='1' or sMclkCntRst='1' ) then
				sMclkCnt <= SmplRate & '1';
			else
				sMclkCnt <= sMclkCnt - 1;
			end if;
		end if;
	end process;
	sMclkCntRst <= not( sMclkCnt(2) or sMclkCnt(1) or sMclkCnt(0) );
	process (clk48m)
	begin
		if ( clk48m'event and clk48m='1' ) then
			sMclk32 <= sMclkCnt(2) or not(sMclkCnt(1) or sMclkCnt(0));
		end if;
	end process;
	with SmplRate select
		Mclk <= sMclkCnt(0)     when  "00",
		        sMclkCnt(1)     when  "01",
		        sMclk32         when  "10",
		        sMclkCnt(2)     when others;

	-- Input Data Buffer
	sDataIn <= data_in & Cbit_in & Ubit_in & Vbit_in & Zbit_in;
	INBUF: for i in 0 to 31 generate
		process (clk48m)
		begin
			if ( clk48m'event and clk48m='1' ) then
				if ( I2Sen(i)='0' and AESen(i)='0' ) then
					sInbuf(i)  <= (others=>'0');
				else
					if ( conv_integer(ch_in(4 downto 0))=i ) then
						if ( valid_in='1' ) then
							sInbuf(i) <= sDataIn;
						end if;
					end if;
				end if;
			end if;
		end process;
	end generate;

	-- I2S Data
	I2Sout: for i in 0 to 31 generate
		process (clk48m)
		begin
			if ( clk48m'event and clk48m='1' ) then
				if ( I2Sen(i)='1' ) then
					if ( sBufLatch='1' ) then
						sI2Sbuf(i) <= '0' & sInbuf(i);
					elsif ( sShiftEn='1' ) then
						sI2Sbuf(i) <= sI2Sbuf(i)(27 downto 0) & '0';
					end if;
				else
					sI2Sbuf(i) <= (others=>'0');
				end if;
			end if;
		end process;
		I2S(i) <= sI2Sbuf(i)(28);
	end generate;

	-- AES Serial Output
	AESout1: for i in 0 to 31 generate
		process (clk48m)
		begin
			if ( clk48m'event and clk48m='1' ) then
				if ( AESen(i)='1' ) then
					if ( sBufLatch='1' ) then
						sAESbuf(i) <= sInbuf(i)(3 downto 1) & sInbuf(i)(27 downto 4);
						sZbit(i)   <= sInbuf(i)(0);
					elsif ( sShiftEn='1' and sAESPreAmb='0' ) then
						sAESbuf(i)(25 downto 0) <= sAESbuf(i)(26 downto 1);
					end if;
				else
					sAESbuf(i) <= (others=>'0');
					sZbit(i)   <= '0';
				end if;
			end if;
		end process;
	end generate;

	sAESPreAmb <= not( sHalfBitCnt(5) or sHalfBitCnt(4) or sHalfBitCnt(3) );
	sPrtyBit   <= sHalfBitCnt(5) and sHalfBitCnt(4) and sHalfBitCnt(3) and sHalfBitCnt(2) and sHalfBitCnt(1);
		                   
	AESout2: for i in 0 to 31 generate
		with sHalfBitCnt(2 downto 0) select 
		sPreEdge(i) <= '1'                               when "010",
		               sZbit(i)  and not(sLRclk)         when "011",
		               sZbit(i)  or      sLRclk          when "100",
		               not(sZbit(i)) or      sLRclk      when "101",
		               not(sZbit(i)) and not(sLRclk)     when "110",
		               '1'                               when "111",
		               '0'                               when others;

		process (clk48m)
		begin
			if ( clk48m'event and clk48m='1' ) then
				if ( AESen(i)='1' ) then
					if ( sHalfBitCntEn='1' ) then
						if ( sAESPreAmb='1' ) then        -- XYZ preamble transitions
							if ( sPreEdge(i)='1' ) then
								sAES(i) <= not sAES(i);
							end if;
						elsif ( sShiftEn='1' ) then       -- bit boundary transitions
							sAES(i) <= not sAES(i);
						elsif ( sPrtyBit='1' ) then       -- parity bit value transitions
							if ( sParity(i)='1' ) then
								sAES(i)    <= not sAES(i);
								sParity(i) <= '0';
							end if;
						elsif ( sAESbuf(i)(0)='1' ) then  -- data bit value transitions
							sAES(i)    <= not sAES(i);
							sParity(i) <= not(sParity(i));
						end if;
					end if;
				else
					sAES(i)    <= '0';
					sParity(i) <= '0';
				end if;
			end if;
		end process;
		AES(i) <= sAES(i);
	end generate;
	
end a;


