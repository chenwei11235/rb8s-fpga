
--*******************************************************************************************************************
--  Description:
--      clock enable multiplexing based on video standard
--      b0: 13.5MHz   for SD
--      b1: 27MHz     for SD
--      b2: 74.25MHz  for HD or 4K half frame rate (96b width)
--      b3: 148.5MHz  for 3G or 4K full frame rate (96b width)
--      b4: 74.18MHz  for HD or 4K half frame rate (96b width)
--      b5: 148.35MHz for 3G or 4K full frame rate (96b width)
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/24  ZK          First draft
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;

entity vid_ce_mux is
port (
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iSD_BUS_20b     : in    std_logic;      -- '0' select 27MHz for SD; '1' select 13.5MHz for SD
    iCLK_150M       : in    std_logic;
    iVID_CE_CLK150M : in    std_logic_vector(7 downto 0);
    oVID_CE_MUX_OUT : out   std_logic
);
end vid_ce_mux;

architecture RTL of vid_ce_mux is

    signal vid_std_sd           : std_logic;
    signal vid_std_hd           : std_logic;
    signal vid_std_3g           : std_logic;
    signal vid_std_4kl          : std_logic;
    signal vid_std_4kh          : std_logic;
    signal vid_rate_int         : std_logic;
    
    signal vid_gen_ce           : std_logic;
        
begin

    --      iVID_CE_CLK150M:
    --      b0: 13.5MHz   for SD
    --      b1: 27MHz     for SD
    --      b2: 74.25MHz  for HD or 4K half frame rate (96b width)
    --      b3: 148.5MHz  for 3G or 4K full frame rate (96b width)
    --      b4: 74.18MHz  for HD or 4K half frame rate (96b width)
    --      b5: 148.35MHz for 3G or 4K full frame rate (96b width)
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_hd  <= vidStd_is_rate_HD(iVID_STD);
    vid_std_3g  <= vidStd_is_rate_3Gb(iVID_STD);
    vid_std_4kl <= vidStd_is_rate_6Gb(iVID_STD);
    vid_std_4kh <= vidStd_is_rate_12Gb(iVID_STD);
    vid_rate_int<= vidStd_is_framerate_whole(iVID_STD);
    
    process(iCLK_150M)
    begin
        if (iCLK_150M'event and iCLK_150M='1') then
            if (vid_std_sd='1') then
                if (iSD_BUS_20b='0') then
                    vid_gen_ce  <= iVID_CE_CLK150M(1);     -- 27MHz enable
                else
                    vid_gen_ce  <= iVID_CE_CLK150M(0);     -- 13.5MHz enable
                end if;
            elsif (vid_std_hd='1' or vid_std_4kl='1') then
                if (vid_rate_int='1') then
                    vid_gen_ce  <= iVID_CE_CLK150M(2);
                else
                    vid_gen_ce  <= iVID_CE_CLK150M(4);
                end if;
            elsif (vid_std_3g='1' or vid_std_4kh='1') then
                if (vid_rate_int='1') then
                    vid_gen_ce  <= iVID_CE_CLK150M(3);
                else
                    vid_gen_ce  <= iVID_CE_CLK150M(5);
                end if;      
            else
                vid_gen_ce  <= '1';     -- set '1' for unknown standards
            end if;
        end if;
    end process;
    oVID_CE_MUX_OUT <= vid_gen_ce;
    
end RTL;
