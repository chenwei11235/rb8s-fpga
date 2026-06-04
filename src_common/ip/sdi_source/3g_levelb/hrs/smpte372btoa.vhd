
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity smpte372btoa is 
    port (
        iVclk               : in  std_logic;
        iBtoAen             : in  std_logic;
        iVidEn              : in  std_logic;
--        iVidStd             : in  std_logic_vector(7 downto 0);
        iVid                : in  std_logic_vector(19 downto 0);
        oVid                : out std_logic_vector(19 downto 0);
        oDebug              : out std_logic_vector(9 downto 0)
    );
end smpte372btoa;

  
architecture RTL of smpte372btoa is

    type D4096x20array is array (0 to 4095) of std_logic_vector(19 downto 0);

    -- Generic RAM Block Component
    signal sRAMBLK                  : D4096x20array;
    signal sCnvrtB2A                : std_logic;
    signal sVid                     : std_logic_vector(19 downto 0);
    signal sYLow                    : std_logic;
    signal sYHigh                   : std_logic;
    signal sCLow                    : std_logic;
    signal sCHigh                   : std_logic;
    signal sYOnes                   : std_logic_vector(5 downto 0);
    signal sYZeros                  : std_logic_vector(3 downto 0);
    signal sCOnes                   : std_logic_vector(5 downto 0);
    signal sCZeros                  : std_logic_vector(3 downto 0);
    signal sEAVin                   : std_logic;
    signal sEAVcntUp                : std_logic_vector(13 downto 0);
    signal sEAVcntDn                : std_logic_vector(13 downto 0);
    signal sRdCntMax                : std_logic_vector(11 downto 0);
    signal sRdCntRstA               : std_logic_vector(12 downto 0);
    signal sRdCntRstB               : std_logic;
    signal sEAV_a                   : std_logic;
    signal sEAV_b                   : std_logic;
    signal sEAVa                    : std_logic;
    signal sEAVb                    : std_logic;
    signal sEAV                     : std_logic;
    signal sEAV1d                   : std_logic;
    signal sFlagDL                  : std_logic;
    signal sFlagSL                  : std_logic;
    signal sFlagSD                  : std_logic;
    signal sFlag                    : std_logic;
    signal sDLch                    : std_logic;
    signal sDLvid                   : std_logic;
    signal sDatEn                   : std_logic;
    signal sTRSmux                  : std_logic;

    signal sLineNo                  : std_logic_vector(10 downto 0);
    signal sVbitIn                  : std_logic;
    signal sFbitIn                  : std_logic;
    signal sVbitIn1d                : std_logic;
    signal sVbit                    : std_logic;
    signal sHbit                    : std_logic;
    signal sFbit                    : std_logic;
    signal sVbitRstF0               : std_logic;
    signal sLineNoInc               : std_logic;
    signal sRstLineNo               : std_logic;
    signal sLine1125a               : std_logic;
    signal sLine1125b               : std_logic;
    signal sLine1125_a              : std_logic;
    signal sLine1125_b              : std_logic;
    signal sLine583a                : std_logic;
    signal sLine583b                : std_logic;
    signal sLine583_a               : std_logic;
    signal sLine583_b               : std_logic;
    signal sLine1123a               : std_logic;
    signal sLine1123b               : std_logic;
    signal sLine1123_a              : std_logic;
    signal sLine1123_b              : std_logic;
    signal sVbitFix                 : std_logic;
    signal sProtect                 : std_logic_vector(3 downto 0);
    signal sTRSin                   : std_logic_vector(9 downto 0);

    signal sWrCnt                   : std_logic_vector(11 downto 0);
    signal sWrPg                    : std_logic;
    signal sRdCnt                   : std_logic_vector(11 downto 0);
    signal sRdPg                    : std_logic;
    signal sRdCh                    : std_logic;
    signal sRdCntRst                : std_logic;
    signal sWrAddr                  : std_logic_vector(11 downto 0);
    signal sRdAddr                  : std_logic_vector(11 downto 0);
    signal sVidIn                   : std_logic_vector(19 downto 0);
    signal sVidOut                  : std_logic_vector(19 downto 0);
    
    attribute mark_debug    : string;
