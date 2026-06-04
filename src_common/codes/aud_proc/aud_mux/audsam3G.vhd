

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3GLocalPkg.all;


entity audsam3G is 
    generic (
        VENDOR : string := "ANY"
    );
    port (
        iAudClk             : in  std_logic;                        -- audio clock
        iAudCh              : in  std_logic_vector(3 downto 0);     -- Audio Channel 
        iAudValid           : in  std_logic;                        -- audio fifo write enable
        iAudData            : in  std_logic_vector(23 downto 0);    -- audio sample
        iCbit               : in  std_logic;                        -- audio c bit
        iUbit               : in  std_logic;                        -- audio u bit
        iVbit               : in  std_logic;                        -- audio v bit
        iZbit               : in  std_logic;                        -- audio z bit

        iVclk               : in  std_logic;                        -- video clock
        iVidInEn            : in  std_logic;                        -- video input enable
        iVidIn              : in  std_logic_vector(19 downto 0);    -- video input
        oVidOut             : out std_logic_vector(19 downto 0);    -- data sample
        iGrpChEn            : in  D4x4array;                        -- AES channel enable in group
        iAESdlyEn           : in  std_logic;                        -- AES Control Packet Delay Enable
        iAES0dly            : in  std_logic_vector(25 downto 0);    -- AES0 Delay
        iAES1dly            : in  std_logic_vector(25 downto 0);    -- AES1 Delay
        iStd                : in  std_logic_vector(7 downto 0);     -- video standard
        iDarsFrmRst         : in  std_logic;                        -- DARS Frame Reset
        iDarsFrm            : in  std_logic_vector(3 downto 0);     -- DARS Frame Number
        iFrmRst             : in  std_logic;                        -- Video Frame Reset
        iEAVerr             : in  std_logic;

        iEAV                : in  std_logic;
        iEAVcnt             : in  std_logic_vector(12 downto 0);
        iSAV                : in  std_logic;
        iADSpace            : in  std_logic;
        iEDH                : in  std_logic;
        iLN_CRC             : in  std_logic;

        iEmbGrpY            : in  std_logic_vector(6 downto 0);       -- (6)=data pkt; (5)=extnd pkt; (4)=ctrl pkt; (3)=grp4 ; (2)=grp3 ; (1)=grp2 ; (0)=grp1 for Y channel
        iEmbGrpOvrY         : in  std_logic;                          -- overwrite embedded group flag for Y channel
        iEmbGrpYappnd       : in  std_logic;
        iAflagY             : in  std_logic;
        iADidY              : in  std_logic;
        iADBNY              : in  std_logic;
        iADCntY             : in  std_logic;
        iADataY             : in  std_logic;
        iAChksmY            : in  std_logic;
        iEmbGrpC            : in  std_logic_vector(6 downto 0);
        iEmbGrpOvrC         : in  std_logic;
        iEmbGrpCappnd       : in  std_logic;
        iAflagC             : in  std_logic;
        iADidC              : in  std_logic;
        iADBNC              : in  std_logic;
        iADCntC             : in  std_logic;
        iADataC             : in  std_logic;
        iAChksmC            : in  std_logic;
        oEmbGrpYout         : out std_logic_vector(6 downto 0);
        oEmbGrpOvrYout      : out std_logic;
        oAflagYout          : out std_logic;
        oADidYout           : out std_logic;
        oADBNYout           : out std_logic;
        oADCntYout          : out std_logic;
        oADataYout          : out std_logic;
        oAChksmYout         : out std_logic;
        oEmbGrpCout         : out std_logic_vector(6 downto 0);
        oEmbGrpOvrCout      : out std_logic;
        oAflagCout          : out std_logic;
        oADidCout           : out std_logic;
        oADBNCout           : out std_logic;
        oADCntCout          : out std_logic;
        oADataCout          : out std_logic;
        oAChksmCout         : out std_logic;
        oWrBuffErr          : out std_logic;                        -- Write Buffer Error
        oRdBuffErr          : out std_logic_vector(7 downto 0);     -- Read Buffer Error
        oDbg                : out std_logic_vector(9 downto 0)
    );
end audsam3G;



