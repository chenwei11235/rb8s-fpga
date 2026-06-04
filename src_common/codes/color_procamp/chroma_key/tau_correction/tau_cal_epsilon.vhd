-----------------------------------------------------------------------------------------
-- Description
--      Epsilon Values Calculation
--      Fixed 15 clocks delay
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/11/23  Use p_siMIN/p_viMIN instead of p_sKL/p_vKL for the calculations
--                              Add p_siMAX and p_viMAX
-- 1.3  KZ          2016/12/22  Add 6 stage latching to improve timing performance
-- 1.4  KZ          2017/04/06  Initialize the math tables to avoid random noise data after FPGA cold reboots
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.divider_table_pkg.all;

entity tau_cal_epsilon is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iTAU        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);  -- current
    iSf         : in    std_logic_vector(11 downto 0);  -- current
    iVf         : in    std_logic_vector(11 downto 0);  -- current
    iHk         : in    std_logic_vector(11 downto 0);  -- background
    iSk         : in    std_logic_vector(11 downto 0);  -- background
    iVk         : in    std_logic_vector(11 downto 0);  -- background
    iHfr        : in    std_logic_vector(1 downto 0);   -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
    -- Onputs
    oTAU        : out   std_logic;
    oHf         : out   std_logic_vector(11 downto 0);  -- current
    oSf         : out   std_logic_vector(11 downto 0);  -- current
    oVf         : out   std_logic_vector(11 downto 0);  -- current
    oHk         : out   std_logic_vector(11 downto 0);  -- background
    oSk         : out   std_logic_vector(11 downto 0);  -- background
    oVk         : out   std_logic_vector(11 downto 0);  -- background
    oHfr        : out   std_logic_vector(1 downto 0);   -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
    oEpsilon_HSV: out   std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    oEpsilon_HS : out   std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    oEpsilon_V  : out   std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    -- Parameters
    p_hKH       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相上界
    p_hKL       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相下界
    p_siMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色饱和度最大值
    p_siMIN     : in    std_logic_vector(11 downto 0);  -- 取样背景色饱和度最小值
    p_viMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色明度最大值
    p_viMIN     : in    std_logic_vector(11 downto 0);  -- 取样背景色明度最小值
    -- Divider RAM Initialization
    iDIV_CLK    : in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0)
);
end tau_cal_epsilon;

architecture rtl of tau_cal_epsilon is

    
    ---------------------------------------------------
    -- Calculate epsHS
    ---------------------------------------------------
    signal hf_grt_hkl       : std_logic;
    signal hk_grt_hkl       : std_logic;
    signal hf_grt_hkh       : std_logic;
    signal hk_grt_hkh       : std_logic;
    signal sf_grt_skl       : std_logic;
    signal sk_grt_skl       : std_logic;
    signal sf_grt_smax      : std_logic;
    signal tau_d1           : std_logic;
    signal hf_d1            : std_logic_vector(11 downto 0);
    signal sf_d1            : std_logic_vector(11 downto 0);
    signal hk_d1            : std_logic_vector(11 downto 0);
    signal sk_d1            : std_logic_vector(11 downto 0);
    signal hfr_d1           : std_logic_vector(1 downto 0);

    signal hf_minus_hkl     : std_logic_vector(11 downto 0);
    signal hk_minus_hkl     : std_logic_vector(11 downto 0);
    signal hf_minus_hkh     : std_logic_vector(11 downto 0);
    signal hk_minus_hkh     : std_logic_vector(11 downto 0);
    signal sf_minus_skl     : std_logic_vector(11 downto 0);
    signal sk_minus_skl     : std_logic_vector(11 downto 0);
    signal tau_d2           : std_logic;
    signal hf_d2            : std_logic_vector(11 downto 0);
    signal sf_d2            : std_logic_vector(11 downto 0);
    signal hk_d2            : std_logic_vector(11 downto 0);
    signal sk_d2            : std_logic_vector(11 downto 0);
    signal hfr_d2           : std_logic_vector(1 downto 0);
    signal sf_grt_smax_d2   : std_logic;
     
    signal epsH_numerator   : std_logic_vector(11 downto 0);
    signal epsH_denominator : std_logic_vector(11 downto 0);
    signal epsS_numerator   : std_logic_vector(11 downto 0);
    signal epsS_denominator : std_logic_vector(11 downto 0);
    signal tau_d3           : std_logic;
    signal hf_d3            : std_logic_vector(11 downto 0);
    signal sf_d3            : std_logic_vector(11 downto 0);
    signal hk_d3            : std_logic_vector(11 downto 0);
    signal sk_d3            : std_logic_vector(11 downto 0);
    signal hfr_d3           : std_logic_vector(1 downto 0);
    
    signal epsHS_numerator  : std_logic_vector(22 downto 0);
    signal epsHS_denominator: std_logic_vector(22 downto 0);
    signal tau_d4           : std_logic;
    signal hf_d4            : std_logic_vector(11 downto 0);
    signal sf_d4            : std_logic_vector(11 downto 0);
    signal hk_d4            : std_logic_vector(11 downto 0);
    signal sk_d4            : std_logic_vector(11 downto 0);
    signal hfr_d4           : std_logic_vector(1 downto 0);

    signal epsHS_numerator_d5   : std_logic_vector(22 downto 0);
    signal epsHS_denominator_d5 : std_logic_vector(22 downto 0);
    signal tau_d5           : std_logic;
    signal hf_d5            : std_logic_vector(11 downto 0);
    signal sf_d5            : std_logic_vector(11 downto 0);
    signal hk_d5            : std_logic_vector(11 downto 0);
    signal sk_d5            : std_logic_vector(11 downto 0);
    signal hfr_d5           : std_logic_vector(1 downto 0);
      
