
-----------------------------------------------------------------------------------------
-- Description
--      Select a single link for output
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2017/11/13  Initial Draft
-----------------------------------------------------------------------------------------
    
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity DL_select is 
port (
    iVID_CLK        : in    std_logic;
    iVID_CLK_EN     : in    std_logic;
    iVID_DATA       : in    std_logic_vector(19 downto 0);
    iLINK_SEL_A1B0  : in    std_logic;      -- Link Selection 
    oVID_CLK_EN     : out   std_logic;
    oVID_DATA       : out   std_logic_vector(19 downto 0)
);
end DL_select;


architecture RTL of DL_select is

    component Timing_Slicer
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;                      -- 27M/74M/148M
        iVid_din        : in    std_logic_vector (9 downto 0);  -- Y/C for HD
        oY1C0           : out   std_logic;
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    signal dl_a1b0      : std_logic;

begin

    dl_chan_id:Timing_Slicer
    port map(
        iVid_Clk        => iVID_CLK,
        iVid_din_en     => iVID_CLK_EN,             -- 27M/74M/148M
        iVid_din        => iVID_DATA(9 downto 0),   -- Y/C for HD
        oY1C0           => open,
        oCb0Cr1         => open,
        oTRS_F          => open,
        oTRS_V          => open,
        oTRS_H          => open,
        oDL_Ch          => dl_a1b0                  -- aligned with input, '0':Link_B; '1':Link_A
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if ((iLINK_SEL_A1B0 xor dl_a1b0)='0') then
                    oVID_CLK_EN <= '1';
                    oVID_DATA   <= iVID_DATA;
                else
                    oVID_CLK_EN <= '0';
                end if;
            else
                oVID_CLK_EN <= '0';
            end if;
        end if;
    end process;

end RTL;


