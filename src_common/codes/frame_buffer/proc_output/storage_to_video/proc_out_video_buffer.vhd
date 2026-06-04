--*******************************************************************************************************************
-- Description:
--      Non-4K (if g4K_SUPPORT='0'): only lower 40b bus are useful
--          b[39:30]: Y         G
--          b[29:20]: Cb/Cr     B
--          b[19:10]: NA        R
--          b[9:0]  : Alpha     Alpha
--      4K-Compatible (if g4K_SUPPORT='1'): 
--      lower 40b bus for non-4K standard, same assignment as above.
--      total 102b bus for 4K standard, as show below.
--          MSB -> LSB (each component occupies 12b)
--          Y0/Cb0/NA/Y1/Cr0/NA/Y2/Cb2/NA/Y3/Cr2/NA/A0/A1/A2/A3
--          G0/B0/R0/G1/B1/R1/G2/B2/R2/G3/B3/R3/A0/A1/A2/A3
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/06  ZK          Initial version
--  1.2     2018/02/01  ZK          Extend the support_4K.vid_buffer to 144 bits and connect lower 40 bits for non-4K formats
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_out_video_buffer is
generic(
    g4K_SUPPORT     : std_logic:='0';
    g4K_ALPHA       : std_logic:='0';
    gRGB_SUPPORT    : std_logic:='0'
    );
port (
    iVID_CLK        : in    std_logic;
    iBUFF_RST       : in    std_logic;
    iBUFF_WEN       : in    std_logic;
    iBUFF_WDATA     : in    std_logic_vector(191 downto 0);
    iBUFF_REN       : in    std_logic;
    oBUFF_RDATA     : out   std_logic_vector(191 downto 0);
    oBUFF_FULL      : out   std_logic;
    oBUFF_ALFULL    : out   std_logic;
    oBUFF_EMPTY     : out   std_logic;
    oBUFF_ALEMPTY   : out   std_logic
);
end proc_out_video_buffer;

architecture rtl of proc_out_video_buffer is

    constant cFIFO_DEPTH_NON_4K : integer:=11;  -- 2048
    constant cFIFO_DEPTH_4K     : integer:=10;  -- 1024x4=4096
    constant cALFULL_THRESH     : integer:=32;
    
    signal fifo_wdata       : std_logic_vector(191 downto 0);
    signal fifo_rdata       : std_logic_vector(191 downto 0);
               
begin
    
    non_4K: if (g4K_SUPPORT='0' and gRGB_SUPPORT='0') generate
        fifo_wdata(29 downto 0) <= iBUFF_WDATA(39 downto 20) & iBUFF_WDATA(9 downto 0);
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_NON_4K,
            FIFO_WIDTH          => 30,     
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata(29 downto 0),
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata(29 downto 0),
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA(9 downto 0)     <= fifo_rdata(9 downto 0);
        oBUFF_RDATA(29 downto 20)   <= fifo_rdata(19 downto 10);
        oBUFF_RDATA(39 downto 30)   <= fifo_rdata(29 downto 20);
    end generate non_4K;
 
    non_4K_RGB: if (g4K_SUPPORT='0' and gRGB_SUPPORT='1') generate 
        fifo_wdata(39 downto 0) <= iBUFF_WDATA(39 downto 0);
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_NON_4K,
            FIFO_WIDTH          => 40,     
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata(39 downto 0),
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata(39 downto 0),
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA(39 downto 0 )   <= fifo_rdata(39 downto 0);
    end generate non_4K_RGB;   
 
    support_4K: if (g4K_SUPPORT='1' and g4K_ALPHA='0' and gRGB_SUPPORT='0') generate
        fifo_wdata(39 downto 0)     <= iBUFF_WDATA(39 downto 0);
        fifo_wdata(71 downto 48)    <= iBUFF_WDATA(83 downto 60);
        fifo_wdata(95 downto 72)    <= iBUFF_WDATA(119 downto 96);
        fifo_wdata(119 downto 96)   <= iBUFF_WDATA(155 downto 132);
        fifo_wdata(143 downto 120)  <= iBUFF_WDATA(191 downto 168);
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_4K,
            FIFO_WIDTH          => 144,
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata(143 downto 0),
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata(143 downto 0),
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA(39 downto 0)    <= fifo_rdata(39 downto 0);
        oBUFF_RDATA(83 downto 60)   <= fifo_rdata(71 downto 48);
        oBUFF_RDATA(119 downto 96)  <= fifo_rdata(95 downto 72);
        oBUFF_RDATA(155 downto 132) <= fifo_rdata(119 downto 96);
        oBUFF_RDATA(191 downto 168) <= fifo_rdata(143 downto 120);
    end generate support_4K;
 
    support_4K_RGB: if (g4K_SUPPORT='1' and g4K_ALPHA='0' and gRGB_SUPPORT='1') generate
        fifo_wdata(191 downto 48)   <= iBUFF_WDATA(191 downto 48);
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_4K,
            FIFO_WIDTH          => 144,     
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata(191 downto 48),
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata(191 downto 48),
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA(191 downto 48)  <= fifo_rdata(191 downto 48);
    end generate support_4K_RGB;
        
    support_4K_alpha: if (g4K_SUPPORT='1' and g4K_ALPHA='1' and gRGB_SUPPORT='0') generate
        fifo_wdata(47 downto 0)     <= iBUFF_WDATA(47 downto 0);
        fifo_wdata(71 downto 48)    <= iBUFF_WDATA(83 downto 60);
        fifo_wdata(95 downto 72)    <= iBUFF_WDATA(119 downto 96);
        fifo_wdata(119 downto 96)   <= iBUFF_WDATA(155 downto 132);
        fifo_wdata(143 downto 120)  <= iBUFF_WDATA(191 downto 168);
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_4K,
            FIFO_WIDTH          => 144,     
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata(143 downto 0),
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata(143 downto 0),
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA(47 downto 0)    <= fifo_rdata(47 downto 0);
        oBUFF_RDATA(83 downto 60)   <= fifo_rdata(71 downto 48);
        oBUFF_RDATA(119 downto 96)  <= fifo_rdata(95 downto 72);
        oBUFF_RDATA(155 downto 132) <= fifo_rdata(119 downto 96);
        oBUFF_RDATA(191 downto 168) <= fifo_rdata(143 downto 120);
    end generate support_4K_alpha;
 
    support_4K_alpha_RGB: if (g4K_SUPPORT='1' and g4K_ALPHA='1' and gRGB_SUPPORT='1') generate
        fifo_wdata      <= iBUFF_WDATA;
        vid_buffer:entity work.sync_fifo_top
        generic map(
            RAM_TYPE            => "block",
            FIFO_DEPTH_LOG2     => cFIFO_DEPTH_4K,
            FIFO_WIDTH          => 192,     
            ALMOST_FULL_OFFSET  => cALFULL_THRESH,
            ALMOST_EMPTY_OFFSET => 4
        )
        port map(
            iRST            => iBUFF_RST,
            iCLK            => iVID_CLK,
                   
            iWR_EN          => iBUFF_WEN,      
            iWR_DIN         => fifo_wdata,
     
            iRD_EN          => iBUFF_REN,
            oRD_DOUT        => fifo_rdata,
                
            oFULL           => oBUFF_FULL,
            oALMOST_FULL    => oBUFF_ALFULL,
            oEMPTY          => oBUFF_EMPTY,
            oALMOST_EMPTY   => oBUFF_ALEMPTY
        );
        oBUFF_RDATA <= fifo_rdata;
    end generate support_4K_alpha_RGB;
                      
end rtl;
