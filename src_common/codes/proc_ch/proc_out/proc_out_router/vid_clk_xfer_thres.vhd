-----------------------------------------------------------------------------------------
-- Description
--      Video clock domain transfer by bufferring some data
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/01/19  Initial Draft
-- 1.2  ZK      2018/01/22  Modify the generation of fifo_rst
-- 1.3  ZK      2018/07/24  Adopt data_xfer module
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity vid_clk_xfer_thres is
generic(
    gSTD_WIDTH  : integer:=9;
    gDATA_WIDTH : integer:=20
    );
port (
    iVID_STD    : in    std_logic_vector(gSTD_WIDTH-1 downto 0);   -- standard change to reset the buffer
    iRX_CLK     : in    std_logic;
    iRX_CLK_EN  : in    std_logic;
    iRX_DATA    : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
    iTX_CLK     : in    std_logic;
    iTX_CLK_EN  : in    std_logic;
    oTX_DATA    : out   std_logic_vector(gDATA_WIDTH-1 downto 0)
);
end vid_clk_xfer_thres;

architecture RTL of vid_clk_xfer_thres is
    
    signal vid_std_d1   : std_logic_vector(gSTD_WIDTH-1 downto 0);
    signal vid_std_d2   : std_logic_vector(gSTD_WIDTH-1 downto 0);
    signal ptr_rst_cnt  : std_logic_vector(4 downto 0);
    
begin

    process(iRX_CLK)
    begin
        if (iRX_CLK'event and iRX_CLK='1') then
            vid_std_d1  <= iVID_STD;
            vid_std_d2  <= vid_std_d1;
            if (vid_std_d1/=vid_std_d2) then
                ptr_rst_cnt <= (others=>'1');
            elsif (ptr_rst_cnt(ptr_rst_cnt'high)='1') then
                ptr_rst_cnt <= ptr_rst_cnt - '1';
            end if;
        end if;
    end process;
        
    data_xfer_isnt: entity work.data_xfer
    generic map(
        gRAM_TYPE   => "distributed",
        gMEM_DEPTH  => 3,               -- must be 3!
        gDATA_WIDTH => gDATA_WIDTH
        )
    port map(
        iPTR_RST    => ptr_rst_cnt(ptr_rst_cnt'high),  -- low-to-high
        iCLK_IN     => iRX_CLK,
        iCLK_IN_EN  => iRX_CLK_EN,
        iDATA_IN    => iRX_DATA,
        iCLK_OUT    => iTX_CLK,
        iCLK_OUT_EN => iTX_CLK_EN,
        oDATA_OUT   => oTX_DATA
    );
    
end RTL;




