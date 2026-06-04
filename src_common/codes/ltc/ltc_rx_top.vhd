
--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/12/04  ligx        Initial version 
--  1.2     2019/02/12  ligx        Comment debug signal
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;


entity ltc_rx_top is
Port ( 
    iCLK27M         : in    std_logic;
    iSYS_RST        : in    std_logic;
    
    iLTC_IN         : in    std_logic;
    
    oLTC_VALID      : out   std_logic;                          --one iCLK27M clock high
    oLTC_PRES       : out   std_logic;    
    oLTC_FR         : out   std_logic_vector(1 downto 0);       --"00":23/24; "01":25; "10":29/30;
    oLTC_OUT_DATA   : out   std_logic_vector(63 downto 0)       --   
);
end ltc_rx_top;

architecture Behavioral of ltc_rx_top is
    signal ltc_rx_pres          : std_logic;    
    signal ltc_frame_rate       : std_logic_vector(1 downto 0);
    signal ltc_valid            : std_logic;
    signal ltc_valid_d1         : std_logic;
    signal ltc_valid_d2         : std_logic;
    signal ltc_valid_up         : std_logic;
    signal ltc_data             : std_logic_vector(63 downto 0);
    
    attribute mark_debug    : string;
    -- attribute mark_debug of  iLTC_IN            : signal is "true";
--    attribute mark_debug of  ltc_valid           : signal is "true";
    -- attribute mark_debug of  ltc_valid_up       : signal is "true";
--    attribute mark_debug of  oLTC_PRES          : signal is "true";
    -- attribute mark_debug of  oLTC_VALID         : signal is "true";
--    attribute mark_debug of  oLTC_OUT_DATA      : signal is "true";
--    attribute mark_debug of  oLTC_FR            : signal is "true";
    
begin
    ltc_rx_inst : entity work.ltc_rx
    Port map ( 
         clk_27m         => iCLK27M,                -- 27MHz video clock
         reset           => iSYS_RST,        
         ltc_ip          => iLTC_IN,                -- BPE LTC input
         ltc_present     => ltc_rx_pres,            -- valid ltc present
         ltc_valid       => ltc_valid,              -- ltc_output_val
         ltc_output      => ltc_data               -- parallel data
    );    
    
    ltx_frm_rate_det_inst: entity work.ltx_frm_rate_det
    generic map(
        gT1US_DIV   =>  x"1B"       --27
    )
    Port map( 
        iSYS_CLK     => iCLK27M,
        iSYS_RST     => iSYS_RST,
        
        iLTC_VALID   => ltc_valid,
        oLTC_FR      => ltc_frame_rate      --ltc frame rate: 00:23/24; 01:25; 10:29/30;
    );    
        
    process(iCLK27M)
    begin
        if(iCLK27M'event and iCLK27M='1') then
            ltc_valid_d1    <= ltc_valid;
            ltc_valid_d2    <= ltc_valid_d1;
            ltc_valid_up    <= ltc_valid_d1 and not ltc_valid_d2;
        end if;
    end process;
    
    oLTC_VALID      <= ltc_valid_up;
    oLTC_PRES       <= ltc_rx_pres;
    oLTC_FR         <= ltc_frame_rate;
    oLTC_OUT_DATA   <= ltc_data;
end Behavioral;
