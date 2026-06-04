library IEEE;
use IEEE.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.std_logic_arith.all;

entity DualRam is
generic(
    RAM_TYPE        : string;
    DEPTH_LOG2      : integer;
    WIDTH           : integer
    );
port (
    iWR_CLK         : in    std_logic;
    iWR_EN          : in    std_logic;
    iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
    iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
    
    iRD_CLK         : in    std_logic;
    iRD_EN          : in    std_logic;
    iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
    oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
    
);
end DualRam;


architecture RTL of DualRam is

        type MEMarray  is array (0 to (2**DEPTH_LOG2-1))  of std_logic_vector((WIDTH-1) downto 0);
        signal sMEM             : MEMarray;
        attribute ram_style     : string;
        attribute ram_style of sMEM     : signal is RAM_TYPE; 

begin
        
        process(iWR_CLK)
        begin
                if (iWR_CLK'event and iWR_CLK='1') then
                        if (iWR_EN='1') then
                                sMEM(conv_integer(iWR_ADDR))    <= iWR_DATA;
                        end if;
                end if;
        end process;
        
        process(iRD_CLK)
        begin
                if (iRD_CLK'event and iRD_CLK='1') then
                        if (iRD_EN='1') then
                                oRD_DATA        <= sMEM(conv_integer(iRD_ADDR));
                        end if;
                end if;
        end process;

        assert (RAM_TYPE = "block" or RAM_TYPE = "distributed")
        report "RAM TYPE must be block or distributed"
        severity ERROR;        

        
end RTL;




