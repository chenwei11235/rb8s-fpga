-----------------------------------------------------------------------------------------
-- Description
--      Identify pixel into three major catogeries: Θ,∏ and Γ
--      
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/11/23  Use p_siMIN/p_viMIN instead of p_sKL/p_vKL
-- 1.3  KZ          2017/03/28  Support oALPHA_* flags
-- 1.4  WYK         2020/02/26  Add the port FVH
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity pixel_identify is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Video Inputs
    iFVH        : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    iSf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iVf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    -- Identifier Flags (Two Clocks delay to Inputs)
    oTHETA      : out   std_logic;                      -- Θ类中的所有像素，需要做饱和度压缩
    oTHETA_hs   : out   std_logic;                      -- Θ类中需要做色相偏移处理的像素
    oPI         : out   std_logic;                      -- ∏类中的所有像素（无用）
    oTAU        : out   std_logic;                      -- Γ类中的所有像素，需要做三步处理
    oALPHA_FG   : out   std_logic;                      -- alpha map中前景点集合
    oALPHA_BG   : out   std_logic;                      -- alpha map中背景点集合
    oALPHA_EG   : out   std_logic;                      -- alpha map中边缘点集合
    -- Video Outputs (aligned with Flags)
    oFVH        : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oHf         : out   std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    oSf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    oVf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    -- Parameters (thresholds)
    p_siMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色饱和度最大值
    p_siMIN     : in    std_logic_vector(11 downto 0);  -- 取样背景色饱和度最小值
    p_viMIN     : in    std_logic_vector(11 downto 0);  -- 取样背景色明度最小值
    p_hKH       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相上界
    p_hKL       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相下界
    p_hiMAX     : in    std_logic_vector(11 downto 0);  -- 取样背景色色相最大值
    p_hiMIN     : in    std_logic_vector(11 downto 0)   -- 取样背景色色相最小值    
);
end pixel_identify;

architecture rtl of pixel_identify is

    signal theta        : std_logic;
    signal sf_lower     : std_logic;
    signal sf_high      : std_logic;
    signal hk_cross0    : std_logic;
    signal hf_mid_k     : std_logic;
    signal hi_cross0    : std_logic;
    signal hf_mid_i     : std_logic;
    
    signal fvh_d1       : std_logic_vector(2 downto 0);
    signal act_d1       : std_logic;
    signal hf_d1        : std_logic_vector(11 downto 0);
    signal sf_d1        : std_logic_vector(11 downto 0);
    signal vf_d1        : std_logic_vector(11 downto 0);
    
begin
    
    --------------------------------------------
    -- Comparators
    --------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iVf<=p_viMIN) then
                    theta   <= '1';
                else
                    theta   <= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iSf<=p_siMIN) then
                    sf_lower<= '1';
                else
                    sf_lower<= '0';
                end if;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iSf>=p_siMAX) then
                    sf_high <= '1';
                else
                    sf_high <= '0';
                end if;
            end if;
        end if;
    end process;
    
    hk_cross0   <= '1' when p_hKL>p_hKH else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hk_cross0='0') then
                    if (iHf>p_hKL and iHf<p_hKH) then
                        hf_mid_k<= '1';
                    else
                        hf_mid_k<= '0';
                    end if;
                else
                    if (iHf>p_hKL or iHf<p_hKH) then
                        hf_mid_k<= '1';
                    else
                        hf_mid_k<= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
                
    hi_cross0   <= '1' when p_hiMIN>p_hiMAX else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hi_cross0='0') then
                    if (iHf>=p_hiMIN and iHf<=p_hiMAX) then
                        hf_mid_i<= '1';
                    else
                        hf_mid_i<= '0';
                    end if;
                else
                    if (iHf>=p_hiMIN or iHf<=p_hiMAX) then
                        hf_mid_i<= '1';
                    else
                        hf_mid_i<= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    --------------------------------------------
    -- Identifying
    --------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                fvh_d1  <= iFVH;
                act_d1  <= iACT;
                hf_d1   <= iHf;
                sf_d1   <= iSf;
                vf_d1   <= iVf;
                if (act_d1='1') then
                    oTHETA      <= theta;
                    oTHETA_hs   <= theta and (not hf_mid_i);
                    oPI         <= (not theta) and ((not hf_mid_k) or (hf_mid_k and sf_lower));
                    oTAU        <= (not theta) and hf_mid_k and (not sf_lower);
                    oALPHA_FG   <= not hf_mid_k;
                    oALPHA_BG   <= hf_mid_i and sf_high;
                    oALPHA_EG   <= not ((not hf_mid_k) or (hf_mid_i and sf_high));
                else
                    oTHETA      <= '0';
                    oTHETA_hs   <= '0';
                    oPI         <= '0';
                    oTAU        <= '0';
                    oALPHA_FG   <= '0';
                    oALPHA_BG   <= '0';
                    oALPHA_EG   <= '0';
                end if;
                oFVH    <= fvh_d1;
                oACT    <= act_d1;
                oHf     <= hf_d1;
                oSf     <= sf_d1;
                oVf     <= vf_d1;
            end if;
        end if;
    end process;
            
end rtl;

