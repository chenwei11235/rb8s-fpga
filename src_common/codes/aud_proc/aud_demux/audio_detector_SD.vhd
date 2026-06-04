
--*****************************************************************************************
-- Description:
-- 
-- >> Audio Detector for SD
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

entity audio_detector_SD is 
port (
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;    
    iVID_DATA   : in    std_logic_vector(9 downto 0);
    oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
    oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
    oAUD_DATA   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ   : out   std_logic_vector(3 downto 0)         
);
end audio_detector_SD;

architecture rtl of audio_detector_SD is

    signal datin_d1      : std_logic_vector(9 downto 0);
    signal ones          : std_logic_vector(2 downto 0);
    signal zeros         : std_logic_vector(2 downto 0);
    signal data_count    : std_logic_vector(7 downto 0);
    signal did_d1        : std_logic;
    signal did_d2        : std_logic;
    signal group_flag    : std_logic_vector(3 downto 0); 
    signal x0            : std_logic_vector(9 downto 0);
    signal x1            : std_logic_vector(9 downto 0);
    signal count         : std_logic_vector(1 downto 0);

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
                if did_d1='1' then
                    case datin_d1 is
                    when "1011111111" => group_flag <= "0000";
                    when "0111111101" => group_flag <= "0100";
                    when "0111111011" => group_flag <= "1000";
                    when "1011111001" => group_flag <= "1100";
                    when    others    => group_flag <= "1111";
                    end case;
                end if;

                -- capture Data Count
                -- skip Data Block Number
                if (did_d2='1') then
                    if (group_flag /= "1111") then
                        data_count  <= iVID_DATA(7 downto 0);
                        count       <= "10";
                    else
                        data_count  <= (others => '0');
                        count       <= "00";
                    end if;
                elsif (data_count /= x"00") then    
                    if (count /= "00") then
                        count       <= count - '1';
                    else
                        count       <= "10";
                        data_count  <= data_count - "11";
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (data_count /= x"00") then
                    if (count /= "00") then
                        x1          <= iVID_DATA;
                        x0          <= x1;
                        oAUD_VALID  <= '0';
                    else
                        oAUD_VALID  <= '1';
                        oAUD_CHAN   <= x0(1) & group_flag(3 downto 2) & x0(2);      -- oAUD_CHAN(3) is the L/R flag
                        oAUD_DATA   <= iVID_DATA(4 downto 0) & x1(8 downto 0) & x0(8 downto 3) & "0000";    -- not support Extended Package
                        oAUD_CUVZ   <= iVID_DATA(7 downto 5) & x0(0);
                    end if;
                else
                    oAUD_VALID  <= '0';
                end if;
            else
                oAUD_VALID  <= '0';
            end if;
        end if;
    end process;

end rtl;

