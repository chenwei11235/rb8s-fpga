-----------------------------------------------------------------------------------------
--
--   Description: Payload Identification Packet Embedding
--      - Overwrite or append payload packet on appropriate lines only
--      - Single Link data delay = 5 pixels
--      - Dual Link data delay = 7 pixels
--
--  Rev     Author      Date            Changes
-----------------------------------------------------------------------------------------
--  1.1     ZK          2018/04/27    	Copy from ACO project
--  1.2     ZK          2018/07/05      Add port iVidMod for detecting SD standard
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity DscrPktEmb is port 
    ( 
        iClk          : in  std_logic;
        iVidMod       : in  std_logic_vector(1 downto 0);   -- "00" HD; "01" SD; "10" 3G
        iDscrDataVal  : in  std_logic;
        iDscrData     : in  std_logic_vector (31 downto 0); -- msb:lsb <=> byte 4/3/2/1
        iDin          : in  std_logic_vector (19 downto 0);
        iDinEn        : in  std_logic;
        iDscrPktBpass : in  std_logic;
        iDL_En        : in  std_logic;
        oDout         : out std_logic_vector (19 downto 0);
        oDebug        : out std_logic_vector (9 downto 0)
    );
end DscrPktEmb;
  
architecture RTL of DscrPktEmb is

    type D10x10array is array (0 to 9) of std_logic_vector(9 downto 0);

    signal sSDin         : std_logic;
    signal sHDin         : std_logic;
    signal s3Gin         : std_logic;
    signal sDID          : std_logic_vector(9 downto 0);
    signal sDBN          : std_logic_vector(9 downto 0);
    signal sDC           : std_logic_vector(9 downto 0);
    signal sYLow         : std_logic;
    signal sYHigh        : std_logic;
    signal sCLow         : std_logic;
    signal sCHigh        : std_logic;
    signal sYZeros       : std_logic_vector(6 downto 0);
    signal sYOnes        : std_logic_vector(6 downto 0);
    signal sCZeros       : std_logic_vector(6 downto 0);
    signal sCOnes        : std_logic_vector(6 downto 0);
    signal sFlag         : std_logic;
    signal sFlagSL       : std_logic;
    signal sFlagDL       : std_logic;
    signal sEAVin        : std_logic;
    signal sSAVin        : std_logic;
    signal sDLvid        : std_logic;
    signal sDLvidCh      : std_logic;
    signal sDin          : std_logic_vector(19 downto 0);
    signal sDin1d        : std_logic_vector(19 downto 0);
    signal sAZeros       : std_logic_vector(2 downto 0);
    signal sAOnes        : std_logic_vector(2 downto 0);
    signal sBZeros       : std_logic_vector(2 downto 0);
    signal sBOnes        : std_logic_vector(2 downto 0);
    signal sFrmRstIn     : std_logic;
    signal sDinEn        : std_logic;
    signal sSAV          : std_logic;
    signal sEAV          : std_logic_vector(5 downto 0);
    signal sVbit         : std_logic;
    signal sVbit1d       : std_logic;
    signal sFbit         : std_logic;
    signal sFrmRst       : std_logic_vector(3 downto 0);
    signal sInterlace    : std_logic;
    signal sI1P0         : std_logic;
    signal sLineNo       : std_logic_vector(10 downto 0);
    signal sLineNoRst    : std_logic;
    signal sRstLine      : std_logic_vector(10 downto 0);
    signal sVcount       : std_logic_vector(10 downto 0);
    signal sVlines       : std_logic_vector(10 downto 0);
    signal sLineRst      : std_logic_vector(10 downto 0);
    signal sLn1125       : std_logic;
    signal sLn010        : std_logic;
    signal sLn010a       : std_logic;
    signal sLn010b       : std_logic;
    signal sLn572        : std_logic;
    signal sLn572a       : std_logic;
    signal sLn572b       : std_logic;
    signal sData         : std_logic_vector(39 downto 0);
    signal sData1d       : std_logic_vector(39 downto 0);
    signal sYpktDID      : std_logic;
    signal sCpktDID      : std_logic;
    signal sYpktDBN      : std_logic;
    signal sCpktDBN      : std_logic;
    signal sApktDID      : std_logic;
    signal sBpktDID      : std_logic;
    signal sApktDBN      : std_logic;
    signal sBpktDBN      : std_logic;
    signal sPktInsrtA    : std_logic;
    signal sPktInsrtB    : std_logic;
    signal sANCdbnAoth   : std_logic;
    signal sANCdcAoth    : std_logic;
    signal sANCdidAapp   : std_logic;
    signal sANCdbnAapp   : std_logic;
    signal sANCdcAapp    : std_logic;
    signal sANCdidAval   : std_logic;
    signal sANCdbnAval   : std_logic;
    signal sANCdcAval    : std_logic;
    signal sANCcntA      : std_logic_vector(7 downto 0);
    signal sANCdatA      : std_logic;
    signal sANCdatA1d    : std_logic;
    signal sANCcsA       : std_logic;
    signal sANCcsA1d     : std_logic;
    signal sANCflgA      : std_logic;
    signal sANCdbnBoth   : std_logic;
    signal sANCdcBoth    : std_logic;
    signal sANCdidBapp   : std_logic;
    signal sANCdbnBapp   : std_logic;
    signal sANCdcBapp    : std_logic;
    signal sANCdidBval   : std_logic;
    signal sANCdbnBval   : std_logic;
    signal sANCdcBval    : std_logic;
    signal sANCcntB      : std_logic_vector(7 downto 0);
    signal sANCdatB      : std_logic;
    signal sANCdatB1d    : std_logic;
    signal sANCcsB       : std_logic;
    signal sANCcsB1d     : std_logic;
    signal sANCflgB      : std_logic;
    signal sPktEmbEnA    : std_logic;
    signal sPktOvrwEndA  : std_logic;
    signal sPktEmbEnB    : std_logic;
    signal sPktOvrwEndB  : std_logic;
    signal sPktApndEnA   : std_logic;
    signal sPktApndEnA1d : std_logic;
    signal sPktApndEnA2d : std_logic;
    signal sPktApndEnB   : std_logic;
    signal sPktApndEnB1d : std_logic;
    signal sPktApndEnB2d : std_logic;
    signal sPktOvrwEnA   : std_logic;
    signal sPktOvrwEnB   : std_logic;
    signal sByte1        : std_logic_vector(9 downto 0);
    signal sByte2A       : std_logic_vector(9 downto 0);
    signal sByte2B       : std_logic_vector(9 downto 0);
    signal sByte3A       : std_logic_vector(9 downto 0);
    signal sByte3B       : std_logic_vector(9 downto 0);
    signal sByte4A       : std_logic_vector(9 downto 0);
    signal sByte4B       : std_logic_vector(9 downto 0);
    signal sByte1p       : std_logic;
    signal sByte2p       : std_logic;
    signal sByte3p       : std_logic;
    signal sByte4p       : std_logic;
    signal sApktWrd      : D10x10array;
    signal sBpktWrd      : D10x10array;
    signal sPktCSumA     : std_logic_vector(8 downto 0);
    signal sPktCSumB     : std_logic_vector(8 downto 0);
    signal sPktCSoutA    : std_logic_vector(9 downto 0);
    signal sPktCSoutB    : std_logic_vector(9 downto 0);
    signal sDout         : std_logic_vector(19 downto 0);

