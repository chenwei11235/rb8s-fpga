-----------------------------------------------------------------------------------------
-- Description
--      Audio Data channel re-order
--  
--  gMODE='0'
--  In      : 0  1  2  3  4  5  6  7  8  9  10 11 12 13 14 15 
--          : L1,L2,L3,L4,L5,L6,L7,L8,R1,R2,R3,R4,R5,R6,R7,R8
--  Out     : 8  9  10 11 12 13 14 15 0  1  2  3  4  5  6  7 
--          : L5,R5,L6,R6,L7,R7,L8,R8,L1,R1,L2,R2,L3,R3,L4,R4
--
--  gMODE='1'
--  In      : 0  1  2  3  4  5  6  7  8  9  10 11 12 13 14 15 
--          : L1,R1,L2,R2,L3,R3,L4,R4,L5,R5,L6,R6,L7,R7,L8,R8
--  Out     : 8  9  10 11 12 13 14 15 0  1  2  3  4  5  6  7 
--          : R1,R2,R3,R4,R5,R6,R7,R8,L1,L2,L3,L4,L5,L6,L7,L8
--
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/03/29  Initial Draft
-----------------------------------------------------------------------------------------

library ieee;                       
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity aud_chan_LR is
generic(
    gMODE           : std_logic:='0'
    ); 
port (
    -- Clock
    iAUD_CLK        : in    std_logic;
    -- Inputs
    iAUD_VALID      : in    std_logic;
    iAUD_CHAN       : in    std_logic_vector(3 downto 0);
    iAUD_DATA       : in    std_logic_vector(23 downto 0);
    iAUD_CUVZ       : in    std_logic_vector(3 downto 0);
    -- Outputs
    oAUD_VALID      : out   std_logic;
    oAUD_CHAN       : out   std_logic_vector(3 downto 0);
    oAUD_DATA       : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ       : out   std_logic_vector(3 downto 0)
);
end aud_chan_LR;

architecture rtl of aud_chan_LR is
    
    type tDATA_BUFF is array (0 to 15) of std_logic_vector(27 downto 0);
    signal data_buffer  : tDATA_BUFF;
    signal out_sel      : std_logic_vector(3 downto 0);
    
begin
    
    -- buffering
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            if (iAUD_VALID='1') then
                data_buffer(conv_integer(iAUD_CHAN))    <= iAUD_CUVZ & iAUD_DATA;
            end if;
        end if;
    end process;
    
    -- swap
    swap_mode0: if gMODE='0' generate
        with iAUD_CHAN select
        out_sel <= x"0" when x"8",
                   x"8" when x"9",
                   x"1" when x"A",
                   x"9" when x"B",
                   x"2" when x"C",
                   x"A" when x"D",
                   x"3" when x"E",
                   x"B" when x"F",
                   x"4" when x"0",
                   x"C" when x"1",
                   x"5" when x"2",
                   x"D" when x"3",
                   x"6" when x"4",
                   x"E" when x"5",
                   x"7" when x"6",
                   x"F" when others;
    end generate swap_mode0;

    swap_mode1: if gMODE='1' generate
        with iAUD_CHAN select
        out_sel <= x"0" when x"8",
                   x"2" when x"9",
                   x"4" when x"A",
                   x"6" when x"B",
                   x"8" when x"C",
                   x"A" when x"D",
                   x"C" when x"E",
                   x"E" when x"F",
                   x"1" when x"0",
                   x"3" when x"1",
                   x"5" when x"2",
                   x"7" when x"3",
                   x"9" when x"4",
                   x"B" when x"5",
                   x"D" when x"6",
                   x"F" when others;
    end generate swap_mode1;
        
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            oAUD_VALID  <= iAUD_VALID;
            if (iAUD_VALID='1') then
                oAUD_CHAN   <= (not iAUD_CHAN(3)) & iAUD_CHAN(2 downto 0);
                oAUD_DATA   <= data_buffer(conv_integer(out_sel))(23 downto 0);
                oAUD_CUVZ   <= data_buffer(conv_integer(out_sel))(27 downto 24);
            end if;
        end if;
    end process;
    
end rtl;


