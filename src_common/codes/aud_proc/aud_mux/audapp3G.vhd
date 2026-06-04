
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3GLocalPkg.all;


entity AudApp3G is 
    port (
        iAclk               : in  std_logic;                            -- Audio clock
        iLRclk              : in  std_logic;                            -- Audio LR clock
        iVclk               : in  std_logic;                            -- Video clock
        iVidInEn            : in  std_logic;                            -- Video enable
        iVidIn              : in  std_logic_vector(19 downto 0);        -- Input video
        oVidOut             : out std_logic_vector(19 downto 0);        -- Output video
        iGrpAppY            : in  std_logic_vector(3 downto 0);         -- Append Control Packet In Y Channel
        iGrpAppC            : in  std_logic_vector(3 downto 0);         -- Append Data Packet In C Channel
        iGrpExt             : in  std_logic_vector(3 downto 0);         -- Append Extended Data Packet In C Channel
        iGrpChEn            : in  D4x4array;                            -- AES channel enable in group
        iStd                : in  std_logic_vector(7 downto 0);         -- Video standard
        iDarsFrmRst         : in  std_logic;
        iDarsFrm            : in  std_logic_vector(3 downto 0);
        iFrmRst             : in  std_logic;
        iVcntInc            : in  std_logic;
        iVcnt               : in  std_logic_vector(10 downto 0);
        iEAVerr             : in  std_logic;

        iEAV                : in  std_logic;
        iEAVcnt             : in  std_logic_vector(12 downto 0);
        iSAV                : in  std_logic;
        iSAVcnt             : in  std_logic_vector(12 downto 0);
        iADSpace            : in  std_logic;
        iEDH                : in  std_logic;
        iLN_CRC             : in  std_logic;
        oEAVout             : out std_logic;
        oEAVcntOut          : out std_logic_vector(12 downto 0);
        oSAVout             : out std_logic;
        oSAVcntOut          : out std_logic_vector(12 downto 0);
        oADSpaceOut         : out std_logic;
        oEDHout             : out std_logic;
        oLN_CRCout          : out std_logic;

        iEmbGrpY            : in  std_logic_vector(6 downto 0);
        iEmbGrpOvrY         : in  std_logic;
        iAflagY             : in  std_logic;
        iADidY              : in  std_logic;
        iADBNY              : in  std_logic;
        iADCntY             : in  std_logic;
        iADataY             : in  std_logic;
        iAChksmY            : in  std_logic;
        iEmbGrpC            : in  std_logic_vector(6 downto 0);
        iEmbGrpOvrC         : in  std_logic;
        iAflagC             : in  std_logic;
        iADidC              : in  std_logic;
        iADBNC              : in  std_logic;
        iADCntC             : in  std_logic;
        iADataC             : in  std_logic;
        iAChksmC            : in  std_logic;
        oEmbGrpYout         : out std_logic_vector(6 downto 0);
        oEmbGrpOvrYout      : out std_logic;
        oEmbGrpYappnd       : out std_logic;
        oAflagYout          : out std_logic;
        oADidYout           : out std_logic;
        oADBNYout           : out std_logic;
        oADCntYout          : out std_logic;
        oADataYout          : out std_logic;
        oAChksmYout         : out std_logic;
        oEmbGrpCout         : out std_logic_vector(6 downto 0);
        oEmbGrpOvrCout      : out std_logic;
        oEmbGrpCappnd       : out std_logic;
        oAflagCout          : out std_logic;
        oADidCout           : out std_logic;
        oADBNCout           : out std_logic;
        oADCntCout          : out std_logic;
        oADataCout          : out std_logic;
        oAChksmCout         : out std_logic;
        oDebug              : out std_logic_vector(9 downto 0)
    );