begin

    -- Bypass Detection For SDI
    sSDin   <= '1' when iVidMod="01" else '0';
    sHDin   <= '1' when iVidMod="00" else '0'; 
    s3Gin   <= '1' when iVidMod="10" else '0';

    -- Descriptor Packet Default DID/DBN/DC
    sDID <= "1001000001";
    sDBN <= "0100000001";
    sDC  <= "0100000100";

    -- SAV / EAV Detection
    with iDin(19 downto 12) select
       sYLow <= '1' when "00000000",
                '0' when others;
    with iDin(19 downto 12) select
       sYHigh <= '1' when "11111111",
                 '0' when others;
    with iDin(9 downto 2) select
       sCLow <= '1' when "00000000",
                '0' when others;
    with iDin(9 downto 2) select
       sCHigh <= '1' when "11111111",
                 '0' when others;
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iDinEn='1' ) then
                sDin    <= iDin;
                sDin1d  <= sDin;
                sYOnes  <= sYOnes(5 downto 0)  & sYHigh;
                sYZeros <= sYZeros(5 downto 0) & sYLow;
                sCOnes  <= sCOnes(5 downto 0)  & sCHigh;
                sCZeros <= sCZeros(5 downto 0) & sCLow;
                sFlagDL <= iDL_En and sYOnes(6) and sYOnes(5) and sYZeros(4) and sYZeros(3) and sYZeros(2) and sYZeros(1) and sDin(19) and not(sSDin);
                if ( sFlag='1' ) then
                    sFbit <= sDin(18);      -- F=0 during field 1,      F=1 during field 2
                    sVbit <= sDin(17);      -- V=0 during active video, V=1 during vertical blank
                end if;
            end if;
        end if;
    end process;
    sFlagSL <= sYOnes(3) and sYZeros(2) and sYZeros(1) and sDin(19) and not(sSDin);
    sFlag   <= sFlagSL or sFlagDL;
    sEAVin  <= sFlag and sDin(16);
    sSAVin  <= sFlag and not(sDin(16));

    -- Check For DL Video and Set Channel Number
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sFlagDL='1' ) then
                    sDLvid <= '1';
                elsif ( sFlagSL='1' ) then
                    sDLvid <= '0';
                end if;
                if ( sFlag='1' ) then
                    sDLvidCh <= not(sDLvid);
                else
                    sDLvidCh <= sDLvidCh xor sDLvid;
                end if;
            end if;
        end if;
    end process;

    -- Convert Data To Two Paths
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                sData(39 downto 30) <= sDin(19 downto 10);   -- Link A, Y data
                sData(29 downto 20) <= sDin(9 downto 0);     -- Link B, Y data
                sData(19 downto 10) <= sDin1d(19 downto 10); -- Link A, C data
                sData(9 downto 0)   <= sDin1d(9 downto 0);   -- Link B, C data
                sData1d <= sData;
                sAOnes  <= sAOnes(1 downto 0)  & sYOnes(0);  -- Link A, Y data
                sAZeros <= sAZeros(1 downto 0) & sYZeros(0); -- Link A, Y data
                sBOnes  <= sBOnes(1 downto 0)  & sCOnes(0);  -- Link B, Y data
                sBZeros <= sBZeros(1 downto 0) & sCZeros(0); -- Link B, Y data
            end if;
        end if;
    end process;
    sDinEn <= sDLvidCh and iDinEn;
    
    -- Descriptor Packet DID/DBN Detection
    sYpktDID <= '1' when sDin(19 downto 10)=sDID else '0';  -- Link A, Y data
    sYpktDBN <= '1' when sDin(19 downto 10)=sDBN else '0';  -- Link A, Y data
    sCpktDID <= '1' when sDin(9 downto 0)=sDID else '0';    -- Link B, Y data
    sCpktDBN <= '1' when sDin(9 downto 0)=sDBN else '0';    -- Link B, Y data
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                sApktDID <= sYpktDID; -- Link A, Y data
                sApktDBN <= sYpktDBN; -- Link A, Y data
                sBpktDID <= sCpktDID; -- Link B, Y data
                sBpktDBN <= sCpktDBN; -- Link B, Y data
            end if;
        end if;
    end process;

    -- Data TRS Generation
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                sEAV    <= sEAV(4 downto 0) & sEAVin;      -- 1xx1xxxxxx for eav
                sSAV    <= sSAVin;                         -- 1xx0xxxxxx for sav
                sVbit1d <= sVbit;
                sFrmRst(3 downto 1) <= sFrmRst(2 downto 0);
            end if;
        end if;
    end process;
    sFrmRst(0) <= not(sFbit) and sVbit1d and not(sVbit);

    -- Interlace or Progressive Transport Format
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if( sFrmRst(3)='1' ) then
                    sI1P0      <= '0';
                    sInterlace <= sI1P0;
                elsif( sFbit='1' ) then
                    sI1P0      <= '1';
                end if;
            end if;
        end if;
    end process;

    -- Count Vertical Lines
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if( sFrmRst(3)='1' ) then
                    sVcount <= "00000000001";
                    sVlines <= sVcount;
                elsif( sEAV(3) = '1' ) then
                    sVcount <= sVcount + 1;
                end if;
            end if;
        end if;
    end process;

    -- Standard Dependent Line Reference
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                sLineRst <= sLineNo xor sVlines;
                if( sLineRst="00000000000" ) then
                    sLineNoRst <= '1';
                else
                    sLineNoRst <= '0';
                end if;      
                if( sVlines="10001100101" ) then
                    sLn1125 <= '1';
                    if( sInterlace='1' ) then
                        sRstLine <= "00000010110";     -- 1080i,1035i
                    else
                        sRstLine <= "00000101011";     -- 1080p
                    end if;
                elsif( sVlines="10011100010" ) then
                    sLn1125 <= '1';
                    if( sInterlace='1' ) then
                        sRstLine <= "00001010010";     -- 1080i 295M
                    else
                        sRstLine <= "00010100010";     -- 1080p 295M
                    end if;
                elsif( (sVlines="01011101110") and (sInterlace = '0') ) then
                    sLn1125 <= '0';
                    sRstLine <= "00000011011";     -- 720p
                end if;
            end if;
        end if;
    end process;

    -- Set Line Number 10 and 572
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if( sFrmRst(3)='1' ) then
                    sLineNo <= sRstLine;
                elsif( sEAV(3)='1' ) then
                    if( sLineNoRst='1' ) then
                        sLineNo <= "00000000001";
                    else
                        sLineNo <= sLineNo + 1;
                    end if;
                end if;
                sLn010a <= not(sLineNo(10) or sLineNo(9) or sLineNo(8) or sLineNo(7) or sLineNo(6) or sLineNo(5));
                sLn010b <= not(sLineNo(4) or not(sLineNo(3)) or sLineNo(2) or not(sLineNo(1)) or sLineNo(0));
                sLn572a <= not(sLineNo(10) or not(sLineNo(9)) or sLineNo(8) or sLineNo(7) or sLineNo(6) or not(sLineNo(5)));
                sLn572b <= not(not(sLineNo(4)) or not(sLineNo(3)) or not(sLineNo(2)) or sLineNo(1) or sLineNo(0));
            end if;
        end if;
    end process;
    sLn010 <= sLn010a and sLn010b;
    sLn572 <= sLn572a and sLn572b;

    -- Packet Insertion Control
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if( sEAV(4)='1' ) then
                    sPktInsrtA <= (sLn010 or (sLn572 and sInterlace)) and not(sSDin);
                elsif ( sPktApndEnA='1' or sPktOvrwEnA='1' or sSAVin='1' ) then
                    sPktInsrtA <= '0';
                end if;
                if( sEAV(4)='1' ) then
                    sPktInsrtB <= (sLn010 or (sLn572 and sInterlace)) and not(sSDin) and sDLvid;
                elsif ( sPktApndEnB='1' or sPktOvrwEnB='1' or sSAVin='1' ) then
                    sPktInsrtB <= '0';
                end if;
            end if;
        end if;
    end process;

    -- ANC Packet Timing Signals
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                -- Link A
                sANCdidAval <= sAZeros(2) and sAOnes(1) and sAOnes(0);  -- Valid Data Flag
                sANCdbnAval <= sANCdidAval and sApktDID;                -- Overwrite
                sANCdcAval  <= sANCdbnAval and sApktDBN;
                sANCdbnAoth <= sANCdidAval;                             -- Other or Overwrite
                sANCdcAoth  <= sANCdbnAoth;
                sANCdidAapp <= sPktApndEnA2d;                           -- Append
                sANCdbnAapp <= sANCdidAapp;
                sANCdcAapp  <= sANCdbnAapp;
                if ( sANCdcAval='1' ) then
                    sANCcntA <= sDC(7 downto 0);        -- Overwriting
                elsif ( sANCdcAoth='1' ) then
                    sANCcntA <= sData(37 downto 30);    -- Other or Overwrite
                elsif ( sANCdcAapp='1' ) then
                    sANCcntA <= sDC(7 downto 0);        -- Append
                elsif ( sANCdatA='1' ) then
                    sANCcntA <= sANCcntA - 1;
                end if;
                sANCdatA1d <= sANCdatA;
                sANCcsA1d  <= sANCcsA;
                 -- Link B
                sANCdidBval <= sBZeros(2) and sBOnes(1) and sBOnes(0);  -- Valid Data Flag
                sANCdbnBval <= sANCdidBval and sBpktDID;                -- Overwrite
                sANCdcBval  <= sANCdbnBval and sBpktDBN;
                sANCdbnBoth <= sANCdidBval;                             -- Other or Overwrite
                sANCdcBoth  <= sANCdbnBoth;
                sANCdidBapp <= sPktApndEnB2d;                           -- Append
                sANCdbnBapp <= sANCdidBapp;
                sANCdcBapp  <= sANCdbnBapp;
                if ( sANCdcBval='1' ) then
                    sANCcntB <= sDC(7 downto 0);        -- Overwriting
                elsif ( sANCdcBoth='1' ) then
                    sANCcntB <= sData(27 downto 20);    -- Other or Overwrite
                elsif ( sANCdcBapp='1' ) then
                    sANCcntB <= sDC(7 downto 0);        -- Append
                elsif ( sANCdatB='1' ) then
                    sANCcntB <= sANCcntB - 1;
                end if;
                sANCdatB1d <= sANCdatB;
                sANCcsB1d  <= sANCcsB;
            end if;
        end if;
    end process;
    sANCflgA <= sAOnes(0) or sAZeros(0);
    sANCdatA <= '0' when sANCcntA=0 else '1';
    sANCcsA  <= sANCdatA1d and not(sANCdatA);
    sANCflgB <= sBOnes(0) or sBZeros(0);
    sANCdatB <= '0' when sANCcntB=0 else '1';
    sANCcsB  <= sANCdatB1d and not(sANCdatB);

    -- Packet Embed Enable
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if ( sPktApndEnA='1' ) then     -- Append Packet    -- Link A
                    sPktEmbEnA <= '1';
                elsif ( sPktOvrwEnA='1' ) then  -- Overwrite Packet
                    sPktEmbEnA <= '1';
                elsif ( sPktOvrwEndA='1' ) then -- Packet Completed
                    sPktEmbEnA <= '0';
                end if;
                if ( sPktApndEnB='1' ) then     -- Append Packet    -- Link B
                    sPktEmbEnB <= '1';
                elsif ( sPktOvrwEnB='1' ) then  -- Overwrite Packet
                    sPktEmbEnB <= '1';
                elsif ( sPktOvrwEndB='1' ) then -- Packet Completed
                    sPktEmbEnB <= '0';
                end if;
                sPktOvrwEndA  <= sANCcsA;
                sPktOvrwEndB  <= sANCcsB;
                sPktApndEnA1d <= sPktApndEnA;
                sPktApndEnA2d <= sPktApndEnA1d;
                sPktApndEnB1d <= sPktApndEnB;
                sPktApndEnB2d <= sPktApndEnB1d;
            end if;
        end if;
    end process;
    sPktApndEnA <= not(sANCflgA or sANCdidAval or sANCdbnAoth or sANCdcAoth or sANCdatA or sANCcsA) and sPktInsrtA;
    sPktApndEnB <= not(sANCflgB or sANCdidBval or sANCdbnBoth or sANCdcBoth or sANCdatB or sANCcsB) and sPktInsrtB;
    sPktOvrwEnA <= sANCdcAval and sPktInsrtA;
    sPktOvrwEnB <= sANCdcBval and sPktInsrtB;

    -- Generate Packet Descriptor Data
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iDscrDataVal='1' ) then
                -- Packet Descriptor Byte 1
                sByte1p <= iDscrData(7) xor iDscrData(6) xor iDscrData(5) xor iDscrData(4) xor 
                           iDscrData(3) xor iDscrData(2) xor iDscrData(1) xor iDscrData(0);
                sByte1  <= not(sByte1p) & sByte1p & iDscrData(7 downto 0);

                -- Packet Descriptor Byte 2
                sByte2p <= iDscrData(15) xor iDscrData(14) xor iDscrData(13) xor iDscrData(12) xor 
                           iDscrData(11) xor iDscrData(10) xor iDscrData(9) xor iDscrData(8);
                sByte2A <= not(sByte2p) & sByte2p & iDscrData(15 downto 8); -- Link A / Ch 0
                sByte2B <= not(sByte2p) & sByte2p & iDscrData(15 downto 8); -- Link B / Ch 1

                -- Packet Descriptor Byte 3
                sByte3p <= iDscrData(23) xor iDscrData(22) xor iDscrData(21) xor iDscrData(20) xor 
                           iDscrData(19) xor iDscrData(18) xor iDscrData(17) xor iDscrData(16);
                sByte3A <= not(sByte3p) & sByte3p & iDscrData(23 downto 16); -- Link A / Ch 0
                sByte3B <= not(sByte3p) & sByte3p & iDscrData(23 downto 16); -- Link B / Ch 1

                -- Packet Descriptor Byte 4
                sByte4p <= iDscrData(31) xor iDscrData(30) xor iDscrData(29) xor iDscrData(28) xor 
                           iDscrData(27) xor iDscrData(26) xor iDscrData(25) xor iDscrData(24);
                sByte4A <= not(sByte4p) & sByte4p & iDscrData(31 downto 24);        -- Link A / Ch 0
                sByte4B <= sByte4p & not(sByte4p) & "01" & iDscrData(29 downto 24); -- Link B / Ch 1
            end if;
        end if;
    end process;

    -- Packet Shifting Out
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if ( sEAV(5)='1' or sPktOvrwEndA='1' ) then
                    sApktWrd(9) <= sByte4A;
                    sApktWrd(8) <= sByte3A;
                    sApktWrd(7) <= sByte2A;
                    sApktWrd(6) <= sByte1;
                    sApktWrd(5) <= sDC;
                    sApktWrd(4) <= sDBN;
                    sApktWrd(3) <= sDID;
                    sApktWrd(2) <= "1111111111";
                    sApktWrd(1) <= "1111111111";
                    sApktWrd(0) <= "0000000000";
                else
                    sApktWrd(9) <= "0001000000";
                    sApktWrd(8) <= sApktWrd(9);
                    sApktWrd(7) <= sApktWrd(8);
                    sApktWrd(6) <= sApktWrd(7);
                    sApktWrd(5) <= sApktWrd(6);
                    sApktWrd(4) <= sApktWrd(5);
                    sApktWrd(3) <= sApktWrd(4);
                    sApktWrd(2) <= sApktWrd(3);
                    sApktWrd(1) <= sApktWrd(2);
                    sApktWrd(0) <= sApktWrd(1);
                end if;
                if ( sEAV(5)='1' or sPktOvrwEndB='1' ) then
                    sBpktWrd(9) <= sByte4B;
                    sBpktWrd(8) <= sByte3B;
                    sBpktWrd(7) <= sByte2B;
                    sBpktWrd(6) <= sByte1;
                    sBpktWrd(5) <= sDC;
                    sBpktWrd(4) <= sDBN;
                    sBpktWrd(3) <= sDID;
                    sBpktWrd(2) <= "1111111111";
                    sBpktWrd(1) <= "1111111111";
                    sBpktWrd(0) <= "0000000000";
                else
                    sBpktWrd(9) <= "1000000000";
                    sBpktWrd(8) <= sBpktWrd(9);
                    sBpktWrd(7) <= sBpktWrd(8);
                    sBpktWrd(6) <= sBpktWrd(7);
                    sBpktWrd(5) <= sBpktWrd(6);
                    sBpktWrd(4) <= sBpktWrd(5);
                    sBpktWrd(3) <= sBpktWrd(4);
                    sBpktWrd(2) <= sBpktWrd(3);
                    sBpktWrd(1) <= sBpktWrd(2);
                    sBpktWrd(0) <= sBpktWrd(1);
                end if;
            end if;
        end if;
    end process;

    -- Packet Checksum Calculation
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sDinEn='1' ) then
                if ( sANCdidAapp='1' or sANCdidAval='1' ) then
                    sPktCSumA <= "000000000";
                else
                    sPktCSumA <= sPktCSumA + sApktWrd(0)(8 downto 0);
                end if;
                if ( sANCdidBapp='1' or sANCdidBval='1' ) then
                    sPktCSumB <= "000000000";
                else
                    sPktCSumB <= sPktCSumB + sBpktWrd(0)(8 downto 0);
                end if;
            end if;
        end if;
    end process;
    sPktCSoutA <= not(sPktCSumA(8)) & sPktCSumA;
    sPktCSoutB <= not(sPktCSumB(8)) & sPktCSumB;

    -- Data Output MUX
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sDLvidCh='1' ) then                    -- Y Channel
                    if ( sPktEmbEnA='1' and iDscrPktBpass='0' ) then -- Link A
                        if ( sPktOvrwEndA='0' ) then
                            sDout(19 downto 10) <= sApktWrd(0);         -- Add Packet Data
                        else
                            sDout(19 downto 10) <= sPktCSoutA;          -- Add Checksum
                        end if;
                    else
                        sDout(19 downto 10) <= sData1d(39 downto 30);   -- Bypass Data
                    end if;
                    if ( sPktEmbEnB='1' and iDscrPktBpass='0' and iDL_En='1') then -- Link B
                        if ( sPktOvrwEndB='0' ) then
                            sDout(9 downto 0) <= sBpktWrd(0);           -- Add Packet Data
                        else
                            sDout(9 downto 0) <= sPktCSoutB;            -- Add Checksum
                        end if;
                    else
                        sDout(9 downto 0) <= sData1d(29 downto 20);     -- Bypass Data
                    end if;
                else                                        -- C Channel
                    sDout <= sData1d(19 downto 0);
                end if;
                if ( sSDin='1' ) then
                    oDout <= sDin;
                else
                    oDout <= sDout;
                end if;
            end if;
        end if;
    end process;

    -- Debug
    oDebug(0) <= '0';
    oDebug(1) <= '0';
    oDebug(2) <= '0';
    oDebug(3) <= '0';
    oDebug(4) <= '0';
    oDebug(5) <= '0';
    oDebug(6) <= '0';
    oDebug(7) <= '0';

end RTL;



