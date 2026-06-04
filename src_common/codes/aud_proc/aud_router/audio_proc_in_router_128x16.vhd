
--*******************************************************************************************************************
-- Description:
-- 128 audio input channels
-- 16 audio channels output
-- 
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/27  ligx          Initial version                      
--*******************************************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;

entity audio_proc_in_router_128x16 is 
port (
    iAUD_CLK           : in    std_logic;  
    
    -- 16 Audio output channels source select register(128x1)
    iAUD_SRC_SEL        : in    tD7_x16;
    
    -- 128 TDM audio input channels 
    iAUD_VALID          : in    std_logic;                     
    iAUD_CHAN           : in    std_logic_vector(6 downto 0);   
    iAUD_DATA           : in    std_logic_vector(27 downto 0);
    
    -- 16 TDM Audio Outputs channels
    oAUD_VALID          : out   std_logic;                      
    oAUD_CHAN           : out   std_logic_vector(3 downto 0);  
    oAUD_DATA           : out   std_logic_vector(27 downto 0)  
);
end audio_proc_in_router_128x16;

architecture rtl of audio_proc_in_router_128x16 is  
    
    signal  aud_valid_d1        : std_logic;
    signal  aud_router_chan     : std_logic_vector(6 downto 0);    
    signal  aud_chan_src_sel    : std_logic_vector(3 downto 0);
    
    signal  aud_valid_routed    : std_logic;
    signal  aud_chan_routed     : std_logic_vector(6 downto 0); 
    signal  aud_data_routed     : std_logic_vector(27 downto 0);
    signal  aud_chan_routed_d1  : std_logic_vector(6 downto 0); 
    signal  aud_data_routed_d1  : std_logic_vector(27 downto 0);
    
    signal  aud_valid_out       : std_logic;                      
    signal  aud_chan_out        : std_logic_vector(3 downto 0); 
    signal  aud_data_out        : std_logic_vector(27 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of aud_router_chan     : signal is "true";
--    attribute mark_debug of aud_chan_routed     : signal is "true";
--    attribute mark_debug of aud_valid_routed    : signal is "true";
begin 
    --16 output channels map into 128 channels
    aud_chan_src_sel <= iAUD_CHAN(6 downto 3);
    
    process(iAUD_CLK)
    begin
        if (iAUD_CLK'event and iAUD_CLK='1') then
            aud_valid_d1    <= iAUD_VALID;            
            aud_router_chan <= iAUD_SRC_SEL(conv_integer(aud_chan_src_sel)); --latch one clock           
        end if;
    end process;
    
    --iAUD_CHAN,iAUD_DATA and iAUD_SRC_SEL align with iAUD_CLK rising edge,and hold 8 iAUD_CLKs.
    --so aud_valid_d1 and aud_router_chan delay 1 iAUD_CLK have no effection
    aud_router_inst : entity work.aud_router 
    generic map(
        gAUD_CH_LOG2    => 7,   -- 2^gAUD_CH_LOG2 channels; 2^7=128channels
        gPAGE_SIZE      => 1    -- 2^gPAGE_SIZE pages
        )
    port map(
        iAUD_CLK           => iAUD_CLK,
        -- Audio Input
        iAUD_VALID          => aud_valid_d1,  
        iAUD_CHAN           => iAUD_CHAN,   
        iAUD_DATA           => iAUD_DATA,          
        --audio channel select
        iAUD_OUT_CHAN_SEL   => aud_router_chan, 
        
        -- Audio Outputs
        oAUD_VALID          => aud_valid_routed,
        oAUD_CHAN           => aud_chan_routed,        
        oAUD_DATA           => aud_data_routed   
    );    
    
    --pick 16 channels from 128 input channels as output channels
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then 
            aud_chan_routed_d1  <= aud_chan_routed;
            aud_data_routed_d1  <= aud_data_routed;
            if(aud_valid_routed = '1') and (aud_chan_routed(2 downto 0) = "001") then
                aud_valid_out   <= '1';
                aud_data_out   <= aud_data_routed_d1;
                aud_chan_out   <= aud_chan_routed_d1(6 downto 3);
            else
                aud_valid_out   <= '0';
            end if;              
        end if;
    end process;
    
    -- output latch
    process(iAUD_CLK)
    begin
        if(iAUD_CLK'event and iAUD_CLK = '1') then           
            oAUD_DATA   <= aud_data_out;
            oAUD_VALID  <= aud_valid_out;
            oAUD_CHAN   <= aud_chan_out;
        end if;
    end process;
    
end rtl;

