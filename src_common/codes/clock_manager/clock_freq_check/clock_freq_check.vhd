
--*******************************************************************************************************************
--  Description:
--          clock frequency min value = gREFCLK_FREQ * (iCLK_FREQ+1) * 10 / (gREFCLK_FREQ * 10 + iCLK_TH_DN)
--          clock frequency max value = gREFCLK_FREQ * (iCLK_FREQ+1) * 10 / (gREFCLK_FREQ * 10 - iCLK_TH_UP)
--          NOTE: iCLK_FREQ should be the practical freqency minus 1, therefore (iCLK_FREQ+1) is used in the above equation
--                gREFCLK_FREQ MUST conform to the practical freqency of the iREFCLK
--                iCLK_FREQ could be different from the practical frequency of iCLK, for example if iCLK is 49.152MHz,
--                  then iCLK_FREQ could be (49-1) and set iCLK_TH_DN=2 and iCLK_TH_UP=3 (48.8MHz - 49.29MHz)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/13  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity clock_freq_check is
generic(
    gREFCLK_FREQ: integer:=50
    );
port (
    iREFCLK     : in    std_logic;                      -- reference clock, 10MHz - 100MHz
    iREFCLK_1MS : in    std_logic;                      -- 1ms timer flag (one clock high)
    iCLK        : in    std_logic;   
    iCLK_FREQ   : in    std_logic_vector(9 downto 0);   -- clock freqency in MHz (should minus 1)
    iCLK_TH_UP  : in    std_logic_vector(9 downto 0);   -- clock freqency up threshould
    iCLK_TH_DN  : in    std_logic_vector(9 downto 0);   -- clock freqency low threshould
    oFREQ_OK    : out   std_logic
);
end clock_freq_check;


architecture RTL of clock_freq_check is
    
    signal clk_1us          : std_logic;
    signal clk_1us_cnt      : std_logic_vector(3 downto 0);
    signal clk_10us         : std_logic;

    signal clk_10us_d1      : std_logic;
    signal clk_10us_d2      : std_logic;
    signal clk_10us_d3      : std_logic;
    signal clk_10us_up      : std_logic;
    signal refclk_cnt       : std_logic_vector(9 downto 0);
    signal refclk_cnt_q     : std_logic_vector(9 downto 0);
    signal refclk_cnt_over  : std_logic;
    signal refclk_th_max    : std_logic_vector(9 downto 0);
    signal refclk_th_min    : std_logic_vector(9 downto 0);
    signal refclk_in_wnd    : std_logic;
    signal clk_freq_in_wnd  : std_logic;
    signal clk_freq_ok_cnt  : std_logic_vector(4 downto 0);
    signal clk_freq_ok      : std_logic;
    
begin
    
    -- 10 us flag from input clock
    clk_timer: entity work.clock_timer
    port map(
        iRESET          => '0',
        iREFCLK         => iCLK,
        iREFCLK_1M_DIV  => iCLK_FREQ,
        oTIMER_1US      => clk_1us,
        oTIMER_1MS      => open,
        oTIMER_1S       => open
    );
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (clk_1us='1') then
                if (clk_1us_cnt="1001") then
                    clk_1us_cnt <= "0000";
                else
                    clk_1us_cnt <= clk_1us_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (clk_1us='1') then
                if (clk_1us_cnt="1001") then
                    clk_10us    <= '1';
                elsif (clk_1us_cnt="0100") then
                    clk_10us    <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- reference clock
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            clk_10us_d1 <= clk_10us;
            clk_10us_d2 <= clk_10us_d1;
            clk_10us_d3 <= clk_10us_d2;
            clk_10us_up <= clk_10us_d2 and (not clk_10us_d3);
            if (clk_10us_up='1') then
                refclk_cnt  <= (others=>'0');
                refclk_cnt_q<= refclk_cnt;
            elsif (refclk_cnt_over='0') then
                refclk_cnt  <= refclk_cnt + '1';
            end if;
        end if;
    end process;
    refclk_cnt_over <= '1' when refclk_cnt="1111111111" else '0';
    refclk_th_max   <= conv_std_logic_vector(gREFCLK_FREQ*10-1,10) + iCLK_TH_DN;
    refclk_th_min   <= conv_std_logic_vector(gREFCLK_FREQ*10-1,10) - iCLK_TH_UP;
    refclk_in_wnd   <= '1' when (refclk_cnt_q>=refclk_th_min and refclk_cnt_q<=refclk_th_max) else '0';
    
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            if (refclk_cnt_over='0' and refclk_in_wnd='1') then
                clk_freq_in_wnd <= '1';
            else
                clk_freq_in_wnd <= '0';
            end if;
        end if;
    end process;
    
    process(iREFCLK)
    begin
        if (iREFCLK'event and iREFCLK='1') then
            if (clk_freq_in_wnd='0') then
                clk_freq_ok_cnt <= (others=>'0');
            elsif (iREFCLK_1MS='1' and clk_freq_ok='0') then
                clk_freq_ok_cnt <= clk_freq_ok_cnt + '1';
            end if;
        end if;
    end process;
    clk_freq_ok <= clk_freq_ok_cnt(clk_freq_ok_cnt'high);
    oFREQ_OK    <= clk_freq_ok;
    
end RTL;
