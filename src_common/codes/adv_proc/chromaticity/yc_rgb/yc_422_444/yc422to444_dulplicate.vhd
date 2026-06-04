--*******************************************************************************************************************
-- Description:
--      Simple version for 422 to 444 conversion
--  Input
--      Y0  Y1  Y2  Y3  Y4  Y5  Y6  Y7
--      Cb0 Cr0 Cb2 Cr2 Cb4 Cr4 Cb6 Cr6
--  Output
--          Y0  Y1  Y2  Y3  Y4  Y5  Y6  Y7
--          Cb0 Cb0 Cb2 Cb2 Cb4 Cb4 Cb6 Cb6
--          Cr0 Cr0 Cr2 Cr2 Cr4 Cr4 Cr6 Cr6
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version   
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity yc422to444_dulplicate is
port(
    iBYPASS     : in    std_logic;
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_Y422   : in    std_logic_vector(9 downto 0);
    iVID_C422   : in    std_logic_vector(9 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_Y444   : out   std_logic_vector(9 downto 0);
    oVID_CB444  : out   std_logic_vector(9 downto 0);
    oVID_CR444  : out   std_logic_vector(9 downto 0)
);
end yc422to444_dulplicate;

architecture rtl of yc422to444_dulplicate is

    signal vid_act      : std_logic;
    signal cb0_cr1      : std_logic;
    
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_act_d1   : std_logic;
    signal cb0_cr1_d1   : std_logic;
    signal vid_y422_d1  : std_logic_vector(9 downto 0);
    signal vid_cb422_d1 : std_logic_vector(9 downto 0);
    signal vid_cr422_d1 : std_logic_vector(9 downto 0);
    
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_y_444    : std_logic_vector(9 downto 0);
    signal vid_cb_444   : std_logic_vector(9 downto 0);
    signal vid_cr_444   : std_logic_vector(9 downto 0);
    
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
                vid_act_d1  <= vid_act;
                cb0_cr1_d1  <= cb0_cr1;
                vid_fvh_d1  <= iVID_FVH;
                vid_y422_d1 <= iVID_Y422;
                if (iBYPASS='1' or vid_act='0') then
                    vid_cb422_d1    <= iVID_C422;
                    vid_cr422_d1    <= iVID_C422; 
                else
                    if (cb0_cr1='0') then
                        vid_cb422_d1    <= iVID_C422;
                    end if;
                    if (cb0_cr1='1') then
                        vid_cr422_d1    <= iVID_C422; 
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d2  <= vid_fvh_d1;
                vid_y_444   <= vid_y422_d1;
                if (iBYPASS='1' or vid_act_d1='0') then
                    vid_cb_444  <= vid_cb422_d1;
                    vid_cr_444  <= vid_cr422_d1;
                else
                    if (cb0_cr1_d1='0') then
                        vid_cb_444  <= vid_cb422_d1;
                        vid_cr_444  <= iVID_C422;   -- current input data is Cr
                    else
                        vid_cb_444  <= vid_cb422_d1;
                        vid_cr_444  <= vid_cr422_d1;
                    end if;
                end if;
            end if;
        end if;
    end process; 
    oVID_FVH    <= vid_fvh_d2;
    oVID_Y444   <= vid_y_444;
    oVID_CB444  <= vid_cb_444;
    oVID_CR444  <= vid_cr_444;
            
end rtl;