--    constant div_table_epsHS: tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal div_table_epsHS  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal epsHS_denom_rcpr : std_logic_vector(17 downto 0);
    signal epsHS_numrt_trim : std_logic_vector(9 downto 0);
    signal tau_d6           : std_logic;
    signal hf_d6            : std_logic_vector(11 downto 0);
    signal sf_d6            : std_logic_vector(11 downto 0);
    signal hk_d6            : std_logic_vector(11 downto 0);
    signal sk_d6            : std_logic_vector(11 downto 0);
    signal hfr_d6           : std_logic_vector(1 downto 0);

    signal epsHS_denom_rcpr_d7  : std_logic_vector(17 downto 0);
    signal epsHS_numrt_trim_d7  : std_logic_vector(9 downto 0);
    signal tau_d7           : std_logic;
    signal hf_d7            : std_logic_vector(11 downto 0);
    signal sf_d7            : std_logic_vector(11 downto 0);
    signal hk_d7            : std_logic_vector(11 downto 0);
    signal sk_d7            : std_logic_vector(11 downto 0);
    signal hfr_d7           : std_logic_vector(1 downto 0);
                   
    signal epsHS_di         : std_logic_vector(27 downto 0);
    signal tau_d8           : std_logic;
    signal hf_d8            : std_logic_vector(11 downto 0);
    signal sf_d8            : std_logic_vector(11 downto 0);
    signal hk_d8            : std_logic_vector(11 downto 0);
    signal sk_d8            : std_logic_vector(11 downto 0);
    signal hfr_d8           : std_logic_vector(1 downto 0);

    signal epsHS_di_d9      : std_logic_vector(27 downto 0);
    signal tau_d9           : std_logic;
    signal hf_d9            : std_logic_vector(11 downto 0);
    signal sf_d9            : std_logic_vector(11 downto 0);
    signal hk_d9            : std_logic_vector(11 downto 0);
    signal sk_d9            : std_logic_vector(11 downto 0);
    signal hfr_d9           : std_logic_vector(1 downto 0); 
    
    signal epsHS_over       : std_logic;
    signal epsHS            : std_logic_vector(10 downto 0);
    signal tau_d10          : std_logic;
    signal hf_d10           : std_logic_vector(11 downto 0);
    signal sf_d10           : std_logic_vector(11 downto 0);
    signal hk_d10           : std_logic_vector(11 downto 0);
    signal sk_d10           : std_logic_vector(11 downto 0);
    signal hfr_d10          : std_logic_vector(1 downto 0);

    signal epsHS_d11        : std_logic_vector(10 downto 0);
    signal tau_d11          : std_logic;
    signal hf_d11           : std_logic_vector(11 downto 0);
    signal sf_d11           : std_logic_vector(11 downto 0);
    signal hk_d11           : std_logic_vector(11 downto 0);
    signal sk_d11           : std_logic_vector(11 downto 0);
    signal hfr_d11          : std_logic_vector(1 downto 0);
                    
    ---------------------------------------------------
    -- Calculate epsV
    ---------------------------------------------------
    signal vf_grt_vkl       : std_logic;
    signal vk_grt_vkl       : std_logic;
    signal vf_grt_vmax      : std_logic;
    signal vf_d1            : std_logic_vector(11 downto 0);
    signal vk_d1            : std_logic_vector(11 downto 0);
    
    signal vf_minus_vkl     : std_logic_vector(11 downto 0);
    signal vk_minus_vkl     : std_logic_vector(11 downto 0);
    signal vf_d2            : std_logic_vector(11 downto 0);
    signal vk_d2            : std_logic_vector(11 downto 0);
    signal vf_grt_vmax_d2   : std_logic;
    
    signal epsV_numerator   : std_logic_vector(11 downto 0);
    signal epsV_denominator : std_logic_vector(11 downto 0);
    signal vf_d3            : std_logic_vector(11 downto 0);
    signal vk_d3            : std_logic_vector(11 downto 0);
    
    signal epsV_numerator_d4    : std_logic_vector(11 downto 0);
    signal epsV_denominator_d4  : std_logic_vector(11 downto 0);
    signal vf_d4            : std_logic_vector(11 downto 0);
    signal vk_d4            : std_logic_vector(11 downto 0);
    
