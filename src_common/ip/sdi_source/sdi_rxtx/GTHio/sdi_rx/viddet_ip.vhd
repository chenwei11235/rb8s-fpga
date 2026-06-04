--
-- Video Detector
--
--    - Supported Video Standard Definitions
--       - D(0) = frame rate indication (1=M, 0=M/1.001)
--       - D(6) = 3G0 Bit Rate indication -> (obtained by 2x the video frame rate or Dual Link)
--       - D(7) = Dual Link indication -> (obtained by 2 channels of video of Std D4..D0)
--   
--    - RefClkSel(2 downto 1) - 000 = 1G5
--                            - 010 = 3G0
--                            - 1XX = SD
--    - RefClkSel(0)          - 1/0 = 148M5/148M3
--
--


--    -- Video Detector Component
--    component viddet_ip 
--    port (
--        Ref27M        : in  std_logic;
--        VidClk        : in  std_logic;
--        Din           : in  std_logic_vector(19 downto 0);
--        DinEn         : in  std_logic;
--        Dout          : out std_logic_vector(19 downto 0);
--        Std           : out std_logic_vector(7 downto 0);
--        EAV           : out std_logic;
--        SAV           : out std_logic;
--        Vbit          : out std_logic;
--        Hbit          : out std_logic;
--        Fbit          : out std_logic;
--        DLvidCh       : out std_logic;
--        RefClkSel     : out std_logic_vector(2 downto 0);
--        vd_pres       : out std_logic;
--        Dbg           : out std_logic_vector (3 downto 0)
--    );
--    end component;



library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

library unisim; 
use unisim.vcomponents.all; 

entity viddet_ip is
    generic(
        gSD_RATE_27M  : boolean:=FALSE                      -- set to TRUE if DinEn is 27M for SD 
        );
    port ( 
        Ref27M        : in  std_logic;
        VidClk        : in  std_logic;
        Din           : in  std_logic_vector(19 downto 0);
        DinEn         : in  std_logic;                      -- 148M/74M/13M5
        Dout          : out std_logic_vector(19 downto 0);
        Std           : out std_logic_vector(7 downto 0);
        EAV           : out std_logic;
        SAV           : out std_logic;
        Vbit          : out std_logic;
        Hbit          : out std_logic;
        Fbit          : out std_logic;
        DLvid         : out std_logic;
        DLvidCh       : out std_logic;
        RefClkSel     : out std_logic_vector(2 downto 0);
        vd_pres       : out std_logic;
        Dbg           : out std_logic_vector (3 downto 0)
    );
end viddet_ip;


architecture A of viddet_ip is

    type D4x20array  is array (0 to 3)  of std_logic_vector(19 downto 0);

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

    constant vidStd_unknown         : std_logic_vector(5 downto 0) := "000000";
    constant vidStd_auto            : std_logic_vector(5 downto 0) := "000000";

    signal ref27m_cnt               : std_logic_vector(2 downto 0);
    signal ref6m75                  : std_logic;
    signal ref6m75_vidclk_d1        : std_logic;
    signal ref6m75_vidclk_d2        : std_logic;
    signal ref6m75_vidclk_up        : std_logic;
    
--    signal sRef27M0d                : std_logic;
--    signal sRef27M1d                : std_logic;
--    signal sVidCnt                  : std_logic_vector(15 downto 0);
--    signal sVidCnt15                : std_logic;
    signal sVidCnt                  : std_logic_vector(18 downto 0);
    signal sVidCntMSB               : std_logic;
    signal sVidCntRst               : std_logic;
    signal s27Mcnt                  : std_logic_vector(15 downto 0);
