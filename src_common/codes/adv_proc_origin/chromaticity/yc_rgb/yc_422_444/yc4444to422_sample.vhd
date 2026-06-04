--*******************************************************************************************************************
-- Description:
--      Simple version for 422 to 444 conversion
--  Input
--      Y0  Y1  Y2  Y3  Y4  Y5  Y6  Y7
--      Cb0 Cb0 Cb2 Cb2 Cb4 Cb4 Cb6 Cb6
--      Cr0 Cr0 Cr2 Cr2 Cr4 Cr4 Cr6 Cr6
--
--  Output
--      Y0  Y1  Y2  Y3  Y4  Y5  Y6  Y7
--      Cb0 Cr0 Cb2 Cr2 Cb4 Cr4 Cb6 Cr6
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/01  ZK          Initial version   
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity yc444to422_sample is
port(
    iBYPASS     : in    std_logic;
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_Y444   : in    std_logic_vector(9 downto 0);
    iVID_CB444  : in    std_logic_vector(9 downto 0);
    iVID_CR444  : in    std_logic_vector(9 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_Y422   : out   std_logic_vector(9 downto 0);
    oVID_C422   : out   std_logic_vector(9 downto 0)
);
end yc444to422_sample;

architecture rtl of yc444to422_sample is

    signal vid_act  : std_logic;
    signal cb0_cr1  : std_logic;
    
begin

     vid_act    <= (not iVID_FVH(1)) and (not iVID_FVH(0));
     process(iVID_CLK)
     begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                if (iVID_FVH(0)='1') then
                    cb0_cr1 <= '0';
                else
                    cb0_cr1 <= not cb0_cr1;
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                oVID_FVH    <= iVID_FVH;
                oVID_Y422   <= iVID_Y444;
                if (iBYPASS='1' or vid_act='0') then
                    oVID_C422   <= iVID_CB444;
                else
                    if (cb0_cr1='0') then
                        oVID_C422   <= iVID_CB444;
                    else
                        oVID_C422   <= iVID_CR444;
                    end if;
                end if;
            end if;
        end if;
    end process;
            
end rtl;

