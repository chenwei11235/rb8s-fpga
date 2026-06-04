
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3GLocalPkg.all;


entity AudEmbDTO3G is
    port (   
        iDARSrst     : in  std_logic;
        iDarsFrm     : in  std_logic_vector(3 downto 0);
        iStd         : in  std_logic_vector(7 downto 0);
        iAudClk      : in  std_logic;
        iLRclk       : in  std_logic;
        iEAVerr      : in  std_logic;
        iEAV         : in  std_logic;
        iClk         : in  std_logic;
        iClkEn       : in  std_logic;
        iVcnt        : in  std_logic_vector(10 downto 0);
        iVcntInc     : in  std_logic;
        iSmplCntDec  : in  std_logic_vector(3 downto 0);
        oAudWrEn     : out std_logic;
        oYsmpls      : out std_logic_vector(3 downto 0);
        oCsmpls      : out D4x3array;
        oDebug       : out std_logic_vector(9 downto 0)
    );
end AudEmbDTO3G;


architecture RTL of AudEmbDTO3G is

    type D4x20array is array (0 to 3) of std_logic_vector(19 downto 0);
    type D4x5array  is array (0 to 3) of std_logic_vector(4 downto 0);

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

    signal sSDstd                   : std_logic;
    signal sSmplsPerLine            : std_logic_vector(2 downto 0);
    signal sAdd                     : std_logic_vector(2 downto 0);
    signal sLine_005                : std_logic;
    signal sLine_006                : std_logic;
    signal sLine_007                : std_logic;
    signal sLine_008                : std_logic;
    signal sLine_009                : std_logic;
    signal sLine_010                : std_logic;
    signal sLine_011                : std_logic;
    signal sLine_272                : std_logic;
    signal sLine_273                : std_logic;
    signal sLine_274                : std_logic;
    signal sLine_318                : std_logic;
    signal sLine_319                : std_logic;
    signal sLine_320                : std_logic;
    signal sLine_570                : std_logic;
    signal sLine_571                : std_logic;
    signal sLine005                 : std_logic;
    signal sLine006                 : std_logic;
    signal sLine007                 : std_logic;
    signal sLine008                 : std_logic;
    signal sLine009                 : std_logic;
    signal sLine010                 : std_logic;
    signal sLine011                 : std_logic;
    signal sLine272                 : std_logic;
    signal sLine273                 : std_logic;
    signal sLine274                 : std_logic;
    signal sLine318                 : std_logic;
    signal sLine319                 : std_logic;
    signal sLine320                 : std_logic;
    signal sLine570                 : std_logic;
    signal sLine571                 : std_logic;
    signal sLineSel                 : std_logic_vector(3 downto 0);
    signal sNoSmplLine              : std_logic;
    signal sNoSmpls                 : std_logic;
    signal sDarsRst                 : std_logic;
    signal sLRclkRst                : std_logic;
    signal sAudClkWndw              : std_logic;
    signal sAudClkCnt               : std_logic_vector(9 downto 0);
    signal sLRclk                   : std_logic;
    signal sAudLRclk0d              : std_logic;
    signal sAudLRclk1d              : std_logic;
    signal sAudWrEn                 : std_logic;
	signal sEAVaudWrEn              : std_logic;
    signal sTxSmpls                 : D4x3array;
    signal sTxSmplsEn               : std_logic_vector(3 downto 0);
    signal sBufSmpls                : D4x5array;
    signal sBufSmplsEmpty           : std_logic_vector(3 downto 0);
    
    attribute TIG                    : string;
    attribute TIG of sSDstd          : signal is "true";
    attribute TIG of sSmplsPerLine   : signal is "true";
    attribute TIG of sAdd            : signal is "true";
    attribute TIG of sLineSel        : signal is "true";

