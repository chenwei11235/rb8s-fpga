
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3GLocalPkg.all;


entity SDIinfo3G is 
    port (
        iVidStd      : in  std_logic_vector(7 downto 0);
        iVidClk      : in  std_logic;
        iDARSrst     : in  std_logic;
        iDinEn       : in  std_logic;
        iDin         : in  std_logic_vector(19 downto 0);
        oStd         : out std_logic_vector(7 downto 0);
        oDout        : out std_logic_vector(19 downto 0);
        oHbit        : out std_logic;
        oVbit        : out std_logic;
        oFbit        : out std_logic;
        oEAV         : out std_logic;
        oEAVerr      : out std_logic;
        oEAVcnt      : out std_logic_vector(12 downto 0);
        oSAV         : out std_logic;
        oSAVcnt      : out std_logic_vector(12 downto 0);
        oVcntInc     : out std_logic;
        oVcnt        : out std_logic_vector(10 downto 0);
        oDarsFrmRst  : out std_logic;
        oDarsFrm     : out std_logic_vector(3 downto 0);
        oFrmRst      : out std_logic;
        oADSpace     : out std_logic;
        oEDH         : out std_logic;
        oLN_CRC      : out std_logic;
        oAudGpres    : out D4x3array;
        oAflagY      : out std_logic;
        oAflagC      : out std_logic;
        oADidY       : out std_logic;
        oADidC       : out std_logic;
        oADBNY       : out std_logic;
        oADBNC       : out std_logic;
        oADCntY      : out std_logic;
        oADCntC      : out std_logic;
        oADataY      : out std_logic;
        oADataC      : out std_logic;
        oAChksmY     : out std_logic;
        oAChksmC     : out std_logic;
        oEmbGrpY     : out std_logic_vector(6 downto 0);
        oEmbGrpC     : out std_logic_vector(6 downto 0);
        oDbg         : out std_logic_vector(9 downto 0)
    );
