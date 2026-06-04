--*******************************************************************************************************************
-- Description:
-- 
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/31  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity strg2vid_top_4k is
port (
    -- Reset
    iBUFF_RST       : in    std_logic;                          -- reset signal asserted every frame/field
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Video Info
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);      -- video line size counted in ddr data width (64b=8 bytes)
    iSTRG_FORMAT    : in    std_logic_vector(3 downto 0);       -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);       -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    -- Interface between the bridge buffer
    iBRDG_FIFO_EMPTY: in    std_logic;
    oBRDG_FIFO_REN  : out   std_logic;
    iBRDG_FIFO_RDATA: in    std_logic_vector(129 downto 0);
    -- Interface between the video buffer
    iVID_FIFO_ALFULL: in    std_logic;                          -- threshold must be bigger than 32
    oVID_FIFO_WEN   : out   std_logic;
    oVID_FIFO_WDATA : out   std_logic_vector(191 downto 0);     -- Y + Cb/Cr + Alpha (all 1')
    -- Debug
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end strg2vid_top_4k;

architecture rtl of strg2vid_top_4k is  
    
    signal brdg_fifo_ren    : std_logic;
    signal vid_fifo_wen     : std_logic;
    signal vid_fifo_wdata   : std_logic_vector(191 downto 0);
                                  
begin
    
    -- latch one clock to match the timing requirement
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            oBRDG_FIFO_REN  <= brdg_fifo_ren;
            oVID_FIFO_WEN   <= vid_fifo_wen;
            oVID_FIFO_WDATA <= vid_fifo_wdata;
        end if;
    end process;
    
    strg2vid_yuv_inst: entity work.strg2vid_yuv_4k
    port map(
        -- Reset
        iBUFF_RST       => iBUFF_RST,               -- reset signal asserted every frame/field
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Bit Depth
        iSTRG_DEPTH     => iSTRG_DEPTH,             -- "00": 8b; "01":10b
        iALPHA_EN       => iSTRG_FORMAT(0),
        -- Video Info
        iVID_STD        => iVID_STD,
        iVID_LINE_SIZE  => iVID_LINE_SIZE,          -- video line size counted in ddr data width (64b=8 bytes)
        -- Interface between the bridge buffer
        iBRDG_FIFO_EMPTY=> iBRDG_FIFO_EMPTY,
        oBRDG_FIFO_REN  => brdg_fifo_ren,
        iBRDG_FIFO_RDATA=> iBRDG_FIFO_RDATA,
        -- Interface between the video buffer
        iVID_FIFO_ALFULL=> iVID_FIFO_ALFULL,        -- threshold must be bigger than 32
        oVID_FIFO_WEN   => vid_fifo_wen,
        oVID_FIFO_WDATA => vid_fifo_wdata,
        -- Debug
        oDEBUG_OUT      => open
    );
                                               
end rtl;
