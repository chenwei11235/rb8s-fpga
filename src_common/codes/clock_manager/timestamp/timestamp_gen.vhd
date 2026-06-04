
--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/12/05  ligx        Initial version
--  1.2     2018/12/15  ZK          Correct grammar error 
--  1.3     2018/12/26  ligx        Reset t_1us when assert preset_load_hold
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity timestamp_gen is
port ( 
    iCLK27M         : in    std_logic;
    iSYS_RST        : in    std_logic;
    
    iLOAD_INT       : in    std_logic;                      -- preset load interrupt,active rising edge
    iPRESET_LOAD    : in    std_logic;                      -- active rising edge
    iPRESET_VAL1    : in    std_logic_vector(31 downto 0);  -- timestamp low 32bit preset value
    iPRESET_VAL2    : in    std_logic_vector(31 downto 0);  -- timestamp high 32bit preset value
    
    oTIMESTAMP      : out   std_logic_vector(63 downto 0);   -- high 32 bit: second timer; low 32 bit: the counter base on 27M clock 
    oPPS_OUT        : out   std_logic
);
end timestamp_gen;

architecture Behavioral of timestamp_gen is
    signal preset_val1_lat  : std_logic_vector(31 downto 0);
    signal preset_val2_lat  : std_logic_vector(31 downto 0);
    signal load_int_d1      : std_logic;
    signal load_int_d2      : std_logic;
    signal load_int_up      : std_logic;
    signal clk27m_cnt       : std_logic_vector(4 downto 0);
    signal T_us_cnt         : std_logic_vector(23 downto 0);
    signal t_1us            : std_logic;
    signal t_1s             : std_logic;
    signal time_sec_cnt     : std_logic_vector(31 downto 0);
    signal load_d1          : std_logic;
    signal load_d2          : std_logic;
    signal preset_load_hold : std_logic;
    signal preset_load      : std_logic;
    
    attribute mark_debug    : string;
--    attribute mark_debug of  preset_load            : signal is "true";
--    attribute mark_debug of  load_int_up           : signal is "true";

begin

    process(iCLK27M)
    begin
        if(iCLK27M'event and iCLK27M='1') then
            if(iPRESET_LOAD='1') then
                preset_load_hold    <= '1';
            elsif(load_int_up='1') then
                preset_load_hold    <= '0';
            end if;
            
            load_d1     <= iPRESET_LOAD;
            load_d2     <= load_d1;            
            preset_load <= load_d1 and (not load_d2);
            
            load_int_d1 <= iLOAD_INT;
            load_int_d2 <= load_int_d1;
            load_int_up <= load_int_d1 and (not load_int_d2);
        end if;
    end process;
    
    process(iCLK27M)
    begin
        if(iCLK27M'event and iCLK27M='1') then            
            if(load_int_up = '1') and (preset_load_hold = '1') then
                clk27m_cnt  <= (others=>'0');
                t_1us       <= '0';
            else
                if(clk27m_cnt = conv_std_logic_vector(27-1,5)) then
                    clk27m_cnt  <= (others=>'0');
                    t_1us       <= '1';
                else
                    clk27m_cnt  <= clk27m_cnt + '1';
                    t_1us       <= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK27M)
    begin
        if(iCLK27M'event and iCLK27M='1') then            
                if(preset_load = '1') then 
                    preset_val1_lat <= iPRESET_VAL1;
                    preset_val2_lat <= iPRESET_VAL2;
                elsif(load_int_up = '1') and (preset_load_hold = '1') then
                    T_us_cnt        <= preset_val1_lat(23 downto 0);
                    time_sec_cnt    <= preset_val2_lat;
                elsif(t_1us = '1') then
                    if(T_us_cnt = conv_std_logic_vector(1000000-1,24)) then -- 1s
                        T_us_cnt        <= (others=>'0');                    
                        time_sec_cnt    <= time_sec_cnt + '1'; 
                    else
                        T_us_cnt        <= T_us_cnt + '1';
                    end if;
                end if;            
            
            oTIMESTAMP(31 downto 0)     <= x"00" & T_us_cnt;
            oTIMESTAMP(63 downto 32)    <= time_sec_cnt;
            oPPS_OUT    <= time_sec_cnt(0);
        end if;
    end process;   

end Behavioral;
