--*******************************************************************************************************************
-- Description:
-- oAUD_VALID must aligned with end of oAUD_CHAN/oAUD_DATA/oAUD_CUVZ for match par2ser64 input timing
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/09  ligx          Initial version        
--	1.2		2018/04/04	ligx		adjust output timing for match par2ser64 input timing
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.audio_proc_pkg.all;

entity aud_out_merge is
port (
    -- General
    iAUD_CLK            : in    std_logic;                      --49.152M 
    -- Audio Group Input
    iAUD_GRP_VALID      : in    tD1_x64;
    iAUD_GRP_CHAN       : in    tD4_x64;
    iAUD_GRP_DATA       : in    tD24_x64;
    iAUD_GRP_CUVZ       : in    tD4_x64;
    
    -- Controls 
    iAUD_OUT_CHAN_SEL   : in    tD3_x64;    --select audio pair for output
    
    -- Video Output
    oAUD_VALID          : out   std_logic;                      
    oAUD_CHAN           : out   std_logic_vector(5 downto 0);    --64 channels
    oAUD_DATA           : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ           : out   std_logic_vector(3 downto 0)
);
end aud_out_merge;

architecture rtl of aud_out_merge is    
      
    signal aud_chan_d1      : tD4_x64;
    signal aud_valid_d1     : tD1_x64;    
    signal aud_data         : tD28_x64;
    signal aud_data_latch   : tD1_x64;
    signal aud_data_L       : tD28_x64;
    signal aud_data_R       : tD28_x64;
    
    signal interval_cnt     : std_logic_vector(9 downto 0);
    signal LR_ch            : std_logic;
    signal aud_out_valid    : std_logic;
    signal aud_out_chan     : std_logic_vector(5 downto 0); 
    signal aud_out_data     : std_logic_vector(23 downto 0);
    signal aud_out_cuvz     : std_logic_vector(3 downto 0);    
    
    attribute mark_debug        : string;
--    attribute mark_debug of interval_cnt      : signal is "true";
--    attribute mark_debug of aud_valid_d1      : signal is "true";
--    attribute mark_debug of aud_chan_d1      : signal is "true";
--    attribute mark_debug of iAUD_OUT_CHAN_SEL      : signal is "true";
--    attribute mark_debug of aud_data      : signal is "true";
--    attribute mark_debug of aud_data_L      : signal is "true";
--    attribute mark_debug of aud_data_R      : signal is "true";
       
begin    
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then
            interval_cnt    <= interval_cnt + '1';
        end if;
    end process;   
    LR_ch   <= interval_cnt(9);
    
    aud_in_grp_latch:for i in 0 to 63 generate    
        process(iAUD_CLK)
        begin
            if(iAUD_CLK'event and iAUD_CLK = '1') then
                aud_valid_d1(i) <= iAUD_GRP_VALID(i);
                aud_chan_d1(i)  <= iAUD_GRP_CHAN(i);
                if(iAUD_GRP_VALID(i) = '1') then
                    if(iAUD_GRP_CHAN(i)(2 downto 0) = iAUD_OUT_CHAN_SEL(i)) then  --latch data of selected chan
                        aud_data(i)(23 downto 0)    <= iAUD_GRP_DATA(i);
                        aud_data(i)(27 downto 24)   <= iAUD_GRP_CUVZ(i);
                        aud_data_latch(i)           <= '1';
                    end if;
                else
                    aud_data_latch(i) <= '0';                    
                end if;
                
                if(aud_data_latch(i) = '1') then        --assign aud data to L/R channel
                    if(aud_chan_d1(i)(3) = '0') then
                        aud_data_L(i)   <= aud_data(i); --left channel
                    else
                        aud_data_R(i)   <= aud_data(i); --right channel
                    end if;
                end if;
            end if;
        end process;    
    end generate aud_in_grp_latch;      
    
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then 
            if(interval_cnt(3 downto 0) = "1110") then            
                aud_out_valid   <= '1'; 
            else
                aud_out_valid   <= '0';
            end if;  
                                   
            if(interval_cnt(3 downto 0) = "1111") then 
                aud_out_chan        <= interval_cnt(9 downto 4); 
                if(LR_ch = '0') then    --left ch
                    aud_out_data    <= aud_data_L(conv_integer(interval_cnt(9 downto 4)))(23 downto 0);
                    aud_out_cuvz    <= aud_data_L(conv_integer(interval_cnt(9 downto 4)))(27 downto 24);
                else                    --right ch
                    aud_out_data    <= aud_data_R(conv_integer(interval_cnt(9 downto 4)))(23 downto 0);
                    aud_out_cuvz    <= aud_data_R(conv_integer(interval_cnt(9 downto 4)))(27 downto 24);
                end if;           
            end if;
        end if;
    end process;  
    
    oAUD_VALID  <= aud_out_valid;
    oAUD_CHAN   <= aud_out_chan;
    oAUD_DATA   <= aud_out_data;
    oAUD_CUVZ   <= aud_out_cuvz;
end rtl;
