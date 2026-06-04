
--*******************************************************************************************************************
-- Description:
-- 
-- >> Audio Embedding Top File
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  KZ          Initial version
--  1.1     2016/11/15  KZ          Remove the clock latch for sVidEn and sVidIn1                      
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;

package AudEmb3GLocalPkg is
    type D3x7array  is array (0 to 2) of std_logic_vector(6 downto 0);
    type D3x13array is array (0 to 2) of std_logic_vector(12 downto 0);
    type D3x20array is array (0 to 2) of std_logic_vector(19 downto 0);
    type D4x2array  is array (0 to 3) of std_logic_vector(1 downto 0);
    type D4x3array  is array (0 to 3) of std_logic_vector(2 downto 0);
    type D4x4array  is array (0 to 3) of std_logic_vector(3 downto 0);
    type D4x7array  is array (0 to 3)  of std_logic_vector(6 downto 0);
    type D4x8array  is array (0 to 3)  of std_logic_vector(7 downto 0);
    type D4x10array is array (0 to 3) of std_logic_vector(9 downto 0);
    type D4x13array is array (0 to 3) of std_logic_vector(12 downto 0);
    type D4x26array is array (0 to 3) of std_logic_vector(25 downto 0);
    type D6x10array is array (0 to 5)  of std_logic_vector(9 downto 0);
    type D6x20array is array (0 to 5)  of std_logic_vector(19 downto 0);
    type D7x7array  is array (0 to 6)  of std_logic_vector(6 downto 0);
    type D8x4array  is array (0 to 7)  of std_logic_vector(3 downto 0);
    type D8x7array  is array (0 to 7)  of std_logic_vector(6 downto 0);
    type D8x11array is array (0 to 7) of std_logic_vector(10 downto 0);
    type D8x13array is array (0 to 7) of std_logic_vector(12 downto 0);
    type D16x7array is array (0 to 15) of std_logic_vector(6 downto 0);
end AudEmb3GLocalPkg;



library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3Gpkg.all;
use work.AudEmb3GLocalPkg.all;

entity AudEmb3G is 
    generic (
        VENDOR : string := "ANY"
    );
    port (
        -- TDM Audio Input;  Ch 0,8,1,9=> Grp1 ch 1,2,3,4;  Ch 2,A,3,B=> Grp2 ch 1,2,3,4;  Ch 4,C,5,D=> Grp3 ch 1,2,3,4;  Ch 6,E,7,F=> Grp4 ch 1,2,3,4
    	iAclk               : in  std_logic;                            -- Audio Clock - Must be locked to video clock
        iAudCh              : in  std_logic_vector(3 downto 0);         -- Audio Channel 0 to F, AudCh(3)=LRclk
        iAudData            : in  std_logic_vector(23 downto 0);        -- Audio Data
        iAudCUVZbits        : in  std_logic_vector(3 downto 0);         -- Audio C,U,V,Z Data Bits
        iAudValid           : in  std_logic;                            -- Audio Sample Valid
        -- Input Reference Signals
        iDARSrst            : in  std_logic;                            -- DARS Ref - Correctly phases LR audio clock to video to provide correct embedded audio frame sequences
        -- Input/Output Video Bus
        iVidStd             : in  std_logic_vector(7 downto 0);         -- Video Standard
        iVidClk             : in  std_logic;                            -- Video Clock
        iVidIn              : in  std_logic_vector(19 downto 0);        -- Video Input (Lower 10b for SD)
        iVidInEn            : in  std_logic;                            -- Video Input Enable (27M for SD)
        oVidOut             : out std_logic_vector(19 downto 0);        -- Video Output
        oVidOutEn           : out std_logic;                            -- Video Output Enable
        -- Embedder Control / Status ( 0=Grp1; 1=Grp2; 2=Grp3; 3=Grp4 )
        iADSclean           : in  std_logic;                            -- ADS Clean All - cleans all ADS space except EDH space for 270 Mb/s
        iEmbCtrl            : in  audemb3GctrlArray;                    -- Audio Embedder Control
        oEmbStat            : out audemb3GstatArray;                    -- Audio Embedder Status
        oWrBuffErr          : out std_logic;                            -- Audio Input Buffer Error
        -- Debug Port
        oDebug              : out std_logic_vector(19 downto 0)
    ); 
end AudEmb3G;


