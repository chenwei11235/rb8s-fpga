--*******************************************************************************************************************
-- Description:
--      该模块用于解码颜色信息
--  
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/11/12  ligx        Initial version  
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity color_info_dec is
Port (
--Metadata Input from proc_buff (proc_out_strg2meta)
    iMETA_CLK       : in    std_logic;     
    iMETA_VALID     : in    std_logic;            
    iMETA_DATA      : in    std_logic_vector(7 downto 0);
    iMETA_DCNT      : in    std_logic_vector(10 downto 0);
    
    oCOLOR_INFO     : out   std_logic_vector(3 downto 0)    -- b[3:2]:Colorimetry;  b[1:0]:Transfer Characteristics;
);
end color_info_dec;

architecture Behavioral of color_info_dec is
    signal color_info   : std_logic_vector(3 downto 0);
--    attribute mark_debug    : string;
--    attribute mark_debug of iMETA_VALID   : signal is "true";
--    attribute mark_debug of iMETA_DATA    : signal is "true";
--    attribute mark_debug of iMETA_DCNT  : signal is "true";
--    attribute mark_debug of color_info  : signal is "true";
    
begin
    process(iMETA_CLK)
    begin
        if (iMETA_CLK'event and iMETA_CLK='1') then
            if (iMETA_VALID='1')then                
                -- update every frame/field
                if (iMETA_DCNT=conv_std_logic_vector(24,11)) then   -- for customer ANC flags
                    color_info   <= iMETA_DATA(3 downto 0);
                end if;                
            end if;
            
            oCOLOR_INFO <= color_info;
        end if;
    end process;

end Behavioral;
