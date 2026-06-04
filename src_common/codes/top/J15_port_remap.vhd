-----------------------------------------------------------------------------------------
-- Description 
-- For compatible with VAOP and Analog Audio of RB6B card,their ports multiplex on J15.But port definition different.
-- So we remap port definition according to card type
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  ligx         2018/11/12  Initial Version
-- 1.2  ligx         2018/12/04  Fix output state of J15_P18 and J15_P24 
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;

entity J15_port_remap is
Port ( 
    iCLK100M            : in    std_logic;
    iSYS_RST            : in    std_logic;                      --active high
    iCARD_TYPE          : in    std_logic_vector(3 downto 0);   --"0000":no card; "0001":vaop;  "0010":analog audio 
    
    --tx analog audio i2s 
    iI2S_24M576_TX      : in    std_logic;          --24.576Mhz
    iI2S_MCLK_TX        : in    std_logic;          --12.288Mhz
    iI2S_BCLK_TX        : in    std_logic;          --3.072Mhz
    iI2S_LRCLK_TX       : in    std_logic;          --48Khz
    iI2S_DATA_TX        : in    tD1_x16;
    
    --rx analog audio i2s 
    iI2S_BCLK_RX        : in    std_logic;
    iI2S_LRCLK_RX       : in    std_logic;
    oI2S_DATA_RX        : out   tD1_x8;
    
    --rx/tx AES
    iAES_DATA_TX        : in    tD1_x8;
    oAES_DATA_RX        : out   tD1_x8;   
    
    --mic control chip of Analog audio card
    iPGA2505_SCK        : in    std_logic;
    iPGA2505_CS1        : in    std_logic;
    iPGA2505_CS2        : in    std_logic;
    iPGA2505_DATA       : in    std_logic;
    
    --VAOP/Analog Audio multiplex on J15
    --PORT  description:                       vaop         / analog audio          / direction
    ioJ15_P1            : inout std_logic;  --ALRCLK        / LRCK_OUT(CS4385)DA    / OUT
    ioJ15_P4            : inout std_logic;  --ABCLK         / MCLK_OUT(CS4385)      / OUT
    ioJ15_P5            : inout std_logic;  --ASDATA_IN1    / SDOUT3(CS5368)AD      / IN
    ioJ15_P7            : inout std_logic;  --ASDATA_IN3    / SDOUT2(CS5368)        / IN
    ioJ15_P8            : inout std_logic;  --ADDATA_IN2    / SDOUT4                / IN
    ioJ15_P9            : inout std_logic;  --DLRCLK        / LRCK_IN(CS5368)       / OUT
    ioJ15_P10           : inout std_logic;  --ASDATA_IN4    / SDOUT1(CS5368)        / OUT
    ioJ15_P12           : inout std_logic;  --DBCLK         / MCLK_IN(CS5368)12.288M/ OUT
    ioJ15_P13           : inout std_logic;  --DSDATA_OUT1   / SCLK_IN(CS5368)       / OUT
    ioJ15_P16           : inout std_logic;  --DSDATA_OUT2   / SDIN1(CS4385)         / OUT
    ioJ15_P17           : inout std_logic;  --DSDATA_OUT3   / SDIN2                 / OUT
    ioJ15_P18           : inout std_logic;  --DSDATA_OUT4   / RST                   / OUT
    ioJ15_P20           : inout std_logic;  --MCLKI         / SDIN3                 / OUT
    ioJ15_P21           : inout std_logic;  --NC
    ioJ15_P24           : inout std_logic;  --RST_N_AUD     / SCLK_OUT(CS4385)      / OUT
    ioJ15_P25           : inout std_logic;  --NC(OEOUT_1981)
    ioJ15_P28           : inout std_logic;  --NC(HSOUT_1981)
    ioJ15_P29           : inout std_logic;  --NC(VSOUT_1981)    
    ioJ15_P36           : inout std_logic;  --AES_OUT5/6_C  / SDI(PGA2505)          / OUT
    ioJ15_P37           : inout std_logic;  --AES_OUT7/8_C  / SDIN4(CS4385)         / OUT
    ioJ15_P40           : inout std_logic;  --AES_OUT1/2_C  / SCLK(PGA2505)         / OUT
    ioJ15_P41           : inout std_logic;  --AES_OUT3/4_C  / /CS2(PGA2505)         / OUT
    ioJ15_P44           : inout std_logic;  --AES_IN7/8_C   / NC                    / IN
    ioJ15_P45           : inout std_logic;  --AES_IN1/2_C   / NC                    / IN
    ioJ15_P47           : inout std_logic;  --ONE_WIRE      / /CS1(PGA2505)         / OUT
    ioJ15_P48           : inout std_logic;  --AES_IN3/4_C   / NC                    / IN
    ioJ15_P49           : inout std_logic   --AES_IN5/6_C   / NC                    / IN
);
end J15_port_remap;

architecture Behavioral of J15_port_remap is
    signal vaop_card        : std_logic;    --0:not vaop;   1:vaop
    signal analog_audio_card: std_logic;    --0:not analog_audio_card;   1:analog_audio_card
    signal detected_card    : std_logic;
    signal aud_reset_done   : std_logic;
    signal rst_delay_cnt    : std_logic_vector(5 downto 0);
    
    signal j15_p1_out       : std_logic;
    signal j15_p4_out       : std_logic;
    signal j15_p9_out       : std_logic;
    signal j15_p12_out      : std_logic;
    signal j15_p13_out      : std_logic;
    signal j15_p16_out      : std_logic;
    signal j15_p17_out      : std_logic;
    signal j15_p18_out      : std_logic;
    signal j15_p20_out      : std_logic;
    signal j15_p24_out      : std_logic;
    signal j15_p36_out      : std_logic;
    signal j15_p37_out      : std_logic;
    signal j15_p40_out      : std_logic;
    signal j15_p41_out      : std_logic;
    signal j15_p47_out      : std_logic;
        
    signal j15_p5_in        : std_logic;
    signal j15_p7_in        : std_logic;
    signal j15_p8_in        : std_logic;
    signal j15_p10_in       : std_logic;
    signal j15_p44_in       : std_logic;
    signal j15_p45_in       : std_logic;
    signal j15_p48_in       : std_logic;
    signal j15_p49_in       : std_logic;
    
    signal aud_reset_n      : std_logic;       
