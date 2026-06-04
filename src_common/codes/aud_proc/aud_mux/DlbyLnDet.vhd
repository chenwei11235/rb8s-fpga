
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
library work;
use work.AudEmb3GLocalPkg.all;


entity DlbyLnDet is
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
        iEmbGrpOvrC         : in  std_logic;                        -- Overwrite embedded group flag
        oDlbyELinEmb        : out D8x11array;                       -- Embedded Dolby E Line Number
        oDbg                : out std_logic_vector(9 downto 0)
    );
end DlbyLnDet;


architecture RTL of DlbyLnDet is

    signal sAudZbit        : std_logic_vector(15 downto 0);
    signal sAudnPCMbit     : std_logic_vector(15 downto 0);
    signal sFrmCnt         : std_logic_vector(3 downto 0);
    signal sFrmCntRst      : std_logic;
    signal sSDstd          : std_logic;
    signal sDataNoRst      : std_logic;
    signal sHDclk1d        : std_logic;
    signal sHDclk2d        : std_logic;
    signal sHDclk3d        : std_logic;
    signal sHDdatCnt       : std_logic_vector(4 downto 0);
    signal sADataC         : std_logic;
    signal sADataC1d       : std_logic;
    signal sFlgsVald       : std_logic;
    signal sDataNo         : std_logic_vector(1 downto 0);
    signal sChNo           : std_logic_vector(1 downto 0);
    signal sFlgGrp         : std_logic_vector(2 downto 0);
    signal sSD_Flg24A      : std_logic_vector(2 downto 0);
    signal sSD_Flg24B      : std_logic_vector(2 downto 0);
    signal sSD_Flg20A      : std_logic_vector(2 downto 0);
    signal sSD_Flg20B      : std_logic_vector(2 downto 0);
    signal sSD_Flg16A      : std_logic_vector(2 downto 0);
    signal sSD_Flg16B      : std_logic_vector(2 downto 0);
    signal sSD_FlgDbE      : std_logic_vector(2 downto 0);
    signal sSDFlg24A       : std_logic_vector(2 downto 0);
    signal sSDFlg24B       : std_logic_vector(2 downto 0);
    signal sSDFlg20A       : std_logic_vector(2 downto 0);
    signal sSDFlg20B       : std_logic_vector(2 downto 0);
    signal sSDFlg16A       : std_logic_vector(2 downto 0);
    signal sSDFlg16B       : std_logic_vector(2 downto 0);
    signal sSDFlgDbE       : std_logic_vector(2 downto 0);
    signal sHD_Flg24A      : std_logic_vector(3 downto 0);
    signal sHD_Flg24B      : std_logic_vector(3 downto 0);
    signal sHD_Flg20A      : std_logic_vector(3 downto 0);
    signal sHD_Flg20B      : std_logic_vector(3 downto 0);
    signal sHD_Flg16A      : std_logic_vector(3 downto 0);
    signal sHD_Flg16B      : std_logic_vector(3 downto 0);
    signal sHD_FlgDbE      : std_logic_vector(3 downto 0);
    signal sHDFlg24A       : std_logic_vector(3 downto 0);
    signal sHDFlg24B       : std_logic_vector(3 downto 0);
    signal sHDFlg20A       : std_logic_vector(3 downto 0);
    signal sHDFlg20B       : std_logic_vector(3 downto 0);
    signal sHDFlg16A       : std_logic_vector(3 downto 0);
    signal sHDFlg16B       : std_logic_vector(3 downto 0);
    signal sHDFlgDbE       : std_logic_vector(3 downto 0);
    signal sFlag24         : std_logic_vector(7 downto 0);
    signal sFlag20         : std_logic_vector(7 downto 0);
    signal sFlag16         : std_logic_vector(7 downto 0);
    signal sFlagDbE        : std_logic_vector(3 downto 0);
    signal sFlgWrd1        : std_logic;
    signal sFlgWrd2        : std_logic;
    signal sFlgWrd3        : std_logic;
    signal sFlgWrd4        : std_logic;
    signal sFlgWrd5        : std_logic;
    signal sFlgWrd6        : std_logic;
    signal sFlgWrd7        : std_logic;
    signal sFlgWrd8        : std_logic_vector(7 downto 0);
    signal sFlgWrd9        : std_logic;
    signal sFlgWrd10       : std_logic;
    signal sFlgWrd11       : std_logic;
    signal sFlgWrd12       : std_logic;
    signal sFlg_Wrd        : std_logic;
    signal sFlgWrd         : std_logic_vector(7 downto 0);
    signal sFlgWrdVal      : std_logic_vector(7 downto 0);
    signal sLinEmbRst      : std_logic_vector(7 downto 0);
    signal sDlbyELinEmbRst : std_logic_vector(7 downto 0);

    attribute TIG              : string;
    attribute TIG of sSDstd    : signal is "true";


