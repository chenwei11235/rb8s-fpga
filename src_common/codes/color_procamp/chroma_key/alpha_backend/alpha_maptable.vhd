-----------------------------------------------------------------------------------------
-- Description
--      Alpha Map Table
--      Support maximum 8 tables
--      2 clocks fixed delay
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2017/03/20  Initial Draft
-- 1.2  KZ          2017/04/01  Add debug RAMs
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
package alpha_maptable_pkg is
    
    constant cTABLE_NUMBER  : integer:=3;
    
    type tD1_table is array  (0 to cTABLE_NUMBER-1) of std_logic;
    type tD10_table is array (0 to cTABLE_NUMBER-1) of std_logic_vector(9 downto 0);

end package alpha_maptable_pkg;

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.alpha_maptable_pkg.all;

entity alpha_maptable is
generic(
    gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
    );
port(
    iCLK            : in    std_logic;
    iCLK_EN         : in    std_logic;
    -- Inputs/Outputs
    iALPHA          : in    std_logic_vector(9 downto 0);
    oALPHA          : out   std_logic_vector(9 downto 0);
    -- Controls
    iALPHA_OL_DISP  : in    std_logic;  -- enable to display alpha outlines
    iALPHA_OUTLINES : in    tD1_table;
    iALPHA_MAP_EN   : in    tD1_table;
    -- LUT RAM
    iLUT_RAM_CLK    : in    std_logic;
    iLUT_RAM_WEN    : in    tD1_table;
    iLUT_RAM_WADDR  : in    tD10_table;
    iLUT_RAM_WDATA  : in    tD10_table;
    iLUT_RAM_RADDR  : in    tD10_table;
    oLUT_RAM_RDATA  : out   tD10_table
);
end alpha_maptable;

architecture rtl of alpha_maptable is

    constant cVECTOR0_D1: tD1_table:=(others=>'0');
    
    signal alp_d1       : std_logic_vector(9 downto 0);
    signal alp_lut_out  : tD10_table;
    
    type tLUT_RAM is array (0 to 1023) of std_logic_vector(9 downto 0);
    signal alpha_ram0   : tLUT_RAM;
    signal alpha_ram1   : tLUT_RAM;
    signal alpha_ram2   : tLUT_RAM;
    
    signal alpha_ram0_rd: tLUT_RAM;
    signal alpha_ram1_rd: tLUT_RAM;
    signal alpha_ram2_rd: tLUT_RAM;
    
begin

    -----------------------------------------------------
    -- LUT Mapping
    -----------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alp_d1  <= iALPHA;
                if (iALPHA_OL_DISP='1') then
                    if (iALPHA_OUTLINES(0)='1') then    -- foreground,0x3AB
                        oALPHA <= "1110101011";
                    elsif (iALPHA_OUTLINES(1)='1') then -- background,0x041
                        oALPHA <= "0001000001";
                    elsif (iALPHA_OUTLINES(2)='1') then -- edge,0x200
                        oALPHA <= "1000000000";
                    else
                        oALPHA <= alp_d1;
                    end if;
                elsif (iALPHA_MAP_EN(0)='1' and iALPHA_OUTLINES(0)='1') then
                    oALPHA <= alp_lut_out(0);
                elsif (iALPHA_MAP_EN(1)='1' and iALPHA_OUTLINES(1)='1') then
                    oALPHA <= alp_lut_out(1);
                elsif (iALPHA_MAP_EN(2)='1' and iALPHA_OUTLINES(2)='1') then
                    oALPHA <= alp_lut_out(2);
                else
                    oALPHA <= alp_d1;
                end if;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- LUT RAMs
    -----------------------------------------------------
    -- RAM 0
    process(iLUT_RAM_CLK)
    begin
        if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
            if (iLUT_RAM_WEN(0)='1') then
                alpha_ram0(conv_integer(iLUT_RAM_WADDR(0))) <= iLUT_RAM_WDATA(0);
            end if;
        end if;
    end process;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alp_lut_out(0)  <= alpha_ram0(conv_integer(iALPHA));
            end if;
        end if;
    end process;
    
    -- RAM 1
    process(iLUT_RAM_CLK)
    begin
        if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
            if (iLUT_RAM_WEN(1)='1') then
                alpha_ram1(conv_integer(iLUT_RAM_WADDR(1))) <= iLUT_RAM_WDATA(1);
            end if;
        end if;
    end process;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alp_lut_out(1)  <= alpha_ram1(conv_integer(iALPHA));
            end if;
        end if;
    end process;
    
    -- RAM 2
    process(iLUT_RAM_CLK)
    begin
        if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
            if (iLUT_RAM_WEN(2)='1') then
                alpha_ram2(conv_integer(iLUT_RAM_WADDR(2))) <= iLUT_RAM_WDATA(2);
            end if;
        end if;
    end process;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alp_lut_out(2)  <= alpha_ram2(conv_integer(iALPHA));
            end if;
        end if;
    end process;
    
    -----------------------------------------------------
    -- LUT RAMs (Read Debug)
    -----------------------------------------------------
    LUT_RAM_READ_DEBUG: if gLUT_RAM_READ='1' generate

        -- Write Side
        process(iLUT_RAM_CLK)
        begin
            if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
                if (iLUT_RAM_WEN(0)='1') then
                    alpha_ram0_rd(conv_integer(iLUT_RAM_WADDR(0)))  <= iLUT_RAM_WDATA(0);
                end if;
            end if;
        end process;

        process(iLUT_RAM_CLK)
        begin
            if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
                if (iLUT_RAM_WEN(1)='1') then
                    alpha_ram1_rd(conv_integer(iLUT_RAM_WADDR(1)))  <= iLUT_RAM_WDATA(1);
                end if;
            end if;
        end process;
        
        process(iLUT_RAM_CLK)
        begin
            if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
                if (iLUT_RAM_WEN(2)='1') then
                    alpha_ram2_rd(conv_integer(iLUT_RAM_WADDR(2)))  <= iLUT_RAM_WDATA(2);
                end if;
            end if;
        end process;
        
        -- Read Side
        process(iLUT_RAM_CLK)
        begin
            if (iLUT_RAM_CLK'event and iLUT_RAM_CLK='1') then
                oLUT_RAM_RDATA(0)   <= alpha_ram0_rd(conv_integer(iLUT_RAM_RADDR(0)));
                oLUT_RAM_RDATA(1)   <= alpha_ram1_rd(conv_integer(iLUT_RAM_RADDR(1)));
                oLUT_RAM_RDATA(2)   <= alpha_ram2_rd(conv_integer(iLUT_RAM_RADDR(2)));
            end if;
        end process;
        
    end generate LUT_RAM_READ_DEBUG;     
    
end rtl;

