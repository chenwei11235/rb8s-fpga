--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/13  LIGX        First draft
--*******************************************************************************************************************
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_arith.ALL;
USE ieee.std_logic_unsigned.all;

LIBRARY unisim;
USE unisim.vcomponents.ALL;

library work;
use work.array_data_pkg.all;

entity aud_par_to_tdm is
    Port (
    iSYS_CLK        : in    std_logic;      --video clock,150M
    iSYS_RST        : in    std_logic;      --active high
    
    iPAR_LRCLK      : in    std_logic;      --synchronized with audio clock; 48k    
    iPAR_AUD_DATA   : in    tD24_x16;        --channel map: L0R0L1R1...L7R7
    
    oTDM_AUD_VALID  : out   std_logic;      --1 iSYS_CLK puls at iPAR_LRCLK rising edge or falling edge
    oTDM_AUD_CHAN   : out   std_logic_vector(3 downto 0);   --
    oTDM_AUD_DATA   : out   std_logic_vector(23 downto 0)   --cuvz & aud_data;L0-L7 R0-R7    
);
end aud_par_to_tdm;

architecture Behavioral of aud_par_to_tdm is

    signal lrclk_48khz      : std_logic;
    signal lrclk_d1         : std_logic;
    signal lrclk_d2         : std_logic;
    signal lrclk_d3         : std_logic;
    signal lrclk_d4         : std_logic;
    signal lrclk_dn         : std_logic;
    signal lrclk_up         : std_logic;
    signal interval_cnt     : std_logic_vector(5 downto 0);   
    
    
    signal aud_valid        : std_logic;    
    signal aud_chan         : std_logic_vector(3 downto 0); 
    signal aud_data         : std_logic_vector(23 downto 0);
    signal chan_map_addr    : std_logic_vector(3 downto 0);
    
    attribute mark_debug    : string;
--    attribute mark_debug of aud_valid         : signal is "true";
--    attribute mark_debug of aud_chan         : signal is "true";
--    attribute mark_debug of interval_cnt         : signal is "true";
--    attribute mark_debug of lrclk_dn         : signal is "true";
--    attribute mark_debug of lrclk_up         : signal is "true";
begin
    
    lrclk_48khz    <= iPAR_LRCLK;    
    
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            -- delay several clocks
            lrclk_d1    <= lrclk_48khz;
            lrclk_d2    <= lrclk_d1;
            lrclk_dn    <= (not lrclk_d1) and lrclk_d2;  -- start of left channels
            lrclk_up    <= lrclk_d1 and (not lrclk_d2);  -- start of right channels
        end if;
    end process;
    
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            if(iSYS_RST = '1') then
                interval_cnt    <= (others=>'0');
            elsif (lrclk_dn = '1') or (lrclk_up = '1') then
                interval_cnt    <= (others=>'0');
            elsif(interval_cnt /= "111111") or (aud_chan(2 downto 0) /= "111") then
                interval_cnt    <= interval_cnt + '1';
            end if; 
        end if;
    end process;
    
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            if (interval_cnt = "000000") then
                aud_data    <= iPAR_AUD_DATA(conv_integer(aud_chan(2 downto 0) & aud_chan(3)));
            end if;
        end if;
    end process;
     
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then      
            if(lrclk_dn = '1') then
                aud_chan    <= "0000";
            elsif(lrclk_up = '1') then
                aud_chan    <= "1000";            
            elsif(interval_cnt = "111111") and (aud_chan(2 downto 0) /= "111") then
                aud_chan    <= aud_chan + '1';                             
            end if;
        end if;
    end process;
    
    process(iSYS_CLK)
    begin
        if (iSYS_CLK'event and iSYS_CLK='1') then
            if(interval_cnt = "000001") then
                aud_valid   <= '1';
            else
                aud_valid   <= '0';         
            end if;
        end if;
    end process;    
    
    oTDM_AUD_VALID  <= aud_valid;
    oTDM_AUD_CHAN   <= aud_chan;
    oTDM_AUD_DATA   <= aud_data;
end Behavioral;
