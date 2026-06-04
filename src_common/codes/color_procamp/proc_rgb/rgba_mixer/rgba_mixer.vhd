-----------------------------------------------------------------------------------------
-- Description
--      
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/17  Initial Draft
-----------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity rgba_mixer is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iRGBA       : in    std_logic_vector(39 downto 0);
    -- Outputs
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oRGBA       : out   std_logic_vector(39 downto 0);
    -- Mixer
    iMIX_EN     : in    std_logic;
    iMIX_BG_RGB : in    std_logic_vector(29 downto 0)
);
end rgba_mixer;

architecture rtl of rgba_mixer is

    signal alpha_in     : std_logic_vector(9 downto 0);
    
    signal alpha_in_d1  : std_logic_vector(10 downto 0);
    signal eps_in_d1    : std_logic_vector(10 downto 0);
    signal r_in_d1      : std_logic_vector(9 downto 0);
    signal g_in_d1      : std_logic_vector(9 downto 0);
    signal b_in_d1      : std_logic_vector(9 downto 0);
    signal r_bg_d1      : std_logic_vector(9 downto 0);
    signal g_bg_d1      : std_logic_vector(9 downto 0);
    signal b_bg_d1      : std_logic_vector(9 downto 0);
    
    signal r_in_mul     : std_logic_vector(20 downto 0);
    signal g_in_mul     : std_logic_vector(20 downto 0);
    signal b_in_mul     : std_logic_vector(20 downto 0);
    signal r_bg_mul     : std_logic_vector(20 downto 0);
    signal g_bg_mul     : std_logic_vector(20 downto 0);
    signal b_bg_mul     : std_logic_vector(20 downto 0);
    
    signal r_mx_add     : std_logic_vector(20 downto 0);
    signal g_mx_add     : std_logic_vector(20 downto 0);
    signal b_mx_add     : std_logic_vector(20 downto 0);
    
    signal r_mx_over    : std_logic;
    signal g_mx_over    : std_logic;
    signal b_mx_over    : std_logic;
    signal r_mx_add_d4  : std_logic_vector(20 downto 0);
    signal g_mx_add_d4  : std_logic_vector(20 downto 0);
    signal b_mx_add_d4  : std_logic_vector(20 downto 0);
                
    type tALPHA_DLY is array (4 downto 1) of std_logic_vector(9 downto 0);
    signal act_dly      : std_logic_vector(4 downto 1);
    signal alpha_dly    : tALPHA_DLY;

    type tFVH_DLY is array (4 downto 1) of std_logic_vector(2 downto 0);
    signal fvh_dly    : tFVH_DLY;

begin
    
    alpha_in    <= iRGBA(9 downto 0);
    
    -- Alpha Remap: 0~1023 -> 0~1024 
    -- if alpha>=512, alpha=alpha+1; else alpha=alpha
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iMIX_EN='1' and iACT='1') then
                    alpha_in_d1 <= ('0' & alpha_in) + ("0000000000" & alpha_in(9));
                    eps_in_d1   <= "10000000000" - ('0' & alpha_in) - ("0000000000" & alpha_in(9));
                else
                    alpha_in_d1 <= "10000000000";
                    eps_in_d1   <= "00000000000";
                end if;
                r_in_d1     <= iRGBA(39 downto 30);
                g_in_d1     <= iRGBA(29 downto 20);
                b_in_d1     <= iRGBA(19 downto 10);
                r_bg_d1     <= iMIX_BG_RGB(29 downto 20);
                g_bg_d1     <= iMIX_BG_RGB(19 downto 10);
                b_bg_d1     <= iMIX_BG_RGB(9 downto 0);
            end if;
        end if;
    end process;
    
    -- multiplexing with alpha/eps
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                r_in_mul    <= r_in_d1 * alpha_in_d1;
                g_in_mul    <= g_in_d1 * alpha_in_d1;
                b_in_mul    <= b_in_d1 * alpha_in_d1;
                
                r_bg_mul    <= r_bg_d1 * eps_in_d1;
                g_bg_mul    <= g_bg_d1 * eps_in_d1;
                b_bg_mul    <= b_bg_d1 * eps_in_d1;
            end if;
        end if;
    end process;
    
    -- mixing (adding)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                r_mx_add    <= r_in_mul + r_bg_mul;
                g_mx_add    <= g_in_mul + g_bg_mul;
                b_mx_add    <= b_in_mul + b_bg_mul;
            end if;
        end if;
    end process;

    -- trim and output
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                fvh_dly     <= fvh_dly(3 downto 1) & iVID_FVH;
                act_dly     <= act_dly(3 downto 1) & iACT;
                alpha_dly   <= alpha_dly(3 downto 1) & alpha_in;
                
                oVID_FVH            <= fvh_dly(3);
                oACT                <= act_dly(3);
                oRGBA(9 downto 0)   <= alpha_dly(3);
                oRGBA(39 downto 30) <= r_mx_add(19 downto 10);
                oRGBA(29 downto 20) <= g_mx_add(19 downto 10);
                oRGBA(19 downto 10) <= b_mx_add(19 downto 10);
            end if;
        end if;
    end process;
    
--    -- overflow judegment
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                if (r_mx_add(20)='1' or r_mx_add(19 downto 9)="11111111111") then
--                    r_mx_over   <= '1';
--                else
--                    r_mx_over   <= '0';
--                end if;
--                if (g_mx_add(20)='1' or g_mx_add(19 downto 9)="11111111111") then
--                    g_mx_over   <= '1';
--                else
--                    g_mx_over   <= '0';
--                end if;
--                if (b_mx_add(20)='1' or b_mx_add(19 downto 9)="11111111111") then
--                    b_mx_over   <= '1';
--                else
--                    b_mx_over   <= '0';
--                end if;
--                r_mx_add_d4 <= r_mx_add;
--                g_mx_add_d4 <= g_mx_add;
--                b_mx_add_d4 <= b_mx_add;
--            end if;
--        end if;
--    end process;
--    
--    -- trim and output
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                act_dly     <= act_dly(3 downto 1) & iACT;
--                alpha_dly   <= alpha_dly(3 downto 1) & alpha_in;
--                
--                oACT                <= act_dly(4);
--                oRGBA(9 downto 0)   <= alpha_dly(4);
--                if (r_mx_over='1') then
--                    oRGBA(39 downto 30) <= (others=>'1');
--                else
--                    oRGBA(39 downto 30) <= r_mx_add_d4(19 downto 10) + r_mx_add_d4(9);
--                end if;
--                if (g_mx_over='1') then
--                    oRGBA(29 downto 20) <= (others=>'1');
--                else
--                    oRGBA(29 downto 20) <= g_mx_add_d4(19 downto 10) + g_mx_add_d4(9);
--                end if;
--                if (b_mx_over='1') then
--                    oRGBA(19 downto 10) <= (others=>'1');
--                else
--                    oRGBA(19 downto 10) <= b_mx_add_d4(19 downto 10) + b_mx_add_d4(9);
--                end if;
--            end if;
--        end if;
--    end process;
                
end rtl;