begin

    -- SD Standard Detection
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            sSDstd <= not(iStd(6)) and not(iStd(5)) and iStd(4) and not(iStd(3)) and not(iStd(2)) and not(iStd(1));
        end if;
    end process;

    -- Integer Number of Samples Per Video Line
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            case iStd(5 downto 0) is
                when vidStd_SD_525 =>
                    sSmplsPerLine <= "011";
                when vidStd_SD_625 =>
                    sSmplsPerLine <= "011";
                when vidStd_1035i_30 =>
                    sSmplsPerLine <= "001";
                when vidStd_1035i_29 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080i_30 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080i_29 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080i_25 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080i_25_295M =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_30 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_29 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_25 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_25_295M =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_24 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080p_23 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080psf_24 =>
                    sSmplsPerLine <= "001";
                when vidStd_1080psf_23 =>
                    sSmplsPerLine <= "001";
                when vidStd_720p_60 =>
                    sSmplsPerLine <= "001";
                when vidStd_720p_59 =>
                    sSmplsPerLine <= "001";
                when vidStd_720p_50 =>
                    sSmplsPerLine <= "001";
                when vidStd_720p_30 =>
                    sSmplsPerLine <= "010";
                when vidStd_720p_29 =>
                    sSmplsPerLine <= "010";
                when vidStd_720p_25 =>
                    sSmplsPerLine <= "010";
                when vidStd_720p_24 =>
                    sSmplsPerLine <= "010";
                when vidStd_720p_23 =>
                    sSmplsPerLine <= "010";
                when others =>
                    null;
            end case;
            -- Max Sample To Add
			if ( iStd(6)='1' ) then
                sAdd <= ('0' & sSmplsPerLine(2 downto 1)) + 1;
            else
                sAdd <= sSmplsPerLine + 1;
            end if;
        end if;
    end process;


    -- Video Line Numbers
    sLine_005 <= '1' when iVcnt="0000000101" else '0';
    sLine_006 <= '1' when iVcnt="0000000110" else '0';
    sLine_007 <= '1' when iVcnt="0000000111" else '0';
    sLine_008 <= '1' when iVcnt="0000001000" else '0';
    sLine_009 <= '1' when iVcnt="0000001001" else '0';
    sLine_010 <= '1' when iVcnt="0000001010" else '0';
    sLine_011 <= '1' when iVcnt="0000001011" else '0';
    sLine_272 <= '1' when iVcnt="0100010000" else '0';
    sLine_273 <= '1' when iVcnt="0100010001" else '0';
    sLine_274 <= '1' when iVcnt="0100010010" else '0';
    sLine_318 <= '1' when iVcnt="0100111110" else '0';
    sLine_319 <= '1' when iVcnt="0100111111" else '0';
    sLine_320 <= '1' when iVcnt="0101000000" else '0';
    sLine_570 <= '1' when iVcnt="1000111010" else '0';
    sLine_571 <= '1' when iVcnt="1000111011" else '0';
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iClkEn='1' ) then
                sLine005 <= sLine_005;
                sLine006 <= sLine_006;
                sLine007 <= sLine_007;
                sLine008 <= sLine_008;
                sLine009 <= sLine_009;
                sLine010 <= sLine_010;
                sLine011 <= sLine_011;
                sLine272 <= sLine_272;
                sLine273 <= sLine_273;
                sLine274 <= sLine_274;
                sLine318 <= sLine_318;
                sLine319 <= sLine_319;
                sLine320 <= sLine_320;
                sLine570 <= sLine_570;
                sLine571 <= sLine_571;
            end if;
        end if;
    end process;


    -- Switching Line / EDH  Line,  Audio Sample Accumulation Control for No Embedding on Next Line
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( sSDstd='1' ) then                         -- 525 / 625 Lines
                sLineSel <= "00" & iStd(0) & not(iStd(0));
            elsif ( iStd(5 downto 3)="001" ) then           -- 1080i Lines
                sLineSel <= "0100";
            else                                           -- 1080p Lines / 720 p Lines
                sLineSel <= "1000";
            end if;
        end if;
    end process;
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iClkEn='1' ) then
                if ( sLineSel(0)='1' ) then                    -- 525 Lines
                    sNoSmplLine <= sLine009 or sLine010 or sLine011 or sLine272 or sLine273 or sLine274;
                elsif ( sLineSel(1)='1' ) then                 -- 625 Lines
                    sNoSmplLine <= sLine005 or sLine006 or sLine007 or sLine318 or sLine319 or sLine320;
                elsif ( sLineSel(2)='1' ) then
                    sNoSmplLine <= sLine008 or sLine570;       -- 1080i Lines
                else
                    sNoSmplLine <= sLine008;                   -- 1080p Lines / 720p Lines
                end if;
            end if;
        end if;
    end process;

    
    -- LR Clock Generation - Fixed wrt Video
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iClkEn='1' ) then
                if ( iDARSrst='1' ) then
                    sDarsRst <= '1';
                elsif ( iEAV='1' ) then
                    sDarsRst <= '0';
                end if;
                   sLRclkRst <= sDarsRst and iEAV and sAudClkWndw and not(iEAVerr);
            end if;
        end if;
    end process;
    process (iAudClk,sLRclkRst)
    begin
        if ( sLRclkRst='1' ) then
            sAudClkCnt <= "1111100100";
        elsif ( iAudClk'event and iAudClk='1' ) then
            sAudClkCnt <= sAudClkCnt + 1;
        end if;
    end process;
    process (iAudClk)
    begin
        if ( iAudClk'event and iAudClk='1' ) then
            sAudClkWndw <= not(sAudClkCnt(9)) or not(sAudClkCnt(8)) or not(sAudClkCnt(7)) or not(sAudClkCnt(6)) or 
                           not(sAudClkCnt(5)) or sAudClkCnt(4) or sAudClkCnt(3) or sAudClkCnt(2);
        end if;
    end process;
    sLRclk <= sAudClkCnt(9);

    -- Audio Write Enable
    process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iClkEn='1' ) then
                sAudLRclk0d <= sLRclk;
                sAudLRclk1d <= sAudLRclk0d;
            end if;
        end if;
    end process;
    sAudWrEn <= not(sAudLRclk0d) and sAudLRclk1d;
    oAudWrEn  <= sAudWrEn;

    
    -- Input Audio Sample Count Calculations
    -- Avoid Audio WrEn on EAV
	process(iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iClkEn='1' ) then
			    sEAVaudWrEn <= iEAV and sAudWrEn;
            end if;
        end if;
    end process;
    sNoSmpls <= iEAVerr or sNoSmplLine;

    -- Tx Sample and Buffer Count
    SMPLSGEN: for i in 0 to 3 generate
        process(iClk)
        begin
            if ( iClk'event and iClk='1' ) then
                if ( iClkEn='1' ) then
                    if ( iEAV='1' ) then
                        if ( sDarsRst='1' and iEAVerr='0' ) then
                            sTxSmpls(i)  <= "00" & iSmplCntDec(i);
                            sBufSmpls(i) <= "00000";
                        elsif ( sNoSmpls='1' ) then
                            if ( iSmplCntDec(i)='1' ) then
                                if ( sTxSmplsEn(i)='1' ) then
                                    sTxSmpls(i)  <= sTxSmpls(i) + 1;
                                else
                                    sBufSmpls(i) <= sBufSmpls(i) + 1;
                                end if;
                            end if;
                        elsif ( iSmplCntDec(i)='1' ) then
                            sTxSmpls(i)  <= "001";
                            sBufSmpls(i) <= sBufSmpls(i);
                        elsif ( sBufSmplsEmpty(i)='0' ) then
                            sTxSmpls(i)  <= "001";
                            sBufSmpls(i) <= sBufSmpls(i) - 1;
                        else
                            sTxSmpls(i)  <= "000";
                            sBufSmpls(i) <= sBufSmpls(i);
                        end if;
                    elsif ( sEAVaudWrEn='1' or sAudWrEn='1' ) then
                        if ( sTxSmplsEn(i)='1' ) then
                            sTxSmpls(i)  <= sTxSmpls(i) + 1;
                        else
                            sBufSmpls(i) <= sBufSmpls(i) + 1;
                        end if;
                    end if;
                end if;
            end if;
        end process;
        sTxSmplsEn(i) <= (sAdd(2) xor sTxSmpls(i)(2)) or (sAdd(1) xor sTxSmpls(i)(1)) or (sAdd(0) xor sTxSmpls(i)(0));
        sBufSmplsEmpty(i) <= '1' when sBufSmpls(i)="00000" else '0';
    end generate;
    
    
    -- Sample Count Output - sampled on EAV pulse
    SMPLCNT: for i in 0 to 3 generate
        oCsmpls(i) <= sTxSmpls(i) when sNoSmpls='0' else "000";
        oYsmpls(i) <= sLine009 when sLineSel(2)='0' else (sLine009 or sLine571);
    end generate;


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


