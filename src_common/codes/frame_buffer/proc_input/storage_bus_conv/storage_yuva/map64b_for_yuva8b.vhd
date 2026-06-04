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

entity map64b_for_yuva8b is
port (
    -- Clock
    iVID_CLK        : in    std_logic;
    -- Inputs
    iVID_CLK_EN     : in    std_logic;                      -- 13.5MHz for SD, 74M for HD, 148M for 3G
    iVID_DATA       : in    std_logic_vector(19 downto 0);  -- Y & C for all standards, embedded sync is not necessary
    iVID_ALPHA      : in    std_logic_vector(9 downto 0);   -- Alpha Value
    iVID_FVH        : in    std_logic_vector(2 downto 0);   -- FVH timing. H=0 only convers horizontal active pixel
    iVID_PRES       : in    std_logic;                      -- video presence
    iVID_STD        : in    std_logic_vector(8 downto 0);   -- video standard
    -- Controls
    iALPHA_EN       : in    std_logic;                      -- '0': yuv output; '1':yuva output; 
    -- Outputs
    oMAP64b_DVALID  : out   std_logic;
    oMAP64b_DATA    : out   std_logic_vector(63 downto 0);
    oMAP64b_FVH     : out   std_logic_vector(2 downto 0)
);
end map64b_for_yuva8b;

architecture rtl of map64b_for_yuva8b is
                      
    signal vid_data_in      : std_logic_vector(15 downto 0);
    signal vid_alpha_in     : std_logic_vector(7 downto 0);
    signal vid_fvh_in       : std_logic_vector(2 downto 0);
    signal vid_pixel_cnt    : std_logic_vector(2 downto 0);
    signal vid_data_sftin   : std_logic_vector(63 downto 0);
    signal vid_alpha_sftin  : std_logic_vector(63 downto 0);
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_fvh_d2       : std_logic_vector(2 downto 0);
    signal vid_fvh_d3       : std_logic_vector(2 downto 0);
    signal alpha_dvalid     : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of vid_pixel_cnt   : signal is "true";
                                    
begin

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then    
                vid_data_in <= iVID_DATA(19 downto 12) & iVID_DATA(9 downto 2);
                vid_alpha_in<= iVID_ALPHA(9 downto 2);
                vid_fvh_in  <= iVID_FVH;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (iVID_FVH(0)='0' and vid_fvh_in(0)='1') then   -- start of horizontal active area
                    vid_pixel_cnt   <= "000";
                else
                    vid_pixel_cnt   <= vid_pixel_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_data_sftin  <= vid_data_in & vid_data_sftin(63 downto 16);
                vid_alpha_sftin <= vid_alpha_in & vid_alpha_sftin(63 downto 8);
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_fvh_d1  <= vid_fvh_in;
                vid_fvh_d2  <= vid_fvh_d1;
                vid_fvh_d3  <= vid_fvh_d2;
                oMAP64b_FVH <= vid_fvh_d3;
                -- alpha output, adhere to the second video data
                if (vid_pixel_cnt="111") then
                    alpha_dvalid    <= (not (vid_fvh_d3(1) or vid_fvh_d3(0))) and iALPHA_EN;
                else
                    alpha_dvalid    <= '0';
                end if;
                -- all the data output
                if (alpha_dvalid='1') then
                    oMAP64b_DVALID  <= '1';
                    oMAP64b_DATA    <= vid_alpha_sftin;
                elsif (vid_pixel_cnt="011" or vid_pixel_cnt="111") then
                    oMAP64b_DVALID  <= not (vid_fvh_d3(1) or vid_fvh_d3(0));   -- assert only for active area
                    oMAP64b_DATA    <= vid_data_in & vid_data_sftin(63 downto 16);
                else
                    oMAP64b_DVALID  <= '0';
                end if;
            else
                oMAP64b_DVALID  <= '0';
            end if;
        end if;
    end process; 
    
end rtl;