end AudApp3G;

  
architecture RTL of AudApp3G is

    -- Audio Embed Sample Generation
    component AudEmbDTO3G 
    port (
        iDARSrst     : in  std_logic;
        iDarsFrm     : in  std_logic_vector(3 downto 0);
        iStd         : in  std_logic_vector(7 downto 0);
        iAudClk      : in  std_logic;
        iLRclk       : in  std_logic;
        iEAVerr      : in  std_logic;
        iEAV         : in  std_logic;
        iclk         : in  std_logic;
        iclkEn       : in  std_logic;
        iVcnt        : in  std_logic_vector(10 downto 0);
        iVcntInc     : in  std_logic;
        iSmplCntDec  : in  std_logic_vector(3 downto 0);
        oAudWrEn     : out std_logic;
        oYsmpls      : out std_logic_vector(3 downto 0);
        oCsmpls      : out D4x3array;
        oDebug       : out std_logic_vector(9 downto 0)
    );
    end component;

    signal sLogic0       : std_logic;
    signal sLogic1       : std_logic;
    signal sDID          : D4x10array;
    signal sEID          : D4x10array;
    signal sCID          : D4x10array;
    signal sSDstd        : std_logic;
    signal sVidIn        : D3x20array;
    signal sADSpace      : std_logic_vector(2 downto 0);
    signal sEDH          : std_logic_vector(2 downto 0);
    signal sLN_CRC       : std_logic_vector(2 downto 0);
    signal sEAV          : std_logic_vector(2 downto 0);
    signal sEAVcnt       : D3x13array;
    signal sSAV          : std_logic_vector(2 downto 0);
    signal sSAVcnt       : D3x13array;
    signal sEmbGrpY      : D3x7array;
    signal sEmbGrpOvrY   : std_logic_vector(2 downto 0);
    signal sAflagY       : std_logic_vector(2 downto 0);
    signal sADidY        : std_logic_vector(2 downto 0);
    signal sADBNY        : std_logic_vector(2 downto 0);
    signal sADCntY       : std_logic_vector(2 downto 0);
    signal sADataY       : std_logic_vector(2 downto 0);
    signal sAChksmY      : std_logic_vector(2 downto 0);
    signal sEmbGrpC      : D3x7array;
    signal sEmbGrpOvrC   : std_logic_vector(2 downto 0);
    signal sAflagC       : std_logic_vector(2 downto 0);
    signal sADidC        : std_logic_vector(2 downto 0);
    signal sADBNC        : std_logic_vector(2 downto 0);
    signal sADCntC       : std_logic_vector(2 downto 0);
    signal sADataC       : std_logic_vector(2 downto 0);
    signal sAChksmC      : std_logic_vector(2 downto 0);
    signal sVidInBypY    : std_logic_vector(2 downto 0);
    signal sVidInBypC    : std_logic_vector(2 downto 0);
    signal sYsmpls       : std_logic_vector(3 downto 0);
    signal sCsmpls       : D4x3array;
    signal sDataCnt      : D4x3array;
    signal sDataCntIn    : std_logic_vector(2 downto 0);
    signal sExtdCnt      : D4x3array;
    signal sExtdCntIn    : std_logic_vector(2 downto 0);
    signal sCtrlCnt      : std_logic_vector(3 downto 0);
    signal sCtrlCntIn    : std_logic;
    signal sYsmplCnt     : std_logic;
    signal sYnextCnt     : std_logic;
    signal sCsmplCnt     : std_logic_vector(2 downto 0);
    signal sCnextCnt     : std_logic_vector(2 downto 0);
    signal sExtdDat      : std_logic;
    signal sSmplCntDec   : std_logic_vector(3 downto 0);
    signal sSmplCntDecEn : std_logic_vector(3 downto 0);
    signal s24BitNoDec1  : std_logic;
    signal s24BitNoDec2  : std_logic;
    signal s24BitCntDec  : std_logic;
    signal s24BitDecEn   : std_logic_vector(3 downto 0);
    signal sAppDen       : std_logic_vector(3 downto 0);
    signal sAppEen       : std_logic_vector(3 downto 0);
    signal sAppCen       : std_logic_vector(3 downto 0);
    signal sAppEnY       : std_logic;
    signal sAppEnC       : std_logic;
    signal sVidBypEnY    : std_logic;
    signal sVidBypEnC    : std_logic;
    signal sVidBypassY   : std_logic;
    signal sVidBypassC   : std_logic;
    signal sGrpY         : std_logic_vector(1 downto 0);
    signal sGrpC         : std_logic_vector(1 downto 0);
    signal sAES1en       : std_logic;
    signal sAES2en       : std_logic;
    signal sDID_Y        : std_logic_vector(9 downto 0);
    signal sDID_C        : std_logic_vector(9 downto 0);
    signal sDC_Y         : std_logic_vector(7 downto 0);
    signal sDCp_Y        : std_logic;
    signal sDC_C         : std_logic_vector(7 downto 0);
    signal sDCp_C        : std_logic;
    signal sDCext        : std_logic_vector(7 downto 0);
    signal sDCdatSD      : std_logic_vector(7 downto 0);
    signal sDCdatHD      : std_logic_vector(7 downto 0);
    signal sDCdat        : std_logic_vector(7 downto 0);
    signal sYstate       : std_logic_vector(2 downto 0);
    signal sCstate       : std_logic_vector(2 downto 0);
    signal sYdatCnt      : std_logic_vector(7 downto 0);
    signal sCdatCnt      : std_logic_vector(7 downto 0);
    signal sChNo         : std_logic_vector(2 downto 0);
    signal sDatNo        : std_logic_vector(1 downto 0);
    signal sAudWrEn      : std_logic;
    signal sDarsRst      : std_logic;
    signal sEAVphCnt     : std_logic_vector(12 downto 0);
    signal sRdPtrRst     : std_logic;
    signal sClkWrPtr     : std_logic_vector (2 downto 0);
    signal sClkWrPtrOld  : std_logic_vector (2 downto 0);
    signal sClkRdPtr0    : std_logic_vector (2 downto 0);
    signal sClkRdPtr1    : std_logic_vector (2 downto 0);
    signal sClkRdPtr2    : std_logic_vector (2 downto 0);
    signal sClkRdPtr3    : std_logic_vector (2 downto 0);
    signal sClkRdPtrInc  : std_logic;
    signal sClkAud       : D8x13array;
    signal sClkWrd0      : std_logic_vector (12 downto 0);
    signal sClkWrd1      : std_logic_vector (12 downto 0);
    signal sClkWrd2      : std_logic_vector (12 downto 0);
    signal sClkWrd3      : std_logic_vector (12 downto 0);
    signal sClkWrd       : std_logic_vector (12 downto 0);
    signal sCLKdata0     : std_logic_vector (9 downto 0);
    signal sCLKdata1     : std_logic_vector (9 downto 0);
    signal sClkM         : std_logic_vector (7 downto 0);
    signal sClkMeav      : std_logic_vector (7 downto 0);
    signal sClkMeavIn    : std_logic_vector (7 downto 0);
    signal sMPFlag0      : std_logic;
    signal sMPFlag1      : std_logic;
    signal sMPFlag2      : std_logic;
    signal sMPFlag3      : std_logic;
    signal sMPFlag       : std_logic;
    signal sClk0pA       : std_logic;
    signal sClk0pB       : std_logic;
    signal sClk0p        : std_logic;
    signal sClk1pA       : std_logic;
    signal sClk1pB       : std_logic;
    signal sClk1p        : std_logic;
    signal sBuf0         : D4x13array;
    signal sBuf1         : D4x13array;
    signal sLRcnt        : D4x13array;
    signal sLRptr0       : std_logic_vector (1 downto 0);
    signal sLRptr1       : std_logic_vector (1 downto 0);
    signal sLRcnt_Rst    : std_logic_vector (3 downto 0);
    signal sLRcntRst     : std_logic_vector (3 downto 0);
    signal sLRrstDbg     : std_logic;
    signal sPtrErr       : std_logic_vector (2 downto 0);
    signal sDataOutC     : std_logic_vector(9 downto 0);
    signal sDebug        : std_logic_vector(9 downto 0);

    attribute TIG              : string;
    attribute TIG of sSDstd    : signal is "true";