end SDIinfo3G;

  
architecture RTL of SDIinfo3G is

    constant vidStd_1035i_30        : std_logic_vector(5 downto 0) := "001011";
    constant vidStd_1035i_29        : std_logic_vector(5 downto 0) := "001010";
    constant vidStd_1080i_30        : std_logic_vector(5 downto 0) := "001111";
    constant vidStd_1080i_29        : std_logic_vector(5 downto 0) := "001110";
    constant vidStd_1080i_25        : std_logic_vector(5 downto 0) := "001001";
    constant vidStd_1080i_25_295M   : std_logic_vector(5 downto 0) := "001101";
    constant vidStd_1080p_30        : std_logic_vector(5 downto 0) := "000111";
    constant vidStd_1080p_29        : std_logic_vector(5 downto 0) := "000110";
    constant vidStd_1080p_25        : std_logic_vector(5 downto 0) := "000001";
    constant vidStd_1080p_25_295M   : std_logic_vector(5 downto 0) := "011101";
    constant vidStd_1080p_24        : std_logic_vector(5 downto 0) := "000101";
    constant vidStd_1080p_23        : std_logic_vector(5 downto 0) := "000100";
    constant vidStd_1080psf_24      : std_logic_vector(5 downto 0) := "010101";
    constant vidStd_1080psf_23      : std_logic_vector(5 downto 0) := "010100";
    constant vidStd_720p_60         : std_logic_vector(5 downto 0) := "000011";
    constant vidStd_720p_59         : std_logic_vector(5 downto 0) := "000010";
    constant vidStd_720p_50         : std_logic_vector(5 downto 0) := "010011";
    constant vidStd_720p_30         : std_logic_vector(5 downto 0) := "010111";
    constant vidStd_720p_29         : std_logic_vector(5 downto 0) := "010110";
    constant vidStd_720p_25         : std_logic_vector(5 downto 0) := "011001";
    constant vidStd_720p_24         : std_logic_vector(5 downto 0) := "011011";
    constant vidStd_720p_23         : std_logic_vector(5 downto 0) := "011010";
    constant vidStd_SD_525          : std_logic_vector(5 downto 0) := "010000";
    constant vidStd_SD_625          : std_logic_vector(5 downto 0) := "010001";

    signal sRefCRX60Sel             : std_logic;
    signal s3Gsel                   : std_logic;
    signal sDARSrst                 : std_logic;
    signal sDARSrst1d               : std_logic;
    signal sDARSextRst              : std_logic;
    signal sDarsFrmRst              : std_logic;
    signal sDarsFrmSeq              : std_logic;
    signal sDarsFrm                 : std_logic_vector(3 downto 0);
    signal sDinSD                   : std_logic;
    signal sYLow                    : std_logic;
    signal sCLow                    : std_logic;
    signal sYHigh                   : std_logic;
    signal sCHigh                   : std_logic;
    signal sYZeros                  : std_logic_vector(4 downto 0);
    signal sYOnes                   : std_logic_vector(4 downto 0);
    signal sCZeros                  : std_logic_vector(4 downto 0);
    signal sCOnes                   : std_logic_vector(4 downto 0);
    signal sSAV                     : std_logic;
    signal sEAVin                   : std_logic;
    signal sEAV                     : std_logic_vector(15 downto 0);
    signal sDin1d                   : std_logic_vector(19 downto 0);
    signal sDin2d                   : std_logic_vector(19 downto 0);
    signal sFbit                    : std_logic;
    signal sHbit                    : std_logic;
    signal sVbit                    : std_logic;
    signal sVFlag                   : std_logic;
    signal sAFlagOutY               : std_logic_vector(2 downto 0);
    signal sAFlagOutC               : std_logic_vector(2 downto 0);
    signal sAflagEnY                : std_logic;
    signal sAflagEnC                : std_logic;
    signal sAFlagC                  : std_logic;
    signal sAFlagY                  : std_logic;
    signal sDinFrmRst               : std_logic;
    signal sEAVcntUp                : std_logic_vector(13 downto 0);
    signal sEAVcntDn                : std_logic_vector(12 downto 0);
    signal sEAVcntErr               : std_logic_vector(2 downto 0);
    signal sEAVerr                  : std_logic;
    signal sEAVerrOut               : std_logic;
    signal sEAVerrNew               : std_logic;
    signal sEAVerrOld               : std_logic;
    signal sHcntr                   : std_logic_vector(12 downto 0);
    signal sEAVcntOvr               : std_logic;
    signal sLineCntr                : std_logic_vector(11 downto 0);
    signal sLineCnt                 : std_logic_vector(11 downto 0);
    signal sALcnt                   : std_logic_vector(11 downto 0);
    signal sLineCntErr              : std_logic_vector(4 downto 0);
    signal sLineErr                 : std_logic;
    signal sLineErrNew              : std_logic;
    signal sLineErrOld              : std_logic;
    signal sField                   : std_logic;
    signal sIntlaced                : std_logic;
    signal sHcnt                    : std_logic_vector(12 downto 0);
    signal sHcntErr                 : std_logic_vector(4 downto 0);
    signal sALcntErr                : std_logic_vector(4 downto 0);
    signal sHcntError               : std_logic;
    signal sALcntError              : std_logic;
    signal sALcntErr525             : std_logic;
    signal sHcnt2200                : std_logic;
    signal sVcnt1035                : std_logic;
    signal sHcnt2640                : std_logic;
    signal sVcnt1080                : std_logic;
    signal sHcnt2750                : std_logic;
    signal sVcnt720                 : std_logic;
    signal sHcnt1650                : std_logic;
    signal sVcnt487                 : std_logic;
    signal sHcnt1980                : std_logic;
    signal sVcnt576                 : std_logic;
    signal sHcnt3300                : std_logic;
    signal sHcnt3960                : std_logic;
    signal sHcnt4125                : std_logic;
    signal sHcnt2376                : std_logic;
    signal sHcnt1716                : std_logic;
    signal sHcnt1728                : std_logic;
    signal sStd                     : std_logic_vector(5 downto 0);
    signal sVidPres                 : std_logic;
    signal sSAVcnt                  : std_logic_vector(12 downto 0);
    signal sSAVcnt0005              : std_logic;
    signal sSAVcnt_0006             : std_logic;
    signal sSAVcnt0028              : std_logic;
    signal sSAVcnt_0029             : std_logic;
    signal sEAVcnt                  : std_logic_vector(12 downto 0);
    signal sEAVcnt0001              : std_logic;
    signal sEAVcnt_0002             : std_logic;
    signal sEAVcnt0005              : std_logic;
    signal sEAVcnt_0006             : std_logic;
    signal sRstLine                 : std_logic_vector(10 downto 0);
    signal sVcnt_005                : std_logic;
    signal sVcnt_009                : std_logic;
    signal sVcnt_272                : std_logic;
    signal sVcnt_318                : std_logic;
    signal sVcnt_1250               : std_logic;
    signal sVcnt_1125               : std_logic;
    signal sVcnt_750                : std_logic;
    signal sVcnt_625                : std_logic;
    signal sVcnt_525                : std_logic;
    signal sVcnt005                 : std_logic;
    signal sVcnt009                 : std_logic;
    signal sVcnt272                 : std_logic;
    signal sVcnt318                 : std_logic;
    signal sVcnt1250                : std_logic;
    signal sVcnt1125                : std_logic;
    signal sVcnt750                 : std_logic;
    signal sVcnt625                 : std_logic;
    signal sVcnt525                 : std_logic;
    signal sVcntRst                 : std_logic;
    signal sFrmRst                  : std_logic;
    signal sVcntInc                 : std_logic;
    signal sVcnt                    : std_logic_vector(10 downto 0);
    signal sADSpace                 : std_logic;
    signal sEDHline                 : std_logic;
    signal sEDH                     : std_logic;
    signal sSDdatID                 : std_logic_vector(3 downto 0);
    signal sHDdatID                 : std_logic_vector(3 downto 0);
    signal sSDextID                 : std_logic_vector(3 downto 0);
    signal sHDextID                 : std_logic_vector(3 downto 0);
    signal sSDctlID                 : std_logic_vector(3 downto 0);
    signal sHDctlID                 : std_logic_vector(3 downto 0);
    signal sIDpres                  : D4x3array;
    signal sAGpres                  : D4x3array;
    signal sAudGpres                : D4x3array;
    signal sADidY                   : std_logic;
    signal sADBNY                   : std_logic;
    signal sADCntY                  : std_logic;
    signal sADidC                   : std_logic;
    signal sADBNC                   : std_logic;
    signal sADCntC                  : std_logic;
    signal sADataY                  : std_logic;
    signal sDataCntY                : std_logic_vector(7 downto 0);
    signal sAChksmY                 : std_logic;
    signal sDataCntEnY              : std_logic;
    signal sADataC                  : std_logic;
    signal sDataCntC                : std_logic_vector(7 downto 0);
    signal sAChksmC                 : std_logic;
    signal sDataCntEnC              : std_logic;
    signal sTypSelY                 : std_logic_vector(2 downto 0);
    signal sGrpSelY                 : std_logic_vector(3 downto 0);
    signal sTypSelC                 : std_logic_vector(2 downto 0);
    signal sGrpSelC                 : std_logic_vector(3 downto 0);
    signal sSD_ID                   : D4x3array;
    signal sSDidPres                : D4x3array;
    signal sHD_ID                   : D4x3array;
    signal sHDidPres                : D4x3array;

    attribute TIG                 : string;
    attribute TIG of sStd         : signal is "true";
    attribute TIG of s3Gsel       : signal is "true";
    attribute TIG of sDinSD       : signal is "true";
    attribute TIG of sRefCRX60Sel : signal is "true";
    attribute TIG of sField       : signal is "true";
    attribute TIG of sIntlaced    : signal is "true";
    
    attribute keep      : string;
    attribute keep of sEAVcnt       : signal is "true";
    attribute keep of sEAVcnt_0006  : signal is "true";
    attribute keep of sEAVcnt0005   : signal is "true";
    attribute keep of sVcntInc      : signal is "true";