--    signal sDinEnCnt                : std_logic_vector(3 downto 0);
    signal sDinEnCnt                : std_logic_vector(4 downto 0);
    signal sDinEn3G00               : std_logic;
    signal sDinEn1G50               : std_logic;
    signal sDinSD                   : std_logic;
    signal sDin                     : std_logic_vector(19 downto 0);
    signal sYLow                    : std_logic;
    signal sCLow                    : std_logic;
    signal sYHigh                   : std_logic;
    signal sCHigh                   : std_logic;
    signal sYZeros                  : std_logic_vector(6 downto 0);
    signal sYOnes                   : std_logic_vector(6 downto 0);
    signal sCZeros                  : std_logic_vector(6 downto 0);
    signal sCOnes                   : std_logic_vector(6 downto 0);
    signal sFlag                    : std_logic;
    signal sFlagSD                  : std_logic;
    signal sFlagSL                  : std_logic;
    signal sFlagDL                  : std_logic;
    signal sSAV                     : std_logic;
    signal sEAV                     : std_logic_vector(15 downto 0);
    signal sVbit                    : std_logic;
    signal sVbit1d                  : std_logic;
    signal sFbit                    : std_logic;
    signal sHbit                    : std_logic;
    signal sDLvid                   : std_logic;
    signal sDLvidCh                 : std_logic;
    signal sFrmRst                  : std_logic;
    signal sField                   : std_logic;
    signal sIntlaced                : std_logic;
    signal sEAVcnt                  : std_logic_vector(12 downto 0);
    signal sEAVcntUp                : std_logic_vector(13 downto 0);
    signal sEAVcntDn                : std_logic_vector(12 downto 0);
    signal sEAVcntErr               : std_logic_vector(2 downto 0);
    signal sEAVerr                  : std_logic;
    signal sEAVerrNew               : std_logic;
    signal sEAVerrNew1d             : std_logic;
    signal sEAVerrNew2d             : std_logic;
    signal sEAVerrInc               : std_logic;
    signal sEAVerrFrm               : std_logic;
    signal sEAVcntOvr               : std_logic;
    signal sEAVcntOvr1d             : std_logic;
    signal sLineCntr                : std_logic_vector(11 downto 0);
    signal sLineCnt                 : std_logic_vector(11 downto 0);
    signal sLineCntErr              : std_logic_vector(4 downto 0);
    signal sLineErrSkip             : std_logic;
    signal sLineErrNew              : std_logic;
    signal sLineErrNew1d            : std_logic;
    signal sLineErrNew2d            : std_logic;
    signal sLineErr                 : std_logic;
    signal sEAVerrFrm1d             : std_logic;
    signal sVidPres                 : std_logic;
    signal sHcnt                    : std_logic_vector(12 downto 0);
    signal sVcnt                    : std_logic_vector(11 downto 0);
    signal sHcntErr                 : std_logic_vector(4 downto 0);
    signal sVcntErr                 : std_logic_vector(4 downto 0);
    signal sHcntError               : std_logic;
    signal sVcntError               : std_logic;
    signal sVcntErr525              : std_logic;
    signal sValidData               : std_logic;
    signal sStd                     : std_logic_vector(7 downto 0);
    signal sHcnt2200                : std_logic;
    signal sHcnt2640                : std_logic;
    signal sHcnt2750                : std_logic;
    signal sHcnt1650                : std_logic;
    signal sHcnt1980                : std_logic;
    signal sHcnt3300                : std_logic;
    signal sHcnt3960                : std_logic;
    signal sHcnt4125                : std_logic;
    signal sHcnt2376                : std_logic;
    signal sHcnt1716                : std_logic;
    signal sHcnt1728                : std_logic;
    signal sVcnt1035                : std_logic;
    signal sVcnt1080                : std_logic;
    signal sVcnt720                 : std_logic;
    signal sVcnt487                 : std_logic;
    signal sVcnt576                 : std_logic;
    signal sScanCntr                : std_logic_vector(5 downto 0);
    signal sScanCntRst              : std_logic;
    signal sRefCRX60Sel             : std_logic;
    signal sRefClk27MSel            : std_logic;
    signal sRefClk74MSel            : std_logic;
    signal sRefClk148MSel           : std_logic;
    signal sSTDnoFrmWait            : std_logic;

    signal  Std_i                   : std_logic_vector(7 downto 0);
    signal  Std_i_d                 : std_logic_vector(7 downto 0);
    signal  standard_changed        : std_logic;
    signal  vd_pres_i               :  std_logic;
 
begin

