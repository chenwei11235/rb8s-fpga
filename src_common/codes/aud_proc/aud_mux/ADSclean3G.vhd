
--*******************************************************************************************************************
-- Description:
-- 
-- >> Monitor register File
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/xx/xx  xx          Initial version
--  1.2     2017/07/24  ZK          Pass Y data when ADS clean is enabled
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity ADSclean3G is 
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
end ADSclean3G;

  
architecture RTL of ADSclean3G is

    signal sSDstd                   : std_logic;
    signal sADSpace                 : std_logic;
    signal sCsmpl                   : std_logic;

begin

    -- Input to Output Delay
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                oEAVout        <= iEAV;
                oEAVcntOut     <= iEAVcnt;
                oSAVout        <= iSAV;
                oSAVcntOut     <= iSAVcnt;
                sADSpace       <= iADSpace;
                oEDHout        <= iEDH;
                oLN_CRCout     <= iLN_CRC;
            end if;
        end if;
    end process;
    oADSpaceOut <= sADSpace;


    -- Audio Information Output
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iADSclean='1' and iADSpace='1' ) then
                    oEmbGrpYout    <= (others=>'0');
                    oAflagYout     <= '0';
                    oADidYout      <= '0';
                    oADBNYout      <= '0';
                    oADCntYout     <= '0';
                    oADataYout     <= '0';
                    oAChksmYout    <= '0';
                    oEmbGrpCout    <= (others=>'0');
                    oAflagCout     <= '0';
                    oADidCout      <= '0';
                    oADBNCout      <= '0';
                    oADCntCout     <= '0';
                    oADataCout     <= '0';
                    oAChksmCout    <= '0';
                else
                    oEmbGrpYout    <= iEmbGrpY;
                    oAflagYout     <= iAflagY;
                    oADidYout      <= iADidY;
                    oADBNYout      <= iADBNY;
                    oADCntYout     <= iADCntY;
                    oADataYout     <= iADataY;
                    oAChksmYout    <= iAChksmY;
                    oEmbGrpCout    <= iEmbGrpC;
                    oAflagCout     <= iAflagC;
                    oADidCout      <= iADidC;
                    oADBNCout      <= iADBNC;
                    oADCntCout     <= iADCntC;
                    oADataCout     <= iADataC;
                    oAChksmCout    <= iAChksmC;
                end if;
            end if;
        end if;
    end process;


    -- Video Output
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                sSDstd <= not(iStd(6)) and not(iStd(5)) and iStd(4) and not(iStd(3)) and not(iStd(2)) and not(iStd(1));
                if ( sADSpace='0' and iADSpace='1' ) then
                    sCsmpl <= '0';
                else
                    sCsmpl <= not(sCsmpl);
                end if;
            end if;
        end if;
    end process;

    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidInEn='1' ) then
                if ( iADSclean='1' and iADSpace='1' ) then
                    if ( sSDstd='0' ) then
                        if ( iLN_CRC='1' ) then
                            oVidOut <= iVidIn;
                        else
--                            oVidOut <= "0001000000" & "1000000000";
                            oVidOut <= iVidIn(19 downto 10) & "1000000000"; -- pass Y data, to preserve ST352M payload data
                        end if;
                    else
                        if ( iEDH='1' ) then
                            oVidOut <= "0001000000" & iVidIn(9 downto 0);
                        else
                            if ( sCsmpl='1' ) then
                                oVidOut <= "0001000000" & "1000000000";
                            else
                                oVidOut <= "0001000000" & "0001000000";
                            end if;
                        end if;
                    end if;
                else
                    oVidOut <= iVidIn;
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


