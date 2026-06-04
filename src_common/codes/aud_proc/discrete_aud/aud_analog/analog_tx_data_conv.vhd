--*******************************************************************************************************************
-- Description:-- 
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/28  ligx          Initial version    
--  1.2     2018/09/29  ligx          calculate mult_result without iAUD_DATA_VALID
--  1.3     2018/10/18  ligx          delay iAUD_DATA_VALID and iAUD_CHAN 2 clock for aligned with oAUD_DATA_VALID
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_SIGNED.ALL;

entity analog_tx_data_conv is
    Port (
    iSYS_CLK        : in    std_logic;
    iSYS_RST        : in    std_logic;
    
    iCONV_SIG       : in    std_logic;
    iAUD_DATA_VALID : in    std_logic;
    iAUD_CHAN       : in    std_logic_vector(3 downto 0);
    iAUD_DATA_IN    : in    std_logic_vector(23 downto 0);
    
    oAUD_DATA_VALID : out   std_logic;
    oAUD_CHAN       : out   std_logic_vector(3 downto 0);
    oAUD_DATA_OUT   : out   std_logic_vector(23 downto 0)
     );
end analog_tx_data_conv;

architecture Behavioral of analog_tx_data_conv is
    signal mult_result          : std_logic_vector(41 downto 0);
    signal mult_coff            : std_logic_vector(17 downto 0);  
    signal aud_data_valid_d1    : std_logic; 
    signal aud_data_valid_d2    : std_logic; 
    signal aud_chan_d1          : std_logic_vector(3 downto 0);
    signal aud_chan_d2          : std_logic_vector(3 downto 0);
begin
    mult_coff <= "001100"&"101101"&"011001" WHEN iCONV_SIG = '1' ELSE	-- 0x196B2: (9.752/12.277)*(2^16)
                 "010000"&"000000"&"000000";
                     
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK = '1') then
            --if(iAUD_DATA_VALID = '1') then
                mult_result <= mult_coff * iAUD_DATA_IN;
            --end if;
            aud_data_valid_d1   <= iAUD_DATA_VALID;
            aud_data_valid_d2   <= aud_data_valid_d1;
            aud_chan_d1         <= iAUD_CHAN;
            aud_chan_d2         <= aud_chan_d1;
        end if;
    end process;
    
    oAUD_DATA_OUT   <= mult_result(39 downto 16);
    oAUD_DATA_VALID <= aud_data_valid_d1;
    oAUD_CHAN       <= aud_chan_d1;
end Behavioral;
