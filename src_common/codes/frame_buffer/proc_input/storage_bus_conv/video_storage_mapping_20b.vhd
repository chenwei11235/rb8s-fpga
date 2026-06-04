--*******************************************************************************************************************
-- Description:
-- 
--      Video Bus to Memory Storage Mapping
--      This module only supports 20b video bus which means up-to 3G format
--      The output data width is the DDR burst (64 bytes for 4 DDR)
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/10/17  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity video_storage_mapping_20b is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iVID_CLK_EN     : in    std_logic;                      -- 13.5MHz for SD, 74M for HD, 148M for 3G (must always be available during HANC)
    iVID_DATA       : in    std_logic_vector(19 downto 0);  -- Y & C for all standards, embedded sync is not necessary
    iVID_ALPHA      : in    std_logic_vector(9 downto 0);   -- Alpha channel, for each pixel
    iVID_FVH        : in    std_logic_vector(2 downto 0);   -- start of line, one clock_en pulse, aligned with the first horizontal active pixel
    iVID_PRES       : in    std_logic;                       -- video presence
    iVID_STD        : in    std_logic_vector(8 downto 0);   -- video standard
    -- Control
    iSTRG_FORMAT    : in    std_logic_vector(3 downto 0);   -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);   -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    -- Outputs
    oSTRG_DVALID    : out   std_logic;                      -- storage data valid
    oSTRG_DATA      : out   std_logic_vector(511 downto 0);
    oSTRG_FVH       : out   std_logic_vector(2 downto 0)
);
end video_storage_mapping_20b;

architecture rtl of video_storage_mapping_20b is

    signal map64b_dvalid    : std_logic;
    signal map64b_data      : std_logic_vector(63 downto 0);
    signal map64b_fvh       : std_logic_vector(2 downto 0);
    
    signal strg_dvalid      : std_logic;
    signal strg_data        : std_logic_vector(511 downto 0);
    signal strg_fvh         : std_logic_vector(2 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of map64b_dvalid   : signal is "true";
--    attribute mark_debug of map64b_data     : signal is "true";
--    attribute mark_debug of map64b_fvh      : signal is "true";
--    attribute mark_debug of strg_dvalid     : signal is "true";
--    attribute mark_debug of strg_data       : signal is "true";
--    attribute mark_debug of strg_fvh        : signal is "true";
                            
begin
    
    -- Map to 64b (8 Bytes)
    map64b_top_inst: entity work.map64b_top
    port map (
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CLK_EN,         -- 13.5MHz for SD, 74M for HD, 148M for 3G
        iVID_DATA       => iVID_DATA,           -- Y & C for all standards, embedded sync is not necessary
        iVID_ALPHA      => iVID_ALPHA,          -- Alpha Data
        iVID_FVH        => iVID_FVH,            -- FVH timing. H=0 only convers horizontal active pixel
        iVID_PRES       => iVID_PRES,           -- video presence
        iVID_STD        => iVID_STD,            -- video standard
        -- Control
        iSTRG_FORMAT    => iSTRG_FORMAT,        -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
        iSTRG_DEPTH     => iSTRG_DEPTH,         -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
        -- Outputs
        oMAP64b_DVALID  => map64b_dvalid,
        oMAP64b_DATA    => map64b_data,
        oMAP64b_FVH     => map64b_fvh
    );
    
    -- Align to DDR burst length
    ddr_burst_align_inst: entity work.ddr_burst_align
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iMAP64b_DVALID  => map64b_dvalid,
        iMAP64b_DATA    => map64b_data,
        iMAP64b_FVH     => map64b_fvh,
        -- Outputs
        oSTRG_DVALID    => strg_dvalid,
        oSTRG_DATA      => strg_data,
        oSTRG_FVH       => strg_fvh
    );
    oSTRG_DVALID    <= strg_dvalid;
    oSTRG_DATA      <= strg_data;
    oSTRG_FVH       <= strg_fvh;
        
end rtl;
