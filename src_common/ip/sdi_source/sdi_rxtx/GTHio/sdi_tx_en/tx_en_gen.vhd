
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/10/19  KZ          First draft
--  1.2     2016/11/13  KZ          Use better way to generate vid_clk_en
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

--***************************** Entity Declaration ****************************

entity tx_en_gen is
generic(
    gHD_CLK148M : std_logic:='1'    -- iVID_CLK=148MHz for HD
    );
port
(
    iVID_CLK    : in    std_logic;
    iVID_MODE   : in    std_logic_vector(1 downto 0);   -- "00":HD; "01":SD; "10":3G
    oVID_CLK_EN : out   std_logic
);
end tx_en_gen;

architecture RTL of tx_en_gen is

    signal vid_std_sd   : std_logic;
    signal vid_std_hd   : std_logic;
    signal clk_cnt      : std_logic_vector(3 downto 0);
    signal clk_en_sd    : std_logic;
    signal clk_en_hd    : std_logic;
    signal vid_clk_en   : std_logic;
    
begin
                      
    vid_std_sd  <= '1' when iVID_MODE="01" else '0';
    vid_std_hd  <= '1' when iVID_MODE="00" else '0';
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (clk_cnt = "1010") then
                clk_cnt <= "0000";
            else
                clk_cnt <= clk_cnt + '1';
            end if;
        end if;
    end process;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (clk_cnt="0000" or clk_cnt="0101") then
                clk_en_sd   <= '1';
            else
                clk_en_sd   <= '0';
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            clk_en_hd   <= not clk_en_hd;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_sd='1') then
                vid_clk_en  <= clk_en_sd;
            elsif (gHD_CLK148M='1' and vid_std_hd='1') then
                vid_clk_en  <= clk_en_hd;
            else
                vid_clk_en  <= '1';
            end if;
        end if;
    end process;
    oVID_CLK_EN <= vid_clk_en;
    
 end RTL;


