--*******************************************************************************************************************
-- Description:
-- 
--      Convert storage data (512b-based) to video bus
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/06  ZK          Initial version
--  1.2     2018/01/10  ZK          Comment the debug signals
--  1.3     2018/01/17  ZK          Adopt new module strg2vid_yuv to support both 8b and 10b
--  1.4     2018/02/11  ZK          Merge strg2vid_yuv_4k and multiplex oBRDG_FIFO_REN with timing logic         
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity strg2vid_top is
generic(
    g4K_SUPPORT         : std_logic:='0'
    );
port (
    -- Reset
    iBUFF_RST           : in    std_logic;                          -- reset signal asserted every frame/field
    -- Clock
    iVID_CLK            : in    std_logic;
    -- Video Info
    iVID_STD            : in    std_logic_vector(8 downto 0);
    iVID_LINE_SIZE      : in    std_logic_vector(11 downto 0);      -- video line size counted in ddr data width (64b=8 bytes)
    iSTRG_FORMAT        : in    std_logic_vector(3 downto 0);       -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    iSTRG_DEPTH         : in    std_logic_vector(1 downto 0);       -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    -- Interface between the bridge buffer
    iBRDG_FIFO_EMPTY    : in    std_logic;
    iBRDG_FIFO_ALEMPTY  : in    std_logic;
    oBRDG_FIFO_REN      : out   std_logic;
    iBRDG_FIFO_RDATA    : in    std_logic_vector(129 downto 0);
    -- Interface between the video buffer
    iVID_FIFO_ALFULL    : in    std_logic;                          -- threshold must be bigger than 32
    oVID_FIFO_WEN       : out   std_logic;
    oVID_FIFO_WDATA     : out   std_logic_vector(191 downto 0);      -- Y + Cb/Cr + Alpha (all 1')
    -- Debug
    oDEBUG_OUT          : out   std_logic_vector(31 downto 0)
);
end strg2vid_top;

architecture rtl of strg2vid_top is  
    
    signal vid_std_4k               : std_logic;
    
    signal brdg_fifo_ren_yuv        : std_logic;
    signal vid_fifo_wen_yuv         : std_logic;
    signal vid_fifo_wdata_yuv       : std_logic_vector(19 downto 0);
    
    signal brdg_fifo_ren_yuva8b     : std_logic;
    signal vid_fifo_wen_yuva8b      : std_logic;
    signal vid_fifo_wdata_yuva8b    : std_logic_vector(23 downto 0);

    signal brdg_fifo_ren_yuva10b    : std_logic;
    signal vid_fifo_wen_yuva10b     : std_logic;
    signal vid_fifo_wdata_yuva10b   : std_logic_vector(29 downto 0);
    
    signal brdg_fifo_ren_4k         : std_logic;
    signal vid_fifo_wen_4k          : std_logic;
    signal vid_fifo_wdata_4k        : std_logic_vector(191 downto 0);
                                  
begin
    
    vid_std_4k  <= iVID_STD(8) and g4K_SUPPORT;
    
    -- oVID_FIFO_WDATA: Y (10b) + C (10b) + NA      + Alpha (10b)
    --                  G (10b) + B (10b) + R (10b) + Alpha (10b)
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_4k='1') then
                oBRDG_FIFO_REN  <= brdg_fifo_ren_4k;
                oVID_FIFO_WEN   <= vid_fifo_wen_4k;
                oVID_FIFO_WDATA <= vid_fifo_wdata_4k;
            else
                if (iSTRG_FORMAT="0000") then
                    oBRDG_FIFO_REN  <= brdg_fifo_ren_yuv;
                    oVID_FIFO_WEN   <= vid_fifo_wen_yuv;
                    oVID_FIFO_WDATA(39 downto 0)    <= vid_fifo_wdata_yuv & "0000000000" & "1111111111";
                elsif (iSTRG_FORMAT="0001" and iSTRG_DEPTH="00") then
                    oBRDG_FIFO_REN  <= brdg_fifo_ren_yuva8b;
                    oVID_FIFO_WEN   <= vid_fifo_wen_yuva8b;
                    oVID_FIFO_WDATA(39 downto 0)    <= vid_fifo_wdata_yuva8b(15 downto 8) & "00" & vid_fifo_wdata_yuva8b(7 downto 0) & "00" & "0000000000" & vid_fifo_wdata_yuva8b(23 downto 16) & "00";
                elsif (iSTRG_FORMAT="0001" and iSTRG_DEPTH="01") then
                    oBRDG_FIFO_REN  <= brdg_fifo_ren_yuva10b;
                    oVID_FIFO_WEN   <= vid_fifo_wen_yuva10b;
                    oVID_FIFO_WDATA(39 downto 0)    <= vid_fifo_wdata_yuva10b(19 downto 0) & "0000000000" & vid_fifo_wdata_yuva10b(29 downto 20);
                end if;
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------
    -- Conversion for each type
    ----------------------------------------------------------
    strg2vid_yuv_inst: entity work.strg2vid_yuv
    port map(
        -- Reset
        iBUFF_RST       => iBUFF_RST,               -- reset signal asserted every frame/field
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Bit Depth
        iSTRG_DEPTH     => iSTRG_DEPTH,             -- "00": 8b; "01":10b
        -- Video Info
        iVID_STD        => iVID_STD,
        iVID_LINE_SIZE  => iVID_LINE_SIZE,          -- video line size counted in ddr data width (64b=8 bytes)
        -- Interface between the bridge buffer
        iBRDG_FIFO_EMPTY=> iBRDG_FIFO_EMPTY,
        oBRDG_FIFO_REN  => brdg_fifo_ren_yuv,
        iBRDG_FIFO_RDATA=> iBRDG_FIFO_RDATA,
        -- Interface between the video buffer
        iVID_FIFO_ALFULL=> iVID_FIFO_ALFULL,        -- threshold must be bigger than 32
        oVID_FIFO_WEN   => vid_fifo_wen_yuv,
        oVID_FIFO_WDATA => vid_fifo_wdata_yuv,      -- Y + Cb/Cr + Alpha (all 1')
        -- Debug
        oDEBUG_OUT      => open
    );
    
    strg2vid_yuv_4k_inst: entity work.strg2vid_yuv_4k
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
        iBRDG_FIFO_EMPTY=> iBRDG_FIFO_ALEMPTY,
        oBRDG_FIFO_REN  => brdg_fifo_ren_4k,
        iBRDG_FIFO_RDATA=> iBRDG_FIFO_RDATA,
        -- Interface between the video buffer
        iVID_FIFO_ALFULL=> iVID_FIFO_ALFULL,        -- threshold must be bigger than 32
        oVID_FIFO_WEN   => vid_fifo_wen_4k,
        oVID_FIFO_WDATA => vid_fifo_wdata_4k,
        -- Debug
        oDEBUG_OUT      => open
    );
                                      
end rtl;
