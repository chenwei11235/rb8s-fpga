--*******************************************************************************************************************
-- Description:
--      Remove YC offsert and clip to legal data
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/07/13  ZK          Remove port iHDR_EN and always use 0x40 as black level   
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity yc_offset_remove is
port(
    iBYPASS     : in    std_logic;
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_DATA   : in    std_logic_vector(19 downto 0);
    iCLIP_DOWN  : in    std_logic;                      --2025/07/18  CW add
    iCLIP_UP    : in    std_logic;                      --2025/07/18  CW add
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_DATA   : out   std_logic_vector(19 downto 0)    
);
end yc_offset_remove;

architecture Behavioral of yc_offset_remove is

    signal vid_y_max    : std_logic_vector(9 downto 0);
    signal vid_y_min    : std_logic_vector(9 downto 0);
    signal vid_c_max    : std_logic_vector(9 downto 0);
    signal vid_c_min    : std_logic_vector(9 downto 0);
    
    signal vid_data_y   : std_logic_vector(9 downto 0);
    signal vid_data_c   : std_logic_vector(9 downto 0);
    signal vid_act      : std_logic;

    signal vid_act_d1   : std_logic;
    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_clip_y   : std_logic_vector(9 downto 0);
    signal vid_clip_c   : std_logic_vector(9 downto 0);
    
    signal vid_fvh_d2   : std_logic_vector(2 downto 0);
    signal vid_dout_y   : std_logic_vector(9 downto 0);
    signal vid_dout_c   : std_logic_vector(9 downto 0);
    
begin

--    vid_y_max   <= "1110101100";
--    vid_y_min   <= "0001000000";
--    vid_c_max   <= "1111000000";
--    vid_c_min   <= "0001000000";

--    black_offset<= "0001000000";

    vid_y_max   <= "1110101100" when iCLIP_UP ='1' else "1111111011";
    vid_y_min   <= "0001000000" when iCLIP_DOWN ='1' else "0000000100";
    vid_c_max   <= "1111000000" when iCLIP_UP ='1' else "1111111011";
    vid_c_min   <= "0001000000" when iCLIP_DOWN ='1' else "0000000100";

        
    vid_data_y  <= iVID_DATA(19 downto 10);
    vid_data_c  <= iVID_DATA(9 downto 0);
    vid_act     <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_act_d1  <= vid_act;
                vid_fvh_d1  <= iVID_FVH;
                if (iBYPASS='1' or vid_act='0') then
                    vid_clip_y  <= vid_data_y;
                    vid_clip_c  <= vid_data_c;
                else
                    if (vid_data_y>=vid_y_max) then
                        vid_clip_y  <= vid_y_max;
                    elsif (vid_data_y<=vid_y_min) then
                        vid_clip_y  <= vid_y_min;
                    else
                        vid_clip_y  <= vid_data_y;
                    end if;
                     if (vid_data_c>=vid_c_max) then
                        vid_clip_c  <= vid_c_max;
                    elsif (vid_data_c<=vid_c_min) then
                        vid_clip_c  <= vid_c_min;
                    else
                        vid_clip_c  <= vid_data_c;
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
                if (iBYPASS='1' or vid_act_d1='0') then
                    vid_dout_y  <= vid_clip_y;
                    vid_dout_c  <= vid_clip_c;
                else
--                    vid_dout_y  <= vid_clip_y - vid_y_min;
                    vid_dout_y  <= vid_clip_y;
                    vid_dout_c  <= (not vid_clip_c(9)) & vid_clip_c(8 downto 0);
                end if;
            end if;
        end if;
    end process;
    oVID_FVH    <= vid_fvh_d2;
    oVID_DATA   <= vid_dout_y & vid_dout_c;
               
end Behavioral;

