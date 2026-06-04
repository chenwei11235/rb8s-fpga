
--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/09/16  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity PIT_detector is
Port (
    iETH_AXIS_CLK   : in    std_logic;
    iTIMER_1US      : in    std_logic;
    
    -- HBRMP Media Payload In,from eth_rx_hbrmp_header_strippers
    iMD_PL_VALID    : in    std_logic;
    iPKT_NUM_CLR    : in    std_logic;
    
    oPIT_MAX        : out   std_logic_vector(23 downto 0);
    oPIT_MIN        : out   std_logic_vector(7 downto 0)
);
end PIT_detector;

architecture Behavioral of PIT_detector is
    signal md_pl_valid      : std_logic;
    signal md_pl_valid_d1   : std_logic;
    signal md_pl_valid_d2   : std_logic;
    signal md_pl_valid_up   : std_logic;
    signal pit_cnt          : std_logic_vector(23 downto 0);
    signal pit_max          : std_logic_vector(23 downto 0);
    signal pit_min          : std_logic_vector(7 downto 0);
    
    attribute mark_debug        : string;
--    attribute mark_debug of md_pl_valid_up      : signal is "true";
--    attribute mark_debug of pit_cnt             : signal is "true";
--    attribute mark_debug of pit_max             : signal is "true";
--    attribute mark_debug of pit_min             : signal is "true";
    
begin

    process(iETH_AXIS_CLK) 
    begin
        if(iETH_AXIS_CLK'event and iETH_AXIS_CLK='1') then
            md_pl_valid     <= iMD_PL_VALID;
            md_pl_valid_d1  <= md_pl_valid;
            md_pl_valid_d2  <= md_pl_valid_d1;
            md_pl_valid_up  <= (not md_pl_valid_d2) and md_pl_valid_d1;
            
            if(md_pl_valid_up = '1') then
                pit_cnt <= (others=> '0');
            elsif(iTIMER_1US = '1') and (pit_cnt /= x"FFFFFF") then
                pit_cnt <= pit_cnt + '1';    
            end if;
        end if;
    end process;
    
    process(iETH_AXIS_CLK)
    begin
        if (iETH_AXIS_CLK'event and iETH_AXIS_CLK='1') then
            if (iPKT_NUM_CLR='1') then
                pit_max     <= (others=>'0');
                pit_min     <= (others=>'1');
            elsif (md_pl_valid_up='1') then
                if (pit_cnt>pit_max) then
                    pit_max <= pit_cnt;
                end if;
                if (pit_cnt<pit_min) then
                    pit_min <= pit_cnt(7 downto 0);
                end if;
            end if;
        end if;
    end process;
    
    oPIT_MAX    <= pit_max;
    oPIT_MIN    <= pit_min;
end Behavioral;
