-----------------------------------------------------------------------------------------
-- Description
--      
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/02/22  Initial Draft
-----------------------------------------------------------------------------------------

library ieee;                       
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity aud_generator is 
port (
    iCLK        : in    std_logic;                      -- master clock, must be higher than 24.576MHz
    iCLK_LR     : in    std_logic;                      -- 48KHz LR clock (falling edge to start left channel)
    iAUD_MODE   : in    std_logic_vector(1 downto 0);  -- "00": mute; "01": test counter; "10": 0dBFS 1KHz tone
    oAUD_DATA   : out   std_logic_vector(23 downto 0) 
);
end aud_generator;

architecture rtl of aud_generator is

    signal clk_lr_d1    : std_logic;
    signal clk_lr_d2    : std_logic;
    signal clk_lr_dn    : std_logic;
    signal tst_cnt      : std_logic_vector(15 downto 0);
    signal tone_1k      : std_logic_vector(23 downto 0);
    signal aud_data     : std_logic_vector(23 downto 0);
    
begin
    
    -- falling edge of LR clock
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            clk_lr_d1   <= iCLK_LR;
            clk_lr_d2   <= clk_lr_d1;
            clk_lr_dn   <= clk_lr_d2 and (not clk_lr_d1);
        end if;
    end process;
    
    -- 16b test counter
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iAUD_MODE/="01") then
                tst_cnt <= (others=>'0');
            elsif (clk_lr_dn='1') then
                tst_cnt <= tst_cnt + '1';
            end if;
        end if;
    end process;
    
    -- audio tone
    audtone_inst: entity work.audtone
    port map(
        iClk        => iCLK,        -- master clock, must be higher than 24.576MHz
        iRefClk     => iCLK_LR,     -- 48KHz LR clock (falling edge to start left channel)
        iSmplRate   => "01",        -- "00": 96KHz; "01": 48KHz; "10": 32KHz, "11": 24KHz
        oOutputEn   => open,
        oOut400     => open,
        oOut1000    => tone_1k,
        oOut2000    => open,
        oOut4000    => open
    );

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (clk_lr_dn='1') then
                if (iAUD_MODE="00") then
                    aud_data    <= (others=>'0');
                elsif (iAUD_MODE="01") then
                    aud_data    <= tst_cnt & x"A6";
                elsif (iAUD_MODE="10") then
                    aud_data    <= tone_1k;
                end if;
            end if;
        end if;
    end process;
    oAUD_DATA   <= aud_data;
    
end rtl;


