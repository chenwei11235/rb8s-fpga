--*******************************************************************************************************************
-- Description:
-- 
--      Video Bus to Memory Storage Mapping for 4K format
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/24  ZK          Initial version           
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity video_storage_mapping_4k is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iVID_CLK_EN     : in    std_logic;                      -- 74M for 4K30fps or lower, 148M for 4K50fps or higher
    iVID_DATA       : in    std_logic_vector(95 downto 0);  -- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2
    iVID_ALPHA      : in    std_logic_vector(47 downto 0);   -- Alpha channel, for each pixel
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
end video_storage_mapping_4k;

architecture rtl of video_storage_mapping_4k is

    signal alpha_en_8b          : std_logic;
    signal map512b_dvalid_8b    : std_logic;
    signal map512b_data_8b      : std_logic_vector(511 downto 0);
    signal map512b_fvh_8b       : std_logic_vector(2 downto 0);
    
    signal alpha_en_10b         : std_logic;
    signal map512b_dvalid_10b   : std_logic;
    signal map512b_data_10b     : std_logic_vector(511 downto 0);
    signal map512b_fvh_10b      : std_logic_vector(2 downto 0);
                            
begin
    
    alpha_en_8b <= iSTRG_FORMAT(0);
    map512b_for_yuva8b_inst: entity work.map512b_for_yuva8b
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CLK_EN,     -- 74M for 4K30fps or lower, 148M for 4K50fps or higher
        iVID_DATA       => iVID_DATA,       -- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2
        iVID_ALPHA      => iVID_ALPHA,      -- Alpha Value
        iVID_FVH        => iVID_FVH,        -- FVH timing. H=0 only convers horizontal active pixel
        iVID_PRES       => iVID_PRES,       -- video presence
        iVID_STD        => iVID_STD,        -- video standard
        -- Controls
        iALPHA_EN       => alpha_en_8b,     -- '0': yuv output; '1':yuva output; 
        -- Outputs
        oMAP512b_DVALID => map512b_dvalid_8b,
        oMAP512b_DATA   => map512b_data_8b,
        oMAP512b_FVH    => map512b_fvh_8b
    );
   
    alpha_en_10b <= iSTRG_FORMAT(0);
    map512b_for_yuva10b_inst: entity work.map512b_for_yuva10b
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CLK_EN,     -- 74M for 4K30fps or lower, 148M for 4K50fps or higher
        iVID_DATA       => iVID_DATA,       -- Y0/Cb0/Y1/Cr0/Y2/Cb2/Y3/Cr2
        iVID_ALPHA      => iVID_ALPHA,      -- Alpha Value
        iVID_FVH        => iVID_FVH,        -- FVH timing. H=0 only convers horizontal active pixel
        iVID_PRES       => iVID_PRES,       -- video presence
        iVID_STD        => iVID_STD,        -- video standard
        -- Controls
        iALPHA_EN       => alpha_en_10b,     -- '0': yuv output; '1':yuva output; 
        -- Outputs
        oMAP512b_DVALID => map512b_dvalid_10b,
        oMAP512b_DATA   => map512b_data_10b,
        oMAP512b_FVH    => map512b_fvh_10b
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iSTRG_DEPTH="00") then  -- 8b
                oSTRG_DVALID    <= map512b_dvalid_8b;
                oSTRG_DATA      <= map512b_data_8b;
                oSTRG_FVH       <= map512b_fvh_8b;
            elsif (iSTRG_DEPTH="01") then  -- 10b
                oSTRG_DVALID    <= map512b_dvalid_10b;
                oSTRG_DATA      <= map512b_data_10b;
                oSTRG_FVH       <= map512b_fvh_10b;
            end if;
        end if;
    end process;
    
end rtl;