--    attribute mark_debug of sWrAddr         : signal is "true";
--    attribute mark_debug of sRdAddr        : signal is "true";
--    attribute mark_debug of sEAVin         : signal is "true";
--    attribute mark_debug of sEAV_a         : signal is "true";
--    attribute mark_debug of iVid         : signal is "true";
--    attribute mark_debug of sTRSmux        : signal is "true";
--    attribute mark_debug of sTRSin        : signal is "true";
--    attribute mark_debug of sLineNo        : signal is "true";
--    attribute mark_debug of sVbitFix         : signal is "true";
--    attribute mark_debug of sLine583a        : signal is "true";
--    attribute mark_debug of sLine583b         : signal is "true";
--    attribute mark_debug of sLine1123a        : signal is "true";
--    attribute mark_debug of sLine1123b        : signal is "true";
    
--    attribute mark_debug of sEAVcntDn        : signal is "true";
begin

    -- SMPTE372M Level B Convert to Level A
--    process (iVclk)
--    begin
--        if ( iVclk'event and iVclk='1' ) then
--            sCnvrtB2A <= iVidStd(7) and iVidStd(6) and not(iVidStd(5) or iVidStd(4)) and iVidStd(3) and 
--                         ( (iVidStd(2) and iVidStd(1)) or (not(iVidStd(2) or iVidStd(1)) and iVidStd(0)) );
--        end if;
--    end process;
    sCnvrtB2A   <= '1';

    -- SAV / EAV Detection
    with iVid(19 downto 12) select
       sYLow <= '1' when "00000000",
                '0' when others;
    with iVid(19 downto 12) select
       sYHigh <= '1' when "11111111",
                 '0' when others;
    with iVid(9 downto 2) select
       sCLow <= '1' when "00000000",
                '0' when others;
    with iVid(9 downto 2) select
       sCHigh <= '1' when "11111111",
                 '0' when others;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sVid    <= iVid;
                sYOnes  <= sYOnes(4 downto 0)  & sYHigh;
                sYZeros <= sYZeros(2 downto 0) & sYLow;
                sCOnes  <= sCOnes(4 downto 0)  & sCHigh;
                sCZeros <= sCZeros(2 downto 0) & sCLow;
                sFlagDL <= sYOnes(5) and sYOnes(4) and sYZeros(3) and sYZeros(2) and sYZeros(1) and sYZeros(0) and iVid(19);
                sFlag   <= sFlagSL or sFlagDL or sFlagSD;
                sEAVin  <= sFlag and sVid(16);          -- 1xx1xxxxxx for eav
            end if;
        end if;
    end process;
    sFlagSL <= sYOnes(2) and sYZeros(1) and sYZeros(0) and iVid(19);
    sFlagSD <= sCOnes(0) and sYZeros(0) and sCLow      and iVid(19);

    -- Check For DL Video And DL Video Channel
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sFlagDL='1' ) then
                    sDLvid <= '1';
                elsif ( sFlagSL='1' ) then
                    sDLvid <= '0';
                elsif ( sFlagSD='1' ) then
                    sDLvid <= '0';
                end if;
            end if;
        end if;
    end process;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sFlag='1' ) then
                    sDLch <= '0';
                else
                    sDLch <= sDLch xor sDLvid;
                end if;
            end if;
        end if;
    end process;

    -- EAV to EAV Count
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if( sEAVin='1' ) then
                    sEAVcntUp  <= (others=>'0');
                    sEAVcntDn  <= sEAVcntUp;
                else
                    sEAVcntUp  <= sEAVcntUp + 1;
                    sEAVcntDn  <= sEAVcntDn - 1;
                end if;
                sEAVa  <= sEAV_a;
                sEAVb  <= sEAV_b;
                sEAV   <= sEAVa and sEAVb;
                sEAV1d <= sEAV;
            end if;
        end if;
    end process;
    sEAV_a <= '1' when sEAVcntDn(13 downto 7)="0000000" else '0';
    sEAV_b <= '1' when sEAVcntDn(6 downto 0)="0001011" else '0';
    
    -- HVF Bit Control - Line Number
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sFlag='1' ) then
                    sFbitIn <= sVid(18);
                    sVbitIn <= sVid(17);
                end if;
                sVbitIn1d <= sVbitIn;
                if ( sVbitRstF0='1' ) then
                    sLineNo <= "00000010101";
                elsif ( sLineNoInc='1' ) then
                    if ( sRstLineNo='1' ) then
                        sLineNo <= "00000000001";
                    else
                        sLineNo <= sLineNo + 1;
                    end if;
                end if;
                sVbitRstF0 <= not(sVbitIn) and sVbitIn1d and not(sFbitIn);  --vbit falling edge of field 1
                sLine1125a <= sLine1125_a;
                sLine1125b <= sLine1125_b;
                sRstLineNo <= sLine1125a and sLine1125b;
                sLine583a  <= sLine583_a;
                sLine583b  <= sLine583_b;
                sLine1123a <= sLine1123_a;
                sLine1123b <= sLine1123_b;
                sVbitFix   <= (sLine583a and sLine583b) or (sLine1123a and sLine1123b);
            end if;
        end if;
    end process;
    sLineNoInc  <= sEAV;
    sLine1125_a <= '1' when sLineNo(5 downto 0)="100101" else '0';
    sLine1125_b <= '1' when sLineNo(10 downto 6)="10001" else '0';
    sLine583_a  <= '1' when sLineNo(5 downto 0)="000111" else '0';
    sLine583_b  <= '1' when sLineNo(10 downto 6)="01001" else '0';
    sLine1123_a <= '1' when sLineNo(5 downto 0)="100011" else '0';
    sLine1123_b <= '1' when sLineNo(10 downto 6)="10001" else '0';

    -- TRS Data - Link B Only
    sFbit       <= '0';
	sVbit       <= sVid(17) xor (sVbitFix and sFlagDL);
	sHbit       <= sVid(16);
    sProtect(3) <= sVbit xor sHbit;
	sProtect(2) <= sFbit xor sHbit;
	sProtect(1) <= sFbit xor sVbit;
	sProtect(0) <= sFbit xor sVbit xor sHbit;
    sTRSin      <= '1' & sFbit & sVbit & sHbit & sProtect & "00";

    -- Input Write Pointer
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sEAV='1' ) then
                    sWrCnt    <= "000000000000";
                    sRdCntMax <= sWrCnt;
                elsif ( sDLch='1' ) then
                    sWrCnt    <= sWrCnt + 1;
                end if;
            end if;
        end if;
    end process;
    sWrPg   <= sWrCnt(11);
    sWrAddr <= not(sDLch) & sWrCnt(10 downto 0) when sWrPg='0' else '0' & not(sDLch) & sWrCnt(9 downto 0);

    -- Read Count Reset
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sEAV1d='1' ) then
                    sRdCntRstA <= (others=>'0');
                    sRdCntRst  <= '0';
                else
                    sRdCntRstA <= ('0' & sRdCntMax) - ('0' & sRdCnt);
                    sRdCntRst  <= sRdCntRstB;
                end if;
            end if;
        end if;
    end process;
    sRdCntRstB <= '1' when sRdCntRstA="0000000000010" else '0';

    -- Output Read Pointer
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sEAV1d='1' ) then
                    sRdCnt <= "000000000000";
                    sRdCh  <= '1';
                elsif ( sRdCntRst='1' ) then
                    sRdCnt <= "000000000000";
                    sRdCh  <= '0';
                else
                    sRdCnt <= sRdCnt + 1;
                end if;
            end if;
        end if;
    end process;
    sRdPg   <= sRdCnt(11);
    sRdAddr <= sRdCh & sRdCnt(10 downto 0) when sRdPg='0' else '0' & sRdCh & sRdCnt(9 downto 0);
    
    -- Memory Block
    sTRSmux <= sFlagDL or sFlag;
	sVidIn <= sTRSin & sTRSin when sTRSmux='1' else sVid;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sRAMBLK(conv_integer(sWrAddr)) <= sVidIn(19 downto 10) & sVidIn(9 downto 0);
            end if;
        end if;
    end process;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sVidOut <= sRAMBLK(conv_integer(sRdAddr));
            end if;
        end if;
    end process;

    -- Data Output
    sDatEn <= iBtoAen and sDLvid and sCnvrtB2A;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sDatEn='1' ) then
                    oVid <= sVidOut(19 downto 10) & sVidOut(9 downto 0);
                else
                    oVid <= sVid;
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
    oDebug(8) <= '0';
    oDebug(9) <= '0';

end RTL;


