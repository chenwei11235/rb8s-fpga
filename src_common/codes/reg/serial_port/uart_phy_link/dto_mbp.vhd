
-- dto_mbp.vhd
-- Fo/Fr = M/(2^b+M-P), Fr > Fo * 2

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity dto_mbp is
generic (
        B        : integer := 11
);
port (
        M               : in    std_logic_vector(B downto 0);
        P               : in    std_logic_vector(B downto 0);
        
        RESET           : in    std_logic;
        
        CLK_REF         : in    std_logic;
        CLK_OUT         : out   std_logic;
        CLK_OUT_EN      : out   std_logic        -- Enable to use CLK_REF as Master clock
);
end dto_mbp;


architecture RTL of dto_mbp is

        signal        sA                : std_logic_vector(B downto 0) := (others => '0');
        signal        sB                : std_logic_vector(B downto 0) := (others => '0');
        signal        sS                : std_logic_vector(B downto 0) := (others => '0');
        signal        sCLK_OUT_R1       : std_logic;
        signal        sCLK_OUT_R2       : std_logic;
        constant      cVector0          : std_logic_vector(B-3 downto 0) := (others => '0');

begin

        -- create output clock
        process(RESET, CLK_REF )
        begin
                if( RESET='1') then
                        sA      <= M;
                        sB      <= (others=>'0');
                elsif( CLK_REF'event and CLK_REF='1' )then
                        if ( sS(B)='1' ) then
                                sA <= P;
                        else
                                sA <= M;
                        end if;
                        sB <= '0' & sS((B-1) downto 0);
                end if;
        end process;
        sS <= sA + sB;
        CLK_OUT <= sB(B-1);

        -- create output clock with one CLK_REF cycle width
        process(RESET,CLK_REF )
        begin
                if( RESET='1') then
                        sCLK_OUT_R1 <= '0';
                        sCLK_OUT_R2 <= '0';
                elsif( CLK_REF'event and CLK_REF='1' )then
                        sCLK_OUT_R1 <= sB(B-1);
                        sCLK_OUT_R2 <= sCLK_OUT_R1;
                end if;
        end process;

        CLK_OUT_EN <= sCLK_OUT_R1 and (not sCLK_OUT_R2);


end RTL;