architecture RTL of audsam3G is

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

    --    Audio Embedder Memory Component
    component audfifoX4
    generic (
        VENDOR : string := "ANY"
    );
    port (
        iClkIn        : in  std_logic;
        iClkOut       : in  std_logic;
        iAddrIn       : in  std_logic_vector (10 downto 0);
        iAddrOut      : in  std_logic_vector (10 downto 0);
        iDataIn       : in  std_logic_vector (39 downto 0);
        oDataOut      : out std_logic_vector (39 downto 0);
        iWrEn         : in  std_logic;
        iRdEn         : in  std_logic
    );
    end component;

    signal sLogic0        : std_logic;
    signal sLogic1        : std_logic;
    signal sSDstd         : std_logic;
    signal sAudValid      : std_logic;
    signal sAudValid1d    : std_logic;
    signal sAudCh         : std_logic_vector (3 downto 0);
    signal sAudCh1d       : std_logic_vector (3 downto 0);
    signal sAudData       : std_logic_vector(23 downto 0);
    signal sCbit          : std_logic;
    signal sUbit          : std_logic;
    signal sVbit          : std_logic;
    signal sZbit          : std_logic;
    signal sAudWrd0       : std_logic_vector (9 downto 0);
    signal sAudWrd1       : std_logic_vector (9 downto 0);
    signal sAudWrd2       : std_logic_vector (9 downto 0);
    signal sAudWrd3       : std_logic_vector (9 downto 0);
    signal sAuxWrd        : D8x4array;
    signal sHDzBit        : std_logic;
    signal sHD_Pbit0      : std_logic;
    signal sHD_Pbit1      : std_logic;
    signal sHD_Pbit2      : std_logic;
    signal sHD_Pbit3      : std_logic;
    signal sAudPbit       : std_logic_vector (4 downto 0);
    signal sHD_PbitIn     : std_logic;
    signal sSD_PbitIn     : std_logic;
    signal sWRen          : std_logic;
    signal sWRptrInc      : std_logic;
    signal sDataInA       : std_logic_vector (39 downto 0);
    signal sAddrInA       : std_logic_vector (10 downto 0);
    signal sWRptrValid    : std_logic;
    signal sWRptrValWait  : std_logic;
    signal sWRptr         : std_logic_vector (6 downto 0);
    signal sWRptrVclk     : std_logic_vector (6 downto 0);
    signal sNullData      : std_logic_vector (39 downto 0);
    signal sAddrInB       : std_logic_vector (10 downto 0);
    signal sDataOutB      : std_logic_vector (39 downto 0);
    signal sDataOut       : std_logic_vector (9 downto 0);
    signal sDataRdEn      : std_logic;
    signal sAESdly        : D6x10array;

    signal sVidIn         : D6x20array;
    signal sEmbGrpY       : D7x7array;
    signal sEmbGrpOvrY    : std_logic_vector (6 downto 0);
    signal sAflagY        : std_logic_vector (6 downto 0);
    signal sADidY         : std_logic_vector (6 downto 0);
    signal sADCntY        : std_logic_vector (6 downto 0);
    signal sADBNY         : std_logic_vector (6 downto 0);
    signal sADataY        : std_logic_vector (6 downto 0);
    signal sAChksmY       : std_logic_vector (6 downto 0);
    signal sEmbGrpC       : D7x7array;
    signal sEmbGrpOvrC    : std_logic_vector (6 downto 0);
    signal sAflagC        : std_logic_vector (6 downto 0);
    signal sADidC         : std_logic_vector (6 downto 0);
    signal sADCntC        : std_logic_vector (6 downto 0);
    signal sADBNC         : std_logic_vector (6 downto 0);
    signal sADataC        : std_logic_vector (6 downto 0);
    signal sAChksmC       : std_logic_vector (6 downto 0);
	signal sGrpChEnY      : std_logic_vector(3 downto 0);
	signal sGrpChEnC      : std_logic_vector(3 downto 0);
    signal sAFsel         : std_logic;
    signal sRateSel       : std_logic;
    signal sActvSel       : std_logic;
    signal sDlyDataSel    : std_logic;
    signal sDlySel        : std_logic_vector (5 downto 0);
    signal sHDclk1d       : std_logic;
    signal sHDclk2d       : std_logic;
    signal sHDclk3d       : std_logic;
    signal sHDdatCnt      : std_logic_vector (4 downto 0);
    signal sADataCin      : std_logic;
    signal sADataCin1d    : std_logic;
    signal sADataCin2d    : std_logic;
    signal sADataCin3d    : std_logic;
    signal sDataNo        : std_logic_vector (1 downto 0);
    signal sDataNo1d      : std_logic_vector (1 downto 0);
    signal sDataNo2d      : std_logic_vector (1 downto 0);
    signal sChNo          : std_logic_vector (1 downto 0);
    signal sChNo1d        : std_logic_vector (1 downto 0);
    signal sChNo2d        : std_logic_vector (1 downto 0);
    signal sDataMux       : std_logic;
    signal sDataNoRst     : std_logic;
    signal sDataNoRst1d   : std_logic;
    signal sAFno          : std_logic_vector (9 downto 0);
    signal sRate          : std_logic_vector (9 downto 0);
    signal sActv          : std_logic_vector (9 downto 0);
    signal sDBNC          : D4x8array;
    signal sDBNCinc       : std_logic_vector (3 downto 0);
    signal sDBNCrst       : std_logic_vector (3 downto 0);
    signal sDBNCparA      : std_logic_vector (3 downto 0);
    signal sDBNCparB      : std_logic_vector (3 downto 0);
    signal sDBNCpar       : std_logic_vector (3 downto 0);
    signal sDBNCwrd       : std_logic_vector (9 downto 0);
    signal sDBNYwrd       : std_logic_vector (9 downto 0);

    signal sDarsPtrRst    : std_logic;
    signal sRDptrRst      : std_logic;
    signal sPtrOffset     : std_logic_vector (6 downto 0);
    signal sRDptrInit     : std_logic_vector (6 downto 0);
    signal sRDptrInc      : std_logic_vector (15 downto 0);
    signal sRDptrIncEn    : std_logic_vector (15 downto 0);
    signal sRDptrIncAuxEn : std_logic_vector (7 downto 0);
    signal sRDptrIncAux   : std_logic_vector (7 downto 0);
    signal sRDptr         : D16x7array;
    signal sRDptrIn       : std_logic_vector (6 downto 0);
    signal sRDptrAux      : D8x7array;
    signal sRDptrSel      : std_logic_vector (3 downto 0);
    signal sECCen         : std_logic;
    signal sECCcntEn      : std_logic;
    signal sECCenCnt      : std_logic_vector (4 downto 0);
    signal sECC0          : std_logic_vector (7 downto 0);
    signal sECC1          : std_logic_vector (7 downto 0);
    signal sECC2          : std_logic_vector (7 downto 0);
    signal sECC3          : std_logic_vector (7 downto 0);
    signal sECC4          : std_logic_vector (7 downto 0);
    signal sECC5          : std_logic_vector (7 downto 0);
    signal sECC0pA        : std_logic;
    signal sECC0pB        : std_logic;
    signal sHDdataECC     : std_logic_vector (8 downto 0);
    signal sECCval        : std_logic;
    signal sDataWrdY      : std_logic_vector (9 downto 0);
    signal sDataWrdC      : std_logic_vector (9 downto 0);
    signal sChkSumEnY     : std_logic;
    signal sChkSumEnC     : std_logic;
    signal sChkSumY       : std_logic_vector (8 downto 0);
    signal sChkSumC       : std_logic_vector (8 downto 0);
    signal sVidOut        : std_logic_vector (19 downto 0);
    signal sRDptrErr      : D16x7array;
    signal sRdBuffErr     : std_logic_vector (15 downto 0);
    signal sWrBuffErr     : std_logic;

    attribute TIG                : string;
    attribute TIG of sSDstd      : signal is "true";


