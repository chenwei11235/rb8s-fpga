--*******************************************************************************************************************
-- Description:
--   Description:
--    - triple rate, video color corrector, 3x3 Matrix Multiplication
--    - use 148M clock with enable or 148M/74M/27M clock 
--    - Video Bus => S14.1 (DC shifted to signal zero), 4:4:4
--    - 6 iYCen Delay
--
--      Only the following parameters are supported
--      gOUT_BITS   gC_OUT_SIGN
--      16          '1'             common 16b multiplication
--      12          '0'             12 bits outputs for yuv2gbr module, should use (12 downto 1)
--      10          '1'             10 bits outputs for gbr2yuv module, should use (12 downto 3)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/xx/xx  ZK          Initial version
--  1.2     2019/01/08  ZK          Change RGB inputs to 12 bit precision
--  1.3     2019/01/23  ZK          Add three clipping sub-block for different scenario        
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;

package MatrixMultPkg is
    type D3x18array    is array (0 to 2) of std_logic_vector(17 downto 0);
    type D3x3x18array  is array (0 to 2) of D3x18array;
end MatrixMultPkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_signed.all;

library work;
use work.MatrixMultPkg.all;

entity MatrixMult is
    generic(
        gOUT_BITS   : integer:=16;      -- only should be 16,12 or 10;
        gC_OUT_SIGN : std_logic:='0'    -- whether Cb/Cr outputs are signed or unsigned
        );
    port
    (
        iClk         : in  std_logic;
        iYCen        : in  std_logic;
        iActvVid     : in  std_logic;
        iBypass      : in  std_logic;
        iYdata       : in  std_logic_vector(15 downto 0);
        iCBdata      : in  std_logic_vector(15 downto 0);
        iCRdata      : in  std_logic_vector(15 downto 0);
        iCoeff       : in  D3x3x18array;
        oActvVid     : out std_logic;
        oBypass      : out std_logic;
        oYdata       : out std_logic_vector(15 downto 0);
        oCBdata      : out std_logic_vector(15 downto 0);
        oCRdata      : out std_logic_vector(15 downto 0);
        oDbg         : out std_logic_vector(7 downto 0)
    );
end MatrixMult;

architecture RTL of MatrixMult is
    signal sBypass         : std_logic_vector(4 downto 0) := (others => '0');
    signal sActvVid        : std_logic_vector(4 downto 0) := (others => '0');
    signal sYinput         : std_logic_vector(17 downto 0) := (others => '0');
    signal sCBinput        : std_logic_vector(17 downto 0) := (others => '0');
    signal sCRinput        : std_logic_vector(17 downto 0) := (others => '0');
    signal sYout0          : std_logic_vector(35 downto 0) := (others => '0');
    signal sYout1          : std_logic_vector(35 downto 0) := (others => '0');
    signal sYout2          : std_logic_vector(35 downto 0) := (others => '0');
    signal sCBout0         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCBout1         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCBout2         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCRout0         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCRout1         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCRout2         : std_logic_vector(35 downto 0) := (others => '0');
    signal sCoeff          : D3x3x18array := (others => (others => (others => '0')));
    signal sCRout0d        : std_logic_vector(22 downto 0) := (others => '0');
    signal sCRout1d        : std_logic_vector(22 downto 0) := (others => '0');
    signal sCRout2d        : std_logic_vector(22 downto 0) := (others => '0');
    signal sYsumA          : std_logic_vector(22 downto 0) := (others => '0');
    signal sCBsumA         : std_logic_vector(22 downto 0) := (others => '0');
    signal sCRsumA         : std_logic_vector(22 downto 0) := (others => '0');
    signal sYsum           : std_logic_vector(22 downto 0) := (others => '0');
    signal sCBsum          : std_logic_vector(22 downto 0) := (others => '0');
    signal sCRsum          : std_logic_vector(22 downto 0) := (others => '0');
    signal sYover          : std_logic := '0';
    signal sYundr          : std_logic := '0';
    signal sCBover         : std_logic := '0';
    signal sCBundr         : std_logic := '0';
    signal sCRover         : std_logic := '0';
    signal sCRundr         : std_logic := '0';
    signal sYout           : std_logic_vector(15 downto 0) := (others => '0');
    signal sCBout          : std_logic_vector(15 downto 0) := (others => '0');
    signal sCRout          : std_logic_vector(15 downto 0) := (others => '0');
    signal sCBsign         : std_logic;
    signal sCRsign         : std_logic;
                        
