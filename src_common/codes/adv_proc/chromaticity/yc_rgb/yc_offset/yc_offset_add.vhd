--*******************************************************************************************************************
-- Description:
--      Add YC offsert and clip to legal data
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/07/13  ZK          Remove iHDR_EN port and change to iCLIP_EN port for data clip function   
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity yc_offset_add is
port(
    iBYPASS     : in    std_logic;
    iCLIP_EN    : in    std_logic;      -- '1' clip to 0x40-0x3AC/0x40-0x3C0; '0': clip to 0x4-0x3FB
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_DATA   : in    std_logic_vector(19 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_DATA   : out   std_logic_vector(19 downto 0)    
);
end yc_offset_add;

architecture Behavioral of yc_offset_add is
    
    signal black_offset : std_logic_vector(9 downto 0);
    signal vid_y_max    : std_logic_vector(9 downto 0);
    signal vid_y_min    : std_logic_vector(9 downto 0);
    signal vid_c_max    : std_logic_vector(9 downto 0);
    signal vid_c_min    : std_logic_vector(9 downto 0);
    
    signal vid_data_y   : std_logic_vector(9 downto 0);
    signal vid_data_c   : std_logic_vector(9 downto 0);
    signal vid_act      : std_logic;

    signal vid_fvh_d1   : std_logic_vector(2 downto 0);
    signal vid_dout_y   : std_logic_vector(9 downto 0);
    signal vid_dout_c   : std_logic_vector(9 downto 0);
    
begin
    
    black_offset<= "0001000000";
--    vid_y_max   <= ("1110101100" - black_offset) when iCLIP_EN='1' else ("1111111011" - black_offset);
    vid_y_max   <= "1110101100" when iCLIP_EN='1' else "1111111011";
    vid_y_min   <= "0001000000" when iCLIP_EN='1' else "0000000100";
    vid_c_max   <= "1111000000" when iCLIP_EN='1' else "1111111011";
    vid_c_min   <= "0001000000" when iCLIP_EN='1' else "0000000100";
        
    vid_data_y  <= iVID_DATA(19 downto 10);
    vid_data_c  <= (not iVID_DATA(9)) & iVID_DATA(8 downto 0);  -- add offset for C
    vid_act     <= (not iVID_FVH(1)) and (not iVID_FVH(0));
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CE='1') then
                vid_fvh_d1  <= iVID_FVH;
                if (iBYPASS='1' or vid_act='0') then
                    vid_dout_y  <= vid_data_y;
                    vid_dout_c  <= (not vid_data_c(9)) & vid_data_c(8 downto 0);
                else
--                    if (vid_data_y>=vid_y_max) then
--                        vid_dout_y  <= vid_y_max + black_offset;
--                    else
--                        vid_dout_y  <= vid_data_y + black_offset;
--                    end if;
                    if (vid_data_y>=vid_y_max) then
                        vid_dout_y  <= vid_y_max;
                    elsif (vid_data_y<=vid_y_min) then
                        vid_dout_y  <= vid_y_min;
                    else
                        vid_dout_y  <= vid_data_y;
                    end if;

                    if (vid_data_c>=vid_c_max) then
                        vid_dout_c  <= vid_c_max;
                    elsif (vid_data_c<=vid_c_min) then
                        vid_dout_c  <= vid_c_min;
                    else
                        vid_dout_c  <= vid_data_c;
                    end if;
                end if;
            end if;
        end if;
    end process;
    oVID_FVH    <= vid_fvh_d1;
    oVID_DATA   <= vid_dout_y & vid_dout_c;
               
end Behavioral;