begin

    ------------------------------------------------------
    -- Constants
    ------------------------------------------------------
    sLogic0    <= '0';
    sLogic1    <= '1';


    ------------------------------------------------------
    -- SD Standard Detection
    ------------------------------------------------------
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            sSDstd <= not(iStd(6)) and not(iStd(5)) and iStd(4) and not(iStd(3)) and not(iStd(2)) and not(iStd(1));
        end if;
    end process;


    ------------------------------------------------------
    -- Input Audio Latch
    ------------------------------------------------------
    process (iAudClk)
    begin
        if ( iAudClk'event and iAudClk='1' ) then
            sAudValid <= iAudValid;
            if ( iAudValid='1' ) then
                sAudCh      <= iAudCh;
                sAudData    <= iAudData;
                sCbit       <= iCbit;
                sUbit       <= iUbit;
                sVbit       <= iVbit;
                sZbit       <= iZbit;
                sAudPbit(0) <= iCbit xor iUbit xor iVbit xor iAudData(23) xor iAudData(22) xor iAudData(21) xor iAudData(20);
                sAudPbit(1) <= iAudData(19) xor iAudData(18) xor iAudData(17) xor iAudData(16) xor iAudData(15) xor iAudData(14) xor iAudData(13) xor iAudData(12);
                sAudPbit(2) <= iAudData(11) xor iAudData(10) xor iAudData(9) xor iAudData(8) xor iAudData(7) xor iAudData(6) xor iAudData(5) xor iAudData(4);
                sAudPbit(3) <= iAudCh(0) xor iAudCh(3) xor iZbit;
                sAudPbit(4) <= iAudData(3) xor iAudData(2) xor iAudData(1) xor iAudData(0);
            end if;
        end if;
    end process;

    sSD_PbitIn <= sAudPbit(3) xor sAudPbit(2) xor sAudPbit(1) xor sAudPbit(0);
    sHD_PbitIn <= sAudPbit(4) xor sAudPbit(2) xor sAudPbit(1) xor sAudPbit(0);

    sHDzBit    <= sZbit and not(sAudCh(3));

    sHD_Pbit0  <= sAudPbit(4) xor sHDzBit;
    sHD_Pbit1  <= sAudPbit(2);
    sHD_Pbit2  <= sAudPbit(1);
    sHD_Pbit3  <= sAudPbit(0) xor sHD_PbitIn;

    process (iAudClk)
    begin
        if ( iAudClk'event and iAudClk='1' ) then
            sAudValid1d <= sAudValid;
            sAudCh1d    <= sAudCh;
            if ( sSDstd='1' ) then
                sAudWrd0 <= not(sAudData(9)) & sAudData(9 downto 4) & sAudCh(0) & sAudCh(3) & sZbit;
                sAudWrd1 <= not(sAudData(18)) & sAudData(18 downto 10);
                sAudWrd2 <= not(sSD_PbitIn) & sSD_PbitIn & sCbit & sUbit & sVbit & sAudData(23 downto 19);
                sAuxWrd(conv_integer(sAudCh(2 downto 0))) <= sAudData(3 downto 0);
                sAudWrd3 <= not(sAudCh(0)) & sAudCh(0) & sAudData(3 downto 0) & sAuxWrd(conv_integer(sAudCh(2 downto 0)));
            else
                sAudWrd0 <= not(sHD_Pbit0) & sHD_Pbit0 & sAudData(3 downto 0) & sHDzBit & "000";
                sAudWrd1 <= not(sHD_Pbit1) & sHD_Pbit1 & sAudData(11 downto 4);
                sAudWrd2 <= not(sHD_Pbit2) & sHD_Pbit2 & sAudData(19 downto 12);
                sAudWrd3 <= not(sHD_Pbit3) & sHD_Pbit3 & sHD_PbitIn & sCbit & sUbit & sVbit & sAudData(23 downto 20);
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Input Audio Write To Memory
    ------------------------------------------------------
    sWRptrInc <= sAudCh1d(3) and not(sAudCh(3)) and sAudValid;
    sWRen     <= sAudValid1d;
    sAddrInA  <= sAudCh1d(2) & sAudCh1d(1) & sWRptr & sAudCh1d(0) & sAudCh1d(3);
    sDataInA  <= sAudWrd3 & sAudWrd2 & sAudWrd1 & sAudWrd0;


    ------------------------------------------------------
    -- Input Audio Write Pointer Control
    ------------------------------------------------------
    process(iAudClk)
    begin
        if ( iAudClk'event and iAudClk='1' ) then
            if ( sWRptrInc='1' ) then
                sWRptr <= sWRptr - 1;
            end if;
        end if;
    end process;

    -- Transfer Write Pointer To Video Clock
    process(iAudClk)
    begin
        if ( iAudClk'event and iAudClk='0' ) then
            sWRptrValid <= not(sWRptrInc);
        end if;
    end process;
    process(iVclk,sWRptrValid)
    begin
        if ( sWRptrValid='0' ) then
            sWRptrValWait <= '1';
        elsif ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sWRptrValWait <= '0';
                if ( sWRptrValWait='0' ) then
                    sWRptrVclk <= sWRptr;
                end if;
            end if;
        end if;
    end process;
    
    
    ------------------------------------------------------
    --    Audio Data Memory Component
    ------------------------------------------------------
    sNullData <= (others=>'0');

    AUDMEM: audfifoX4
    generic map (
        VENDOR => VENDOR
    )
    port map (
        iClkIn       => iAudClk,
        iClkOut      => iVclk,
        iAddrIn      => sAddrInA,
        iAddrOut     => sAddrInB,
        iDataIn      => sDataInA,
        oDataOut     => sDataOutB,
        iWrEn        => sWRen,
        iRdEn        => sDataRdEn
    );


    ------------------------------------------------------
    -- Input To Output Delay Latches
    ------------------------------------------------------
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                -- Y and C Video
                sVidIn(0)    <= iVidIn;
                sVidIn(1)    <= sVidIn(0);
                -- Y Data
                sEmbGrpY(0)  <= iEmbGrpY;
                sEmbGrpY(1)  <= sEmbGrpY(0);
                sEmbGrpY(2)  <= sEmbGrpY(1);
                sEmbGrpY(3)  <= sEmbGrpY(2);
                sEmbGrpY(4)  <= sEmbGrpY(3);
                sEmbGrpY(5)  <= sEmbGrpY(4);
                sEmbGrpY(6)  <= sEmbGrpY(5);
                sEmbGrpOvrY  <= sEmbGrpOvrY(5 downto 0) & (iEmbGrpOvrY and iADSpace and not(iEDH) and not(iLN_CRC));
                sAflagY      <= sAflagY(5 downto 0) & iAflagY;
                sADidY       <= sADidY(5 downto 0) & iADidY;
                sADBNY       <= sADBNY(5 downto 0) & iADBNY;
                sADCntY      <= sADCntY(5 downto 0) & iADCntY;
                sADataY      <= sADataY(5 downto 0) & iADataY;
                sAChksmY     <= sAChksmY(5 downto 0) & iAChksmY;
                -- C Data
                sEmbGrpC(0)  <= iEmbGrpC;
                sEmbGrpC(1)  <= sEmbGrpC(0);
                sEmbGrpC(2)  <= sEmbGrpC(1);
                sEmbGrpC(3)  <= sEmbGrpC(2);
                sEmbGrpC(4)  <= sEmbGrpC(3);
                sEmbGrpC(5)  <= sEmbGrpC(4);
                sEmbGrpC(6)  <= sEmbGrpC(5);
                sEmbGrpOvrC  <= sEmbGrpOvrC(5 downto 0) & (iEmbGrpOvrC and iADSpace and not(iEDH) and not(iLN_CRC));
                sAflagC      <= sAflagC(5 downto 0) & iAflagC;
                sADidC       <= sADidC(5 downto 0) & iADidC;
                sADBNC       <= sADBNC(5 downto 0) & iADBNC;
                sADCntC      <= sADCntC(5 downto 0) & iADCntC;
                sADataC      <= sADataC(5 downto 0) & iADataC;
                sAChksmC     <= sAChksmC(5 downto 0) & iAChksmC;
                -- Timing Control
                sHDclk1d     <= iADCntC and not(sSDstd);
                sHDclk2d     <= sHDclk1d;
                sHDclk3d     <= sHDclk2d;
            end if;
        end if;
    end process;
    -- Y Data
    oEmbGrpYout    <= sEmbGrpY(6);
    oEmbGrpOvrYout <= sEmbGrpOvrY(6);
    oAflagYout     <= sAflagY(6);
    oADidYout      <= sADidY(6);
    oADBNYout      <= sADBNY(6);
    oADCntYout     <= sADCntY(6);
    oADataYout     <= sADataY(6);
    oAChksmYout    <= sAChksmY(6);
    -- C Data
    oEmbGrpCout    <= sEmbGrpC(6);
    oEmbGrpOvrCout <= sEmbGrpOvrC(6);
    oAflagCout     <= sAflagC(6);
    oADidCout      <= sADidC(6);
    oADBNCout      <= sADBNC(6);
    oADCntCout     <= sADCntC(6);
    oADataCout     <= sADataC(6);
    oAChksmCout    <= sAChksmC(6);


    ------------------------------------------------------
    -- Data Packet DBN Number Generation
    ------------------------------------------------------
    -- Data and Extended Data Packets
    DBNC: for i in 0 to 3 generate
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sDBNCinc(i)='1' ) then
                    if ( sDBNCrst(i)='1' ) then
                        sDBNC(i) <= "00000001";
                    else
                        sDBNC(i) <= sDBNC(i) + 1;
                    end if;
                end if;
                sDBNCparA(i) <= sDBNC(i)(3) xor sDBNC(i)(2) xor sDBNC(i)(1) xor sDBNC(i)(0);
                sDBNCparB(i) <= sDBNC(i)(7) xor sDBNC(i)(6) xor sDBNC(i)(5) xor sDBNC(i)(4);
            end if;
        end if;
    end process;
    sDBNCrst(i) <= '1' when sDBNC(i)="11111111"  else '0';
    sDBNCinc(i) <= iEmbGrpC(6) and iEmbGrpC(i) and iEmbGrpOvrC and iADidC;
    sDBNCpar(i) <= sDBNCparA(i) xor sDBNCparB(i);
    end generate;

    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEmbGrpC(0)='1' ) then
                    sDBNCwrd <= not(sDBNCpar(0)) & sDBNCpar(0) & sDBNC(0);
                elsif ( iEmbGrpC(1)='1' ) then
                    sDBNCwrd <= not(sDBNCpar(1)) & sDBNCpar(1) & sDBNC(1);
                elsif ( iEmbGrpC(2)='1' ) then
                    sDBNCwrd <= not(sDBNCpar(2)) & sDBNCpar(2) & sDBNC(2);
                elsif ( iEmbGrpC(3)='1' ) then
                    sDBNCwrd <= not(sDBNCpar(3)) & sDBNCpar(3) & sDBNC(3);
                else
                    sDBNCwrd <= '1' & '0' & "00000000";
                end if;
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Packet Data Overwrite
    ------------------------------------------------------
    -- HD/SD Embedded Audio Data, wrt VidIn
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sHDclk3d='1' or sSDstd='1' ) then
                    sHDdatCnt <= "00000";
                elsif ( sHDdatCnt(4)='0' ) then
                    sHDdatCnt <= sHDdatCnt + 1;
                end if;
                sADataCin1d <= sADataCin;
                sADataCin2d <= sADataCin1d;
                sADataCin3d <= sADataCin2d;
            end if;
        end if;
    end process;
    sADataCin <= sADataC(0) and not(sHDdatCnt(4));

    -- Data Number In Audio Data Group
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sADCntC(0)='1' ) then
                    if ( iEmbGrpC(6)='1' ) then
                        sDataNo <= "00";
                        sDataNoRst <= '0';
                    elsif ( iEmbGrpC(5)='1' ) then
                        sDataNo <= "11";
                        sDataNoRst <= '1';
                    else
                        sDataNo <= "00";
                        sDataNoRst <= '0';
                    end if;
                elsif ( sADataCin='1' and iAChksmC='0' ) then
                    if ( iEmbGrpC(6)='1' ) then
                        if ( sDataNoRst='1' or iAChksmC='1' ) then
                            sDataNo <= "00";
                            sDataNoRst <= '0';
                        else
                            sDataNo <= sDataNo + 1;
                            if ( sSDstd='1' ) then
                                sDataNoRst <= not(sDataNo(1)) and sDataNo(0);
                            else
                                sDataNoRst <= sDataNo(1) and not(sDataNo(0));
                            end if;
                        end if;
                    end if;
                else
                    sDataNo <= "00";
                    sDataNoRst <= '0';
                end if;
                sDataNoRst1d <= sDataNoRst;
                sDataNo1d <= sDataNo;
                sDataNo2d <= sDataNo1d;
            end if;
        end if;
    end process;

    -- Group Channel Number
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iADataC='1' ) then
                    if ( iEmbGrpC(6)='1' ) then
                        if ( sSDstd='1' ) then
                            if ( sDataNoRst='1' or sADCntC(0)='1' ) then
                                sChNo <= iVidIn(2 downto 1);
                            end if;
                        else
                            if ( sADCntC(2)='1' ) then
                                   sChNo <= "00";
                            elsif ( sDataNoRst='1' ) then
                                   sChNo <= sChNo + 1;
                            end if;
                        end if;
                    elsif ( iEmbGrpC(5)='1' ) then
                        sChNo <= iVidIn(8) & '1';
                    else
                        sChNo <= "00";
                    end if;
                else
                    sChNo <= "00";
                end if;
                sChNo1d <= sChNo;
                sChNo2d <= sChNo1d;
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Output Audio Read From Memory
    ------------------------------------------------------
    -- Read Pointer Increment Control
    RDPTRINC: for i in 0 to 3 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidInEn='1' ) then
                    sRdPtrIncEn(4*i)      <= iEmbGrpC(6) and iEmbGrpC(i) and not(sChNo(1)) and not(sChNo(0));
                    sRdPtrIncEn(4*i+1)    <= iEmbGrpC(6) and iEmbGrpC(i) and not(sChNo(1)) and     sChNo(0);
                    sRdPtrIncEn(4*i+2)    <= iEmbGrpC(6) and iEmbGrpC(i) and     sChNo(1)  and not(sChNo(0));
                    sRdPtrIncEn(4*i+3)    <= iEmbGrpC(6) and iEmbGrpC(i) and     sChNo(1)  and     sChNo(0);
                    sRDptrIncAuxEn(2*i)   <= iEmbGrpC(5) and iEmbGrpC(i) and iADataC and not(iVidIn(8));
                    sRDptrIncAuxEn(2*i+1) <= iEmbGrpC(5) and iEmbGrpC(i) and iADataC and     iVidIn(8);
                end if;
            end if;
        end process;
        sRdPtrInc(4*i)      <= sDataNoRst and sRdPtrIncEn(4*i);
        sRdPtrInc(4*i+1)    <= sDataNoRst and sRdPtrIncEn(4*i+1);
        sRdPtrInc(4*i+2)    <= sDataNoRst and sRdPtrIncEn(4*i+2);
        sRdPtrInc(4*i+3)    <= sDataNoRst and sRdPtrIncEn(4*i+3);
        sRDptrIncAux(2*i)   <= sDataNoRst and sRDptrIncAuxEn(2*i); --  and not(sChNo(1));
        sRDptrIncAux(2*i+1) <= sDataNoRst and sRDptrIncAuxEn(2*i+1); --and     sChNo(1);
    end generate;

    -- Read Pointer Initiallization
    sPtrOffset <= "0011011";
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iDarsFrmRst='1' ) then
                    sRDptrInit <= sWRptrVclk + sPtrOffset;
                end if;
            end if;
        end if;
    end process;
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iDarsFrmRst='1' ) then
                    sDarsPtrRst <= '1';
                elsif ( iSAV='1' ) then
                    sDarsPtrRst <= '0';
                end if;
                sRDptrRst <= iSAV and sDarsPtrRst and not(iEAVerr);
            end if;
        end if;
    end process;

    -- Read Pointer Control - Main Packet
    RDPTR: for i in 0 to 15 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidInEn='1' ) then
                    if ( sRDptrRst='1' ) then
                        sRDptr(i) <= sRDptrInit;
                    elsif ( sRDptrInc(i)='1' ) then
                        sRDptr(i) <= sRDptr(i) - 1;
                    end if;
                end if;
            end if;
        end process;
    end generate;

    -- Read Pointer Control - Auxilary Packet
    RDPTRAUX: for i in 0 to 7 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidInEn='1' ) then
                    if ( sRDptrRst='1' ) then
                        sRDptrAux(i) <= sRDptrInit;
                    elsif ( sRDptrIncAux(i)='1' ) then
                        sRDptrAux(i) <= sRDptrAux(i) - 1;
                    end if;
                end if;
            end if;
        end process;
    end generate;

    -- Read Address
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sRDptrSel(3) <= iEmbGrpC(3) or iEmbGrpC(2);
                sRDptrSel(2) <= iEmbGrpC(3) or iEmbGrpC(1);
            end if;
        end if;
    end process;
    sRDptrSel(1 downto 0) <= sChNo;
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iEmbGrpC(5)='1' ) then
                    sRDptrIn <= sRDptrAux(conv_integer(sRDptrSel(3 downto 1)));
                else
                    sRDptrIn <= sRDptr(conv_integer(sRDptrSel));
                end if;
                sAddrInB(10 downto 9) <= sRDptrSel(3 downto 2);
            end if;
        end if;
    end process;
    sAddrInB(8 downto 2)  <= sRDptrIn;
    sAddrInB(1 downto 0)  <= sChNo1d;

    -- Read Enable
    sDataRdEn <= iVidInEn;


    ------------------------------------------------------
    -- Active AES Channels Enabled Within Group
    ------------------------------------------------------
	process(iVclk)
	begin
		if ( iVclk'event and iVclk='1' ) then
			if ( iVidInEn='1' ) then
				if ( iEmbGrpY(0)='1' ) then
					sGrpChEnY <= iGrpChEn(0);
				elsif ( iEmbGrpY(1)='1' ) then
					sGrpChEnY <= iGrpChEn(1);
				elsif ( iEmbGrpY(2)='1' ) then
					sGrpChEnY <= iGrpChEn(2);
				elsif ( iEmbGrpY(3)='1' ) then
					sGrpChEnY <= iGrpChEn(3);
				end if;

				if ( iEmbGrpC(0)='1' ) then
					sGrpChEnC <= iGrpChEn(0);
				elsif ( iEmbGrpC(1)='1' ) then
					sGrpChEnC <= iGrpChEn(1);
				elsif ( iEmbGrpC(2)='1' ) then
					sGrpChEnC <= iGrpChEn(2);
				elsif ( iEmbGrpC(3)='1' ) then
					sGrpChEnC <= iGrpChEn(3);
				end if;
			end if;
		end if;
	end process;


    ------------------------------------------------------
    -- Add Packet DBN Data If Required
    ------------------------------------------------------
    -- Y Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sADBNY(1)='1' and sEmbGrpOvrY(1)='1' ) then
                    sVidIn(2)(19 downto 10) <= sDBNYwrd;
                else
                    sVidIn(2)(19 downto 10) <= sVidIn(1)(19 downto 10);
                end if;
            end if;
        end if;
    end process;

    -- C Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sADBNC(1)='1' and sEmbGrpOvrC(1)='1' ) then
                    sVidIn(2)(9 downto 0) <= sDBNCwrd;
                else
                    sVidIn(2)(9 downto 0) <= sVidIn(1)(9 downto 0);
                end if;
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Add Packet Data If Required
    ------------------------------------------------------
    -- Y Data
	sDBNYwrd <= "1000000000";
    sAFno    <= "100000" & iDarsFrm;
    sRate    <= "1000000000";
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sVidIn(3)(19 downto 10) <= sVidIn(2)(19 downto 10);
                sActv                   <= "100000" & (sGrpChEnY or sVidIn(2)(13 downto 10));
                if ( sActvSel='1' ) then
                    sAESdly(0) <= not(iAES0dly(7))  & iAES0dly(7 downto 0) & iAESdlyEn;
                    sAESdly(1) <= not(iAES0dly(16)) & iAES0dly(16 downto 8);
                    sAESdly(2) <= not(iAES0dly(25)) & iAES0dly(25 downto 17);
                    sAESdly(3) <= not(iAES1dly(7))  & iAES1dly(7 downto 0) & iAESdlyEn;
                    sAESdly(4) <= not(iAES1dly(16)) & iAES1dly(16 downto 8);
                    sAESdly(5) <= not(iAES1dly(25)) & iAES1dly(25 downto 17);
                else
                    sAESdly(0) <= sAESdly(1);
                    sAESdly(1) <= sAESdly(2);
                    sAESdly(2) <= sAESdly(3);
                    sAESdly(3) <= sAESdly(4);
                    sAESdly(4) <= sAESdly(5);
                    sAESdly(5) <= (others=>'0');
                end if;
            end if;
        end if;
    end process;

    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sAFsel   <= sADCntY(3);
                sRateSel <= sAFsel;
                sActvSel <= sRateSel;
                sDlySel  <= sDlySel(4 downto 0) & sActvSel;
				if ( sAFsel='1' and sEmbGrpOvrY(3)='1' and iEmbGrpYappnd='1' ) then
					sVidIn(4)(19 downto 10) <= sAFno;
				elsif ( sRateSel='1' and sEmbGrpOvrY(3)='1' and iEmbGrpYappnd='1' ) then
					sVidIn(4)(19 downto 10) <= sRate;
				elsif ( sActvSel='1' and sEmbGrpOvrY(3)='1' ) then
					sVidIn(4)(19 downto 10) <= sActv;
				elsif ( sDlyDataSel='1' and sEmbGrpOvrY(3)='1' and iEmbGrpYappnd='1' ) then
					sVidIn(4)(19 downto 10) <= sAESdly(0);
                else
                    sVidIn(4)(19 downto 10) <= sVidIn(3)(19 downto 10);
                end if;
            end if;
        end if;
    end process;
    sDlyDataSel <= sDlySel(5) or sDlySel(4) or sDlySel(3) or sDlySel(2) or sDlySel(1) or sDlySel(0);

    
    -- C Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sVidIn(3)(9 downto 0) <= sVidIn(2)(9 downto 0);
                case sDataNo2d is
                    when  "00"  =>
                        sDataOut <= sDataOutB(9 downto 0);
                    when  "01"  =>
                        sDataOut <= sDataOutB(19 downto 10);
                    when  "10"  =>
                        sDataOut <= sDataOutB(29 downto 20);
                    when others =>
                        sDataOut <= sDataOutB(39 downto 30);
                end case;
            end if;
        end if;
    end process;
	process(iVclk)
	begin
		if ( iVclk'event and iVclk='1' ) then
			if ( iVidInEn='1' ) then
				if ( sADataCin3d='1' and sEmbGrpOvrC(3)='1' ) then
					if ( sDataMux='1' ) then
						sVidIn(4)(9 downto 0) <= sDataOut;
					else
						sVidIn(4)(9 downto 0) <= sVidIn(3)(9 downto 0);
					end if;
				else
					sVidIn(4)(9 downto 0) <= sVidIn(3)(9 downto 0);
				end if;
			end if;
		end if;
	end process;
	process(iVclk)
	begin
		if ( iVclk'event and iVclk='1' ) then
			if ( iVidInEn='1' ) then
				case sChNo2d is
					when  "00"  =>
						sDataMux <= sGrpChEnC(0);
					when  "01"  =>
						sDataMux <= sGrpChEnC(1);
					when  "10"  =>
						sDataMux <= sGrpChEnC(2);
					when others =>
						sDataMux <= sGrpChEnC(3);
				end case;

			end if;
		end if;
	end process;


    ------------------------------------------------------
    -- HD ECC Calculation and Insertion If Required
    ------------------------------------------------------
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iADidC='1' and sSDstd='0' ) then
                    sECCenCnt <= "11111";
                elsif ( sECCcntEn='1' ) then
                    sECCenCnt <= sECCenCnt - 1;
                end if;
                sECCen    <= sECCenCnt(4) or sECCenCnt(3);
                sECCval   <= not(sECCenCnt(4)) and not(sECCenCnt(3)) and (sECCenCnt(2) or sECCenCnt(1));
            end if;
        end if;
    end process;
    sECCcntEn <= '0' when sECCenCnt="00000" else '1';

    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iADidC='1' ) then
                    sECC5 <= (others=>'0');
                    sECC4 <= (others=>'0');
                    sECC3 <= (others=>'0');
                    sECC2 <= (others=>'0');
                    sECC1 <= (others=>'0');
                    sECC0 <= (others=>'0');
                elsif ( sECCen='1' ) then
                    sECC5 <=                       sECC0(7 downto 0) xor sVidIn(4)(7 downto 0);
                    sECC4 <= sECC5(7 downto 0) xor sECC0(7 downto 0) xor sVidIn(4)(7 downto 0);
                    sECC3 <= sECC4(7 downto 0) xor sECC0(7 downto 0) xor sVidIn(4)(7 downto 0);
                    sECC2 <= sECC3(7 downto 0) xor sECC0(7 downto 0) xor sVidIn(4)(7 downto 0);
                    sECC1 <= sECC2(7 downto 0);
                    sECC0 <= sECC1(7 downto 0) xor sECC0(7 downto 0) xor sVidIn(4)(7 downto 0);
                elsif ( sECCval='1' ) then
                    sECC4 <= sECC5;
                    sECC3 <= sECC4;
                    sECC2 <= sECC3;
                    sECC1 <= sECC2;
                    sECC0 <= sECC1;
                end if;
            end if;
        end if;
    end process;
    sHDdataECC(7 downto 0) <= sECC0;
    sHDdataECC(8) <= sECC0(7) xor sECC0(6) xor sECC0(5) xor sECC0(4) xor sECC0(3) xor sECC0(2) xor sECC0(1) xor sECC0(0);

    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sVidIn(5)(19 downto 10) <= sVidIn(4)(19 downto 10);

                if ( sECCval='1' and sEmbGrpOvrC(4)='1' ) then
                    sVidIn(5)(9 downto 0) <= not(sHDdataECC(8)) & sHDdataECC;
                else
                    sVidIn(5)(9 downto 0) <= sVidIn(4)(9 downto 0);
                end if;
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Calculate Packet Checksum
    ------------------------------------------------------
    -- Y Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sChkSumEnY='1' ) then
                    sChkSumY <= sChkSumY + sVidIn(5)(18 downto 10);
                else
                    sChkSumY <= "000000000";
                end if;
            end if;
        end if;
    end process;
    sChkSumEnY <= sADidY(5) or sADBNY(5) or sADCntY(5) or sADataY(5);

    -- C Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sChkSumEnC='1' ) then
                    sChkSumC <= sChkSumC + sVidIn(5)(8 downto 0);
                else
                    sChkSumC <= "000000000";
                end if;
            end if;
        end if;
    end process;
    sChkSumEnC <= sADidC(5) or sADBNC(5) or sADCntC(5) or sADataC(5);


    ------------------------------------------------------
    -- Add Packet Checksum If Required
    ------------------------------------------------------
    -- Y Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sAChksmY(5)='1' and sEmbGrpOvrY(5)='1' ) then
                    sVidOut(19 downto 10) <= not(sChkSumY(8)) & sChkSumY;
                else
                    sVidOut(19 downto 10) <= sVidIn(5)(19 downto 10);
                end if;
            end if;
        end if;
    end process;
    oVidOut(19 downto 10) <= sVidOut(19 downto 10);

    -- C Data
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( sAChksmC(5)='1' and sEmbGrpOvrC(5)='1' ) then
                    sVidOut(9 downto 0) <= not(sChkSumC(8)) & sChkSumC;
                else
                    sVidOut(9 downto 0) <= sVidIn(5)(9 downto 0);
                end if;
            end if;
        end if;
    end process;
    oVidOut(9 downto 0) <= sVidOut(9 downto 0);


    ------------------------------------------------------
    -- Buffer Errors
    ------------------------------------------------------
    -- Write Pointer Error At DARS Reset
    sWrBuffErr <= '0';

    -- Read Pointer Error At DARS Reset
    DARSRDPTR: for i in 0 to 15 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidInEn='1' ) then
                    if ( sRDptrRst='1' ) then
                        sRDptrErr(i) <= sRDptr(i) - sRDptrInit;
                    end if;
                    if ( sRDptrErr(i)="0000000" ) then
                        sRdBuffErr(i) <= '0';
                    else
                        sRdBuffErr(i) <= '1';
                    end if;
                end if;
            end if;
        end process;
    end generate;

    -- Buffer Error Output
    BUFERR: for i in 0 to 3 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidInEn='1' ) then
                    oRdBuffErr(2*i)   <= (sRdBuffErr(4*i)   and (iGrpChEn(i)(0) or iGrpChEn(i)(1))) or 
                                         (sRdBuffErr(4*i+1) and (iGrpChEn(i)(2) or iGrpChEn(i)(3)));
                    oRdBuffErr(2*i+1) <= (sRdBuffErr(4*i+2) and (iGrpChEn(i)(0) or iGrpChEn(i)(1))) or 
                                         (sRdBuffErr(4*i+3) and (iGrpChEn(i)(2) or iGrpChEn(i)(3)));
                end if;
            end if;
        end process;
    end generate;
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                oWrBuffErr <= sWrBuffErr;
            end if;
        end if;
    end process;


    ------------------------------------------------------
    -- Debug --
    ------------------------------------------------------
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