begin

    -- Default Values
    sLogic0 <= '0';
    sLogic1 <= '1';


    -- Group IDs
    sDID(0) <= "1011111111" when sSDstd='1' else "1011100111";
    sDID(1) <= "0111111101" when sSDstd='1' else "0111100110";
    sDID(2) <= "0111111011" when sSDstd='1' else "0111100101";
    sDID(3) <= "1011111001" when sSDstd='1' else "1011100100";

    sEID(0) <= "0111111110";
    sEID(1) <= "1011111100";
    sEID(2) <= "1011111010";
    sEID(3) <= "0111111000";

    sCID(0) <= "0111101111" when sSDstd='1' else "0111100011";
    sCID(1) <= "1011101110" when sSDstd='1' else "1011100010";
    sCID(2) <= "1011101101" when sSDstd='1' else "1011100001";
    sCID(3) <= "0111101100" when sSDstd='1' else "0111100000";


    -- SD Standard Detection
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            sSDstd <= not(iStd(6)) and not(iStd(5)) and iStd(4) and not(iStd(3)) and not(iStd(2)) and not(iStd(1));
        end if;
    end process;


    -- Input Delay Latches
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sVidIn(0)   <= iVidIn;
                sVidIn(1)   <= sVidIn(0);
                sVidIn(2)   <= sVidIn(1);
                sEAV        <= sEAV(1 downto 0) & iEAV;
                sEAVcnt(0)  <= iEAVcnt;
                sEAVcnt(1)  <= sEAVcnt(0);
                sEAVcnt(2)  <= sEAVcnt(1);
                sSAV        <= sSAV(1 downto 0) & iSAV;
                sSAVcnt(0)  <= iSAVcnt;
                sSAVcnt(1)  <= sSAVcnt(0);
                sSAVcnt(2)  <= sSAVcnt(1);
                sADSpace    <= sADSpace(1 downto 0) & iADSpace;
                sEDH        <= sEDH(1 downto 0) & iEDH;
                sLN_CRC     <= sLN_CRC(1 downto 0) & iLN_CRC;
                sEmbGrpY(0) <= iEmbGrpY;
                sEmbGrpY(1) <= sEmbGrpY(0);
                sEmbGrpY(2) <= sEmbGrpY(1);
                sEmbGrpOvrY <= sEmbGrpOvrY(1 downto 0) & iEmbGrpOvrY;
                sAflagY     <= sAflagY(1 downto 0) & iAflagY;
                sADidY      <= sADidY(1 downto 0) & iADidY;
                sADBNY      <= sADBNY(1 downto 0) & iADBNY;
                sADCntY     <= sADCntY(1 downto 0) & iADCntY;
                sADataY     <= sADataY(1 downto 0) & iADataY;
                sAChksmY    <= sAChksmY(1 downto 0) & iAChksmY;
                sEmbGrpC(0) <= iEmbGrpC;
                sEmbGrpC(1) <= sEmbGrpC(0);
                sEmbGrpC(2) <= sEmbGrpC(1);
                sEmbGrpOvrC <= sEmbGrpOvrC(1 downto 0) & iEmbGrpOvrC;
                sAflagC     <= sAflagC(1 downto 0) & iAflagC;
                sADidC      <= sADidC(1 downto 0) & iADidC;
                sADBNC      <= sADBNC(1 downto 0) & iADBNC;
                sADCntC     <= sADCntC(1 downto 0) & iADCntC;
                sADataC     <= sADataC(1 downto 0) & iADataC;
                sAChksmC    <= sAChksmC(1 downto 0) & iAChksmC;
                sVidInBypY  <= sVidInBypY(1 downto 0) & (not(iADSpace) or iLN_CRC or iEDH or iAflagY or iADidY or iADBNY or iADCntY or iADataY or iAChksmY);
                sVidInBypC  <= sVidInBypC(1 downto 0) & (not(iADSpace) or iLN_CRC or iEDH or iAflagC or iADidC or iADBNC or iADCntC or iADataC or iAChksmC);
            end if;
        end if;
    end process;


    -- Output EAV/SAV Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                oEAVout     <= sEAV(2);
                oEAVcntOut  <= sEAVcnt(2);
                oSAVout     <= sSAV(2);
                oSAVcntOut  <= sSAVcnt(2);
                oADSpaceOut <= sADSpace(2);
                oEDHout     <= sEDH(2);
                oLN_CRCout  <= sLN_CRC(2);
            end if;
        end if;
    end process;


    -- Samples Per Line
    AUDDTO: AudEmbDTO3G
    port map (
        iDARSrst    => iDarsFrmRst,
        iDarsFrm    => iDarsFrm,
        iStd        => iStd,
        iAudClk     => iAclk,
        iLRclk      => iLRclk,
        iEAVerr     => iEAVerr,
        iEAV        => iEAV,
        iclk        => iVclk,
        iclkEn      => iVidInEn,
        iVcnt       => iVcnt,
        iVcntInc    => iVcntInc,
        iSmplCntDec => sSmplCntDec,
        oAudWrEn    => sAudWrEn,
        oYsmpls     => sYsmpls,
        oCsmpls     => sCsmpls,
        oDebug      => sDebug
    );


    -- DARS Reset
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iDarsFrmRst='1' ) then
                    sDarsRst <= '1';
                elsif ( iSAV='1' ) then
                    sDarsRst <= '0';
                end if;
            end if;
        end if;
    end process;

    -- EAV Clock Counter
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEAV='1' ) then
                    sEAVphCnt <= "0000000000001";
                else
                    sEAVphCnt <= sEAVphCnt + 1;
                end if;
            end if;
        end if;
    end process;

    -- EAV Clock Count Capture on Audio Write Enable
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sAudWrEn='1' ) then
                    if ( iEAV='1' ) then
					    sClkAud(conv_integer(sClkWrPtr)) <= (others=>'0');
					else
					    sClkAud(conv_integer(sClkWrPtr)) <= sEAVphCnt;
                    end if;
					sClkWrPtr <= sClkWrPtr + 1;
                end if;
                if ( iEAV='1' and sDarsRst='1' ) then
                    sClkWrPtrOld <= sClkWrPtr;
                end if;
            end if;
        end if;
    end process;

    -- Generate M Flag Bit For Audio Word
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEAV='1' ) then
                    sClkMeav <= sClkMeavIn;
                    sClkM    <= sClkMeav;
                elsif ( sAudWrEn='1' ) then
                    sClkMeav(conv_integer(sClkWrPtr)) <= '0';
                end if;
            end if;
        end if;
    end process;
    sClkMeavIn(0) <= not(sAudWrEn) when sClkWrPtr="000" else '1';
    sClkMeavIn(1) <= not(sAudWrEn) when sClkWrPtr="001" else '1';
    sClkMeavIn(2) <= not(sAudWrEn) when sClkWrPtr="010" else '1';
    sClkMeavIn(3) <= not(sAudWrEn) when sClkWrPtr="011" else '1';
    sClkMeavIn(4) <= not(sAudWrEn) when sClkWrPtr="100" else '1';
    sClkMeavIn(5) <= not(sAudWrEn) when sClkWrPtr="101" else '1';
    sClkMeavIn(6) <= not(sAudWrEn) when sClkWrPtr="110" else '1';
    sClkMeavIn(7) <= not(sAudWrEn) when sClkWrPtr="111" else '1';

    -- Clock Phase Read Pointer Control
    sRdPtrRst <= iSAV and sDarsRst;
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sRdPtrRst='1' ) then
                    sClkRdPtr0 <= sClkWrPtrOld;
                    sClkRdPtr1 <= sClkWrPtrOld;
                    sClkRdPtr2 <= sClkWrPtrOld;
                    sClkRdPtr3 <= sClkWrPtrOld;
                elsif ( sClkRdPtrInc='1' ) then
                    if ( sGrpC(1)='0' and sGrpC(0)='0' ) then
                        sClkRdPtr0 <= sClkRdPtr0 + 1;
                    elsif ( sGrpC(1)='0' and sGrpC(0)='1' ) then
                        sClkRdPtr1 <= sClkRdPtr1 + 1;
                    elsif ( sGrpC(1)='1' and sGrpC(0)='0' ) then
                        sClkRdPtr2 <= sClkRdPtr2 + 1;
                    elsif ( sGrpC(1)='1' and sGrpC(0)='1' ) then
                        sClkRdPtr3 <= sClkRdPtr3 + 1;
                    end if;
                end if;
                sClkRdPtrInc <= sCstate(2) and not(sCstate(1)) and sCstate(0);
            end if;
        end if;
    end process;

    -- Create Audio Clock Words
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sClkWrd0 <= sClkAud(conv_integer(sClkRdPtr0));
                sMPFlag0 <= sClkM(conv_integer(sClkRdPtr0));
                sClkWrd1 <= sClkAud(conv_integer(sClkRdPtr1));
                sMPFlag1 <= sClkM(conv_integer(sClkRdPtr1));
                sClkWrd2 <= sClkAud(conv_integer(sClkRdPtr2));
                sMPFlag2 <= sClkM(conv_integer(sClkRdPtr2));
                sClkWrd3 <= sClkAud(conv_integer(sClkRdPtr3));
                sMPFlag3 <= sClkM(conv_integer(sClkRdPtr3));

                if ( sGrpC(1)='0' and sGrpC(0)='0' ) then
                    sClkWrd <= sClkWrd0;
                    sMPFlag <= sMPFlag0;
                elsif ( sGrpC(1)='0' and sGrpC(0)='1' ) then
                    sClkWrd <= sClkWrd1;
                    sMPFlag <= sMPFlag1;
                elsif ( sGrpC(1)='1' and sGrpC(0)='0' ) then
                    sClkWrd <= sClkWrd2;
                    sMPFlag <= sMPFlag2;
                elsif ( sGrpC(1)='1' and sGrpC(0)='1' ) then
                    sClkWrd <= sClkWrd3;
                    sMPFlag <= sMPFlag3;
                end if;

                sClk0pA   <= sClkWrd(7) xor sClkWrd(6) xor sClkWrd(5) xor sClkWrd(4);
                sClk0pB   <= sClkWrd(3) xor sClkWrd(2) xor sClkWrd(1) xor sClkWrd(0);
                sClk1pA   <= sClkWrd(12) xor sMPFlag xor sClkWrd(11);
                sClk1pB   <= sClkWrd(10) xor sClkWrd(9) xor sClkWrd(8);
                sCLKdata0 <= not(sClk0p) & sClk0p & sClkWrd(7 downto 0);
                sCLKdata1 <= not(sClk1p) & sClk1p & "00" & sClkWrd(12) & sMPFlag & sClkWrd(11 downto 8);
            end if;
        end if;
    end process;
    sClk0p <= sClk0pA xor sClk0pB;
    sClk1p <= sClk1pA xor sClk1pB;


    -- Y Group Samples - Line By Line Control
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEAV='1' ) then
                    if ( iGrpAppY(0)='1' ) then
                        if ( sSDstd='0' ) then
                            sCtrlCnt(0) <= sYsmpls(0);
                        else
                            sCtrlCnt(0) <= '0';
                        end if;
                    else
                        sCtrlCnt(0) <= '0';
                    end if;
                    if ( iGrpAppY(1)='1' ) then
                        if ( sSDstd='0' ) then
                            sCtrlCnt(1) <= sYsmpls(1);
                        else
                            sCtrlCnt(1) <= '0';
                        end if;
                    else
                        sCtrlCnt(1) <= '0';
                    end if;
                    if ( iGrpAppY(2)='1' ) then
                        if ( sSDstd='0' ) then
                            sCtrlCnt(2) <= sYsmpls(2);
                        else
                            sCtrlCnt(2) <= '0';
                        end if;
                    else
                        sCtrlCnt(2) <= '0';
                    end if;
                    if ( iGrpAppY(3)='1' ) then
                        if ( sSDstd='0' ) then
                            sCtrlCnt(3) <= sYsmpls(3);
                        else
                            sCtrlCnt(3) <= '0';
                        end if;
                    else
                        sCtrlCnt(3) <= '0';
                    end if;
                    sYsmplCnt <= '0';
                    sYnextCnt <= '0';

                elsif ( iADidY='1' ) then
                    if ( iGrpAppY(0)='0' ) then
                        sCtrlCnt(0) <= '0';
                    end if;
                    if ( iGrpAppY(1)='0' ) then
                        sCtrlCnt(1) <= '0';
                    end if;
                    if ( iGrpAppY(2)='0' ) then
                        sCtrlCnt(2) <= '0';
                    end if;
                    if ( iGrpAppY(3)='0' ) then
                        sCtrlCnt(3) <= '0';
                    end if;

                elsif ( sYstate="000" ) then
                    sCtrlCntIn <= sCtrlCnt(conv_integer(sGrpC));
                elsif ( sYstate="001" ) then
                    if ( sAppCen(conv_integer(sGrpY))='1' ) then
                        sYsmplCnt <= sCtrlCntIn;
                        sYnextCnt <= '0';
                    end if;

                elsif ( sYstate="101" ) then
                    sCtrlCnt(conv_integer(sGrpY)) <= sYnextCnt;
                end if;
            end if;
        end if;
    end process;

    -- C Group Samples - Line By Line Control
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEAV='1' ) then
                    if ( iGrpAppC(0)='1' ) then
                        sDataCnt(0) <= sCsmpls(0);
                        if ( iGrpExt(0)='1' and sSDstd='1' ) then
                            sExtdCnt(0) <= sCsmpls(0);
                        else
                            sExtdCnt(0) <= "000";
                        end if;
                    else
                        sDataCnt(0) <= "000";
                        sExtdCnt(0) <= "000";
                    end if;
                    if ( iGrpAppC(1)='1' ) then
                        sDataCnt(1) <= sCsmpls(1);
                        if ( iGrpExt(1)='1' and sSDstd='1' ) then
                            sExtdCnt(1) <= sCsmpls(1);
                        else
                            sExtdCnt(1) <= "000";
                        end if;
                    else
                        sDataCnt(1) <= "000";
                        sExtdCnt(1) <= "000";
                    end if;
                    if ( iGrpAppC(2)='1' ) then
                        sDataCnt(2) <= sCsmpls(2);
                        if ( iGrpExt(2)='1' and sSDstd='1' ) then
                            sExtdCnt(2) <= sCsmpls(2);
                        else
                            sExtdCnt(2) <= "000";
                        end if;
                    else
                        sDataCnt(2) <= "000";
                        sExtdCnt(2) <= "000";
                    end if;
                    if ( iGrpAppC(3)='1' ) then
                        sDataCnt(3) <= sCsmpls(3);
                        if ( iGrpExt(3)='1' and sSDstd='1' ) then
                            sExtdCnt(3) <= sCsmpls(3);
                        else
                            sExtdCnt(3) <= "000";
                        end if;
                    else
                        sDataCnt(3) <= "000";
                        sExtdCnt(3) <= "000";
                    end if;
                    sCsmplCnt <= "000";
                    sCnextCnt <= "000";
                    sExtdDat  <= '0';

                elsif ( iADidC='1' ) then
                    if ( iGrpAppC(0)='0' ) then
                        sDataCnt(0) <= "000";
                        sExtdCnt(0) <= "000";
                    end if;
                    if ( iGrpAppC(1)='0' ) then
                        sDataCnt(1) <= "000";
                        sExtdCnt(1) <= "000";
                    end if;
                    if ( iGrpAppC(2)='0' ) then
                        sDataCnt(2) <= "000";
                        sExtdCnt(2) <= "000";
                    end if;
                    if ( iGrpAppC(3)='0' ) then
                        sDataCnt(3) <= "000";
                        sExtdCnt(3) <= "000";
                    end if;

                elsif ( sCstate="000" ) then
                    sDataCntIn <= sDataCnt(conv_integer(sGrpC));
                    sExtdCntIn <= sExtdCnt(conv_integer(sGrpC));
                elsif ( sCstate="001" ) then
                    if ( sAppDen(conv_integer(sGrpC))='1' ) then
                        if ( sSDstd='1' ) then
                            if ( sSmplCntDec(conv_integer(sGrpC))='1' ) then
                                sCsmplCnt <= sDataCntIn - 1;
                                sCnextCnt <= "000";
                            else
                                sCsmplCnt <= sDataCntIn;
                                sCnextCnt <= "000";
                            end if;
                        else
                            sCsmplCnt <= "001";
                            sCnextCnt <= sDataCntIn - 1;
                        end if;
                        sExtdDat  <= '0';
                    else
                        if ( sSmplCntDec(conv_integer(sGrpC))='1' ) then
                            sCsmplCnt <= sExtdCntIn - 1;
                            sCnextCnt <= "000";
                        else
                            sCsmplCnt <= sExtdCntIn;
                            sCnextCnt <= "000";
                        end if;
                        sExtdDat  <= '1';
                    end if;

                elsif ( sCstate="101" ) then
                    if ( sExtdDat='0' ) then
                        sDataCnt(conv_integer(sGrpC)) <= sCnextCnt;
                    else
                        sExtdCnt(conv_integer(sGrpC)) <= sCnextCnt;
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Append Data/Extended/Control Data Enable
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sAppDen(0) <= sDataCnt(0)(2) or sDataCnt(0)(1) or sDataCnt(0)(0);
                sAppDen(1) <= sDataCnt(1)(2) or sDataCnt(1)(1) or sDataCnt(1)(0);
                sAppDen(2) <= sDataCnt(2)(2) or sDataCnt(2)(1) or sDataCnt(2)(0);
                sAppDen(3) <= sDataCnt(3)(2) or sDataCnt(3)(1) or sDataCnt(3)(0);
                sAppEen(0) <= sExtdCnt(0)(2) or sExtdCnt(0)(1) or sExtdCnt(0)(0);
                sAppEen(1) <= sExtdCnt(1)(2) or sExtdCnt(1)(1) or sExtdCnt(1)(0);
                sAppEen(2) <= sExtdCnt(2)(2) or sExtdCnt(2)(1) or sExtdCnt(2)(0);
                sAppEen(3) <= sExtdCnt(3)(2) or sExtdCnt(3)(1) or sExtdCnt(3)(0);
                sAppCen(0) <= sCtrlCnt(0);
                sAppCen(1) <= sCtrlCnt(1);
                sAppCen(2) <= sCtrlCnt(2);
                sAppCen(3) <= sCtrlCnt(3);

                sAppEnC <= sAppDen(0) or sAppDen(1) or sAppDen(2) or sAppDen(3) or
                           sAppEen(0) or sAppEen(1) or sAppEen(2) or sAppEen(3);
                sAppEnY <= sAppCen(0) or sAppCen(1) or sAppCen(2) or sAppCen(3);
            end if;
        end if;
    end process;
    sVidBypEnY <= sVidInBypY(2) or (sYstate(2) and sYstate(1) and sYstate(0));
    sVidBypEnC <= sVidInBypC(2) or (sCstate(2) and sCstate(1) and sCstate(0));


    -- Output Video Bypass
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypEnY='1' ) then
                    sVidBypassY <= sVidInBypY(1) or not(sAppEnY);
                end if;
                if ( sVidBypEnC='1' ) then
                    sVidBypassC <= sVidInBypC(1) or not(sAppEnC);
                end if;
            end if;
        end if;
    end process;

    -- Append Group Select
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypEnY='1' ) then
                    if ( sAppCen(0)='1' ) then
                        sGrpY <= "00";
                    elsif ( sAppCen(1)='1' ) then
                        sGrpY <= "01";
                    elsif ( sAppCen(2)='1' ) then
                        sGrpY <= "10";
                    elsif ( sAppCen(3)='1' ) then
                        sGrpY <= "11";
                    end if;
                end if;
            end if;
        end if;
    end process;
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypEnC='1' ) then
                    if ( sAppDen(0)='1' or sAppEen(0)='1' ) then
                        sGrpC <= "00";
                    elsif ( sAppDen(1)='1' or sAppEen(1)='1' ) then
                        sGrpC <= "01";
                    elsif ( sAppDen(2)='1' or sAppEen(2)='1' ) then
                        sGrpC <= "10";
                    elsif ( sAppDen(3)='1' or sAppEen(3)='1' ) then
                        sGrpC <= "11";
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Append AES Channels Enabled Within Group
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
				sAES1en <= iGrpChEn(conv_integer(sGrpC))(1) or iGrpChEn(conv_integer(sGrpC))(0);
				sAES2en <= iGrpChEn(conv_integer(sGrpC))(3) or iGrpChEn(conv_integer(sGrpC))(2);
            end if;
        end if;
    end process;

    -- Append Data ID
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sDID_Y <= sCID(conv_integer(sGrpY));

                if ( sExtdDat='0' ) then
                    sDID_C <= sDID(conv_integer(sGrpC));
                else
                    sDID_C <= sEID(conv_integer(sGrpC));
                end if;
            end if;
        end if;
    end process;

    -- Append Y Group Data Count
    sDC_Y  <= "00001011";
    sDCp_Y <= '1';

    -- Append C Group Data Count
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                -- Extended Data Count
                if ( (sAES1en xor sAES2en)='1' ) then
                    sDCext <= "00000" & sCsmplCnt;
                else
                    sDCext <= "0000" & sCsmplCnt & '0';
                end if;
                -- Main Data Count
                if ( (sAES1en xor sAES2en)='1' ) then
                    sDCdatSD <= ("0000" & sCsmplCnt & '0') + ("000" & sCsmplCnt & "00");
                else
                    sDCdatSD <= ("000" & sCsmplCnt & "00") + ("00" & sCsmplCnt & "000");
                end if;
                if ( sSDstd='1' ) then
                    sDCdat <= sDCdatSD;
                else
                    sDCdat <= sDCdatHD;
                end if;
                -- Embedded Data Count and Parity
                if ( sExtdDat='1' ) then
                    sDC_C  <= sDCext;
                    sDCp_C <= sDCext(7) xor sDCext(6) xor sDCext(5) xor sDCext(4) xor sDCext(3) xor sDCext(2) xor sDCext(1) xor sDCext(0);
                else
                    sDC_C  <= sDCdat;
                    sDCp_C <= sDCdat(7) xor sDCdat(6) xor sDCdat(5) xor sDCdat(4) xor sDCdat(3) xor sDCdat(2) xor sDCdat(1) xor sDCdat(0);
                end if;
            end if;
        end if;
    end process;
    sDCdatHD <= "00011000";


    -- Y Video Out and State Control
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oVidOut(19 downto 10) <= sVidIn(2)(19 downto 10);
                    sYstate  <= "000";
                else
                    case sYstate is
                        when "000" => -- ADF 000
                            oVidOut(19 downto 10) <= "0000000000";
                            sYstate  <= sYstate + 1;
                        when "001" => -- ADF 3FF
                            oVidOut(19 downto 10) <= "1111111111";
                            sYstate  <= sYstate + 1;
                        when "010" => -- ADF 3FF
                            oVidOut(19 downto 10) <= "1111111111";
                            sYstate  <= sYstate + 1;
                        when "011" => -- Data ID
                            oVidOut(19 downto 10) <= sDID_Y;
                            sYstate  <= sYstate + 1;
                        when "100" => -- Data Block Number
                            oVidOut(19 downto 10) <= "1000000000";
                            sYstate  <= sYstate + 1;
                        when "101" => -- Data Count
                            oVidOut(19 downto 10) <= not(sDCp_Y) & sDCp_Y & sDC_Y;
                            sYdatCnt <= sDC_Y;
                            sYstate  <= sYstate + 1;
                        when "110" => -- Add Data Packet Samples
                            oVidOut(19 downto 10) <= "1000000000";
                            sYdatCnt <= sYdatCnt - 1;
                            if ( sYdatCnt="00001" ) then
                                sYstate  <= sYstate + 1;
                            end if;
                        when others => -- Checksum
                            oVidOut(19 downto 10) <= "1000000000";
                            sYstate  <= sYstate + 1;
                    end case;
                end if;
            end if;
        end if;
    end process;


    -- SD 24-Bit Overflow Control
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
				s24BitDecEn(0) <= sDataCnt(0)(2) and iGrpExt(0) and ((iGrpChEn(0)(3) or iGrpChEn(0)(2)) and (iGrpChEn(0)(1) or iGrpChEn(0)(0))) and sSDstd;
				s24BitDecEn(1) <= sDataCnt(1)(2) and iGrpExt(1) and ((iGrpChEn(1)(3) or iGrpChEn(1)(2)) and (iGrpChEn(1)(1) or iGrpChEn(1)(0))) and sSDstd;
				s24BitDecEn(2) <= sDataCnt(2)(2) and iGrpExt(2) and ((iGrpChEn(2)(3) or iGrpChEn(2)(2)) and (iGrpChEn(2)(1) or iGrpChEn(2)(0))) and sSDstd;
				s24BitDecEn(3) <= sDataCnt(3)(2) and iGrpExt(3) and ((iGrpChEn(3)(3) or iGrpChEn(3)(2)) and (iGrpChEn(3)(1) or iGrpChEn(3)(0))) and sSDstd;
                s24BitNoDec1   <= iSAVcnt(12) or iSAVcnt(11) or iSAVcnt(10) or iSAVcnt(9) or iSAVcnt(8) or iSAVcnt(7);
				s24BitNoDec2   <= iSAVcnt(6) and (iSAVcnt(5) or iSAVcnt(4) or iSAVcnt(3));
                s24BitCntDec   <= not(s24BitNoDec1 or s24BitNoDec2);
                if ( iEAV='1' ) then
                    sSmplCntDec   <= "0000";
                    sSmplCntDecEn <= "1111";
                elsif ( sVidBypassC='0' ) then
                    if ( sCstate="000" and sSmplCntDecEn(conv_integer(sGrpC))= '1' ) then
                        sSmplCntDec(conv_integer(sGrpC))   <= s24BitCntDec and s24BitDecEn(conv_integer(sGrpC));
                        sSmplCntDecEn(conv_integer(sGrpC)) <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- C Video Out and State Control
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassC='1' ) then
                    oVidOut(9 downto 0) <= sVidIn(2)(9 downto 0);
                    sCstate  <= "000";
                else
                    case sCstate is
                        when "000" => -- ADF 000
                            oVidOut(9 downto 0) <= "0000000000";
                            sCstate  <= sCstate + 1;
                        when "001" => -- ADF 3FF
                            oVidOut(9 downto 0) <= "1111111111";
                            sCstate  <= sCstate + 1;
                        when "010" => -- ADF 3FF
                            oVidOut(9 downto 0) <= "1111111111";
                            sCstate  <= sCstate + 1;
                        when "011" => -- Data ID
                            oVidOut(9 downto 0) <= sDID_C;
                            sCstate  <= sCstate + 1;
                        when "100" => -- Data Block Number
                            oVidOut(9 downto 0) <= "1000000000";
                            sCstate  <= sCstate + 1;
                        when "101" => -- Data Count
                            oVidOut(9 downto 0) <= not(sDCp_C) & sDCp_C & sDC_C;
							sCdatCnt <= sDC_C;
                            sCstate  <= sCstate + 1;
						when "110" => -- Add Data Packet Samples
							oVidOut(9 downto 0) <= sDataOutC;
							sCdatCnt <= sCdatCnt - 1;
							if ( sCdatCnt="00001" ) then
								sCstate  <= sCstate + 1;
							end if;
						when others => -- Checksum
							oVidOut(9 downto 0) <= "1000000000";
							sCstate  <= sCstate + 1;
					end case;
                end if;
            end if;
        end if;
    end process;
	process(iVclk)
	begin
		if ( iVclk'event and iVclk='1' ) then
			if ( iVidInEn='1' and sVidBypassC='0' ) then
                if ( sCstate="100" ) then
                    if ( sExtdDat='1' ) then
                        sChNo  <= '0' & not(sAES1en) & '0';
                        sDatNo <= "00";
                    elsif ( sSDstd='1' ) then
                        sChNo  <= '0' & not(sAES1en) & '0';
                        sDatNo <= "10";
                    else
                        sChNo  <= "111";
                        sDatNo <= "01";
					end if;
                else
                    if ( sExtdDat='1' ) then
                        sChNo  <= '0' & ( sChNo(1) xor (sAES2en and sAES1en) ) & '0';
                    elsif ( sSDstd='1' ) then
                        if ( sDatNo="00" ) then
                            sDatNo <= "10";
                            if ( sAES1en='1' and sAES2en='1' ) then
                                sChNo  <= sChNo + 1;
                            else
                                sChNo  <= '0' & not(sAES1en) & not(sChNo(0));
                            end if;
                        else
                            sDatNo <= sDatNo - 1;
                        end if;
                    else
                        if ( sDatNo="00" ) then
                            sChNo  <= sChNo + 1;
                        end if;
                        sDatNo <= sDatNo - 1;
					end if;
                end if;
                if ( sSDstd='1' ) then
                    if ( sExtdDat='1' ) then
						sDataOutC <= not(sChNo(1)) & sChNo(1) & "00000000";
                    else
                        case sDatNo is
                            when  "10"  =>
                                sDataOutC <= "1000000" & sChNo(1 downto 0) & '0';
                            when others =>
                                sDataOutC <= "1000000000";
                        end case;
                    end if;
                else
                    if ( sChNo(2)='1' ) then
                        if ( sDatNo(0)='1' ) then
                            sDataOutC <= sCLKdata0;
                        else
                            sDataOutC <= sCLKdata1;
                        end if;
                    else
                        sDataOutC <= "1000000000";
                    end if;
                end if;
			end if;
		end if;
	end process;


    -- Embedded Group Appended Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                oEmbGrpYappnd <= not(sVidBypassY);
                oEmbGrpCappnd <= not(sVidBypassC);
            end if;
        end if;
    end process;


    -- Embedded Group Number and Overwrite Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oEmbGrpYout    <= sEmbGrpY(2);
                    oEmbGrpOvrYout <= sEmbGrpOvrY(2);
                else
                    if ( sYstate="011" ) then
                        case sGrpY is
                            when  "00"  =>
                                oEmbGrpYout <= "001" & "0001";
                            when  "01"  =>
                                oEmbGrpYout <= "001" & "0010";
                            when  "10"  =>
                                oEmbGrpYout <= "001" & "0100";
                            when others =>
                                oEmbGrpYout <= "001" & "1000";
                        end case;
                        oEmbGrpOvrYout <= '1';
                    end if;
                end if;

                if ( sVidBypassC='1' ) then
                    oEmbGrpCout    <= sEmbGrpC(2);
                    oEmbGrpOvrCout <= sEmbGrpOvrC(2);
                else
                    if ( sCstate="011" ) then
                        case sGrpC is
                            when  "00"  =>
                                oEmbGrpCout <= not(sExtdDat) & sExtdDat & '0' & "0001";
                            when  "01"  =>
                                oEmbGrpCout <= not(sExtdDat) & sExtdDat & '0' & "0010";
                            when  "10"  =>
                                oEmbGrpCout <= not(sExtdDat) & sExtdDat & '0' & "0100";
                            when others =>
                                oEmbGrpCout <= not(sExtdDat) & sExtdDat & '0' & "1000";
                        end case;
                        oEmbGrpOvrCout <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data Group Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oAflagYout <= sAflagY(2);
                else
                    case sYstate is
                        when "000" =>
                            oAflagYout <= '1';
                        when "001" =>
                            oAflagYout <= '1';
                        when "010" =>
                            oAflagYout <= '1';
                        when  others =>
                            oAflagYout <= '0';
                    end case;
                end if;

                if ( sVidBypassC='1' ) then
                    oAflagCout <= sAflagC(2);
                else
                    case sCstate is
                        when "000" =>
                            oAflagCout <= '1';
                        when "001" =>
                            oAflagCout <= '1';
                        when "010" =>
                            oAflagCout <= '1';
                        when  others =>
                            oAflagCout <= '0';
                    end case;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data ID Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oADidYout <= sADidY(2);
                else
                    if ( sYstate="011" ) then
                        oADidYout <= '1';
                    else
                        oADidYout <= '0';
                    end if;
                end if;

                if ( sVidBypassC='1' ) then
                    oADidCout <= sADidC(2);
                else
                    if ( sCstate="011" ) then
                        oADidCout <= '1';
                    else
                        oADidCout <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data Block Number Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oADBNYout <= sADBNY(2);
                else
                    if ( sYstate="100" ) then
                        oADBNYout <= '1';
                    else
                        oADBNYout <= '0';
                    end if;
                end if;

                if ( sVidBypassC='1' ) then
                    oADBNCout <= sADBNC(2);
                else
                    if ( sCstate="100" ) then
                        oADBNCout <= '1';
                    else
                        oADBNCout <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data Count Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oADCntYout <= sADCntY(2);
                else
                    if ( sYstate="101" ) then
                        oADCntYout <= '1';
                    else
                        oADCntYout <= '0';
                    end if;
                end if;

                if ( sVidBypassC='1' ) then
                    oADCntCout <= sADCntC(2);
                else
                    if ( sCstate="101" ) then
                        oADCntCout <= '1';
                    else
                        oADCntCout <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oADataYout <= sADataY(2);
                else
                    if ( sYstate="110" ) then
                        oADataYout <= '1';
                    else
                        oADataYout <= '0';
                    end if;

                end if;

                if ( sVidBypassC='1' ) then
                    oADataCout <= sADataC(2);
                else
                    if ( sCstate="110" ) then
                        oADataCout <= '1';
                    else
                        oADataCout <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Ancillary Data Checksum Flag
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sVidBypassY='1' ) then
                    oAChksmYout <= sAChksmY(2);
                else
                    if ( sYstate="111" ) then
                        oAChksmYout <= '1';
                    else
                        oAChksmYout <= '0';
                    end if;
                end if;

                if ( sVidBypassC='1' ) then
                    oAChksmCout <= sAChksmC(2);
                else
                    if ( sCstate="111" ) then
                        oAChksmCout <= '1';
                    else
                        oAChksmCout <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;


    -- Debug Signals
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