--    constant div_table_epsV : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal div_table_epsV   : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal epsV_denom_rcpr  : std_logic_vector(17 downto 0);
    signal epsV_numrt_trim  : std_logic_vector(9 downto 0);
    signal vf_d5            : std_logic_vector(11 downto 0);
    signal vk_d5            : std_logic_vector(11 downto 0);
    
    signal epsV_denom_rcpr_d6   : std_logic_vector(17 downto 0);
    signal epsV_numrt_trim_d6   : std_logic_vector(9 downto 0);
    signal vf_d6            : std_logic_vector(11 downto 0);
    signal vk_d6            : std_logic_vector(11 downto 0);
                    
    signal epsV_di          : std_logic_vector(27 downto 0);
    signal vf_d7            : std_logic_vector(11 downto 0);
    signal vk_d7            : std_logic_vector(11 downto 0);
    
    signal epsV_di_d8       : std_logic_vector(27 downto 0);
    signal vf_d8            : std_logic_vector(11 downto 0);
    signal vk_d8            : std_logic_vector(11 downto 0);
    
    signal epsV_over        : std_logic;
    signal epsV             : std_logic_vector(10 downto 0);
    signal vf_d9            : std_logic_vector(11 downto 0);
    signal vk_d9            : std_logic_vector(11 downto 0);
    
    signal epsV_d10         : std_logic_vector(10 downto 0);
    signal vf_d10           : std_logic_vector(11 downto 0);
    signal vk_d10           : std_logic_vector(11 downto 0);
    
    signal epsV_d11         : std_logic_vector(10 downto 0);
    signal vf_d11           : std_logic_vector(11 downto 0);
    signal vk_d11           : std_logic_vector(11 downto 0);
    
    ---------------------------------------------------
    -- Calculate epsHSV
    ---------------------------------------------------
    signal epsHSV           : std_logic_vector(21 downto 0);
    signal tau_d12          : std_logic;
    signal hf_d12           : std_logic_vector(11 downto 0);
    signal sf_d12           : std_logic_vector(11 downto 0);
    signal vf_d12           : std_logic_vector(11 downto 0);
    signal hk_d12           : std_logic_vector(11 downto 0);
    signal sk_d12           : std_logic_vector(11 downto 0);
    signal vk_d12           : std_logic_vector(11 downto 0);
    signal hfr_d12          : std_logic_vector(1 downto 0);
    signal epsHS_d12        : std_logic_vector(10 downto 0);
    signal epsV_d12         : std_logic_vector(10 downto 0);
    
    signal epsHSV_d13       : std_logic_vector(21 downto 0);
    signal tau_d13          : std_logic;
    signal hf_d13           : std_logic_vector(11 downto 0);
    signal sf_d13           : std_logic_vector(11 downto 0);
    signal vf_d13           : std_logic_vector(11 downto 0);
    signal hk_d13           : std_logic_vector(11 downto 0);
    signal sk_d13           : std_logic_vector(11 downto 0);
    signal vk_d13           : std_logic_vector(11 downto 0);
    signal hfr_d13          : std_logic_vector(1 downto 0);
    signal epsHS_d13        : std_logic_vector(10 downto 0);
    signal epsV_d13         : std_logic_vector(10 downto 0);
    signal epsHSV_over      : std_logic;
    
    signal tau_d14          : std_logic;
    signal hf_d14           : std_logic_vector(11 downto 0);
    signal sf_d14           : std_logic_vector(11 downto 0);
    signal vf_d14           : std_logic_vector(11 downto 0);
    signal hk_d14           : std_logic_vector(11 downto 0);
    signal sk_d14           : std_logic_vector(11 downto 0);
    signal vk_d14           : std_logic_vector(11 downto 0);
    signal hfr_d14          : std_logic_vector(1 downto 0);
    signal epsHS_d14        : std_logic_vector(10 downto 0);
    signal epsV_d14         : std_logic_vector(10 downto 0);
    signal epsHSV_out       : std_logic_vector(10 downto 0); 
                  