begin
    -- Active Video/Bypass Output
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iYCen='1' ) then
                sActvVid <= sActvVid(3 downto 0) & iActvVid;
                oActvVid <= sActvVid(4);
                sBypass  <= sBypass(3 downto 0) & iBypass;
                oBypass  <= sBypass(4);
            end if;
        end if;
    end process;

    -- Data Input Latch
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iYCen='1' ) then
                sYinput  <= iYdata(15)  &  iYdata(15) & iYdata;
                sCBinput <= iCBdata(15) & iCBdata(15) & iCBdata;
                sCRinput <= iCRdata(15) & iCRdata(15) & iCRdata;
            end if;
        end if;
    end process;

    -- Data Coeff Latch
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iYCen='1' ) then
                if ( iActvVid='1' and iBypass='0' ) then
                    sCoeff(0)(0)  <= iCoeff(0)(0);
                    sCoeff(1)(0)  <= iCoeff(1)(0);
                    sCoeff(2)(0)  <= iCoeff(2)(0);
                    sCoeff(0)(1)  <= iCoeff(0)(1);
                    sCoeff(1)(1)  <= iCoeff(1)(1);
                    sCoeff(2)(1)  <= iCoeff(2)(1);
                    sCoeff(0)(2)  <= iCoeff(0)(2);
                    sCoeff(1)(2)  <= iCoeff(1)(2);
                    sCoeff(2)(2)  <= iCoeff(2)(2);
                else
                    sCoeff(0)(0)  <= "000010000000000000";
                    sCoeff(1)(0)  <= "000000000000000000";
                    sCoeff(2)(0)  <= "000000000000000000";
                    sCoeff(0)(1)  <= "000000000000000000";
                    sCoeff(1)(1)  <= "000010000000000000";
                    sCoeff(2)(1)  <= "000000000000000000";
                    sCoeff(0)(2)  <= "000000000000000000";
                    sCoeff(1)(2)  <= "000000000000000000";
                    sCoeff(2)(2)  <= "000010000000000000";
                end if;
            end if;
        end if;
    end process;
    
    -- Matrix Multiplication
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iYCen='1' ) then
                sYout0  <= sYinput  * sCoeff(0)(0);
                sYout1  <= sYinput  * sCoeff(1)(0);
                sYout2  <= sYinput  * sCoeff(2)(0);
                sCBout0 <= sCBinput * sCoeff(0)(1);
                sCBout1 <= sCBinput * sCoeff(1)(1);
                sCBout2 <= sCBinput * sCoeff(2)(1);
                sCRout0 <= sCRinput * sCoeff(0)(2);
                sCRout1 <= sCRinput * sCoeff(1)(2);
                sCRout2 <= sCRinput * sCoeff(2)(2);
            end if;
        end if;
    end process;

    -- Data Output Summation
    process (iClk)
    begin
        if ( iClk'event and iClk='1' ) then
            if ( iYCen='1' ) then
                sCRout0d <= sCRout0(33 downto 11);
                sCRout1d <= sCRout1(33 downto 11);
                sCRout2d <= sCRout2(33 downto 11);
                sYsumA   <=  sYout0(33 downto 11) + sCBout0(33 downto 11);
                sYsum    <=  sYsumA + sCRout0d;
                sCBsumA  <= sYout1(33 downto 11) + sCBout1(33 downto 11);
                sCBsum   <= sCBsumA + sCRout1d;
                sCRsumA  <= sYout2(33 downto 11) + sCBout2(33 downto 11);
                sCRsum   <= sCRsumA + sCRout2d;

            end if;
        end if;
    end process;

    -- Check Overflow/Underflow and Clip Data
    common_mul_16b: if (gOUT_BITS =16 and gC_OUT_SIGN='1') generate
        process (iClk)
        begin
            if ( iClk'event and iClk='1' ) then
                if ( iYCen='1' ) then
                    sYover  <= not(sYsum(22)) and    (sYsum(21)  or sYsum(20)  or sYsum(19)  or sYsum(18)  or sYsum(17));
                    sYundr  <=     sYsum(22)  and not(sYsum(21) and sYsum(20) and sYsum(19) and sYsum(18) and sYsum(17));
                    sCBover <= not(sCBsum(22)) and    (sCBsum(21)  or sCBsum(20)  or sCBsum(19)  or sCBsum(18)  or sCBsum(17));
                    sCBundr <=     sCBsum(22)  and not(sCBsum(21) and sCBsum(20) and sCBsum(19) and sCBsum(18) and sCBsum(17));
                    sCRover <= not(sCRsum(22)) and    (sCRsum(21)  or sCRsum(20)  or sCRsum(19)  or sCRsum(18)  or sCRsum(17));
                    sCRundr <=     sCRsum(22)  and not(sCRsum(21) and sCRsum(20) and sCRsum(19) and sCRsum(18) and sCRsum(17));
                    sYout   <= sYsum(17 downto 2);
                    sCBout  <= sCBsum(17 downto 2);
                    sCRout  <= sCRsum(17 downto 2);
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oYdata <= sYout;
                    elsif ( sYover='1' ) then
                        oYdata <= "0111111111111111";
                    elsif ( sYundr='1' ) then
                        oYdata <= "1000000000000000";
                    else
                        oYdata <= sYout;
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCBdata <= sCBout;
                    elsif ( sCBover='1' ) then
                        oCBdata <= "0111111111111111";
                    elsif ( sCBundr='1' ) then
                        oCBdata <= "1000000000000000";
                    else
                        oCBdata <= sCBout;
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCBdata <= sCRout;
                    elsif ( sCRover='1' ) then
                        oCRdata <= "0111111111111111";
                    elsif ( sCRundr='1' ) then
                        oCRdata <= "1000000000000000";
                    else
                        oCRdata <= sCRout;
                    end if;
                end if;
            end if;
        end process;
    end generate common_mul_16b;
    
    use_for_yuv2gbr_12b: if (gOUT_BITS =12 and gC_OUT_SIGN='0') generate
        -- when 12 bits width, oYdata/oCBdata/oCRdata should use (12 downto 1)
        process (iClk)
        begin
            if ( iClk'event and iClk='1' ) then
                if ( iYCen='1' ) then
                    sYover  <= not(sYsum(22)) and (sYsum(21)  or sYsum(20)  or sYsum(19)  or sYsum(18)  or sYsum(17) or sYsum(16) or sYsum(15));
                    sYundr  <=     sYsum(22);
                    sCBover <= not(sCBsum(22)) and (sCBsum(21)  or sCBsum(20)  or sCBsum(19)  or sCBsum(18)  or sCBsum(17) or sCBsum(16) or sCBsum(15));
                    sCBundr <=     sCBsum(22);
                    sCRover <= not(sCRsum(22)) and (sCRsum(21)  or sCRsum(20)  or sCRsum(19)  or sCRsum(18)  or sCRsum(17) or sCRsum(16) or sCRsum(15));
                    sCRundr <=     sCRsum(22);
                    sYout   <= sYsum(17 downto 2);
                    sCBout  <= sCBsum(17 downto 2);
                    sCRout  <= sCRsum(17 downto 2);
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oYdata(12 downto 1) <= sYout(12 downto 1);
                    elsif ( sYover='1' ) then
                        oYdata(12 downto 1) <= "111111111111";
                    elsif ( sYundr='1' ) then
                        oYdata(12 downto 1) <= "000000000000";
                    else
                        oYdata(12 downto 1) <= sYout(12 downto 1);
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCBdata(12 downto 1) <= sCBout(12 downto 1);
                    elsif ( sCBover='1' ) then
                        oCBdata(12 downto 1) <= "111111111111";
                    elsif ( sCBundr='1' ) then
                        oCBdata(12 downto 1) <= "000000000000";
                    else
                        oCBdata(12 downto 1) <= sCBout(12 downto 1);
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCRdata(12 downto 1) <= sCRout(12 downto 1);
                    elsif ( sCRover='1' ) then
                        oCRdata(12 downto 1) <= "111111111111";
                    elsif ( sCRundr='1' ) then
                        oCRdata(12 downto 1) <= "000000000000";
                    else
                        oCRdata(12 downto 1) <= sCRout(12 downto 1);
                    end if;
                end if;
            end if;
        end process;
    end generate use_for_yuv2gbr_12b;

    use_for_gbr2yuv_10b: if (gOUT_BITS =10 and gC_OUT_SIGN='1') generate
        -- when 10 bits width, oYdata/oCBdata/oCRdata should use (12 downto 3)
        process (iClk)
        begin
            if ( iClk'event and iClk='1' ) then
                if ( iYCen='1' ) then
                    sYover  <= not(sYsum(22)) and (sYsum(21)  or sYsum(20)  or sYsum(19)  or sYsum(18)  or sYsum(17) or sYsum(16) or sYsum(15));
                    sYundr  <=     sYsum(22);
                    sCBover <= not(sCBsum(22)) and    (sCBsum(21)  or sCBsum(20)  or sCBsum(19)  or sCBsum(18)  or sCBsum(17) or  sCBsum(16) or  sCBsum(15) or  sCBsum(14));
                    sCBundr <=     sCBsum(22)  and not(sCBsum(21) and sCBsum(20) and sCBsum(19) and sCBsum(18) and sCBsum(17) and sCBsum(16) and sCBsum(15) and sCBsum(14));
                    sCRover <= not(sCRsum(22)) and    (sCRsum(21)  or sCRsum(20)  or sCRsum(19)  or sCRsum(18)  or sCRsum(17) or  sCRsum(16) or  sCRsum(15) or  sCRsum(14));
                    sCRundr <=     sCRsum(22)  and not(sCRsum(21) and sCRsum(20) and sCRsum(19) and sCRsum(18) and sCRsum(17) and sCRsum(16) and sCRsum(15) and sCRsum(14));
                    sYout   <= sYsum(17 downto 2);
                    sCBout  <= sCBsum(17 downto 2);
                    sCRout  <= sCRsum(17 downto 2);
                    sCBsign <= sCBsum(22);
                    sCRsign <= sCRsum(22);
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oYdata(12 downto 3) <= sYout(12 downto 3) ;
                    elsif ( sYover='1' ) then
                        oYdata(12 downto 3) <= "1111111111";
                    elsif ( sYundr='1' ) then
                        oYdata(12 downto 3) <= "0000000000";
                    else
                        oYdata(12 downto 3) <= sYout(12 downto 3) ;
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCBdata(12 downto 3)<= sCBout(12 downto 3);
                    elsif ( sCBover='1' ) then
                        oCBdata(12 downto 3)<= "0111111111";
                    elsif ( sCBundr='1' ) then
                        oCBdata(12 downto 3)<= "1000000001";
                    else
                        oCBdata(12 downto 3)<= sCBsign & sCBout(11 downto 3) ;
                    end if;
                    
                    if (sBypass(4)='1' or sActvVid(4)='0') then -- not clip data
                        oCRdata(12 downto 3)<= sCRout(12 downto 3);
                    elsif ( sCRover='1' ) then
                        oCRdata(12 downto 3)<= "0111111111";
                    elsif ( sCRundr='1' ) then
                        oCRdata(12 downto 3)<= "1000000001";
                    else
                        oCRdata(12 downto 3)<= sCRsign & sCRout(11 downto 3) ;
                    end if;
                end if;
            end if;
        end process;
    end generate use_for_gbr2yuv_10b;
                
    -- Debug Data
    oDbg(0) <= '0';
    oDbg(1) <= '0';
    oDbg(2) <= '0';
    oDbg(3) <= '0';
    oDbg(4) <= '0';
    oDbg(5) <= '0';
    oDbg(6) <= '0';
    oDbg(7) <= '0';
end RTL;
