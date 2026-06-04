--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2021/02/05  WJX         Initial version
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use IEEE.NUMERIC_STD.ALL;
library UNISIM;
use UNISIM.VComponents.all;

entity tone_map123_lut is
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_YM     : in    std_logic_vector(11 downto 0);

    oVID_YCM    : out   std_logic_vector(11 downto 0)
);
end tone_map123_lut;

architecture Behavioral of tone_map123_lut is

    signal  lut_ram_raddr   :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata   :   std_logic_vector(11 downto 0);
    signal  lut_ram_rdata_d1:   std_logic_vector(11 downto 0);
    
    COMPONENT sdr_tone_map123
    PORT (
        clka    : IN STD_LOGIC;
        ena     : IN STD_LOGIC;
        addra   : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
        douta   : OUT STD_LOGIC_VECTOR(11 DOWNTO 0)
    );
    END COMPONENT;
    
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lut_ram_raddr   <= iVID_YM(11 downto 0);
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            lut_ram_rdata_d1  <= lut_ram_rdata;
        end if;
    end process;

    oVID_YCM    <= lut_ram_rdata_d1;

    ----------------------------------------------
    --  SDR
    ----------------------------------------------
    --  YCM
    sdr_tone_map123_inst : sdr_tone_map123
    PORT MAP (
        clka    => iVID_CLK,
        ena     => '1',
        addra   => lut_ram_raddr,
        douta   => lut_ram_rdata
    );


end Behavioral;