begin
    
    ---------------------------------------------------
    -- Calculate epsHS
    ---------------------------------------------------
    -- Comparators
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iHf>=p_hKL) then
                    hf_grt_hkl  <= '1';
                else
                    hf_grt_hkl  <= '0';
                end if;
                if (iHk>=p_hKL) then
                    hk_grt_hkl  <= '1';
                else
                    hk_grt_hkl  <= '0';
                end if;
                if (iHf>=p_hKH) then
                    hf_grt_hkh  <= '1';
                else
                    hf_grt_hkh  <= '0';
                end if;
                if (iHk>=p_hKH) then
                    hk_grt_hkh  <= '1';
                else
                    hk_grt_hkh  <= '0';
                end if;
                if (iSf>=p_siMIN) then
                    sf_grt_skl  <= '1';
                else
                    sf_grt_skl  <= '0';
                end if;
                if (iSk>=p_siMIN) then
                    sk_grt_skl  <= '1';
                else
                    sk_grt_skl  <= '0';
                end if;
                
                if (iSf>=p_siMAX) then
                    sf_grt_smax <= '1';
                else
                    sf_grt_smax <= '0';
                end if;
                
                tau_d1  <= iTAU;
                hf_d1   <= iHf;
                sf_d1   <= iSf;
                hk_d1   <= iHk;
                sk_d1   <= iSk;
                hfr_d1  <= iHfr;
            end if;
        end if;
    end process;
    
    -- Calculate the absolute diff values
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hf_grt_hkl='1') then
                    hf_minus_hkl    <= hf_d1 - p_hKL;
                else
                    hf_minus_hkl    <= p_hKL - hf_d1;
                end if;
                if (hk_grt_hkl='1') then
                    hk_minus_hkl    <= hk_d1 - p_hKL;
                else
                    hk_minus_hkl    <= p_hKL - hk_d1;
                end if;
                if (hf_grt_hkh='1') then
                    hf_minus_hkh    <= hf_d1 - p_hKH;
                else
                    hf_minus_hkh    <= p_hKH - hf_d1;
                end if;
                if (hk_grt_hkh='1') then
                    hk_minus_hkh    <= hk_d1 - p_hKH;
                else
                    hk_minus_hkh    <= p_hKH - hk_d1;
                end if;
                if (sf_grt_skl='1') then
                    sf_minus_skl    <= sf_d1 - p_siMIN;
                else
                    sf_minus_skl    <= p_siMIN - sf_d1;
                end if;
                if (sk_grt_skl='1') then
                    sk_minus_skl    <= sk_d1 - p_siMIN;
                else
                    sk_minus_skl    <= p_siMIN - sk_d1;
                end if;
                tau_d2  <= tau_d1;
                hf_d2   <= hf_d1;
                sf_d2   <= sf_d1;
                hk_d2   <= hk_d1;
                sk_d2   <= sk_d1;
                hfr_d2  <= hfr_d1;
                sf_grt_smax_d2  <= sf_grt_smax;
            end if;
        end if;
    end process;
    
    -- prepare numerator and denominator of epsH and epsS
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hfr_d2="01") then       -- iHf < p_hiMIN
                    epsH_numerator  <= hf_minus_hkl;
                    epsH_denominator<= hk_minus_hkl;
                elsif (hfr_d2="10") then    -- p_hiMIN <= iHf <= p_hiMAX
                    epsH_numerator  <= (others=>'1');
                    epsH_denominator<= (others=>'1'); 
                else                        -- iHf > p_hiMAX
                    epsH_numerator  <= hf_minus_hkh;
                    epsH_denominator<= hk_minus_hkh;
                end if;
                epsS_numerator  <= sf_minus_skl;
                if (sf_grt_smax_d2='1') then
                    epsS_denominator<= sf_minus_skl;    -- assign same value as epsS_numerator for epsS=1
                else
                    epsS_denominator<= sk_minus_skl;
                end if;
                
                tau_d3  <= tau_d2;
                hf_d3   <= hf_d2;
                sf_d3   <= sf_d2;
                hk_d3   <= hk_d2;
                sk_d3   <= sk_d2;
                hfr_d3  <= hfr_d2;
            end if;
        end if;
    end process;
    
    -- calculate the numerator and denominator of epsHS
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_numerator     <= epsH_numerator(10 downto 0) * epsS_numerator;
                epsHS_denominator   <= epsH_denominator(10 downto 0) * epsS_denominator;
                
                tau_d4  <= tau_d3;
                hf_d4   <= hf_d3;
                sf_d4   <= sf_d3;
                hk_d4   <= hk_d3;
                sk_d4   <= sk_d3;
                hfr_d4  <= hfr_d3;
            end if;
        end if;
    end process;
    
    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_numerator_d5  <= epsHS_numerator;
                epsHS_denominator_d5<= epsHS_denominator;
                
                tau_d5  <= tau_d4;
                hf_d5   <= hf_d4;
                sf_d5   <= sf_d4;
                hk_d5   <= hk_d4;
                sk_d5   <= sk_d4;
                hfr_d5  <= hfr_d4;
            end if;
        end if;
    end process;    
    
    -- search the reciprocal of denominator
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_denom_rcpr<= div_table_epsHS(conv_integer(epsHS_denominator_d5(22 downto 13)));   -- 18 bit
                epsHS_numrt_trim<= epsHS_numerator_d5(22 downto 13);   -- should be trimmed to 10b because we only use epsHS_denominator(22 downto 13) for the LUT
                
                tau_d6  <= tau_d5;
                hf_d6   <= hf_d5;
                sf_d6   <= sf_d5;
                hk_d6   <= hk_d5;
                sk_d6   <= sk_d5;
                hfr_d6  <= hfr_d5;
            end if;
        end if;
    end process;

    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_denom_rcpr_d7 <= epsHS_denom_rcpr;
                epsHS_numrt_trim_d7 <= epsHS_numrt_trim;
                
                tau_d7  <= tau_d6;
                hf_d7   <= hf_d6;
                sf_d7   <= sf_d6;
                hk_d7   <= hk_d6;
                sk_d7   <= sk_d6;
                hfr_d7  <= hfr_d6;
            end if;
        end if;
    end process;
       
    -- calculate the final result
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_di<= epsHS_numrt_trim_d7 * epsHS_denom_rcpr_d7; -- 10b * 18b
                tau_d8  <= tau_d7;
                hf_d8   <= hf_d7;
                sf_d8   <= sf_d7;
                hk_d8   <= hk_d7;
                sk_d8   <= sk_d7;
                hfr_d8  <= hfr_d7;
            end if;
        end if;
    end process;

    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_di_d9 <= epsHS_di;
                tau_d9  <= tau_d8;
                hf_d9   <= hf_d8;
                sf_d9   <= sf_d8;
                hk_d9   <= hk_d8;
                sk_d9   <= sk_d8;
                hfr_d9  <= hfr_d8;
            end if;
        end if;
    end process;
       
    -- trim the result: keep 1.10s for the result (1 int + 10 frac)
    --      the absolute value of the result should be no more than than 1
    epsHS_over  <= '1' when epsHS_di_d9(27 downto 18)/="0000000000" else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (epsHS_over='1') then
                    epsHS   <= "10000000000";   -- max value, euqal to 1.0
                else
                    epsHS   <= ('0' & epsHS_di_d9(17 downto 8)) + ("0000000000" & epsHS_di_d9(7));
                end if;
                
                tau_d10     <= tau_d9;
                hf_d10      <= hf_d9;
                sf_d10      <= sf_d9;
                hk_d10      <= hk_d9;
                sk_d10      <= sk_d9;
                hfr_d10     <= hfr_d9;
            end if;
        end if;
    end process;

    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHS_d11   <= epsHS;
                tau_d11     <= tau_d10;
                hf_d11      <= hf_d10;
                sf_d11      <= sf_d10;
                hk_d11      <= hk_d10;
                sk_d11      <= sk_d10;
                hfr_d11     <= hfr_d10;
            end if;
        end if;
    end process;
    
    ---------------------------------------------------
    -- Calculate epsV
    ---------------------------------------------------
    -- Comparators
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iVf>=p_viMIN) then
                    vf_grt_vkl  <= '1';
                else
                    vf_grt_vkl  <= '0';
                end if;
                if (iVk>=p_viMIN) then
                    vk_grt_vkl  <= '1';
                else
                    vk_grt_vkl  <= '0';
                end if;
                
                if (iVf>=p_viMAX) then
                    vf_grt_vmax <= '1';
                else
                    vf_grt_vmax <= '0';
                end if;
                
                vf_d1   <= iVf;
                vk_d1   <= iVk;
            end if;
        end if;
    end process;
    
    -- Calculate the absolute diff values
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vf_grt_vkl='1') then
                    vf_minus_vkl    <= vf_d1 - p_viMIN;
                else
                    vf_minus_vkl    <= p_viMIN - vf_d1;
                end if;
                if (vk_grt_vkl='1') then
                    vk_minus_vkl    <= vk_d1 - p_viMIN;
                else
                    vk_minus_vkl    <= p_viMIN - vk_d1;
                end if;
                vf_d2   <= vf_d1;
                vk_d2   <= vk_d1;
                vf_grt_vmax_d2  <= vf_grt_vmax;
            end if;
        end if;
    end process;
    
    -- prepare numerator and denominator of epsV
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_numerator  <= vf_minus_vkl;
                if (vf_grt_vmax_d2='1') then
                    epsV_denominator<= vf_minus_vkl;    -- assign same value as epsV_numerator for epsV=1
                else
                    epsV_denominator<= vk_minus_vkl;
                end if;
                
                vf_d3   <= vf_d2;
                vk_d3   <= vk_d2;
            end if;
        end if;
    end process;

    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_numerator_d4   <= epsV_numerator;
                epsV_denominator_d4 <= epsV_denominator;
                
                vf_d4   <= vf_d3;
                vk_d4   <= vk_d3;
            end if;
        end if;
    end process;
        
    -- search the reciprocal of denominator
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_denom_rcpr <= div_table_epsV(conv_integer(epsV_denominator_d4(11 downto 2)));   -- 18 bit
                epsV_numrt_trim <= epsV_numerator_d4(11 downto 2);
                
                vf_d5   <= vf_d4;
                vk_d5   <= vk_d4;
            end if;
        end if;
    end process;
 
    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_denom_rcpr_d6  <= epsV_denom_rcpr;
                epsV_numrt_trim_d6  <= epsV_numrt_trim;
                
                vf_d6   <= vf_d5;
                vk_d6   <= vk_d5;
            end if;
        end if;
    end process;
       
    -- calculate the final result
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_di <= epsV_numrt_trim_d6 * epsV_denom_rcpr_d6; -- 10b * 18b
                vf_d7   <= vf_d6;
                vk_d7   <= vk_d6;
            end if;
        end if;
    end process;

    -- one clock latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_di_d8  <= epsV_di;
                
                vf_d8   <= vf_d7;
                vk_d8   <= vk_d7;
            end if;
        end if;
    end process;
    
    -- trim the result: keep 1.10s for the result (1 int + 10 frac)
    --      the absolute value of the result should be no more than than 1
    epsV_over   <= '1' when epsV_di_d8(27 downto 18)/="0000000000" else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (epsV_over='1') then
                    epsV    <= "10000000000";   -- max value, euqal to 1.0
                else
                    epsV    <= ('0' & epsV_di_d8(17 downto 8)) + ("0000000000" & epsV_di_d8(7));
                end if;
                
                vf_d9   <= vf_d8;
                vk_d9   <= vk_d8;
            end if;
        end if;
    end process;
    
    -- Delay two clocks to match the timing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsV_d10    <= epsV;
                vf_d10      <= vf_d9;
                vk_d10      <= vk_d9;
                
                epsV_d11    <= epsV_d10;
                vf_d11      <= vf_d10;
                vk_d11      <= vk_d10;
            end if;
        end if;
    end process;
    
    ---------------------------------------------------
    -- Calculate epsHSV
    ---------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHSV      <= epsHS_d11 * epsV_d11; -- 11b * 11b
                
                tau_d12     <= tau_d11;
                hf_d12      <= hf_d11;
                sf_d12      <= sf_d11;
                vf_d12      <= vf_d11;
                hk_d12      <= hk_d11;
                sk_d12      <= sk_d11;
                vk_d12      <= vk_d11;
                hfr_d12     <= hfr_d11;
                epsHS_d12   <= epsHS_d11;
                epsV_d12    <= epsV_d11;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                epsHSV_d13  <= epsHSV;
                
                tau_d13     <= tau_d12;
                hf_d13      <= hf_d12;
                sf_d13      <= sf_d12;
                vf_d13      <= vf_d12;
                hk_d13      <= hk_d12;
                sk_d13      <= sk_d12;
                vk_d13      <= vk_d12;
                hfr_d13     <= hfr_d12;
                epsHS_d13   <= epsHS_d12;
                epsV_d13    <= epsV_d12;
            end if;
        end if;
    end process;
        
    epsHSV_over <= epsHSV_d13(21) or epsHSV_d13(20);
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (epsHSV_over='1') then
                    epsHSV_out  <= "10000000000";   -- 0~1024 <=> 0.000~1.000
                else
                    epsHSV_out  <= ('0' & epsHSV_d13(19 downto 10)) + ("0000000000" & epsHSV_d13(9));
                end if;
                
                epsHS_d14   <= epsHS_d13;    -- 0~1024 <=> 0.000~1.000
                epsV_d14    <= epsV_d13;     -- 0~1024 <=> 0.000~1.000
                tau_d14     <= tau_d13;
                hf_d14      <= hf_d13;
                sf_d14      <= sf_d13;
                vf_d14      <= vf_d13;
                hk_d14      <= hk_d13;
                sk_d14      <= sk_d13;
                vk_d14      <= vk_d13;
                hfr_d14     <= hfr_d13;
            end if;
        end if;
    end process;

    -- output latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oEpsilon_HSV<= epsHSV_out;
                oEpsilon_HS <= epsHS_d14;    -- 0~1024 <=> 0.000~1.000
                oEpsilon_V  <= epsV_d14;     -- 0~1024 <=> 0.000~1.000
                    
                oTAU        <= tau_d14;
                oHf         <= hf_d14;
                oSf         <= sf_d14;
                oVf         <= vf_d14;
                oHk         <= hk_d14;
                oSk         <= sk_d14;
                oVk         <= vk_d14;
                oHfr        <= hfr_d14;
            end if;
        end if;
    end process;

    ------------------------------------------------------------
    -- RAM Initialization
    ------------------------------------------------------------
    process(iDIV_CLK)
    begin
        if (iDIV_CLK'event and iDIV_CLK='1') then
            if (iDIV_WEN='1') then
                div_table_epsHS(conv_integer(iDIV_WADDR))   <= iDIV_WDATA;
                div_table_epsV(conv_integer(iDIV_WADDR))    <= iDIV_WDATA;
            end if;
        end if;
    end process;

end rtl;