architecture RTL of AudEmb3G is

    attribute keep_hierarchy            : string;
    attribute keep_hierarchy of RTL     : architecture is "true";

    -- video detector component
    component SDIinfo3G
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
    end component;

    -- Audio Cleaning Component
    component ADSclean3G
    port (
        iVclk               : in  std_logic;
        iVidInEn            : in  std_logic;
        iVidIn              : in  std_logic_vector(19 downto 0);
        oVidOut             : out std_logic_vector(19 downto 0);
        iADSclean           : in  std_logic;
        iStd                : in  std_logic_vector(7 downto 0);
        iDarsFrmRst         : in  std_logic;
        iFrmRst             : in  std_logic;
        iVcntInc            : in  std_logic;
        iVcnt               : in  std_logic_vector(10 downto 0);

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
        iAflagY             : in  std_logic;
        iADidY              : in  std_logic;
        iADBNY              : in  std_logic;
        iADCntY             : in  std_logic;
        iADataY             : in  std_logic;
        iAChksmY            : in  std_logic;
        iEmbGrpC            : in  std_logic_vector(6 downto 0);
        iAflagC             : in  std_logic;
        iADidC              : in  std_logic;
        iADBNC              : in  std_logic;
        iADCntC             : in  std_logic;
        iADataC             : in  std_logic;
        iAChksmC            : in  std_logic;
        oEmbGrpYout         : out std_logic_vector(6 downto 0);
        oAflagYout          : out std_logic;
        oADidYout           : out std_logic;
        oADBNYout           : out std_logic;
        oADCntYout          : out std_logic;
        oADataYout          : out std_logic;
        oAChksmYout         : out std_logic;
        oEmbGrpCout         : out std_logic_vector(6 downto 0);
        oAflagCout          : out std_logic;
        oADidCout           : out std_logic;
        oADBNCout           : out std_logic;
        oADCntCout          : out std_logic;
        oADataCout          : out std_logic;
        oAChksmCout         : out std_logic;
        oDebug              : out std_logic_vector(9 downto 0)
    );
    end component;

    -- Audio Append Component
    component AudApp3G
    port (
        iAclk               : in  std_logic;
        iLRclk              : in  std_logic;
        iVclk               : in  std_logic;
        iVidInEn            : in  std_logic;
        iVidIn              : in  std_logic_vector(19 downto 0);
        oVidOut             : out std_logic_vector(19 downto 0);
        iGrpAppY            : in  std_logic_vector(3 downto 0);
        iGrpAppC            : in  std_logic_vector(3 downto 0);
        iGrpExt             : in  std_logic_vector(3 downto 0);
        iGrpChEn            : in  D4x4array;
        iStd                : in  std_logic_vector(7 downto 0);
        iVcntInc            : in  std_logic;
        iVcnt               : in  std_logic_vector(10 downto 0);
        iDarsFrmRst         : in  std_logic;
        iDarsFrm            : in  std_logic_vector(3 downto 0);
        iFrmRst             : in  std_logic;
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
        odebug              : out std_logic_vector(9 downto 0)
    );
    end component;

    -- Audio Input Buffer / Data Overwrite
    component audsam3G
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
        oVidOut             : out std_logic_vector(19 downto 0);    -- video output
        iGrpChEn            : in  D4x4array;                        -- AES channel enable in group
        iAESdlyEn           : in  std_logic;                        -- AES Control Packet Delay Enable
        iAES0dly            : in  std_logic_vector(25 downto 0);    -- AES0 Delay
        iAES1dly            : in  std_logic_vector(25 downto 0);    -- AES1 Delay
        iStd                : in  std_logic_vector(7 downto 0);     -- video standard
        iDarsFrmRst         : in  std_logic;
        iDarsFrm            : in  std_logic_vector(3 downto 0);
        iFrmRst             : in  std_logic;
        iEAVerr             : in  std_logic;

        iEAV                : in  std_logic;
        iEAVcnt             : in  std_logic_vector(12 downto 0);
        iSAV                : in  std_logic;
        iADSpace            : in  std_logic;
        iEDH                : in  std_logic;
        iLN_CRC             : in  std_logic;

        iEmbGrpY            : in  std_logic_vector(6 downto 0);
        iEmbGrpOvrY         : in  std_logic;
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
    end component;

    -- Dolby Line Detection
    component DlbyLnDet
    port (
        iAudClk             : in  std_logic;                        -- Audio clock
        iAudCh              : in  std_logic_vector(3 downto 0);     -- Audio Channel 
        iAudValid           : in  std_logic;                        -- Audio fifo write enable
        iCbit               : in  std_logic;                        -- Audio c bit
        iZbit               : in  std_logic;                        -- Audio z bit
        iFrmRst             : in  std_logic;                        -- Video frame reset
        iDarsFrm            : in  std_logic_vector(3 downto 0);     -- Video DARS frame number
        iVclk               : in  std_logic;                        -- Video clock
        iVidEn              : in  std_logic;                        -- Video input enable
        iVid                : in  std_logic_vector(19 downto 0);    -- Video input
        iStd                : in  std_logic_vector(7 downto 0);     -- Video standard
        iVcntInc            : in  std_logic;                        -- Video input line count increment
        iVcnt               : in  std_logic_vector(10 downto 0);    -- Video input line count
        iADCntC             : in  std_logic;                        -- Video input data flag
        iADataC             : in  std_logic;                        -- Video input Anc Data
        iEmbGrpC            : in  std_logic_vector(6 downto 0);     -- (6)=data pkt; (5)=extnd pkt; (4)=ctrl pkt; (3)=grp4 ; (2)=grp3 ; (1)=grp2 ; (0)=grp1
        iEmbGrpOvrC         : in  std_logic;                        -- 0verwrite embedded group flag
        oDlbyELinEmb        : out D8x11array;                       -- Embedded Dolby E Line Number
        oDbg                : out std_logic_vector(9 downto 0)
    );
    end component;

    signal  sLogic0             : std_logic;
    signal  sLogic1             : std_logic;
    signal  sInputEn            : std_logic;
    signal  sADSclean           : std_logic;
    signal  sSDstd              : std_logic;
    signal  sEmbChEn            : D4x4array;
    signal  sEmbMode            : D4x2array;
    signal  sGrpEn              : std_logic_vector(3 downto 0);
    signal  sEmbdlyEn           : std_logic_vector(3 downto 0);
    signal  sEmbCh0dly          : D4x26array;
    signal  sEmbCh1dly          : D4x26array;
    signal  sAESdlyEn           : std_logic;
    signal  sAES0dly            : std_logic_vector(25 downto 0);
    signal  sAES1dly            : std_logic_vector(25 downto 0);
    signal  sExtnd              : std_logic_vector(3 downto 0);
    signal  sAppndY             : std_logic_vector(3 downto 0);
    signal  sAppndC             : std_logic_vector(3 downto 0);
    signal  sOvrWrY             : std_logic_vector(3 downto 0);
    signal  sOvrWrC             : std_logic_vector(3 downto 0);
    signal  sDarsFrmRst         : std_logic;
    signal  sDarsFrm            : std_logic_vector(3 downto 0);
    signal  sVidEn              : std_logic;
    signal  sVidIn1             : std_logic_vector(19 downto 0);
    signal  sVidInput           : std_logic_vector(19 downto 0);
    signal  sEAVcnt             : std_logic_vector(12 downto 0);
    signal  sEAV                : std_logic;
    signal  sEAVerr             : std_logic;
    signal  sSAVcnt             : std_logic_vector(12 downto 0);
    signal  sSAV                : std_logic;
    signal  sVcntInc            : std_logic;
    signal  sVcnt               : std_logic_vector(10 downto 0);
    signal  sFrmRst             : std_logic;
    signal  sEDH                : std_logic;
    signal  sLN_CRC             : std_logic;
    signal  sADSpace            : std_logic;
    signal  sGrpPres            : D4x3array;
    signal  sAflagY             : std_logic;
    signal  sADidY              : std_logic;
    signal  sADBNY              : std_logic;
    signal  sADCntY             : std_logic;
    signal  sADataY             : std_logic;
    signal  sAChksmY            : std_logic;
    signal  sAflagC             : std_logic;
    signal  sADidC              : std_logic;
    signal  sADBNC              : std_logic;
    signal  sADCntC             : std_logic;
    signal  sADataC             : std_logic;
    signal  sAChksmC            : std_logic;
    signal  sEmbGrpY            : std_logic_vector(6 downto 0);
    signal  sEmbGrpC            : std_logic_vector(6 downto 0);
    signal  sStd                : std_logic_vector(7 downto 0);

    signal  sVid1d              : std_logic_vector(19 downto 0);
    signal  sDarsFrmRst1d       : std_logic;
    signal  sFrmRst1d           : std_logic;
    signal  sEAV1d              : std_logic;
    signal  sEAVcnt1d           : std_logic_vector(12 downto 0);
    signal  sSAV1d              : std_logic;
    signal  sSAVcnt1d           : std_logic_vector(12 downto 0);
    signal  sVcntInc1d          : std_logic;
    signal  sVcnt1d             : std_logic_vector(10 downto 0);
    signal  sADSpace1d          : std_logic;
    signal  sEDH1d              : std_logic;
    signal  sLN_CRC1d           : std_logic;
    signal  sEmbGrpY1d          : std_logic_vector(6 downto 0);
    signal  sEmbGrpOvrY1d       : std_logic;
    signal  sAflagY1d           : std_logic;
    signal  sADidY1d            : std_logic;
    signal  sADBNY1d            : std_logic;
    signal  sADCntY1d           : std_logic;
    signal  sADataY1d           : std_logic;
    signal  sAChksmY1d          : std_logic;
    signal  sEmbGrpC1d          : std_logic_vector(6 downto 0);
    signal  sEmbGrpOvrC1d       : std_logic;
    signal  sAflagC1d           : std_logic;
    signal  sADidC1d            : std_logic;
    signal  sADBNC1d            : std_logic;
    signal  sADCntC1d           : std_logic;
    signal  sADataC1d           : std_logic;
    signal  sAChksmC1d          : std_logic;

    signal  sVid2d              : std_logic_vector(19 downto 0);
    signal  sEAV2d              : std_logic;
    signal  sEAVcnt2d           : std_logic_vector(12 downto 0);
    signal  sSAV2d              : std_logic;
    signal  sSAVcnt2d           : std_logic_vector(12 downto 0);
    signal  sADSpace2d          : std_logic;
    signal  sEDH2d              : std_logic;
    signal  sLN_CRC2d           : std_logic;
    signal  sEmbGrpY2d          : std_logic_vector(6 downto 0);
    signal  sEmbGrpOvrY2d       : std_logic;
    signal  sEmbGrpYappnd2d     : std_logic;
    signal  sAflagY2d           : std_logic;
    signal  sADidY2d            : std_logic;
    signal  sADBNY2d            : std_logic;
    signal  sADCntY2d           : std_logic;
    signal  sADataY2d           : std_logic;
    signal  sAChksmY2d          : std_logic;
    signal  sEmbGrpC2d          : std_logic_vector(6 downto 0);
    signal  sEmbGrpOvrC2d       : std_logic;
    signal  sEmbGrpCappnd2d     : std_logic;
    signal  sAflagC2d           : std_logic;
    signal  sADidC2d            : std_logic;
    signal  sADBNC2d            : std_logic;
    signal  sADCntC2d           : std_logic;
    signal  sADataC2d           : std_logic;
    signal  sAChksmC2d          : std_logic;

    signal  sVid3d              : std_logic_vector(19 downto 0);
    signal  sADCntC3d           : std_logic;
    signal  sADataC3d           : std_logic;
    signal  sEmbGrpC3d          : std_logic_vector(6 downto 0);
    signal  sEmbGrpOvrC3d       : std_logic;

    signal  sDlbyELinEmb        : D8x11array;
    signal  sWrBuffErr          : std_logic;
    signal  sRdBuffErr          : std_logic_vector(7 downto 0);
    signal  sDbg                : std_logic_vector(9 downto 0);
    signal  sDbg2               : std_logic_vector(9 downto 0);

    attribute TIG               : string;
    attribute TIG of sSDstd     : signal is "true";
    attribute TIG of sStd       : signal is "true";
    attribute TIG of sADSclean  : signal is "true";
    attribute TIG of sEmbChEn   : signal is "true";
    attribute TIG of sEmbMode   : signal is "true";
    attribute TIG of sExtnd     : signal is "true";
    attribute TIG of sEmbdlyEn  : signal is "true";
    attribute TIG of sEmbCh0dly : signal is "true";
    attribute TIG of sEmbCh1dly : signal is "true";
    attribute TIG of sOvrWrY    : signal is "true";
    attribute TIG of sOvrWrC    : signal is "true";
    attribute TIG of sAppndY    : signal is "true";
    attribute TIG of sAppndC    : signal is "true";
    
    attribute keep              : string;
    attribute keep of sVidEn    : signal is "true";
    attribute keep of sVidIn1   : signal is "true";
    attribute keep of sVidInput : signal is "true";
    attribute keep of sVid1d    : signal is "true";
    attribute keep of sVid2d    : signal is "true";
    attribute keep of sVid3d    : signal is "true";
    attribute keep of sEAV      : signal is "true";
    attribute keep of sSAV      : signal is "true";
    attribute keep of sVcnt     : signal is "true";
    
