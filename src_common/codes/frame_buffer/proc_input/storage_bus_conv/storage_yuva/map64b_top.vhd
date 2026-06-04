--*******************************************************************************************************************
-- Description:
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

entity map64b_top is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iVID_CLK_EN     : in    std_logic;                      -- 13.5MHz for SD, 74M for HD, 148M for 3G
    iVID_DATA       : in    std_logic_vector(19 downto 0);  -- Y & C for all standards, embedded sync is not necessary
    iVID_ALPHA      : in    std_logic_vector(9 downto 0);   -- Alpha Data
    iVID_FVH        : in    std_logic_vector(2 downto 0);   -- FVH timing. H=0 only convers horizontal active pixel
    iVID_PRES       : in    std_logic;                      -- video presence
    iVID_STD        : in    std_logic_vector(8 downto 0);  -- video standard
    -- Control
    iSTRG_FORMAT    : in    std_logic_vector(3 downto 0);   -- storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    iSTRG_DEPTH     : in    std_logic_vector(1 downto 0);   -- storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
    -- Outputs
    oMAP64b_DVALID  : out   std_logic;
    oMAP64b_DATA    : out   std_logic_vector(63 downto 0);
    oMAP64b_FVH     : out   std_logic_vector(2 downto 0)
);
end map64b_top;

architecture rtl of map64b_top is
       
    signal alpha_en                 : std_logic;

    signal map64b_dvalid_yuva8b     : std_logic;
    signal map64b_data_yuva8b       : std_logic_vector(63 downto 0);
    signal map64b_fvh_yuva8b        : std_logic_vector(2 downto 0);

    signal map64b_dvalid_yuva10b    : std_logic;
    signal map64b_data_yuva10b      : std_logic_vector(63 downto 0);
    signal map64b_fvh_yuva10b       : std_logic_vector(2 downto 0);
            
--    attribute mark_debug            : string;
--    attribute mark_debug of map64b_dvalid_yuva8b    : signal is "true";
--    attribute mark_debug of map64b_data_yuva8b      : signal is "true";
--    attribute mark_debug of map64b_fvh_yuva8b       : signal is "true";
--    attribute mark_debug of map64b_dvalid_yuva10b   : signal is "true";
--    attribute mark_debug of map64b_data_yuva10b     : signal is "true";
--    attribute mark_debug of map64b_fvh_yuva10b      : signal is "true";
                                                      
begin

    -- iSTRG_FORMAT:    storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
    alpha_en    <= iSTRG_FORMAT(0);
    map64b_for_yuva8b_inst:entity work.map64b_for_yuva8b
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CLK_EN,         -- 13.5MHz for SD, 74M for HD, 148M for 3G
        iVID_DATA       => iVID_DATA,           -- Y & C for all standards, embedded sync is not necessary
        iVID_ALPHA      => iVID_ALPHA,          -- Alpha Data
        iVID_FVH        => iVID_FVH,            -- FVH timing. H=0 only convers horizontal active pixel
        iVID_PRES       => iVID_PRES,           -- video presence
        iVID_STD        => iVID_STD,            -- video standard
        -- Controls
        iALPHA_EN       => alpha_en,            -- '0': yuv output; '1':yuva output;   
        -- Outputs
        oMAP64b_DVALID  => map64b_dvalid_yuva8b,
        oMAP64b_DATA    => map64b_data_yuva8b,
        oMAP64b_FVH     => map64b_fvh_yuva8b
    );

    map64b_for_yuva10_inst: entity work.map64b_for_yuva10b
    port map(
        -- Clock
        iVID_CLK        => iVID_CLK,
        -- Inputs
        iVID_CLK_EN     => iVID_CLK_EN,         -- 13.5MHz for SD, 74M for HD, 148M for 3G
        iVID_DATA       => iVID_DATA,           -- Y & C for all standards, embedded sync is not necessary
        iVID_ALPHA      => iVID_ALPHA,          -- Alpha Data
        iVID_FVH        => iVID_FVH,            -- FVH timing. H=0 only convers horizontal active pixel
        iVID_PRES       => iVID_PRES,           -- video presence
        iVID_STD        => iVID_STD,            -- video standard
        -- Controls                                                                  
        iALPHA_EN       => alpha_en,            -- '0': yuv output; '1':yuva output; 
        -- Outputs
        oMAP64b_DVALID  => map64b_dvalid_yuva10b,
        oMAP64b_DATA    => map64b_data_yuva10b,
        oMAP64b_FVH     => map64b_fvh_yuva10b
    );
        
    -- multiplexing
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            -- iSTRG_FORMAT:    storage color format. 0000:YUV_422,0001:YUVA_4224,0010:RGB_444,0011:RGBA_4444
            -- iSTRG_DEPTH:     storage bit depth. 00:8-bit,01:10-bit,10:12-bit,11:16-bit
            if (iSTRG_FORMAT(3 downto 1)="000" and iSTRG_DEPTH="00") then
                oMAP64b_DVALID  <= map64b_dvalid_yuva8b;
                oMAP64b_DATA    <= map64b_data_yuva8b;
                oMAP64b_FVH     <= map64b_fvh_yuva8b;
            elsif (iSTRG_FORMAT(3 downto 1)="000" and iSTRG_DEPTH="01") then
                oMAP64b_DVALID  <= map64b_dvalid_yuva10b;
                oMAP64b_DATA    <= map64b_data_yuva10b;
                oMAP64b_FVH     <= map64b_fvh_yuva10b;
            else
                oMAP64b_DVALID  <= '0';
                oMAP64b_DATA    <= (others=>'0');
                oMAP64b_FVH     <= (others=>'0');
            end if;
        end if;
    end process;
    
end rtl;
