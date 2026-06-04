-----------------------------------------------------------------------------------------
-- Description
--      Convert SD 27MHz 10b bus to SD 13.5MHz 20b bus 
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ZK          2018/01/11      Initial Draft
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity sd_10to20b_fvh is
port(
    iCONV_EN    : in    std_logic;
    iCLK_VID    : in    std_logic;
    iCLK_EN     : in    std_logic;
    iVID_DATA   : in    std_logic_vector(95 downto 0);
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    oVID_DEN    : out   std_logic;
    oVID_DATA   : out   std_logic_vector(95 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0)
  );
end sd_10to20b_fvh;

architecture rtl of sd_10to20b_fvh is

    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_fvh_d2       : std_logic_vector(2 downto 0);
    signal y0c1             : std_logic;
    signal vid_sd_den       : std_logic;
    signal vid_sd_d20b      : std_logic_vector(19 downto 0);
    signal vid_den_out      : std_logic;
    signal vid_data_out     : std_logic_vector(95 downto 0);
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
      
begin

    process(iCLK_VID)
    begin
        if (iCLK_VID'event and iCLK_VID='1') then
            if (iCLK_EN='1') then
                vid_fvh_d1  <= iVID_FVH;
                vid_fvh_d2  <= vid_fvh_d1;
                if (iVID_FVH(0)='0' and vid_fvh_d1(0)='1') then    -- this point is C
                    y0c1    <= '0';     -- for the next component
                else
                    y0c1    <= not y0c1;
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK_VID)
    begin
        if (iCLK_VID'event and iCLK_VID='1') then
            if (iCLK_EN='1') then
                if (y0c1='1') then
                    vid_sd_d20b <= iVID_DATA(9 downto 0) & iVID_DATA(9 downto 0);
                    vid_sd_den  <= '0';
                else
                    vid_sd_d20b <= iVID_DATA(9 downto 0) & vid_sd_d20b(9 downto 0);
                    vid_sd_den  <= '1';
                end if;
            else
                vid_sd_den  <= '0';
            end if;
        end if;
    end process;
 
    process(iCLK_VID)
    begin
        if (iCLK_VID'event and iCLK_VID='1') then
            if (iCONV_EN='1') then
                vid_den_out     <= vid_sd_den;
                vid_data_out    <= conv_std_logic_vector(0,96-20) & vid_sd_d20b;
                vid_fvh_out     <= vid_fvh_d2;
            else
                vid_den_out     <= iCLK_EN;
                vid_data_out    <= iVID_DATA;
                vid_fvh_out     <= iVID_FVH;
            end if;
        end if;
    end process;
    oVID_DEN    <= vid_den_out;
    oVID_DATA   <= vid_data_out;
    oVID_FVH    <= vid_fvh_out;
             
                   
end rtl;
