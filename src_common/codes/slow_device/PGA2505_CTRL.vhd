-----------------------------------------------------------------------------------------
-- Description 
-- PGA2505: micphone Preamplifier 
-- bit15  14  13  12  11-8 | 7-6  5-0
--  /DC   CM  ZC  OR  D4-D1  00   G5-G0
-- DC Servo Enable: active low
-- CM Servo Enable: Active high
-- Zero Crossing Detect: Active high
-- Over-Range Indicator Bit: 0=5.1Vrms,1=4.0Vrms
-- Data for GPO4-1
-- Preamplifier Gain£¬where N = G[5:0]DEC
-- For N = 0£¬        Gain = 0dB
-- For N = 1 to 17£¬  Gain = £¨6 + 3N£©DB
-- For N = 18 to 31£¬ Gain = 60dB
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ligx         2018/11/12  Initial Version
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity PGA2505_CTRL is
Port (
    iCLK100M            : in    std_logic;          --100M
    iSYS_RST            : in    std_logic;
    iTRIG               : in    std_logic;
    
    iMIC48V_ON_L        : in    std_logic;          --PGA2502_1->GPO2.magic power 48v switch. 1:on; 0:off
    iMIC48V_ON_R        : in    std_logic;          --PGA2502_2->GPO2.magic power 48v switch. 1:on; 0:off
    iMIC_LINEIN_SEL     : in    std_logic;          --PGA2502_1->GPO1. 0: line in; 1:mic 
    iGPO                : in    std_logic_vector(4 downto 0);   -- PGA2502_1->GP04/3 & PGA2502_2->GP04/3/1,unused
    iAMP_GAIN_L         : in    std_logic_vector(5 downto 0);   -- PGA2502_1->Preamplifier Gain£¬where N = G[5:0]DEC
    iAMP_GAIN_R         : in    std_logic_vector(5 downto 0);   -- PGA2502_2->Preamplifier Gain£¬where N = G[5:0]DEC
    
    --SPI Pins of PGA2505
    oSCLK               : out   std_logic;                      --6.25Mhz
    oCS1_N              : out   std_logic;                      --PGA2502_1;
    oCS2_N              : out   std_logic;                      --PGA2502_2
    oSDATA              : out   std_logic
    );
end PGA2505_CTRL;

architecture Behavioral of PGA2505_CTRL is
    signal ctrl_in1_d1  : std_logic_vector(15 downto 0);
    signal ctrl_in1_d2  : std_logic_vector(15 downto 0);
    signal ctrl_in1_x   : std_logic;
    
    signal ctrl_in2_d1  : std_logic_vector(15 downto 0);
    signal ctrl_in2_d2  : std_logic_vector(15 downto 0);
    signal ctrl_in2_x   : std_logic; 
    
    signal ctrl_data_out   : std_logic_vector(15 downto 0);
    signal spi_out_state    : std_logic_vector(1 downto 0);
    
    signal sclk_div_cnt     : std_logic_vector(3 downto 0);
    signal sbit_cnt         : std_logic_vector(3 downto 0);
    signal sclk_out         : std_logic;
    signal cs_out1          : std_logic;
    signal cs_out2          : std_logic;
    signal sdata_out        : std_logic;
    
    signal trig_in1         : std_logic;
    signal trig_in2         : std_logic;
    
    attribute mark_debug    : string;    
    -- attribute mark_debug of ctrl_in1_x              : signal is "true";
    -- attribute mark_debug of ctrl_in2_x              : signal is "true";    
    -- attribute mark_debug of spi_out_state           : signal is "true"; 
    -- attribute mark_debug of sclk_div_cnt            : signal is "true";  
    -- attribute mark_debug of sbit_cnt                : signal is "true";     
    -- attribute mark_debug of ctrl_data_out           : signal is "true";   
    -- attribute mark_debug of oSCLK                   : signal is "true";
    -- attribute mark_debug of oCS1_N                  : signal is "true";
    -- attribute mark_debug of oCS2_N                  : signal is "true";
    -- attribute mark_debug of oSDATA                  : signal is "true";
