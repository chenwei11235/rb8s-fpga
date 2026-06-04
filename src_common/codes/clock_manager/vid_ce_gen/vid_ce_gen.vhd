
--*******************************************************************************************************************
--  Description:
--      Generate the clock enable flag for different format rate and transfer to 150MHz (or higher clock rate) domain
--      oVID_CE_CLK150M:
--      b0: 13.5MHz   for SD
--      b1: 27MHz     for SD
--      b2: 74.25MHz  for HD or 4K half frame rate (96b width)
--      b3: 148.5MHz  for 3G or 4K full frame rate (96b width)
--      b4: 74.18MHz  for HD or 4K half frame rate (96b width)
--      b5: 148.35MHz for 3G or 4K full frame rate (96b width)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/13  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity vid_ce_gen is
port (
    iRESET              : in    std_logic;
    iCLK_150M           : in    std_logic;
    iVID_CLK148M5       : in    std_logic;
    iVID_CLK148M35      : in    std_logic;
    oVID_CE_CLK150M     : out   std_logic_vector(7 downto 0)
);
end vid_ce_gen;

architecture RTL of vid_ce_gen is

    signal cnt_clk148m5     : std_logic_vector(3 downto 0);
    signal vid_ce_13m5      : std_logic;
    signal vid_ce_27m       : std_logic;
    signal vid_ce_74m25     : std_logic;
    signal vid_ce_74m18     : std_logic;
    
    signal xfer_clk_in      : std_logic_vector(7 downto 0);
    signal xfer_clken_in    : std_logic_vector(7 downto 0);
    signal xfer_clken_out   : std_logic_vector(7 downto 0);
    signal xfer_clken_out_d1: std_logic_vector(7 downto 0);
    signal xfer_clken_out_d2: std_logic_vector(7 downto 0);
    
begin

    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='1') then
            if (cnt_clk148m5="1010") then
                cnt_clk148m5    <= "0000";
            else
                cnt_clk148m5    <= cnt_clk148m5 + '1';
            end if;
        end if;
    end process;
    
    process(iVID_CLK148M5)
    begin
        if (iVID_CLK148M5'event and iVID_CLK148M5='1') then
            if (cnt_clk148m5="0000") then
                vid_ce_13m5     <= '1';
            else
                vid_ce_13m5     <= '0';
            end if;
            
            if (cnt_clk148m5="0000" or cnt_clk148m5="0101") then
                vid_ce_27m      <= '1';
            else
                vid_ce_27m      <= '0';
            end if;
            
            vid_ce_74m25    <= not vid_ce_74m25;
        end if;
    end process;
    
    process(iVID_CLK148M35)
    begin
        if (iVID_CLK148M35'event and iVID_CLK148M35='1') then
            vid_ce_74m18    <= not vid_ce_74m18;
        end if;
    end process;
    
    xfer_clk_in(0)  <= iVID_CLK148M5;
    xfer_clken_in(0)<= vid_ce_13m5;
    xfer_clk_in(1)  <= iVID_CLK148M5;
    xfer_clken_in(1)<= vid_ce_27m;
    xfer_clk_in(2)  <= iVID_CLK148M5;
    xfer_clken_in(2)<= vid_ce_74m25;
    xfer_clk_in(3)  <= iVID_CLK148M5;
    xfer_clken_in(3)<= '1';
    xfer_clk_in(4)  <= iVID_CLK148M35;
    xfer_clken_in(4)<= vid_ce_74m18;
    xfer_clk_in(5)  <= iVID_CLK148M35;
    xfer_clken_in(5)<= '1';
    
    ce_xfer_grp: for i in 0 to 5 generate
        ce_xfer: entity work.vid_clk_xfer
        generic map(
            gBUS_WIDTH  => 2
            )
        port map(
            iRX_CLK     => xfer_clk_in(i),
            iRX_CLK_EN  => xfer_clken_in(i),
            iRX_DATA    => "00",
            iRX_PRES    => (not iRESET),
            
            iCLK150M    => iCLK_150M,
            oXFER_CLK_EN=> xfer_clken_out(i),
            oXFER_DATA  => open
        );
    end generate ce_xfer_grp;
    
    -- output latch
    process(iCLK_150M)
    begin
        if (iCLK_150M'event and iCLK_150M='1') then
            xfer_clken_out_d1   <= xfer_clken_out;
            xfer_clken_out_d2   <= xfer_clken_out_d1;
        end if;
    end process;
    oVID_CE_CLK150M <= xfer_clken_out_d2;
    
end RTL;
