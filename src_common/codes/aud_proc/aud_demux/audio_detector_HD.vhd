
--*****************************************************************************************
-- Description:
-- 
-- >> Audio Detector for HD/3G
--
--*****************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  ZK          Initial version
--  1.2     2018/10/23  ZK          Use 8 bits for TRS detection                      
--*****************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity audio_detector_HD is 
port (
    iVID_CLK    : in    std_logic;                      -- Video Clock
    iVID_CLK_EN : in    std_logic;                      -- Video Clock Enable
    iVID_DATA   : in    std_logic_vector(9 downto 0);   -- HD chroma channel only
    oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
    oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
    oAUD_DATA   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ   : out   std_logic_vector(3 downto 0)             
);
end audio_detector_HD;

architecture rtl of audio_detector_HD is

    signal datin_d1     : std_logic_vector(9 downto 0);
    signal ones         : std_logic_vector(2 downto 0);
    signal zeros        : std_logic_vector(2 downto 0);
    signal data_count   : std_logic_vector(4 downto 0);
    signal chan_num     : std_logic_vector(4 downto 0);
    signal did_d1       : std_logic;
    signal did_d2       : std_logic;
    signal group_flag   : std_logic_vector(3 downto 0);
    type tDATA_SHFT is array(2 downto 0) of std_logic_vector(9 downto 0); 
    signal datin_sft    : tDATA_SHFT;

begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                datin_d1 <= iVID_DATA;
                
                if (iVID_DATA(9 downto 2) = x"FF") then
                    ones(0) <= '1';
                else
                    ones(0) <= '0';
                end if;
                
                if (iVID_DATA(9 downto 2) = x"00") then
                    zeros(0) <= '1';
                else
                    zeros(0) <= '0';
                end if;
                ones(2 downto 1)    <= ones(1 downto 0);
                zeros(2 downto 1)   <= zeros(1 downto 0);
                did_d1  <= zeros(2) and ones(1) and ones(0);
                did_d2  <= did_d1;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                -- detect audio DID
                if (did_d1='1') then
                    case datin_d1 is
                    when "1011100111" => group_flag <= "0000";
                    when "0111100110" => group_flag <= "0100";
                    when "0111100101" => group_flag <= "1000";
                    when "1011100100" => group_flag <= "1100";
                    when others       => group_flag <= "1111";
                    end case;
                end if;
                
                -- capture Data Count
                -- skip Data Block Number        
                if (did_d2='1') then
                    if (group_flag /= "1111") then
                        data_count  <= "11000";  --(fixed value for HD)
                    else
                        data_count  <= (others => '0');
                    end if;
                else
                    if (data_count /= "00000") then
                        data_count  <= data_count - '1';
                        datin_sft   <= iVID_DATA & datin_sft(2 downto 1);
                    end if;
                end if;        
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                -- get audio data
                if (data_count="10011" or data_count="01111" or data_count="01011" or data_count="00111") then
                    oAUD_VALID  <= '1';
                    oAUD_CHAN   <= chan_num(2) & group_flag(3 downto 2) & chan_num(3);  -- oAUD_CHAN(3) is the L/R flag
                    oAUD_DATA   <= iVID_DATA(3 downto 0) & datin_sft(2)(7 downto 0) & datin_sft(1)(7 downto 0) & datin_sft(0)(7 downto 4);
                    oAUD_CUVZ   <= iVID_DATA(6 downto 4) & datin_sft(0)(3);
                else
                    oAUD_VALID  <= '0';
                end if;
            else
                oAUD_VALID  <= '0';
            end if;
        end if;
    end process;     
    chan_num <=  "10011" - data_count;

end rtl;