begin
    
    sStd            <= iVidStd(5 downto 0);
    s3Gsel          <= iVidStd(6);
    sDinSD          <= '1' when (iVidStd=("00" & vidStd_SD_525) or iVidStd=("00" & vidStd_SD_625)) else '0';
    sRefCRX60Sel    <= sDinSD or iVidStd(0);
    oStd            <= iVidStd;
    
    -- DARS Frame Count
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sDARSrst   <= iDARSrst;
                sDARSrst1d <= sDARSrst;
                if ( (sDARSrst xor sDARSrst1d)='1' ) then
                    sDARSextRst <= '1';
                elsif ( sFrmRst='1' ) then
                    sDARSextRst <= '0';
                end if;
                if ( sDarsFrmRst='1' ) then
                    sDarsFrm <= "0000";
                elsif ( sFrmRst='1' ) then
                    sDarsFrm <= sDarsFrm + 1;
                end if;
            end if;
        end if;
    end process;
    oDarsFrm <= sDarsFrm;

    -- DARS Frame Reset
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sDarsFrmRst <= (sDarsFrm(2) or not(sDarsFrmSeq) or sDARSextRst) and sEAVcnt0005 and sVcntRst;
            end if;
        end if;
    end process;
    oDarsFrmRst <= sDarsFrmRst;

    -- SAV/EAV/ANC Flag Detection
    sYLow  <= '1' when iDin(19 downto 12)="00000000" else '0';
    sYHigh <= '1' when iDin(19 downto 12)="11111111" else '0';
    sCLow  <= '1' when iDin(9 downto 2)="00000000"   else '0';
    sCHigh <= '1' when iDin(9 downto 2)="11111111"   else '0';
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sDin1d  <= iDin;
                sDin2d  <= sDin1d;
                sYOnes  <= sYOnes(3 downto 0)  & sYHigh;
                sYZeros <= sYZeros(3 downto 0) & sYLow;
                sCOnes  <= sCOnes(3 downto 0)  & sCHigh;
                sCZeros <= sCZeros(3 downto 0) & sCLow;
                sVFlag  <= sCOnes(3) and sCZeros(2) and sCZeros(1) and sDin1d(9);
                sAFlagC <= sCZeros(3) and sCOnes(2) and sCOnes(1);
                sAFlagY <= sYZeros(3) and sYOnes(2) and sYOnes(1);
                sEAV    <= sEAV(14 downto 0) & sEAVin;     -- 1xx1xxxxxx for eav
                sSAV    <= sVFlag and not(sDin2d(6));      -- 1xx0xxxxxx for sav
                if ( sVFlag='1' ) then
                    sFbit <= sDin2d(8);      -- F=0 during field 1,      F=1 during field 2
                    sVbit <= sDin2d(7);      -- V=0 during active video, V=1 during vertical blank
                    sHbit <= sDin2d(6);      -- H=0 during active video, H=1 during horizontal blank
                end if;
                sDinFrmRst <= not(sDin2d(8)) and sDin2d(7) and not(sVbit) and sVFlag;
            end if;
        end if;
    end process;
    sEAVin <= sVFlag and sDin2d(6);
    oHbit  <= sHbit;
    oVbit  <= sVbit;
    oFbit  <= sFbit;

    -- Output SD/EAV/SAV
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                oDout <= sDin2d;
            end if;
        end if;
    end process;
    oSAV <= sSAV;
    oEAV <= sEAV(0);

    -- EAV to EAV Count, With 1 Error Rejection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sEAVcntOvr='1' or sEAV(0)='1' ) then
                    sEAVcntUp <= (others=>'0');
                    if ( sEAVerrOld='1' and sEAVerrNew='1' ) then
                        sEAVcntDn <= sEAVcntUp(12 downto 0);
                        sHcntr    <= sEAVcntUp(12 downto 0);
                    else
                        sEAVcntDn <= sHcntr;
                    end if;
                    sEAVerrOld <= sEAVerrNew;
                    sEAVerr    <= sEAVerrOld and sEAVerrNew;
                else
                    sEAVcntUp <= sEAVcntUp + 1;
                    sEAVcntDn <= sEAVcntDn - 1;
                end if;
                sEAVcntErr(2) <= sEAVcntDn(12) or sEAVcntDn(11) or sEAVcntDn(10) or sEAVcntDn(9) or sEAVcntDn(8);
                sEAVcntErr(1) <= sEAVcntDn(7) or sEAVcntDn(6) or sEAVcntDn(5) or sEAVcntDn(4) or sEAVcntDn(3);
                sEAVcntErr(0) <= sEAVcntDn(2) or sEAVcntDn(1) or not(sEAVcntDn(0));
            end if;
        end if;
    end process;
    sEAVcntOvr <= sEAVcntUp(13) and sEAVcntUp(6);
    sEAVerrNew <= sEAVcntErr(0) or sEAVcntErr(1) or sEAVcntErr(2) or sEAVcntOvr;

    -- EAV Error Detection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sEAVin='1' or sEAVcntOvr='1' ) then
                    sEAVerrOut <= sEAVcntErr(2) or sEAVcntErr(1) or sEAVcntDn(2) or sEAVcntDn(1) or not(sEAVcntDn(0)) or sEAVcntOvr;
                end if;
            end if;
        end if;
    end process;
    oEAVerr <= sEAVerrOut;

    -- Active Line Count, With 1 Error Rejection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sDinFrmRst='1' or sEAVerr='1' ) then
                    sLineCntr <= (others=>'0');
                    if ( sLineErrOld='1' and sLineErrNew='1' ) then
                        sLineCnt <= sLineCntr;
                    end if;
                    sLineErrOld <= sLineErrNew;
                    sLineErr    <= sLineErrOld and sLineErrNew;
                elsif ( sEAV(0)='1' and sVbit='0' ) then
                    sLineCntr <= sLineCntr + 1;
                end if;
                sLineCntErr(3) <= (sLineCnt(11) xor sLineCntr(11)) or (sLineCnt(10) xor sLineCntr(10)) or (sLineCnt(9) xor sLineCntr(9));
                sLineCntErr(2) <= (sLineCnt(8)  xor sLineCntr(8))  or (sLineCnt(7)  xor sLineCntr(7))  or (sLineCnt(6) xor sLineCntr(6));
                sLineCntErr(1) <= (sLineCnt(5)  xor sLineCntr(5))  or (sLineCnt(4)  xor sLineCntr(4))  or (sLineCnt(3) xor sLineCntr(3)); 
                sLineCntErr(0) <= (sLineCnt(2)  xor sLineCntr(2))  or (sLineCnt(1)  xor sLineCntr(1))  or (sLineCnt(0) xor sLineCntr(0));
                sLineCntErr(4) <= sLineCntErr(3) or sLineCntErr(2) or sLineCntErr(1) or sLineCntErr(0);
            end if;
        end if;
    end process;
    sLineErrNew <= sLineCntErr(4) or sEAVerr;

    -- Interlaced/Progressive
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sDinFrmRst='1' ) then
                    sField <= '0';
                    if ( sLineErrNew='0' ) then
                        sIntlaced <= sField;
                    end if;
                else
                    sField <= sField or sFbit;
                end if;
            end if;
        end if;
    end process;

    -- Standard Detection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sEAV(1)='1' ) then
                    sHcnt  <= "0100010010111";   --> 2200-1  1035i 30, 1080p 30, 1080i 30
                    sALcnt <= "010000001011";    --> 1035    1035
                elsif( sEAV(2)='1' ) then
                    sHcnt  <= "0101001001111";   --> 2640-1  1080i 25, 1080p 25, 1080psf 25
                    sALcnt <= "010000111000";    --> 1080    1080
                elsif ( sEAV(3)='1' ) then
                    sHcnt  <= "0101010111101";   --> 2750-1  1080p 24, 1080psf 24
                    sALcnt <= "001011010000";    -->  720    720
                elsif ( sEAV(4)='1' ) then
                    sHcnt  <= "0011001110001";   --> 1650-1  720p 60
                    sALcnt <= "000111100111";    -->  487    487 (Variable to 507)
                elsif ( sEAV(5)='1' ) then
                    sHcnt  <= "0011110111011";   --> 1980-1  720p 50
                    sALcnt <= "001001000000";    -->  576    576
                elsif ( sEAV(6)='1' ) then
                    sHcnt  <= "0110011100011";   --> 3300-1  720p 30
                elsif ( sEAV(7)='1' ) then
                    sHcnt  <= "0111101110111";   --> 3960-1  720p 25
                elsif ( sEAV(8)='1' ) then
                    sHcnt  <= "1000000011100";   --> 4125-1  720p 24
                elsif ( sEAV(9)='1' ) then
                    sHcnt  <= "0100101000111";   --> 2376-1  1080i 25(295M), 1080p 25(295M)
                elsif ( sEAV(10)='1' ) then
                    sHcnt  <= "0011010110011";   --> 1716-1  487i 30
                elsif ( sEAV(11)='1' ) then
                    sHcnt  <= "0011010111111";   --> 1728-1  576i 25
                end if;
            end if;
        end if;
    end process;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sHcntErr(4) <= (sHcntr(12) xor sHcnt(12)) or (sHcntr(11) xor sHcnt(11)) or (sHcntr(10) xor sHcnt(10));
                sHcntErr(3) <= (sHcntr(9)  xor sHcnt(9))  or (sHcntr(8)  xor sHcnt(8))  or (sHcntr(7)  xor sHcnt(7));
                sHcntErr(2) <= (sHcntr(6)  xor sHcnt(6))  or (sHcntr(5)  xor sHcnt(5))  or (sHcntr(4)  xor sHcnt(4));
                sHcntErr(1) <= (sHcntr(3)  xor sHcnt(3))  or (sHcntr(2)  xor sHcnt(2))  or (sHcntr(1)  xor sHcnt(1));
                sHcntErr(0) <= (sHcntr(0)  xor sHcnt(0))  or sEAVerr;

                sALcntErr(4) <= (sLineCnt(11) xor sALcnt(11)) or (sLineCnt(10) xor sALcnt(10)) or (sLineCnt(9) xor sALcnt(9));
                sALcntErr(3) <= (sLineCnt(8)  xor sALcnt(8))  or (sLineCnt(7)  xor sALcnt(7));
                sALcntErr(2) <= (sLineCnt(6)  xor sALcnt(6))  or (sLineCnt(5)  xor sALcnt(5))  or sLineErr;
                sALcntErr(1) <= (sLineCnt(4)  xor sALcnt(4))  or (sLineCnt(3)  xor sALcnt(3))  or (sLineCnt(2) xor sALcnt(2)); 
                sALcntErr(0) <= (sLineCnt(1)  xor sALcnt(1))  or (sLineCnt(0)  xor sALcnt(0));
            end if;
        end if;
    end process;
    sHcntError   <= sHcntErr(4) or sHcntErr(3) or sHcntErr(2) or sHcntErr(1) or sHcntErr(0);
    sALcntError  <= sALcntErr(4) or sALcntErr(3) or sALcntErr(2) or sALcntErr(1) or sALcntErr(0);
    sALcntErr525 <= sALcntErr(4) or sALcntErr(3) or sALcntErr(2);

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sEAV(3)='1' ) then
                    sHcnt2200 <= not(sHcntError);
                    sVcnt1035 <= not(sALcntError);
                elsif ( sEAV(4) = '1' ) then
                    sHcnt2640 <= not(sHcntError);
                    sVcnt1080 <= not(sALcntError);
                elsif ( sEAV(5) = '1' ) then
                    sHcnt2750 <= not(sHcntError);
                    sVcnt720  <= not(sALcntError);
                elsif ( sEAV(6) = '1' ) then
                    sHcnt1650 <= not(sHcntError);
                    sVcnt487  <= not(sALcntErr525);
                elsif ( sEAV(7) = '1' ) then
                    sHcnt1980 <= not(sHcntError);
                    sVcnt576  <= not(sALcntError);
                elsif ( sEAV(8) = '1' ) then
                    sHcnt3300 <= not(sHcntError);
                elsif ( sEAV(9) = '1' ) then
                    sHcnt3960 <= not(sHcntError);
                elsif ( sEAV(10) = '1' ) then
                    sHcnt4125 <= not(sHcntError);
                elsif ( sEAV(11) = '1' ) then
                    sHcnt2376 <= not(sHcntError);
                elsif ( sEAV(12) = '1' ) then
                    sHcnt1716 <= not(sHcntError);
                elsif ( sEAV(13) = '1' ) then
                    sHcnt1728 <= not(sHcntError);
                end if;
            end if;
        end if;
    end process;
    
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sEAV(14)='1' ) then
                    if ( sHcnt2200='1' and sVcnt1035='1' and sIntlaced='1' ) then
                        if ( sRefCRX60Sel='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '1';
                        end if;
                    elsif ( sHcnt2200='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            if ( sRefCRX60Sel='1' ) then
                                sDarsFrmSeq <= '0';
                            else
                                sDarsFrmSeq <= '1';
                            end if;
                        else
                            if ( sRefCRX60Sel='1' ) then
                                sDarsFrmSeq <= '0';
                            else
                                sDarsFrmSeq <= '1';
                            end if;
                        end if;
                    elsif ( sHcnt2376='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '0';
                        end if;
                    elsif ( sHcnt2640='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '0';
                        end if;
                    elsif ( sHcnt2750='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            if ( sRefCRX60Sel='1' ) then
                                sDarsFrmSeq <= '0';
                            else
                                sDarsFrmSeq <= '0';
                            end if;
                        else
                            if ( sRefCRX60Sel='1' ) then
                                sDarsFrmSeq <= '0';
                            else
                                sDarsFrmSeq <= '0';
                            end if;
                        end if;
                    elsif ( sHcnt1650='1' ) then
                        if ( sRefCRX60Sel='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '1';
                        end if;
                    elsif ( sHcnt1980='1' ) then
                        sDarsFrmSeq <= '0';
                    elsif ( sHcnt3300='1' ) then
                        if ( sRefCRX60Sel='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '1';
                        end if;
                    elsif ( sHcnt3960='1' ) then
                        sDarsFrmSeq <= '0';
                    elsif ( sHcnt4125='1' ) then
                        if ( sRefCRX60Sel='1' ) then
                            sDarsFrmSeq <= '0';
                        else
                            sDarsFrmSeq <= '0';
                        end if;
                    elsif ( sHcnt1716='1' ) then
                        sDarsFrmSeq <= '1';
                    elsif ( sHcnt1728='1' ) then
                        sDarsFrmSeq <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Video Present
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk = '1' ) then
            if (iDinEn='1') then
                if ( sLineErr='1' or sEAVerr='1' ) then
                    sVidPres <= '0';
                elsif (sEAV(15)='1' ) then
                    sVidPres <= '1';
                end if;
            end if;
        end if;
    end process;
    
    -- SAV Count
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sSAV='1' ) then
                    sSAVcnt <= sHcntr;
                else
                    sSAVcnt <= sSAVcnt - 1;
                end if;
                sSAVcnt0005 <= sSAVcnt_0006;
                sSAVcnt0028 <= sSAVcnt_0029;
            end if;
        end if;
    end process;
    oSAVcnt      <= sSAVcnt;
    sSAVcnt_0006 <= '1' when sSAVcnt="0000000000110" else '0';
    sSAVcnt_0029 <= '1' when sSAVcnt="0000000011101" else '0';

    -- EAV Count
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sEAV(0)='1' ) then
                    sEAVcnt <= sHcntr;
                else
                    sEAVcnt <= sEAVcnt - 1;
                end if;
                sEAVcnt0001 <= sEAVcnt_0002;
                sEAVcnt0005 <= sEAVcnt_0006;
            end if;
        end if;
    end process;
    oEAVcnt      <= sEAVcnt;
    sEAVcnt_0002 <= '1' when sEAVcnt="0000000000010" else '0';
    sEAVcnt_0006 <= '1' when sEAVcnt="0000000000110" else '0';

    -- Video Line Count
    with sStd select
    sRstLine <= "00100001000"   when vidStd_SD_525,
                "00100110111"   when vidStd_SD_625,
                "01011101010"   when vidStd_720p_60,
                "01011101010"   when vidStd_720p_59,
                "01011101010"   when vidStd_720p_50,
                "01011101010"   when vidStd_720p_30,
                "01011101010"   when vidStd_720p_29,
                "01011101010"   when vidStd_720p_25,
                "01011101010"   when vidStd_720p_24,
                "01011101010"   when vidStd_720p_23,
                "01011010110"   when vidStd_1080i_25_295M,
                "01000101110"   when vidStd_1035i_30,
                "01000101110"   when vidStd_1035i_29,
                "01000110001"   when vidStd_1080i_30,
                "01000110001"   when vidStd_1080i_29,
                "01000110001"   when vidStd_1080i_25,
                "01000110001"   when vidStd_1080psf_24,
                "01000110001"   when vidStd_1080psf_23,
                "10001100010"   when others;  -- vidStd_1080p_XX

    sVcnt_005  <= '1' when sVcnt="00000000101" else '0';
    sVcnt_009  <= '1' when sVcnt="00000001001" else '0';
    sVcnt_272  <= '1' when sVcnt="00100010000" else '0';
    sVcnt_318  <= '1' when sVcnt="00100111110" else '0';
    sVcnt_1250 <= '1' when sVcnt="10011100010" else '0';
    sVcnt_1125 <= '1' when sVcnt="10001100101" else '0';
    sVcnt_750  <= '1' when sVcnt="01011101110" else '0';
    sVcnt_625  <= '1' when sVcnt="01001110001" else '0';
    sVcnt_525  <= '1' when sVcnt="01000001101" else '0';
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sVcnt005  <= sVcnt_005;
                sVcnt009  <= sVcnt_009;
                sVcnt272  <= sVcnt_272;
                sVcnt318  <= sVcnt_318;
                sVcnt1250 <= sVcnt_1250;
                sVcnt1125 <= sVcnt_1125;
                sVcnt750  <= sVcnt_750;
                sVcnt625  <= sVcnt_625;
                sVcnt525  <= sVcnt_525;
            end if;
        end if;
    end process;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                case sStd is
                    when vidStd_SD_525 =>
                        sVcntRst <= sVcnt525;
                    when vidStd_SD_625 =>
                        sVcntRst <= sVcnt625;
                    when vidStd_720p_60 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_59 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_50 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_30 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_29 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_25 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_24 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_720p_23 =>
                        sVcntRst <= sVcnt750;
                    when vidStd_1080i_25_295M =>
                        sVcntRst <= sVcnt1250;
                    when  others => -- vidStd_1080i_XX, vidStd_1035i_XX ,vidStd_1080p_XX
                        sVcntRst <= sVcnt1125;
                end case;
            end if;
        end if;
    end process;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sFrmRst <= sEAVcnt0005 and sVcntRst;
            end if;
        end if;
    end process;
    oFrmRst <= sFrmRst;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sVcntInc <= sEAVcnt0005;
            end if;
        end if;
    end process;
    oVcntInc <= sVcntInc;

    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sDinFrmRst='1' ) then
                    sVcnt <= sRstLine;
                elsif ( sVcntInc='1' ) then
                    if ( sVcntRst='1' ) then
                        sVcnt <= "00000000001";
                    else
                        sVcnt <= sVcnt + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;
    oVcnt <= sVcnt;

    -- Ancillary Data Space
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if( sEAVin='1' ) then
                    sADSpace <= '1';
                elsif( sSAVcnt0005='1' or sEAVerrOut='1' ) then
                    sADSpace <= '0';
                end if;
                oADSpace <= sADSpace;
            end if;
        end if;
    end process;

    -- EDH Space Detection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sEDHline <= sDinSD and ( ((sVcnt009 or sVcnt272) and not(sStd(0))) or ((sVcnt005 or sVcnt318) and sStd(0)) );
            end if;
        end if;
    end process;
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sEDHline='1' ) then
                    if ( sSAVcnt0028='1' ) then
                        sEDH <= '1';
                    elsif ( sSAVcnt0005='1' ) then
                        sEDH <= '0';
                    end if;
                else
                    sEDH <= '0';
                end if;
                oEDH <= sEDH;
            end if;
        end if;
    end process;

    -- Line Number / CRC Detection
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                oLN_CRC <= (sEAV(0) or sEAV(1) or sEAV(2) or sEAV(3)) and not(sDinSD);
            end if;
        end if;
    end process;

    -- Audio Data ID
    sSD_ID(0)(2) <= '1' when sDin1d(9 downto 0)="1011111111"  else '0';
    sSD_ID(1)(2) <= '1' when sDin1d(9 downto 0)="0111111101"  else '0';
    sSD_ID(2)(2) <= '1' when sDin1d(9 downto 0)="0111111011"  else '0';
    sSD_ID(3)(2) <= '1' when sDin1d(9 downto 0)="1011111001"  else '0';
    sHD_ID(0)(2) <= '1' when sDin1d(9 downto 0)="1011100111"  else '0';
    sHD_ID(1)(2) <= '1' when sDin1d(9 downto 0)="0111100110"  else '0';
    sHD_ID(2)(2) <= '1' when sDin1d(9 downto 0)="0111100101"  else '0';
    sHD_ID(3)(2) <= '1' when sDin1d(9 downto 0)="1011100100"  else '0';
    -- Extended Data ID
    sSD_ID(0)(1) <= '1' when sDin1d(9 downto 0)="0111111110"  else '0';
    sSD_ID(1)(1) <= '1' when sDin1d(9 downto 0)="1011111100"  else '0';
    sSD_ID(2)(1) <= '1' when sDin1d(9 downto 0)="1011111010"  else '0';
    sSD_ID(3)(1) <= '1' when sDin1d(9 downto 0)="0111111000"  else '0';
    sHD_ID(0)(1) <= '0';
    sHD_ID(1)(1) <= '0';
    sHD_ID(2)(1) <= '0';
    sHD_ID(3)(1) <= '0';
    -- Control Data ID
    sSD_ID(0)(0) <= '1' when sDin1d( 9 downto  0)="0111101111"  else '0';
    sSD_ID(1)(0) <= '1' when sDin1d( 9 downto  0)="1011101110"  else '0';
    sSD_ID(2)(0) <= '1' when sDin1d( 9 downto  0)="1011101101"  else '0';
    sSD_ID(3)(0) <= '1' when sDin1d( 9 downto  0)="0111101100"  else '0';
    sHD_ID(0)(0) <= '1' when sDin1d(19 downto 10)="0111100011"  else '0';
    sHD_ID(1)(0) <= '1' when sDin1d(19 downto 10)="1011100010"  else '0';
    sHD_ID(2)(0) <= '1' when sDin1d(19 downto 10)="1011100001"  else '0';
    sHD_ID(3)(0) <= '1' when sDin1d(19 downto 10)="0111100000"  else '0';
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                sSDidPres <= sSD_ID;
                sHDidPres <= sHD_ID;
            end if;
        end if;
    end process;

    -- Audio Groups Present
    GRP_PRES: for i in 0 to 3 generate
        -- (Group No)(ID type) => 2=Data 1=Extended 0=Control
        sIDpres(i)(2) <= (sSDidPres(i)(2) and sAFlagC) when sDinSD='1' else (sHDidPres(i)(2) and sAFlagC);
        sIDpres(i)(1) <= (sSDidPres(i)(1) and sAFlagC) when sDinSD='1' else (sHDidPres(i)(1) and sAFlagC);
        sIDpres(i)(0) <= (sSDidPres(i)(0) and sAFlagC) when sDinSD='1' else (sHDidPres(i)(0) and sAFlagY);
        process (iVidClk)
        begin
            if ( iVidClk'event and iVidClk='1' ) then
                if ( iDinEn='1' ) then
                    if( sFrmRst='1' or sVidPres='0' ) then
                        sAudGpres(i) <= sAGpres(i);
                        sAGpres(i)   <= (others=>'0');
                    elsif( sADSpace='1' ) then
                        sAGpres(i)(2) <= sAGpres(i)(2) or sIDpres(i)(2);
                        sAGpres(i)(1) <= sAGpres(i)(1) or sIDpres(i)(1);
                        sAGpres(i)(0) <= sAGpres(i)(0) or sIDpres(i)(0);
                        -- Indicate presence immeadiately
                        sAudGpres(i)(2) <= sAudGpres(i)(2) or sIDpres(i)(2);
                        sAudGpres(i)(1) <= sAudGpres(i)(1) or sIDpres(i)(1);
                        sAudGpres(i)(0) <= sAudGpres(i)(0) or sIDpres(i)(0);
                    end if;
                end if;
            end if;
        end process;
    end generate;
    oAudGpres <= sAudGpres;

    -- Ancillary Packet Flag Outputs
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' or sADSpace='0' ) then
                    sAFlagOutY <= "000";
                elsif ( sAflagEnY='1' ) then
                    sAFlagOutY <= "111";
                else
                    sAFlagOutY <= sAFlagOutY(1 downto 0) & '0';
                end if;
                if ( sVidPres='0' or sADSpace='0' ) then
                    sAFlagOutC <= "000";
                elsif ( sAflagEnC='1' ) then
                    sAFlagOutC <= "111";
                else
                    sAFlagOutC <= sAFlagOutC(1 downto 0) & '0';
                end if;
            end if;
        end if;
    end process;
    sAflagEnY <= sYHigh and sYOnes(0) and sYZeros(1);
    sAflagEnC <= sCHigh and sCOnes(0) and sCZeros(1);
    oAFlagY   <= sAFlagOutY(2);
    oAFlagC   <= sAFlagOutC(2);

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' or sADSpace='0' ) then
                    sADidY  <= '0';
                    sADBNY  <= '0';
                    sADCntY <= '0';
                    sADidC  <= '0';
                    sADBNC  <= '0';
                    sADCntC <= '0';
                else
                    sADidY  <= sAflagY;
                    sADBNY  <= sADidY;
                    sADCntY <= sADBNY;
                    sADidC  <= sAflagC;
                    sADBNC  <= sADidC;
                    sADCntC <= sADBNC;
                end if;
            end if;
        end if;
    end process;
    oADidY  <= sADidY;
    oADBNY  <= sADBNY;
    oADCntY <= sADCntY;
    oADidC  <= sADidC;
    oADBNC  <= sADBNC;
    oADCntC <= sADCntC;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' ) then
                    sDataCntY <= (others=>'0');
                elsif ( sADBNY='1' ) then
                    sDataCntY <= sDin2d(17 downto 10);
                elsif( sDataCntEnY='1' ) then
                    sDataCntY <= sDataCntY - 1;
                end if;
                sADataY  <= sDataCntEnY and sADSpace;
                sAChksmY <= not(sDataCntEnY) and sADataY and sADSpace;
            end if;
        end if;
    end process;
    sDataCntEnY <= '0' when sDataCntY="00000000" else '1';
    oADataY     <= sADataY;
    oAChksmY    <= sAChksmY;

    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' ) then
                    sDataCntC <= (others=>'0');
                elsif ( sADBNC='1' ) then
                    sDataCntC <= sDin2d(7 downto 0);
                elsif( sDataCntEnC='1' ) then
                    sDataCntC <= sDataCntC - 1;
                end if;
                sADataC  <= sDataCntEnC and sADSpace;
                sAChksmC <= not(sDataCntEnC) and sADataC and sADSpace;
            end if;
        end if;
    end process;
    sDataCntEnC <= '0' when sDataCntC="00000000" else '1';
    oADataC     <= sADataC;
    oAChksmC    <= sAChksmC;

    -- Y Data Embedded Audio Group Number
    sTypSelY(2) <= '0';
    sTypSelY(1) <= '0';
    sTypSelY(0) <= (sIDpres(0)(0) or sIDpres(1)(0) or sIDpres(2)(0) or sIDpres(3)(0)) and not(sDinSD);
    sGrpSelY(3) <= sIDpres(3)(0) and not(sDinSD);
    sGrpSelY(2) <= sIDpres(2)(0) and not(sDinSD);
    sGrpSelY(1) <= sIDpres(1)(0) and not(sDinSD);
    sGrpSelY(0) <= sIDpres(0)(0) and not(sDinSD);
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' or sADSpace='0' ) then
                    oEmbGrpY <= "0000000";
                elsif ( sAFlagY='1' ) then
                    oEmbGrpY <= sTypSelY & sGrpSelY;
                end if;
            end if;
        end if;
    end process;
    -- C Data Embedded Audio Group Number
    sTypSelC(2) <=  sIDpres(0)(2) or sIDpres(1)(2) or sIDpres(2)(2) or sIDpres(3)(2);
    sTypSelC(1) <= (sIDpres(0)(1) or sIDpres(1)(1) or sIDpres(2)(1) or sIDpres(3)(1)) and sDinSD;
    sTypSelC(0) <= (sIDpres(0)(0) or sIDpres(1)(0) or sIDpres(2)(0) or sIDpres(3)(0)) and sDinSD;
    sGrpSelC(3) <= sIDpres(3)(2) or ((sIDpres(3)(1) or sIDpres(3)(0)) and sDinSD);
    sGrpSelC(2) <= sIDpres(2)(2) or ((sIDpres(2)(1) or sIDpres(2)(0)) and sDinSD);
    sGrpSelC(1) <= sIDpres(1)(2) or ((sIDpres(1)(1) or sIDpres(1)(0)) and sDinSD);
    sGrpSelC(0) <= sIDpres(0)(2) or ((sIDpres(0)(1) or sIDpres(0)(0)) and sDinSD);
    process (iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if ( iDinEn='1' ) then
                if ( sVidPres='0' or sADSpace='0' ) then
                    oEmbGrpC <= "0000000";
                elsif ( sAFlagC='1' ) then
                    oEmbGrpC <= sTypSelC & sGrpSelC;
                end if;
            end if;
        end if;
    end process;

    -- Debug
    oDbg(0) <= '0';
    oDbg(1) <= '0';
    oDbg(2) <= '0';
    oDbg(3) <= '0';
    oDbg(4) <= '0';
    oDbg(5) <= '0';
    oDbg(6) <= '0';
    oDbg(7) <= '0';
    oDbg(8) <= '0';
    oDbg(9) <= '0';

end RTL;


