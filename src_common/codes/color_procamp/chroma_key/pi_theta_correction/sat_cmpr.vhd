-----------------------------------------------------------------------------------------
-- Description
--      Saturation Compressing
--      Fixed 5 clocks delay
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/11/28  Delay iSAT_CMPR_EN one clock for timing match
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity sat_cmpr is
generic(
    gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
    );
port(
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;
    -- Inputs/Outputs
    iHo             : in    std_logic_vector(11 downto 0);
    iSo             : in    std_logic_vector(11 downto 0);
    oSo             : out   std_logic_vector(11 downto 0);
    -- Controls
    iSAT_CMPR_EN    : in    std_logic;
    -- LUT RAM
    iLUT_RAM_CLK    : in    std_logic;
    iLUT_RAM_WEN    : in    std_logic;
    iLUT_RAM_WADDR  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
    iLUT_RAM_WDATA  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
    iLUT_RAM_RADDR  : in    std_logic_vector(10 downto 0);
    oLUT_RAM_RDATA  : out   std_logic_vector(10 downto 0)
);
end sat_cmpr;

architecture rtl of sat_cmpr is

    type tLUT_RAM is array (0 to (360*4-1)) of std_logic_vector(10 downto 0);
    signal lut_ram      : tLUT_RAM;
    signal lut_ram_read : tLUT_RAM;
    
    signal sc_lut_out   : std_logic_vector(10 downto 0);
    signal so_d1        : std_logic_vector(11 downto 0);
    signal cmpr_en_d1   : std_logic;
    
    signal sc_coeff     : std_logic_vector(10 downto 0);
    signal so_d2        : std_logic_vector(11 downto 0);
    
    signal so_mul       : std_logic_vector(22 downto 0);
    signal so_mul_over  : std_logic;
    
    signal so_mul_d4    : std_logic_vector(22 downto 0);

begin

    -----------------------------------------------------
    -- LUT Mapping
    -----------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                sc_lut_out  <= lut_ram(conv_integer(iHo(10 downto 0)));
                so_d1       <= iSo;
                cmpr_en_d1  <= iSAT_CMPR_EN;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (cmpr_en_d1='1') then
                    sc_coeff    <= sc_lut_out;
                else
                    sc_coeff    <= "10000000000";   -- equal to 1.000
                end if;
                so_d2   <= so_d1;
            end if;
        end if;
    end process;
                
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                so_mul  <= so_d2 * sc_coeff;    -- 12b * 11b
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (so_mul(22)='1' or so_mul(21 downto 12)="1111111111") then
                    so_mul_over <= '1';
                else
                    so_mul_over <= '0';
                end if;
                so_mul_d4   <= so_mul;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (so_mul_over='1') then
                    oSo <= "111111111100";
                else
                    oSo <= so_mul_d4(21 downto 10) + so_mul_d4(9);
                end if;
            end if;
        end if;
    end process;
                
    -----------------------------------------------------
    -- LUT RAM
    -----------------------------------------------------
    -- for hue processing, it is only necessary to handle 0~359, no fraction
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