begin
    aud_reset_n         <= not iSYS_RST;    
    analog_audio_card   <= '1' when iCARD_TYPE = "0010" else '0';
    vaop_card           <= '1' when iCARD_TYPE = "0001" else '0';
    detected_card       <= analog_audio_card or vaop_card;
    
    process(iCLK100M)
    begin
        if(iCLK100M'event and iCLK100M='1') then
            if(iSYS_RST='1') then
                rst_delay_cnt <= (others=>'0');
            elsif(rst_delay_cnt(rst_delay_cnt'high) = '0') then
                rst_delay_cnt   <= rst_delay_cnt + '1';            
            end if;
            aud_reset_done  <= rst_delay_cnt(rst_delay_cnt'high);
        end if;
    end process;
    
    ------------------output port-----------------
    j15_p1_out  <= iI2S_LRCLK_RX    when vaop_card='1' else iI2S_LRCLK_TX;
    j15_p4_out  <= iI2S_BCLK_RX     when vaop_card='1' else iI2S_24M576_TX;
    j15_p9_out  <= iI2S_LRCLK_TX    when vaop_card='1' else iI2S_LRCLK_RX;
    j15_p12_out <= iI2S_BCLK_TX     when vaop_card='1' else iI2S_MCLK_TX;
    j15_p13_out <= iI2S_DATA_TX(0)  when vaop_card='1' else iI2S_BCLK_RX;  
    j15_p16_out <= iI2S_DATA_TX(1)  when vaop_card='1' else iI2S_DATA_TX(0);   
    j15_p17_out <= iI2S_DATA_TX(2)  when vaop_card='1' else iI2S_DATA_TX(1); 
    j15_p18_out <= iI2S_DATA_TX(3)  when vaop_card='1' and detected_card='1' else aud_reset_n; 
    j15_p24_out <= aud_reset_n      when vaop_card='1' or detected_card='0' else iI2S_BCLK_TX;  
    j15_p20_out <= iI2S_24M576_TX   when vaop_card='1' else iI2S_DATA_TX(2);     
    j15_p36_out <= iAES_DATA_TX(2)  when vaop_card='1' else iPGA2505_DATA;  
    j15_p37_out <= iAES_DATA_TX(3)  when vaop_card='1' else iI2S_DATA_TX(3);
    j15_p40_out <= iAES_DATA_TX(0)  when vaop_card='1' else iPGA2505_SCK;  
    j15_p41_out <= iAES_DATA_TX(1)  when vaop_card='1' else iPGA2505_CS2;  
    j15_p47_out <= '0'              when vaop_card='1' else iPGA2505_CS1;  
    
    ioJ15_P1    <=  j15_p1_out  when detected_card = '1' else 'Z';
    ioJ15_P4    <=  j15_p4_out  when detected_card = '1' else 'Z';
    ioJ15_P9    <=  j15_p9_out  when detected_card = '1' else 'Z';
    ioJ15_P12   <=  j15_p12_out when detected_card = '1' else 'Z';
    ioJ15_P13   <=  j15_p13_out when detected_card = '1' else 'Z';
    ioJ15_P16   <=  j15_p16_out when detected_card = '1' else 'Z';
    ioJ15_P17   <=  j15_p17_out when detected_card = '1' else 'Z';
    ioJ15_P18   <=  j15_p18_out ;   --As aud_reset_n in analog audio
    ioJ15_P20   <=  j15_p20_out when detected_card = '1' else 'Z';
    ioJ15_P24   <=  j15_p24_out ;   --As aud_reset_n in VAOP
    ioJ15_P36   <=  j15_p36_out when detected_card = '1' else 'Z';
    ioJ15_P37   <=  j15_p37_out when detected_card = '1' else 'Z';
    ioJ15_P40   <=  j15_p40_out when detected_card = '1' else 'Z';
    ioJ15_P41   <=  j15_p41_out when detected_card = '1' else 'Z';
    ioJ15_P47   <=  j15_p47_out when detected_card = '1' else 'Z';   
    
    -------------input port--------------
    j15_p5_in   <= ioJ15_P5;
    j15_p7_in   <= ioJ15_P7;
    j15_p8_in   <= ioJ15_P8;
    j15_p10_in  <= ioJ15_P10;
    j15_p44_in  <= ioJ15_P44;
    j15_p45_in  <= ioJ15_P45;
    j15_p48_in  <= ioJ15_P48;
    j15_p49_in  <= ioJ15_P49;
    
    oI2S_DATA_RX(0) <= j15_p5_in  when vaop_card='1' else j15_p10_in;   
    oI2S_DATA_RX(1) <= j15_p8_in  when vaop_card='1' else j15_p7_in;   
    oI2S_DATA_RX(2) <= j15_p7_in  when vaop_card='1' else j15_p5_in;   
    oI2S_DATA_RX(3) <= j15_p10_in when vaop_card='1' else j15_p8_in;   
    
    oAES_DATA_RX(0) <= j15_p45_in;
    oAES_DATA_RX(1) <= j15_p48_in;
    oAES_DATA_RX(2) <= j15_p49_in;
    oAES_DATA_RX(3) <= j15_p44_in;
    
end Behavioral;