begin

    -- Warning Messages
    assert not (VENDOR = "XILINX")
    report "AudEmb3G Implementation Targeted For XILINX"
    severity warning;

    assert not (VENDOR = "ANY")
    report "AudEmb3G Implementation Targeted For ANY"
    severity warning;


    -- Constants
    sLogic0 <= '0';
    sLogic1 <= '1';
    
--    -- Video Enable Buffer - 1 Clk Delay
--    process(iVidClk)
--    begin
--        if (iVidClk'event and iVidClk='1') then
--            if (iVidInEn='1') then
--                sVidEn  <= '1';
--                sVidIn1 <= iVidIn;
--            else
--                sVidEn  <= '0';
--            end if;
--        end if;
--    end process;
    sVidEn  <= iVidInEn;
    sVidIn1 <= iVidIn;
    
    -- Input Video Information - 2 Clk Enable Delay
    SDIinput: SDIinfo3G 
    port map (
        iVidStd      => iVidStd,
        iVidClk      => iVidClk,
        iDARSrst     => iDARSrst,
        iDinEn       => sVidEn,
        iDin         => sVidIn1,
        oStd         => sStd,
        oDout        => sVidInput,
        oHbit        => open,
        oVbit        => open,
        oFbit        => open,
        oEAV         => sEAV,
        oEAVerr      => sEAVerr,
        oEAVcnt      => sEAVcnt,
        oSAV         => sSAV,
        oSAVcnt      => sSAVcnt,
        oVcntInc     => sVcntInc,
        oVcnt        => sVcnt,
        oDarsFrmRst  => sDarsFrmRst,
        oDarsFrm     => sDarsFrm,
        oFrmRst      => sFrmRst,
        oADSpace     => sADSpace,
        oEDH         => sEDH,
        oLN_CRC      => sLN_CRC,
        oAudGpres    => sGrpPres,
        oAflagY      => sAflagY,
        oAflagC      => sAflagC,
        oADidY       => sADidY,
        oADidC       => sADidC,
        oADBNY       => sADBNY,
        oADBNC       => sADBNC,
        oADCntY      => sADCntY,
        oADCntC      => sADCntC,
        oADataY      => sADataY,
        oADataC      => sADataC,
        oAChksmY     => sAChksmY,
        oAChksmC     => sAChksmC,
        oEmbGrpY     => sEmbGrpY,
        oEmbGrpC     => sEmbGrpC,
        oDbg         => sDbg
    );
    EMBPRESGEN: for i in 0 to 3 generate
        oEmbStat(i).EmbPres <= sGrpPres(i);
    end generate;

    
    -- SD Standard Detection
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            sSDstd <= not(sStd(6)) and not(sStd(5)) and sStd(4) and not(sStd(3)) and not(sStd(2)) and not(sStd(1));
        end if;
    end process;


    -- Semi-Static Embedder Control - Sampled On Frame Boundary
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if (sVidEn='1') then
                sInputEn <= sFrmRst;
                if ( sInputEn='1' ) then
                    sADSclean   <= iADSclean;
                end if;
            end if;
        end if;
    end process;
    CTRLGEN: for i in 0 to 3 generate
        process(iVidClk)
        begin
            if ( iVidClk'event and iVidClk='1' ) then
                if (sVidEn='1') then
                    if ( sInputEn='1' ) then
                        sEmbChEn(i)    <= iEmbCtrl(i).EmbChEn(1) & iEmbCtrl(i).EmbChEn(1) & iEmbCtrl(i).EmbChEn(0) & iEmbCtrl(i).EmbChEn(0);
                        sEmbMode(i)    <= (iEmbCtrl(i).EmbMode(1) and sGrpEn(i)) & (iEmbCtrl(i).EmbMode(0) and sGrpEn(i));
                        sExtnd(i)      <= iEmbCtrl(i).EmbExtd;
                        sEmbdlyEn(i)   <= iEmbCtrl(i).EmbdlyEn;
                        sEmbCh0dly(i)  <= iEmbCtrl(i).EmbCh0dly;
                        sEmbCh1dly(i)  <= iEmbCtrl(i).EmbCh1dly;
                    end if;
                end if;
            end if;
        end process;
        sGrpEn(i) <= iEmbCtrl(i).EmbChEn(1) or iEmbCtrl(i).EmbChEn(0);
    end generate;
    
    
    -- Audio Cleaning Component - 1 Clk Enable Delay
    ADScln: ADSclean3G
    port map (
        iVclk               => iVidClk,
        iVidInEn            => sVidEn,
        iVidIn              => sVidInput,
        oVidOut             => sVid1d,
        iADSclean           => sADSclean,
        iStd                => sStd,
        iDarsFrmRst         => sDarsFrmRst,
        iFrmRst             => sFrmRst,
        iVcntInc            => sVcntInc,
        iVcnt               => sVcnt,

        iEAV                => sEAV,
        iEAVcnt             => sEAVcnt,
        iSAV                => sSAV,
        iSAVcnt             => sSAVcnt,
        iADSpace            => sADSpace,
        iEDH                => sEDH,
        iLN_CRC             => sLN_CRC,
        oEAVout             => sEAV1d,
        oEAVcntOut          => sEAVcnt1d,
        oSAVout             => sSAV1d,
        oSAVcntOut          => sSAVcnt1d,
        oADSpaceOut         => sADSpace1d,
        oEDHout             => sEDH1d,
        oLN_CRCout          => sLN_CRC1d,

        iEmbGrpY            => sEmbGrpY,
        iAflagY             => sAflagY,
        iADidY              => sADidY,
        iADBNY              => sADBNY,
        iADCntY             => sADCntY,
        iADataY             => sADataY,
        iAChksmY            => sAChksmY,
        iEmbGrpC            => sEmbGrpC,
        iAflagC             => sAflagC,
        iADidC              => sADidC,
        iADBNC              => sADBNC,
        iADCntC             => sADCntC,
        iADataC             => sADataC,
        iAChksmC            => sAChksmC,
        oEmbGrpYout         => sEmbGrpY1d,
        oAflagYout          => sAflagY1d,
        oADidYout           => sADidY1d,
        oADBNYout           => sADBNY1d,
        oADCntYout          => sADCntY1d,
        oADataYout          => sADataY1d,
        oAChksmYout         => sAChksmY1d,
        oEmbGrpCout         => sEmbGrpC1d,
        oAflagCout          => sAflagC1d,
        oADidCout           => sADidC1d,
        oADBNCout           => sADBNC1d,
        oADCntCout          => sADCntC1d,
        oADataCout          => sADataC1d,
        oAChksmCout         => sAChksmC1d,
        oDebug              => open
    );

    
    -- Set Append/Overwrite Mode
    OVERAPPGEN: for i in 0 to 3 generate
        process(iVidClk)
        begin
            if ( iVidClk'event and iVidClk='1' ) then
                if ( sVidEn='1' ) then
                    sOvrWrY(i) <= not(sADSclean) and ( ((sGrpPres(i)(0) and not(sSDstd)) and sEmbMode(i)(1)) or ((not(sGrpPres(i)(2)) and not(sGrpPres(i)(1))) and sEmbMode(i)(0)) );
                    sOvrWrC(i) <= not(sADSclean) and sGrpPres(i)(2) and not((sGrpPres(i)(1) xor sExtnd(i)) and sSDstd) and sEmbMode(i)(1);
                    sAppndY(i) <= (sADSclean or not(sGrpPres(i)(0))) and sEmbMode(i)(0);
                    sAppndC(i) <= (sADSclean or (not(sGrpPres(i)(2)) and not(sGrpPres(i)(1)))) and sEmbMode(i)(0);
                end if;
            end if;
        end process;
   	end generate;


    -- Audio Data Overwrite Flag
    sEmbGrpOvrY1d <= ( (sOvrWrY(3) and sEmbGrpY1d(3)) or (sOvrWrY(2) and sEmbGrpY1d(2)) or 
                       (sOvrWrY(1) and sEmbGrpY1d(1)) or (sOvrWrY(0) and sEmbGrpY1d(0)) ) and
                     ( sEmbGrpY1d(6) or sEmbGrpY1d(5) or sEmbGrpY1d(4) );
    sEmbGrpOvrC1d <= ( (sOvrWrC(3) and sEmbGrpC1d(3)) or (sOvrWrC(2) and sEmbGrpC1d(2)) or 
                       (sOvrWrC(1) and sEmbGrpC1d(1)) or (sOvrWrC(0) and sEmbGrpC1d(0)) ) and
                     ( sEmbGrpC1d(6) or sEmbGrpC1d(5) or sEmbGrpC1d(4) );


    -- Audio Append Component - 4 Clk Enable Delay
    AudAppnd: AudApp3G
    port map (
        iAclk            => iAclk,
        iLRclk           => iAudCh(3),
        iVclk            => iVidClk,
        iVidInEn         => sVidEn,
        iVidIn           => sVid1d,
        oVidOut          => sVid2d,
        iGrpAppY         => sAppndY,
        iGrpAppC         => sAppndC,
        iGrpExt          => sExtnd,
        iGrpChEn         => sEmbChEn,
        iStd             => sStd,
        iDarsFrmRst      => sDarsFrmRst,
        iDarsFrm         => sDarsFrm,
        iFrmRst          => sFrmRst,
        iVcntInc         => sVcntInc,
        iVcnt            => sVcnt,
        iEAVerr          => sEAVerr,

        iEAV             => sEAV1d,
        iEAVcnt          => sEAVcnt1d,
        iSAV             => sSAV1d,
        iSAVcnt          => sSAVcnt1d,
        iADSpace         => sADSpace1d,
        iEDH             => sEDH1d,
        iLN_CRC          => sLN_CRC1d,
        oEAVout          => sEAV2d,
        oEAVcntOut       => sEAVcnt2d,
        oSAVout          => sSAV2d,
        oSAVcntOut       => sSAVcnt2d,
        oADSpaceOut      => sADSpace2d,
        oEDHout          => sEDH2d,
        oLN_CRCout       => sLN_CRC2d,

        iEmbGrpY         => sEmbGrpY1d,
        iEmbGrpOvrY      => sEmbGrpOvrY1d,
        iAflagY          => sAflagY1d,
        iADidY           => sADidY1d,
        iADBNY           => sADBNY1d,
        iADCntY          => sADCntY1d,
        iADataY          => sADataY1d,
        iAChksmY         => sAChksmY1d,
        iEmbGrpC         => sEmbGrpC1d,
        iEmbGrpOvrC      => sEmbGrpOvrC1d,
        iAflagC          => sAflagC1d,
        iADidC           => sADidC1d,
        iADBNC           => sADBNC1d,
        iADCntC          => sADCntC1d,
        iADataC          => sADataC1d,
        iAChksmC         => sAChksmC1d,
        oEmbGrpYout      => sEmbGrpY2d,
        oEmbGrpOvrYout   => sEmbGrpOvrY2d,
        oEmbGrpYappnd    => sEmbGrpYappnd2d,
        oAflagYout       => sAflagY2d,
        oADidYout        => sADidY2d,
        oADBNYout        => sADBNY2d,
        oADCntYout       => sADCntY2d,
        oADataYout       => sADataY2d,
        oAChksmYout      => sAChksmY2d,
        oEmbGrpCout      => sEmbGrpC2d,
        oEmbGrpOvrCout   => sEmbGrpOvrC2d,
        oEmbGrpCappnd    => sEmbGrpCappnd2d,
        oAflagCout       => sAflagC2d,
        oADidCout        => sADidC2d,
        oADBNCout        => sADBNC2d,
        oADCntCout       => sADCntC2d,
        oADataCout       => sADataC2d,
        oAChksmCout      => sAChksmC2d,
        oDebug           => open
    );


    -- Control Packet Audio Delay
    with sEmbGrpY2d(3 downto 0) select
    sAESdlyEn <= sEmbdlyEn(0) when "0001",
                 sEmbdlyEn(1) when "0010",
                 sEmbdlyEn(2) when "0100",
                 sEmbdlyEn(3) when others;

    with sEmbGrpY2d(3 downto 0) select
    sAES0dly <= sEmbCh0dly(0) when "0001",
                sEmbCh0dly(1) when "0010",
                sEmbCh0dly(2) when "0100",
                sEmbCh0dly(3) when others;

    with sEmbGrpY2d(3 downto 0) select
    sAES1dly <= sEmbCh1dly(0) when "0001",
                sEmbCh1dly(1) when "0010",
                sEmbCh1dly(2) when "0100",
                sEmbCh1dly(3) when others;


    -- Audio Input Buffer / Data Overwrite - 7 Clk Enable Delay
    AudSmpl: audsam3G
    generic map (
        VENDOR => VENDOR
    )
    port map (
        iAudClk          => iAclk,
        iAudCh           => iAudCh,
        iAudValid        => iAudValid,
        iAudData         => iAudData,
        iCbit            => iAudCUVZbits(3),
        iUbit            => iAudCUVZbits(2),
        iVbit            => iAudCUVZbits(1),
        iZbit            => iAudCUVZbits(0),

        iVclk            => iVidClk,
        iVidInEn         => sVidEn,
        iVidIn           => sVid2d,
        oVidOut          => sVid3d,
        iGrpChEn         => sEmbChEn,
        iAESdlyEn        => sAESdlyEn,
        iAES0dly         => sAES0dly,
        iAES1dly         => sAES1dly,
        iStd             => sStd,
        iDarsFrmRst      => sDarsFrmRst,
        iDarsFrm         => sDarsFrm,
        iFrmRst          => sFrmRst,
        iEAVerr          => sEAVerr,

        iEAV             => sEAV2d,
        iEAVcnt          => sEAVcnt2d,
        iSAV             => sSAV2d,
        iADSpace         => sADSpace2d,
        iEDH             => sEDH2d,
        iLN_CRC          => sLN_CRC2d,

        iEmbGrpY         => sEmbGrpY2d,
        iEmbGrpOvrY      => sEmbGrpOvrY2d,
        iEmbGrpYappnd    => sEmbGrpYappnd2d,
        iAflagY          => sAflagY2d,
        iADidY           => sADidY2d,
        iADBNY           => sADBNY2d,
        iADCntY          => sADCntY2d,
        iADataY          => sADataY2d,
        iAChksmY         => sAChksmY2d,
        iEmbGrpC         => sEmbGrpC2d,
        iEmbGrpOvrC      => sEmbGrpOvrC2d,
        iEmbGrpCappnd    => sEmbGrpCappnd2d,
        iAflagC          => sAflagC2d,
        iADidC           => sADidC2d,
        iADBNC           => sADBNC2d,
        iADCntC          => sADCntC2d,
        iADataC          => sADataC2d,
        iAChksmC         => sAChksmC2d,
        oEmbGrpYout      => open,
        oEmbGrpOvrYout   => open,
        oAflagYout       => open,
        oADidYout        => open,
        oADBNYout        => open,
        oADCntYout       => open,
        oADataYout       => open,
        oAChksmYout      => open,
        oEmbGrpCout      => sEmbGrpC3d,
        oEmbGrpOvrCout   => sEmbGrpOvrC3d,
        oAflagCout       => open,
        oADidCout        => open,
        oADBNCout        => open,
        oADCntCout       => sADCntC3d,
        oADataCout       => sADataC3d,
        oAChksmCout      => open,
        oWrBuffErr       => sWrBuffErr,
        oRdBuffErr       => sRdBuffErr,
        oDbg             => sDbg2
    );

    oVidOutEn   <= sVidEn;
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            if (sVidEn='1') then
                if (sSDstd='1') then
                    oVidOut <= sVid3d(9 downto 0) & sVid3d(9 downto 0);
                else
                    oVidOut <= sVid3d;
                end if;
            end if;
        end if;
    end process;
    
    -- Dolby Line Detection
    Dlby: DlbyLnDet
    port map (
        iAudClk             => iAclk,
        iAudCh              => iAudCh,
        iAudValid           => iAudValid,
        iCbit               => iAudCUVZbits(3),
        iZbit               => iAudCUVZbits(0),
        iFrmRst             => sFrmRst,
        iDarsFrm            => sDarsFrm,
        iVclk               => iVidClk,
        iVidEn              => sVidEn,
        iVid                => sVid3d,
        iStd                => sStd,
        iVcntInc            => sVcntInc,
        iVcnt               => sVcnt,
        iADCntC             => sADCntC3d,
        iADataC             => sADataC3d,
        iEmbGrpC            => sEmbGrpC3d,
        iEmbGrpOvrC         => sEmbGrpOvrC3d,
        oDlbyELinEmb        => sDlbyELinEmb,
        oDbg                => open
    );
    EMBDLYGEN: for i in 0 to 3 generate
        oEmbStat(i).EmbDlbyEch0Line <= sDlbyELinEmb(2*i);
        oEmbStat(i).EmbDlbyEch1Line <= sDlbyELinEmb(2*i+1);
	end generate;

    -- Embedder Error Signals
    ERRGEN: for i in 0 to 3 generate
        process(iVidClk)
        begin
            if ( iVidClk'event and iVidClk='1' ) then
                oEmbStat(i).OvrWrErr  <= sEmbMode(i)(1) and not(sEmbMode(i)(0)) and ((not(sOvrWrY(i)) and not(sSDstd)) or not(sOvrWrC(i)));
                oEmbStat(i).AppErr    <= sEmbMode(i)(0) and not(sEmbMode(i)(1)) and (not(sAppndY(i)) or not(sAppndC(i)));
                oEmbStat(i).RdBuffErr <= sRdBuffErr(2*i) or sRdBuffErr(2*i+1);
            end if;
        end process;
   	end generate;
    process(iVidClk)
    begin
        if ( iVidClk'event and iVidClk='1' ) then
            oWrBuffErr <= sWrBuffErr;
        end if;
    end process;


    -- Debug Signals
	oDebug(19 downto 0) <= (others=>'0');

end RTL;



