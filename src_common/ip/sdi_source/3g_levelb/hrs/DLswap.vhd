--
-- Dual Link Word Swap
--
--


--    -- Dual Link Word Swap
--    component DLswap
--    port (
--        iVclk         : in  std_logic;
--        iData         : in  std_logic_vector(19 downto 0);
--        iDataEn       : in  std_logic;
--        oData         : out std_logic_vector(19 downto 0);
--        oDLch         : out std_logic;
--        Dbg           : out std_logic_vector(3 downto 0)
--    );
--    end component;

    
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity DLswap is 
    port ( 
        iVclk         : in  std_logic;
        iData         : in  std_logic_vector(19 downto 0);
        iDataEn       : in  std_logic;
        oData         : out std_logic_vector(19 downto 0);
        oDLch         : out std_logic;
        Dbg           : out std_logic_vector(3 downto 0)
    );
end DLswap;


architecture RTL of DLswap is

    signal sDin                     : std_logic_vector(19 downto 0);
    signal sDin1d                   : std_logic_vector(19 downto 0);
    signal sDin2d                   : std_logic_vector(19 downto 0);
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
    signal sDLvid                   : std_logic;
    signal sDLvidCh                 : std_logic;

begin

    -- SAV / EAV Detection
    with iData(19 downto 12) select
       sYLow <= '1' when "00000000",
                '0' when others;
    with iData(19 downto 12) select
       sYHigh <= '1' when "11111111",
                 '0' when others;
    with iData(9 downto 2) select
       sCLow <= '1' when "00000000",
                '0' when others;
    with iData(9 downto 2) select
       sCHigh <= '1' when "11111111",
                 '0' when others;
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iDataEn='1' ) then
                sDin    <= iData;
                sDin1d  <= sDin;
                sDin2d  <= sDin1d;
                sYOnes  <= sYOnes(5 downto 0)  & sYHigh;
                sYZeros <= sYZeros(5 downto 0) & sYLow;
                sCOnes  <= sCOnes(5 downto 0)  & sCHigh;
                sCZeros <= sCZeros(5 downto 0) & sCLow;
                sFlagDL <= sYOnes(6) and sYOnes(5) and sYZeros(4) and sYZeros(3) and sYZeros(2) and sYZeros(1) and sDin(19);
            end if;
        end if;
    end process;
    sFlagSD <= sCOnes(1) and sYZeros(1) and sCZeros(0) and sDin(19);
    sFlagSL <= sYOnes(3) and sYZeros(2) and sYZeros(1) and sDin(19);
    sFlag   <= sFlagSL or sFlagDL or sFlagSD;

    -- Check For DL Video And DL Video Channel
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iDataEn='1' ) then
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
    oDLch <= sDLvidCh;

    -- Output Data
    process (iVclk)
    begin
        if ( iVclk'event and iVclk='1' ) then
            if ( iDataEn='1' ) then
                if ( sDLvid='0' ) then
                    oData <= sDin1d;
                else
                    if ( sDLvidCh='1' ) then
                        oData <= sDin(9 downto 0)  & sDin1d(9 downto 0);
                    else
                        oData <= sDin1d(19 downto 10) & sDin2d(19 downto 10);
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Debug
    Dbg(0) <= sDLvid;
    Dbg(1) <= '0';
    Dbg(2) <= '0';
    Dbg(3) <= '0';

end RTL;