begin

    -- Input Non-Audio C-bit
    process (iAudClk)
    begin
        if ( iAudClk'event and iAudClk='1' ) then
            if ( iAudValid='1' ) then
                sAudZbit(conv_integer(iAudCh)) <= iZbit;
                if ( sAudZbit(conv_integer(iAudCh))='1' ) then
                    sAudnPCMbit(conv_integer(iAudCh)) <= iCbit;
                end if;
            end if;
        end if;
    end process;

    -- Frame Count Reset - Line Number Update Rate
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( iFrmRst='1' ) then
                    sFrmCnt <= sFrmCnt + 1;
                end if;
                sFrmCntRst <= iFrmRst and sFrmCnt(3) and sFrmCnt(2) and sFrmCnt(1) and sFrmCnt(0);
            end if;
        end if;
    end process;

    -- SD Standard Detection
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            sSDstd <= not(iStd(6)) and not(iStd(5)) and iStd(4) and not(iStd(3)) and not(iStd(2)) and not(iStd(1));
        end if;
    end process;

    -- HD/SD Embedded Audio Data, wrt VidIn
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sHDclk1d <= iADCntC and not(sSDstd);
                sHDclk2d <= sHDclk1d;
                sHDclk3d <= sHDclk2d;
                if ( sHDclk2d='1' or sSDstd='1' ) then
                    sHDdatCnt <= "00000";
                elsif ( sHDdatCnt(4)='0' ) then
                    sHDdatCnt <= sHDdatCnt + 1;
                end if;
            end if;
        end if;
    end process;
    sADataC <= iADataC and not(sHDdatCnt(4));

    -- VidIn, Data Number In Audio Data Group
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sADataC='1' ) then
                    if ( iEmbGrpC(6)='1' ) then
                        if ( sDataNoRst='1' ) then
                            sDataNo <= "00";
                        else
                            sDataNo <= sDataNo + 1;
                        end if;
                    else
                        sDataNo <= "00";
                    end if;
                else
                    sDataNo <= "00";
                end if;
            end if;
        end if;
    end process;
    sDataNoRst <= sDataNo(1) and (sDataNo(0) or sSDstd);

    -- Group Channel Number, 1 clk delayed wrt VidIn
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sADataC='1' ) then
                    if ( sDataNo="00" ) then
                        if ( iEmbGrpC(6)='1' ) then
                            if ( sSDstd='1' ) then
                                sChNo <= iVid(2 downto 1);
                            else
                                if ( sHDclk3d='1' ) then
                                    sChNo <= "00";
                                else
                                    sChNo <= sChNo + 1;
                                end if;
                            end if;
                        elsif ( iEmbGrpC(5)='1' ) then
                            sChNo <= iVid(8) & '0';
                        else
                            sChNo <= "00";
                        end if;
                    end if;
                else
                    sChNo <= "00";
                end if;
            end if;
        end if;
    end process;


    -- SD Dolby E Start Flag
    -- 24 Bit Data
    sSD_Flg24A(0) <= '1' when iVid(8 downto 3)="000111"    else '0';
    sSD_Flg24A(1) <= '1' when iVid(8 downto 0)="110111110" else '0';
    sSD_Flg24A(2) <= '1' when iVid(4 downto 0)="10010"     else '0';
    sSD_Flg24B(0) <= '1' when iVid(8 downto 3)="100001"    else '0';
    sSD_Flg24B(1) <= '1' when iVid(8 downto 0)="101010011" else '0';
    sSD_Flg24B(2) <= '1' when iVid(4 downto 0)="10100"     else '0';
    -- 20 Bit Data
    sSD_Flg20A(0) <= '1' when iVid(8 downto 3)="110010"    else '0';
    sSD_Flg20A(1) <= '1' when iVid(8 downto 0)="111100001" else '0';
    sSD_Flg20A(2) <= '1' when iVid(4 downto 0)="01101"     else '0';
    sSD_Flg20B(0) <= '1' when iVid(8 downto 3)="011111"    else '0';
    sSD_Flg20B(1) <= '1' when iVid(8 downto 0)="100111000" else '0';
    sSD_Flg20B(2) <= '1' when iVid(4 downto 0)="01010"     else '0';
    -- 16 Bit Data
    sSD_Flg16A(0) <= '1' when iVid(8 downto 7)="10"        else '0';
    sSD_Flg16A(1) <= '1' when iVid(8 downto 0)="000011100" else '0';
    sSD_Flg16A(2) <= '1' when iVid(4 downto 0)="11111"     else '0';
    sSD_Flg16B(0) <= '1' when iVid(8 downto 7)="11"        else '0';
    sSD_Flg16B(1) <= '1' when iVid(8 downto 0)="110000111" else '0';
    sSD_Flg16B(2) <= '1' when iVid(4 downto 0)="01001"     else '0';
    -- Dolby E Data Only
    sSD_FlgDbE(0) <= '1' when iVid(8 downto 7)="00"        else '0';
    sSD_FlgDbE(1) <= '1' when (iVid(8 downto 6)="000" and iVid(2 downto 0)="111") else '0';
    sSD_FlgDbE(2) <= '1' when iVid(4 downto 0)="00000"     else '0';
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sSDFlg24A <= sSD_Flg24A;
                sSDFlg24B <= sSD_Flg24B;
                sSDFlg20A <= sSD_Flg20A;
                sSDFlg20B <= sSD_Flg20B;
                sSDFlg16A <= sSD_Flg16A;
                sSDFlg16B <= sSD_Flg16B;
                sSDFlgDbE <= sSD_FlgDbE;
            end if;
        end if;
    end process;

    -- HD Dolby E Start Flag
    -- 24 Bit Data
    sHD_Flg24A(0) <= '1' when iVid(7 downto 4)="0010"      else '0';
    sHD_Flg24A(1) <= '1' when iVid(7 downto 0)="10000111"  else '0';
    sHD_Flg24A(2) <= '1' when iVid(7 downto 0)="01101111"  else '0';
    sHD_Flg24A(3) <= '1' when iVid(3 downto 0)="1001"      else '0';
    sHD_Flg24B(0) <= '1' when iVid(7 downto 4)="1111"      else '0';
    sHD_Flg24B(1) <= '1' when iVid(7 downto 0)="11100001"  else '0';
    sHD_Flg24B(2) <= '1' when iVid(7 downto 0)="01010100"  else '0';
    sHD_Flg24B(3) <= '1' when iVid(3 downto 0)="1010"      else '0';
    -- 20 Bit Data
    sHD_Flg20A(0) <= '1';
    sHD_Flg20A(1) <= '1' when iVid(7 downto 0)="01110010"  else '0';
    sHD_Flg20A(2) <= '1' when iVid(7 downto 0)="11111000"  else '0';
    sHD_Flg20A(3) <= '1' when iVid(3 downto 0)="0110"      else '0';
    sHD_Flg20B(0) <= '1';
    sHD_Flg20B(1) <= '1' when iVid(7 downto 0)="00011111"  else '0';
    sHD_Flg20B(2) <= '1' when iVid(7 downto 0)="01001110"  else '0';
    sHD_Flg20B(3) <= '1' when iVid(3 downto 0)="0101"      else '0';
    -- 16 Bit Data
    sHD_Flg16A(0) <= '1';
    sHD_Flg16A(1) <= '1' when iVid(7 downto 4)="0010"      else '0';
    sHD_Flg16A(2) <= '1' when iVid(7 downto 0)="10000111"  else '0';
    sHD_Flg16A(3) <= '1' when iVid(3 downto 0)="1111"      else '0';
    sHD_Flg16B(0) <= '1';
    sHD_Flg16B(1) <= '1' when iVid(7 downto 4)="1111"      else '0';
    sHD_Flg16B(2) <= '1' when iVid(7 downto 0)="11100001"  else '0';
    sHD_Flg16B(3) <= '1' when iVid(3 downto 0)="0100"      else '0';
    -- Dolby E Data Only
    sHD_FlgDbE(0) <= '1';
    sHD_FlgDbE(1) <= '1' when iVid(7 downto 4)="1100"      else '0';
    sHD_FlgDbE(2) <= '1' when (iVid(7 downto 4)="0000" and iVid(0)='1') else '0';
    sHD_FlgDbE(3) <= '1' when iVid(3 downto 0)="0000"      else '0';
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sHDFlg24A <= sHD_Flg24A;
                sHDFlg24B <= sHD_Flg24B;
                sHDFlg20A <= sHD_Flg20A;
                sHDFlg20B <= sHD_Flg20B;
                sHDFlg16A <= sHD_Flg16A;
                sHDFlg16B <= sHD_Flg16B;
                sHDFlgDbE <= sHD_FlgDbE;
            end if;
        end if;
    end process;

    
    -- HD/SD Flag MUX
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sSDstd='1' ) then
                    sFlag24  <= sSDFlg24B & sSDFlg24A & "11";
                    sFlag20  <= sSDFlg20B & sSDFlg20A & "11";
                    sFlag16  <= sSDFlg16B & sSDFlg16A & "11";
                    sFlagDbE <= '0' & sSDFlgDbE;
                else
                    sFlag24  <= sHDFlg24B & sHDFlg24A;
                    sFlag20  <= sHDFlg20B & sHDFlg20A;
                    sFlag16  <= sHDFlg16B & sHDFlg16A;
                    sFlagDbE <= sHDFlgDbE;
                end if;
            end if;
        end if;
    end process;

    
    -- Flag Group
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sFlgGrp(0) <= sChNo(1);
                sFlgGrp(1) <= iEmbGrpC(3) or iEmbGrpC(1);
                sFlgGrp(2) <= iEmbGrpC(3) or iEmbGrpC(2);
            end if;
        end if;
    end process;

    -- Valid Flag Info
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                sADataC1d <= sADataC;
                sFlgsVald <= sADataC1d and iEmbGrpOvrC and iEmbGrpC(6);
            end if;
        end if;
    end process;
    
    -- Capture Flag Over Several Audio Samples
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sFlgsVald='1' ) then
                    sFlgWrd1  <= (sFlag24(0) or sFlag20(0) or sFlag16(0));
                    sFlgWrd2  <= (sFlag24(1) or sFlag20(1) or sFlag16(1)) and sFlgWrd1;
                    sFlgWrd3  <= (sFlag24(2) or sFlag20(2) or sFlag16(2)) and sFlgWrd2;
                    sFlgWrd4  <= (sFlag24(3) or sFlag20(3) or sFlag16(3)) and sFlgWrd3;
                    sFlgWrd5  <= (sFlag24(4) or sFlag20(4) or sFlag16(4)) and sFlgWrd4;
                    sFlgWrd6  <= (sFlag24(5) or sFlag20(5) or sFlag16(5)) and sFlgWrd5;
                    sFlgWrd7  <= (sFlag24(6) or sFlag20(6) or sFlag16(6)) and sFlgWrd6;
                    sFlgWrd8(conv_integer(sFlgGrp)) <= (sFlag24(7) or sFlag20(7) or sFlag16(7)) and sFlgWrd7;
                    sFlgWrd9  <= sFlagDbE(0) and sFlgWrd8(conv_integer(sFlgGrp));
                    sFlgWrd10 <= sFlagDbE(1) and sFlgWrd9;
                    sFlgWrd11 <= sFlagDbE(2) and sFlgWrd10;
                    sFlgWrd12 <= sFlagDbE(3) and sFlgWrd11;
                else
                    sFlgWrd1  <= sSDstd;
                    sFlgWrd2  <= sSDstd;
                    sFlgWrd3  <= '0';
                    sFlgWrd4  <= '0';
                    sFlgWrd5  <= '0';
                    sFlgWrd6  <= '0';
                    sFlgWrd7  <= '0';
                    sFlgWrd9  <= '0';
                    sFlgWrd10 <= '0';
                    sFlgWrd11 <= '0';
                    sFlgWrd12 <= '0';
                end if;
            end if;
        end if;
    end process;
    sFlg_Wrd <= sFlgWrd11 when sSDstd='1' else sFlgWrd12;

    -- V Count Capture Flag
    GEN1: for i in 0 to 7 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidEn='1' ) then
                    if ( conv_integer(sFlgGrp)=i and sFlg_Wrd='1' ) then
                        sFlgWrd(i) <= '1';
                    elsif ( sFlgWrdVal(i)='1' ) then
                        sFlgWrd(i) <= '0';
                    end if;
                end if;
            end if;
        end process;
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidEn='1' ) then
                    if ( sFlgWrd(i)='1' and sFlgWrdVal(i)='1' ) then
                        sFlgWrdVal(i) <= '0';
                    elsif ( iVcntInc='1' ) then
                        sFlgWrdVal(i) <= '1';
                    end if;
                end if;
            end if;
        end process;
    end generate;

    -- Dolby E Not Present Reset
    process(iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iVidEn='1' ) then
                if ( sFrmCntRst='1' ) then
                    sLinEmbRst      <= (others=>'1');
                    sDlbyELinEmbRst <= sLinEmbRst;
                elsif ( sFlg_Wrd='1' ) then
                    sLinEmbRst(conv_integer(sFlgGrp)) <= '0';
                end if;
            end if;
        end if;
    end process;

    -- Dolby E Line Embed Capture
    GEN2: for i in 0 to 7 generate
        process(iVclk)
        begin
            if ( iVclk'event and iVclk='1' ) then
                if ( iVidEn='1' ) then
                    if ( sAudnPCMbit(i)='0' or sAudnPCMbit(i+8)='0' or sDlbyELinEmbRst(i)='1' ) then
                        oDlbyELinEmb(i) <= (others=>'0');
                    elsif ( sFlgWrd(i)='1' and sFlgWrdVal(i)='1' ) then
                        if ( iDarsFrm="0000" ) then
                            oDlbyELinEmb(i) <= iVcnt;
                        end if;
                    end if;
                end if;
            end if;
        end process;
    end generate;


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