--    -- 27M Clock Reference Check - Check For 148M5 or 148M3
--    process (VidClk)
--    begin
--        if ( VidClk'event and VidClk='1' ) then
--            sVidCnt    <= sVidCnt + 1;
--            sVidCnt15  <= sVidCnt(15);
--            sVidCntRst <= not(sVidCnt(15)) and sVidCnt15;
--        end if;
--    end process;
--    process (VidClk)
--    begin
--        if ( VidClk'event and VidClk='1' ) then
--            sRef27M0d <= Ref27M;
--            sRef27M1d <= sRef27M0d;
--            if ( sVidCntRst='1' ) then
--                s27Mcnt <= "0101110100100011";
--                sRefCRX60Sel <= not(s27Mcnt(15));
--            elsif ( (sRef27M0d xor sRef27M1d)='1' ) then
--                s27Mcnt <= s27Mcnt - 1;
--            end if;
--        end if;
--    end process;
--
--    -- Data Input Detection Based On Input Enable - 3G, 1G5 or SD
--    process (VidClk)
--    begin
--        if ( VidClk'event and VidClk='1' ) then
--            if ( DinEn='1' ) then
--                sDinEnCnt <= (others=>'0');
--                sDinEn3G00 <= not(sDinEnCnt(3)) and not(sDinEnCnt(2)) and not(sDinEnCnt(1)) and not(sDinEnCnt(0));
--                sDinEn1G50 <= not(sDinEnCnt(3)) and not(sDinEnCnt(2)) and not(sDinEnCnt(1)) and     sDinEnCnt(0);
--                sDinSD     <=     sDinEnCnt(3)  or      sDinEnCnt(2);
--            else
--                sDinEnCnt <= sDinEnCnt + 1;
--            end if;
--        end if;
--    end process;

    -- Data Input Rate Detection - 3G, 1G5 or SD
    process(Ref27M)
    begin
        if (Ref27M'event and Ref27M='1') then
            ref27m_cnt  <= ref27m_cnt + '1';
            ref6m75     <= ref27m_cnt(1);
        end if;
    end process;
    
    process(VidClk)
    begin
        if (VidClk'event and VidClk='1') then
            if (DinEn='1') then
                ref6m75_vidclk_d1   <= ref6m75;
                ref6m75_vidclk_d2   <= ref6m75_vidclk_d1;
                ref6m75_vidclk_up   <= ref6m75_vidclk_d1 and (not ref6m75_vidclk_d2);
                -- 3G: 22; HD:11; SD:4
                if (ref6m75_vidclk_up='1') then
                    sDinEnCnt   <= (others=>'0');
                    sDinEn3G00  <= sDinEnCnt(4);                        -- (16,31), 3G;
                    sDinEn1G50  <= not(sDinEnCnt(4)) and sDinEnCnt(3);  -- (8,16),  HD;
                    sDinSD      <= not(sDinEnCnt(4) or sDinEnCnt(3));   -- (0,7),   SD;
                else
                    sDinEnCnt   <= sDinEnCnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    -- 27M Clock Reference Check - Check For 148M5 or 148M3
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if (DinEn='1') then
                sVidCnt    <= sVidCnt + 1;
                if (sDinEn1G50='1') then
                    sVidCntMSB <= sVidCnt(17);
                    sVidCntRst <= not(sVidCnt(17)) and sVidCntMSB;
                else
                    sVidCntMSB <= sVidCnt(18);
                    sVidCntRst <= not(sVidCnt(18)) and sVidCntMSB;
                end if;
            end if;
        end if;
    end process;
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if (DinEn='1') then
                if ( sVidCntRst='1' ) then
                    s27Mcnt     <= "0101110100100011";
                    sRefCRX60Sel<= not(s27Mcnt(15));
                elsif (ref6m75_vidclk_up='1') then
                    s27Mcnt     <= s27Mcnt - '1';
                end if;
            end if;
        end if;
    end process;
    
    -- SAV / EAV Detection
    with Din(19 downto 12) select
       sYLow <= '1' when "00000000",
                '0' when others;
    with Din(19 downto 12) select
       sYHigh <= '1' when "11111111",
                 '0' when others;
    with Din(9 downto 2) select
       sCLow <= '1' when "00000000",
                '0' when others;
    with Din(9 downto 2) select
       sCHigh <= '1' when "11111111",
                 '0' when others;
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                sDin    <= Din;
                sYOnes  <= sYOnes(5 downto 0)  & sYHigh;
                sYZeros <= sYZeros(5 downto 0) & sYLow;
                sCOnes  <= sCOnes(5 downto 0)  & sCHigh;
                sCZeros <= sCZeros(5 downto 0) & sCLow;
                sEAV    <= sEAV(14 downto 0) & (sFlag and sDin(16));      -- 1xx1xxxxxx for eav
                sSAV    <= (sFlag and not sDin(16));                      -- 1xx0xxxxxx for sav
                sFlagDL <= sYOnes(6) and sYOnes(5) and sYZeros(4) and sYZeros(3) and sYZeros(2) and sYZeros(1) and sDin(19) and not(sDinSD);
                if ( sFlag='1' ) then
                    sFbit <= sDin(18);      -- F=0 during field 1,      F=1 during field 2
                    sVbit <= sDin(17);      -- V=0 during active video, V=1 during vertical blank
                    sHbit <= sDin(16);      -- H=0 during active video, H=1 during horizontal blank
                end if;
                sVbit1d  <= sVbit;
            end if;
        end if;
    end process;
    sFlagSD <= sCOnes(1) and sYZeros(1) and sCZeros(0) and sDin(19) and sDinSD when gSD_RATE_27M=FALSE else
               sYOnes(3) and sYZeros(2) and sYZeros(1) and sDin(19) and sDinSD;
    sFlagSL <= sYOnes(3) and sYZeros(2) and sYZeros(1) and sDin(19) and not(sDinSD);
    sFlag   <= sFlagSL or sFlagDL or sFlagSD;
    sFrmRst <= not(sFbit) and sVbit1d and not(sVbit);

    -- Data Output
    Dout <= sDin;
    SAV  <= sSAV;
    EAV  <= sEAV(0);
    Fbit <= sFbit;
    Vbit <= sVbit;
    Hbit <= sHbit;

    -- Check For DL Video And DL Video Channel
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if ( sFlagDL='1' ) then
                    sDLvid <= '1';
                elsif ( sFlagSL='1' or sFlagSD='1' ) then
                    sDLvid <= '0';
                end if;
                if ( sFlag='1' ) then
                    sDLvidCh <= '0';
                else
                    sDLvidCh <= sDLvidCh xor sDLvid;
                end if;
            end if;
        end if;
    end process;
    DLvidCh <= sDLvidCh;
    DLvid   <= sDLvid;
    -- EAV to EAV Count, With 2 Consecutive Error Rejection
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if ( sDLvidCh='0' ) then
                    if( sEAVcntOvr='1' or sEAV(0)='1' ) then
                        sEAVcntUp <= (others=>'0');
                        if ( sEAVerrNew2d='1' and sEAVerrNew1d='1' and sEAVerrNew='1' ) then
                            sEAVcntDn <= sEAVcntUp(12 downto 0);
                            sEAVcnt   <= sEAVcntUp(12 downto 0);
                        else
                            sEAVcntDn <= sEAVcnt;
                        end if;
                        sEAVerrNew1d <= sEAVerrNew;
                        sEAVerrNew2d <= sEAVerrNew1d;
                        sEAVerr      <= sEAVerrNew2d and sEAVerrNew1d and sEAVerrNew;
                    else
                        sEAVcntUp <= sEAVcntUp + 1;
                        sEAVcntDn <= sEAVcntDn - 1;
                    end if;
                    sEAVcntErr(2) <= sEAVcntDn(12) or sEAVcntDn(11) or sEAVcntDn(10) or sEAVcntDn(9);
                    sEAVcntErr(1) <= sEAVcntDn(8) or sEAVcntDn(7) or sEAVcntDn(6) or sEAVcntDn(5) or sEAVcntDn(4);
                    sEAVcntErr(0) <= sEAVcntDn(3) or sEAVcntDn(2) or sEAVcntDn(1) or not(sEAVcntDn(0));
                end if;
                sEAVcntOvr1d <= sEAVcntOvr;
                sEAVerrInc   <= sEAVcntOvr1d or (sEAV(1) and sEAVerr);
            end if;
        end if;
    end process;
    sEAVcntOvr <= sEAVcntUp(13);
    sEAVerrNew <= sEAVcntErr(0) or sEAVcntErr(1) or sEAVcntErr(2) or sEAVcntOvr;
    
    -- EAV Count Error Frame
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if( sFrmRst='1' ) then
                    sEAVerrFrm   <= '0';
                    sEAVerrFrm1d <= sEAVerrFrm;
                elsif ( sEAVerrNew='1' and (sEAVcntOvr='1' or sEAV(0)='1') ) then
                    sEAVerrFrm   <= '1';
                end if;
            end if;
        end if;
    end process;
    sLineErrSkip <= sEAVerrFrm1d and not(sEAVerrFrm);

    -- Active Line Count, With 2 Error Rejection
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if( sFrmRst='1' or sEAVerr='1' ) then
                    sLineCntr <= (others=>'0');
                    if ( sLineErrNew2d='1' and sLineErrNew1d='1' and sLineErrNew='1' ) then
                        sLineCnt <= sLineCntr;
                    end if;
                    sLineErrNew1d <= sLineErrNew;
                    sLineErrNew2d <= sLineErrNew1d;
                    sLineErr      <= sLineErrNew2d and sLineErrNew1d and sLineErrNew;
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
    sLineErrNew <= sLineCntErr(4) or sEAVerrFrm or sEAVerr;

    -- Interlaced/Progressive
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if( sFrmRst='1' ) then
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
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if ( sEAV(1)='1' ) then
                    sHcnt <= "0100010010111";   --> 2200-1  1035i 30, 1080p 30, 1080i 30
                    sVcnt <= "010000001010";    --> 1035-1  1035
                elsif( sEAV(2)='1' ) then
                    sHcnt <= "0101001001111";   --> 2640-1  1080i 25, 1080p 25, 1080psf 25
                    sVcnt <= "010000110111";    --> 1080-1  1080
                elsif ( sEAV(3)='1' ) then
                    sHcnt <= "0101010111101";   --> 2750-1  1080p 24, 1080psf 24
                    sVcnt <= "001011001111";    -->  720-1  720
                elsif ( sEAV(4)='1' ) then
                    sHcnt <= "0011001110001";   --> 1650-1  720p 60
                    sVcnt <= "000111100110";    -->  487-1  487 (Variable to 507)
                elsif ( sEAV(5)='1' ) then
                    sHcnt <= "0011110111011";   --> 1980-1  720p 50
                    sVcnt <= "001000111111";    -->  576-1  576
                elsif ( sEAV(6)='1' ) then
                    sHcnt <= "0110011100011";   --> 3300-1  720p 30
                elsif ( sEAV(7)='1' ) then
                    sHcnt <= "0111101110111";   --> 3960-1  720p 25
                elsif ( sEAV(8)='1' ) then
                    sHcnt <= "1000000011100";   --> 4125-1  720p 24
                elsif ( sEAV(9)='1' ) then
                    sHcnt <= "0100101000111";   --> 2376-1  1080i 25(295M), 1080p 25(295M)
                elsif ( sEAV(10)='1' ) then
                    if (gSD_RATE_27M=FALSE) then
                        sHcnt <= "0001101011001";   --> 858-1  487i 30
                    else
                        sHcnt <= "0011010110011";   --> 1716-1
                    end if;
                elsif ( sEAV(11)='1' ) then
                    if (gSD_RATE_27M=FALSE) then
                        sHcnt <= "0001101011111";   --> 864-1  576i 25
                    else
                        sHcnt <= "0011010111111";   --> 1728-1
                    end if;
                end if;
            end if;
        end if;
    end process;

    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                sHcntErr(4) <= (sEAVcnt(12) xor sHcnt(12)) or (sEAVcnt(11) xor sHcnt(11)) or (sEAVcnt(10) xor sHcnt(10));
                sHcntErr(3) <= (sEAVcnt(9)  xor sHcnt(9))  or (sEAVcnt(8)  xor sHcnt(8))  or (sEAVcnt(7)  xor sHcnt(7));
                sHcntErr(2) <= (sEAVcnt(6)  xor sHcnt(6))  or (sEAVcnt(5)  xor sHcnt(5))  or (sEAVcnt(4)  xor sHcnt(4));
                sHcntErr(1) <= (sEAVcnt(3)  xor sHcnt(3))  or (sEAVcnt(2)  xor sHcnt(2))  or (sEAVcnt(1)  xor sHcnt(1));
                sHcntErr(0) <= (sEAVcnt(0)  xor sHcnt(0))  or sEAVerr;

                sVcntErr(4) <= (sLineCnt(11) xor sVcnt(11)) or (sLineCnt(10) xor sVcnt(10)) or (sLineCnt(9) xor sVcnt(9));
                sVcntErr(3) <= (sLineCnt(8) xor sVcnt(8))   or (sLineCnt(7)  xor sVcnt(7));
                sVcntErr(2) <= (sLineCnt(6) xor sVcnt(6))   or (sLineCnt(5) xor sVcnt(5))   or sLineErr;
                sVcntErr(1) <= (sLineCnt(4)  xor sVcnt(4))  or (sLineCnt(3) xor sVcnt(3))   or (sLineCnt(2) xor sVcnt(2)); 
                sVcntErr(0) <= (sLineCnt(1)  xor sVcnt(1))  or (sLineCnt(0) xor sVcnt(0));
            end if;
        end if;
    end process;
    sHcntError  <= sHcntErr(4) or sHcntErr(3) or sHcntErr(2) or sHcntErr(1) or sHcntErr(0);
    sVcntError  <= sVcntErr(4) or sVcntErr(3) or sVcntErr(2) or sVcntErr(1) or sVcntErr(0);
    sVcntErr525 <= sVcntErr(4) or sVcntErr(3) or sVcntErr(2);

    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if ( sEAV(3)='1' ) then
                    sHcnt2200 <= not(sHcntError);
                    sVcnt1035 <= not(sVcntError);
                elsif ( sEAV(4) = '1' ) then
                    sHcnt2640 <= not(sHcntError);
                    sVcnt1080 <= not(sVcntError);
                elsif ( sEAV(5) = '1' ) then
                    sHcnt2750 <= not(sHcntError);
                    sVcnt720  <= not(sVcntError);
                elsif ( sEAV(6) = '1' ) then
                    sHcnt1650 <= not(sHcntError);
                    sVcnt487  <= not(sVcntErr525);
                elsif ( sEAV(7) = '1' ) then
                    sHcnt1980 <= not(sHcntError);
                    sVcnt576  <= not(sVcntError);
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
                if ( sEAV(14)='1' ) then
                    sSTDnoFrmWait <= sHcnt1650 or sHcnt1980 or sHcnt3300 or sHcnt3960 or sHcnt4125 or sHcnt1716 or sHcnt1728;
                end if;
            end if;
        end if;
    end process;

    process (VidClk)
    begin
        if ( VidClk'event and VidClk = '1' ) then
            if ( DinEn='1' ) then
                if ( sEAV(14)='1' ) then
                    if ( sHcnt2200='1' and sVcnt1035='1' and sIntlaced='1' ) then
                        if ( sRefCRX60Sel='0' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1035i_29;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1035i_30;
                        end if;
                    elsif ( sHcnt2200='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            if ( sRefCRX60Sel='0' ) then
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080i_29;
                            else
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080i_30;
                            end if;
                        else
                            if ( sRefCRX60Sel='0' ) then
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_29;
                            else
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_30;
                            end if;
                        end if;
                    elsif ( sHcnt2376='1' and sVcnt1080='1' and sRefCRX60Sel='1' ) then
                        if ( sIntlaced='1' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1080i_25_295M;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_25_295M;
                        end if;
                    elsif ( sHcnt2640='1' and sVcnt1080='1' and sRefCRX60Sel='1' ) then
                        if ( sIntlaced='1' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1080i_25;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_25;
                        end if;
                    elsif ( sHcnt2750='1' and sVcnt1080='1' ) then
                        if ( sIntlaced='1' ) then
                            if ( sRefCRX60Sel='0' ) then
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080psf_23;
                            else
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080psf_24;
                            end if;
                        else
                            if ( sRefCRX60Sel='0' ) then
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_23;
                            else
                                sStd <= sDLvid & sDinEn3G00 & vidStd_1080p_24;
                            end if;
                        end if;
                    elsif ( sHcnt1650='1' ) then
                        if ( sRefCRX60Sel='0' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_59;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_60;
                        end if;
                    elsif ( sHcnt1980='1' and sRefCRX60Sel='1' ) then
                        sStd <= sDLvid & sDinEn3G00 & vidStd_720p_50;
                    elsif ( sHcnt3300='1' ) then
                        if ( sRefCRX60Sel='0' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_29;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_30;
                        end if;
                    elsif ( sHcnt3960='1' and sRefCRX60Sel='1' ) then
                        sStd <= sDLvid & sDinEn3G00 & vidStd_720p_25;
                    elsif ( sHcnt4125='1' ) then
                        if ( sRefCRX60Sel='0' ) then
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_23;
                        else
                            sStd <= sDLvid & sDinEn3G00 & vidStd_720p_24;
                        end if;
                    elsif ( sHcnt1716='1' ) then
                        sStd <= sDLvid & sDinEn3G00 & vidStd_SD_525;
                    elsif ( sHcnt1728='1' ) then
                        sStd <= sDLvid & sDinEn3G00 & vidStd_SD_625;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Video Present and Stanadard
    process (VidClk)
    begin
        if ( VidClk'event and VidClk = '1' ) then
            if ( DinEn='1' ) then
                sVidPres <= not(sEAVerr) and ( not(sLineErr) ) ;-- or sEAVerrFrm or sEAVerrFrm1d));-- or sSTDnoFrmWait );
            end if;
        end if;
    end process;
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            standard_changed <= (Std_i(7) XOR Std_i_d(7)) OR (Std_i(6) XOR Std_i_d(6)) OR (Std_i(5) XOR Std_i_d(5)) OR (Std_i(4) XOR Std_i_d(4)) OR
                                (Std_i(3) XOR Std_i_d(3)) OR (Std_i(2) XOR Std_i_d(2)) OR (Std_i(1) XOR Std_i_d(1)) OR (Std_i(0) XOR Std_i_d(0)); 
            Std_i_d <= Std_i;
            if ( sVidPres='1' and DinEn='1' and sEAV(15)='1' ) then
                Std_i <= sStd;
                vd_pres_i <= '1';
            elsif ( sVidPres='0' and DinEn='1' ) then
                vd_pres_i <= '0';
            end if;
        end if;
    end process;
    
    vd_pres <= vd_pres_i;
    Std     <= Std_i;

    -- Auto Scan Control
    process (VidClk)
    begin
        if ( VidClk'event and VidClk='1' ) then
            if ( DinEn='1' ) then
                if( sEAVerrInc='1' ) then
                    if ( sScanCntRst='1' ) then
                        sScanCntr <= "000000";
                    else
                        sScanCntr <= sScanCntr + 1;
                    end if;
                elsif ( sVidPres='1' ) then
                    sScanCntr(2 downto 0) <= "000";
                end if;
            end if;
        end if;
    end process;
    sScanCntRst <= '1' when sScanCntr="100111" else '0';
    RefclkSel   <= sScanCntr(5 downto 3);

      -- Debug
    Dbg(0) <= sVidPres;
    Dbg(1) <= sRefCRX60Sel;
    Dbg(2) <= sEAVerrInc;
    Dbg(3) <= sEAVcntOvr1d;
--        Dbg(4) <= sEAV(0);
--        Dbg(5) <= sScanCntr(0);
--        Dbg(6) <= sScanCntr(3);
--        Dbg(7) <= vd_pres_i;--sScanCntRst;
--        Dbg(8) <= sFrmRst;     
--        Dbg(9) <= standard_changed;
--        Dbg(10) <= sEAVerr;
--        Dbg(11) <= sLineErr;
--        Dbg(12) <= sEAVerrFrm;
--        Dbg(13) <= sEAVerrFrm1d;
--        Dbg(14) <= sSTDnoFrmWait;
--        Dbg(15) <= sLineErrNew;
--        Dbg(16) <= sLineCntErr(0);
--        Dbg(17) <= sLineErrSkip;
--        Dbg(18) <= sLineCntr(7);
--        Dbg(19) <= sLineCntErr(4);
--        Dbg(20) <= sLineCntErr(0);
--        Dbg(21) <= sLineErrSkip;
--        Dbg(22) <= sLineCntr(7);
--        Dbg(23) <= sLineCntErr(4);
--        Dbg(29 downto 24) <= (others => '0');
    
end A;


