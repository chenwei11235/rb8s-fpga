-----------------------------------------------------------------------------------------
-- Description
--      Background Extraction
--      Fixed 1 clock delay
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/11/23  Use p_siMAX instead of p_siMIN to generate oSk
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity tau_bg_extract is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iTAU        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    iSf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iVf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    -- Outputs
    oTAU        : out   std_logic;
    oHf         : out   std_logic_vector(11 downto 0);  -- current
    oSf         : out   std_logic_vector(11 downto 0);  -- current
    oVf         : out   std_logic_vector(11 downto 0);  -- current
    oHk         : out   std_logic_vector(11 downto 0);  -- background
    oSk         : out   std_logic_vector(11 downto 0);  -- background
    oVk         : out   std_logic_vector(11 downto 0);  -- background
    oHfr        : out   std_logic_vector(1 downto 0);   -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
    -- Parameters
    p_hiMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色色相最大值
    p_hiMIN     : in    std_logic_vector(11 downto 0);  -- 取样背景色色相最小值
    p_siMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色饱和度最大值
    p_viMAX     : in    std_logic_vector(11 downto 0)   -- 取样背景色明度最大值
);
end tau_bg_extract;

architecture rtl of tau_bg_extract is

    signal hi_cross0        : std_logic;
    
begin
    
    -- Background Hue
    hi_cross0   <= '1' when p_hiMIN>p_hiMAX else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hi_cross0='0') then
                    if (iHf>=p_hiMIN and iHf<=p_hiMAX) then
                        oHk <= iHf;
                        oHfr<= "10";
                    elsif (iHf<p_hiMIN) then
                        oHk <= p_hiMIN;
                        oHfr<= "01";
                    else
                        oHk <= p_hiMAX;
                        oHfr<= "11";
                    end if;
                else
                    if (iHf>=p_hiMIN or iHf<=p_hiMAX) then
                        oHk <= iHf;
                        oHfr<= "10";
                    elsif (iHf<p_hiMIN) then
                        oHk <= p_hiMIN;
                        oHfr<= "01";
                    else
                        oHk <= p_hiMAX;
                        oHfr<= "11";
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    -- Background Saturation
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iSf>=p_siMAX) then
                    oSk <= iSf;
                else
                    oSk <= p_siMAX;
                end if;
            end if;
        end if;
    end process;            
                
    -- Background Value
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iVf>=p_viMAX) then
                    oVk <= iVf;
                else
                    oVk <= p_viMAX;
                end if;
            end if;
        end if;
    end process;
    
    -- Pipe Line Delay
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oTAU    <= iTAU;
                oHf     <= iHf;
                oSf     <= iSf;
                oVf     <= iVf;
            end if;
        end if;
    end process;
    
end rtl;

