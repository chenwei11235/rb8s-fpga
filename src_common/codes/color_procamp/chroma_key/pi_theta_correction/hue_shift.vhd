-----------------------------------------------------------------------------------------
-- Description
--      Hue Shifting
--      Fixed 2 clocks delay
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/11/28  Delay iHUE_SFT_EN one clock for timing match
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity hue_shift is
generic(
    gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
    );
port(
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;
    -- Inputs/Outputs
    iHo             : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    oHo             : out   std_logic_vector(11 downto 0);
    -- Controls
    iHUE_SFT_EN     : in    std_logic;
    -- LUT RAM
    iLUT_RAM_CLK    : in    std_logic;
    iLUT_RAM_WEN    : in    std_logic;
    iLUT_RAM_WADDR  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
    iLUT_RAM_WDATA  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
    iLUT_RAM_RADDR  : in    std_logic_vector(10 downto 0);
    oLUT_RAM_RDATA  : out   std_logic_vector(10 downto 0)
);
end hue_shift;

architecture rtl of hue_shift is

    type tLUT_RAM is array (0 to (360*4-1)) of std_logic_vector(10 downto 0);
    signal lut_ram      : tLUT_RAM;
    signal lut_ram_read : tLUT_RAM;
    
    signal ho_lut_out   : std_logic_vector(10 downto 0);
    signal ho_d1        : std_logic_vector(11 downto 0);
    signal sft_en_d1    : std_logic;
    
begin

    -----------------------------------------------------
    -- LUT Mapping
    -----------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                ho_lut_out  <= lut_ram(conv_integer(iHo(10 downto 0)));
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                sft_en_d1   <= iHUE_SFT_EN; -- delay one clock for timing match
                ho_d1       <= iHo;
                if (sft_en_d1='0') then
                    oHo <= ho_d1;
                else
                    oHo <= '0' & ho_lut_out;
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- LUT RAM
    -----------------------------------------------------
    process(iLUT_RAM_CLK)
    begin
        if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
            if (iLUT_RAM_WEN='1') then
                lut_ram(conv_integer(iLUT_RAM_WADDR))   <= iLUT_RAM_WDATA;
            end if;
        end if;
    end process;
    
    LUT_RAM_RD: if (gLUT_RAM_READ='1') generate
        
        process(iLUT_RAM_CLK)
        begin
            if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
                if (iLUT_RAM_WEN='1') then
                    lut_ram_read(conv_integer(iLUT_RAM_WADDR))  <= iLUT_RAM_WDATA;
                end if;
                oLUT_RAM_RDATA  <= lut_ram_read(conv_integer(iLUT_RAM_RADDR));
            end if;
        end process;
        
    end generate LUT_RAM_RD;
    
end rtl;

