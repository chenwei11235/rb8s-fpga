
--*******************************************************************************************************************
--  Description:
--    
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/07  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

Library UNISIM;
use UNISIM.vcomponents.all;

library work;
use work.smpte_4k_pkg.all;

entity vid_clk_gen is
port (
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_CLK148M5   : in    std_logic;
    iVID_CLK148M35  : in    std_logic;
    oVID_CLK        : out   std_logic   -- 148M/74M/27M
);
end vid_clk_gen;

architecture RTL of vid_clk_gen is

    signal clk148m5_re      : std_logic;
    signal clk148m5_fe      : std_logic;
    signal clk148m5_regen   : std_logic;
    signal clk148m35_re     : std_logic;
    signal clk148m35_fe     : std_logic;
    signal clk148m35_regen  : std_logic;
    signal clk74m25         : std_logic;
    signal clk74m18         : std_logic;
    signal clk148m5_cnt     : std_logic_vector(3 downto 0);
    signal clk27m           : std_logic;
    
    signal vid_std_sd       : std_logic;
    signal vid_std_hd       : std_logic;
    signal vid_rate_N       : std_logic;
    signal vid_clk_mux      : std_logic;
    signal vid_clk_out      : std_logic;
 
begin
    
    -- 148M Clock Re-generation
    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='1') then
            clk148m5_re <= not clk148m5_re;
        end if;
    end process;
    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='0') then
            clk148m5_fe <= not clk148m5_fe;
        end if;
    end process;
    clk148m5_regen  <= clk148m5_re xor clk148m5_fe;
        
    process(iVID_CLK148M35)
    begin
        if (iVID_CLK148M35'event and iVID_CLK148M35='1') then
            clk148m35_re<= not clk148m35_re;
        end if;
    end process;
    process(iVID_CLK148M35)
    begin
        if (iVID_CLK148M35'event and iVID_CLK148M35='0') then
            clk148m35_fe<= not clk148m35_fe;
        end if;
    end process;
    clk148m35_regen <= clk148m35_re xor clk148m35_fe;
    
    -- 74M Clock Generation
    clk74m25    <= clk148m5_re;
    clk74m18    <= clk148m35_re;
    
    -- 27M Clock Generation
    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='1') then
            if (clk148m5_cnt="1010") then
                clk148m5_cnt    <= (others=>'0');
            else
                clk148m5_cnt    <= clk148m5_cnt + '1';
            end if;
        end if;
    end process;
        
    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='1') then
            if (clk148m5_cnt="1010") then
                clk27m  <= '0';
            elsif (clk148m5_cnt="0001") then
                clk27m  <= '1';
            elsif (clk148m5_cnt="0100") then
                clk27m  <= '0';
            elsif (clk148m5_cnt="0111") then
                clk27m  <= '1';
            end if;
        end if;
    end process;
    
    -- clock mux and buffer
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_hd  <= vidStd_is_rate_HD(iVID_STD);
    vid_rate_N  <= vidStd_is_framerate_whole(iVID_STD);
    
    vid_clk_mux <= clk27m           when vid_std_sd='1' else
                   clk74m25         when (vid_std_hd='1' and vid_rate_N='1') else
                   clk74m18         when (vid_std_hd='1' and vid_rate_N='0') else
                   clk148m5_regen   when vid_rate_N='1' else
                   clk148m35_regen;

    vid_clk_bufg : BUFG
    port map (
       O    => vid_clk_out,     -- 1-bit output: Buffer
       I    => vid_clk_mux     -- 1-bit input: Buffer
    );
    oVID_CLK    <= vid_clk_out;
    
end RTL;