begin    
    
    process(iCLK100M)
    begin
        if(iCLK100M'event and iCLK100M='1') then
            trig_in1    <= iTRIG;
            trig_in2    <= trig_in1;
            
            ctrl_in1_d1  <= "0110" & iGPO(4 downto 3)&iMIC48V_ON_L&iMIC_LINEIN_SEL & "00"&iAMP_GAIN_L;
            ctrl_in1_d2  <= ctrl_in1_d1;
            if(ctrl_in1_d1 /= ctrl_in1_d2) or (trig_in2 = '0' and trig_in1 = '1') then
                ctrl_in1_x      <= '1';                
            elsif(spi_out_state = "01") then
                ctrl_in1_x   <= '0';
            end if;
            
            ctrl_in2_d1  <= "0110" & iGPO(2 downto 1)&iMIC48V_ON_R&iGPO(0) & "00"&iAMP_GAIN_R;
            ctrl_in2_d2  <= ctrl_in2_d1;
            if(ctrl_in2_d1 /= ctrl_in2_d2) or (trig_in2 = '0' and trig_in1 = '1') then
                ctrl_in2_x      <= '1';                
            elsif(spi_out_state = "11") then
                ctrl_in2_x   <= '0';
            end if;           
        end if;
    end process;   
    
    process(iCLK100M)
    begin
        if(iCLK100M'event and iCLK100M='1') then
            if(iSYS_RST='1') then
                sclk_div_cnt    <= (others=>'0');
                sbit_cnt        <= (others=>'0');
            else                
                if(spi_out_state(0) = '1') then
                    sclk_div_cnt    <= sclk_div_cnt + '1';
                else
                    sclk_div_cnt    <= (others=>'0');
                end if;              
                
                if(spi_out_state(0) = '0') then
                    sbit_cnt    <= (others=>'0');
                elsif(sclk_div_cnt = "1111") then
                    sbit_cnt    <= sbit_cnt + '1';
                end if;
            end if;
        end if;
    end process;    
    
    process(iCLK100M)
    begin
        if(iCLK100M'event and iCLK100M='1') then
            if(iSYS_RST='1') then
                spi_out_state   <= (others=>'0');
                cs_out1 <= '1';
                cs_out2 <= '1';
            else
                case(spi_out_state) is
                when "00" =>
                    cs_out1 <= '1';
                    cs_out2 <= '1';
                    if(ctrl_in1_x='1') then
                        spi_out_state   <= "01";
                        ctrl_data_out  <= ctrl_in1_d2;
                    else
                        spi_out_state   <= "10";
                    end if;
                when "01" =>      --transmit control message to PGA2501_1
                    cs_out1 <= '0';
                    if(sclk_div_cnt = "1111") then  
                        if(sbit_cnt = "1111") then
                            spi_out_state   <= "10";
                        else                    
                            ctrl_data_out  <= ctrl_data_out(14 downto 0) & '0';  
                        end if;                     
                    end if;
                when "10" => 
                    cs_out1 <= '1';
                    if(ctrl_in2_x='1') then
                        spi_out_state   <= "11";
                        ctrl_data_out  <= ctrl_in2_d2;
                    else
                        spi_out_state   <= "00";
                    end if;
                when "11" =>      --transmit control message to PGA2501_2
                    cs_out2 <= '0';
                    if(sclk_div_cnt = "1111") then  
                        if(sbit_cnt = "1111") then
                            spi_out_state   <= "00";
                        else                    
                            ctrl_data_out  <= ctrl_data_out(14 downto 0) & '0';  
                        end if;                     
                    end if;
                end case;
            end if;
        end if;
    end process;
    
    process(iCLK100M)
    begin
        if(iCLK100M'event and iCLK100M='1') then
            oCS1_N      <= cs_out1;
            oCS2_N      <= cs_out2;
            oSDATA      <= ctrl_data_out(15);    
            oSCLK       <= sclk_div_cnt(sclk_div_cnt'high);
        end if;
    end process;
    
end Behavioral;
