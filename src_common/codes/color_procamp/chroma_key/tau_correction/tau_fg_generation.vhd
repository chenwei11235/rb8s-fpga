-----------------------------------------------------------------------------------------
-- Description
--      Foreground Generation
--      Fixed 11 clocks delay
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/10/11  Correct the calculation for so
-- 1.3  KZ          2016/11/25  Update vo generation
-- 1.4  KZ          2016/12/01  Correct vo_coffi when alpha_over='1'
-- 1.5  KZ          2016/12/23  Correct so calculation
--                              Add 6 stage latching to improve timing performance
-- 1.6  KZ          2017/02/16  Support bypass function and add port iFG_BYPASS
--                              Remove the "over" judgment and treat the value 1024 as 1023 for divider tables
-- 1.7  KZ          2017/04/06  Initialize the math tables to avoid random noise data after FPGA cold reboots
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

--library work;
--use work.divider_table_pkg.all;

entity tau_fg_generation is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    iFG_BYPASS  : in    std_logic;
    -- Inputs
    iTAU        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);  -- current
    iSf         : in    std_logic_vector(11 downto 0);  -- current
    iVf         : in    std_logic_vector(11 downto 0);  -- current
    iHk         : in    std_logic_vector(11 downto 0);  -- background
    iSk         : in    std_logic_vector(11 downto 0);  -- background
    iVk         : in    std_logic_vector(11 downto 0);  -- background
    iHfr        : in    std_logic_vector(1 downto 0);   -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
    iEpsilon_HSV: in    std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    iEpsilon_HS : in    std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    iEpsilon_V  : in    std_logic_vector(10 downto 0);  -- 0~1024 <=> 0.000~1.000
    -- Onputs
    oTAU        : out   std_logic;
    oHo         : out   std_logic_vector(11 downto 0);  -- foreground
    oSo         : out   std_logic_vector(11 downto 0);  -- foreground
    oVo         : out   std_logic_vector(11 downto 0);  -- foreground
    oAlpha      : out   std_logic_vector(9 downto 0);   -- 0~1023 <=> 0.000~1.000
    -- Parameters
    p_hKH       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相上界
    p_hKL       : in    std_logic_vector(11 downto 0);  -- 取样背景色色相下界
    -- Divider RAM Initialization
    iDIV_CLK    : in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0)
);
end tau_fg_generation;

architecture rtl of tau_fg_generation is

    ---------------------------------------------------
    -- Ho
    ---------------------------------------------------
    signal hfr_d1           : std_logic_vector(1 downto 0);
    signal hfr_d2           : std_logic_vector(1 downto 0);
    signal hf_d1            : std_logic_vector(11 downto 0);
    
    signal ho               : std_logic_vector(11 downto 0);
    signal ho_d3            : std_logic_vector(11 downto 0);
    signal ho_d4            : std_logic_vector(11 downto 0);
    signal ho_d5            : std_logic_vector(11 downto 0);
    signal ho_d6            : std_logic_vector(11 downto 0);
    signal ho_d7            : std_logic_vector(11 downto 0);
    signal ho_d8            : std_logic_vector(11 downto 0);
    signal ho_d9            : std_logic_vector(11 downto 0);
    signal ho_d10           : std_logic_vector(11 downto 0);
                    
    ---------------------------------------------------
    -- So
    ---------------------------------------------------  
    signal alpha            : std_logic_vector(10 downto 0);
    signal alpha_HS         : std_logic_vector(10 downto 0);
    signal sk_epsHS         : std_logic_vector(22 downto 0);
    signal sf_d1            : std_logic_vector(11 downto 0);
    
    signal alpha_d2         : std_logic_vector(10 downto 0);
    signal alpha_HS_d2      : std_logic_vector(9 downto 0);
    signal sk_epsHS_d2      : std_logic_vector(22 downto 0);
    signal sf_d2            : std_logic_vector(11 downto 0);
    
    signal sf_minus_sk_epsHS: std_logic_vector(11 downto 0);
    signal alpha_HS_rcpr    : std_logic_vector(17 downto 0);
    signal alpha_d3         : std_logic_vector(10 downto 0);
    
    signal sf_minus_sk_epsHS_d4 : std_logic_vector(11 downto 0);
    signal alpha_HS_rcpr_d4 : std_logic_vector(17 downto 0);
    signal alpha_d4         : std_logic_vector(10 downto 0);
    
    signal so_mul_in1       : std_logic_vector(22 downto 0);
    signal so_mul_in2       : std_logic_vector(18 downto 0);
    
    signal so_mul_in1_d6    : std_logic_vector(22 downto 0);
    signal so_mul_in2_d6    : std_logic_vector(18 downto 0);
                    
    signal so_mul_out       : std_logic_vector(41 downto 0);
    
    signal so_mul_out_d8    : std_logic_vector(41 downto 0);
    
    signal so_mul_out_over  : std_logic;
    signal so_mul_out_d9    : std_logic_vector(41 downto 0);
    
    signal so               : std_logic_vector(11 downto 0);
    
--    constant div_table_aHS  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
--    signal div_table_aHS    : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    ---------------------------------------------------
    -- Vo
    --------------------------------------------------- 
    signal vk_eps           : std_logic_vector(22 downto 0);
    signal vf_d1            : std_logic_vector(11 downto 0);
    
    signal vk_eps_d2        : std_logic_vector(22 downto 0);
    signal vf_d2            : std_logic_vector(11 downto 0);
    signal alpha_vo         : std_logic_vector(9 downto 0);
    
    signal vf_under         : std_logic;
    signal vk_eps_d3        : std_logic_vector(22 downto 0);
    signal vf_d3            : std_logic_vector(11 downto 0);
    signal alpha_rcpr       : std_logic_vector(17 downto 0);

    signal vf_minus_vk_eps  : std_logic_vector(11 downto 0);
    signal vo_coffi         : std_logic_vector(18 downto 0);
    
    signal vf_minus_vk_eps_d5:std_logic_vector(11 downto 0);
    signal vo_coffi_d5      : std_logic_vector(18 downto 0);
    
    signal vo_mul_out       : std_logic_vector(30 downto 0);
    
    signal vo_mul_out_d7    : std_logic_vector(30 downto 0);
    
    signal vo_mul_out_over  : std_logic;
    signal vo_mul_out_d8    : std_logic_vector(30 downto 0);

    signal vo               : std_logic_vector(11 downto 0);
    
    signal vo_d10           : std_logic_vector(11 downto 0);
    
--    constant div_table_alpha: tDIVIDER_TABLE:=cDIVIDER_TABLE;
--    signal div_table_alpha  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    
    ---------------------------------------------------
    -- Alpha Remap
    ---------------------------------------------------
    signal alpha_10b        : std_logic_vector(9 downto 0);
    
    ---------------------------------------------------
    -- Pipe Line Delay
    ---------------------------------------------------
    type tALPHA_DLY is array (10 downto 1) of std_logic_vector(9 downto 0);
    type tHSV_DLY is array (10 downto 1) of std_logic_vector(11 downto 0);
    signal tau_dly          : std_logic_vector(10 downto 1);
    signal alpha_dly        : tALPHA_DLY;
    signal hue_dly          : tHSV_DLY;
    signal satur_dly        : tHSV_DLY;
    signal value_dly        : tHSV_DLY;

    component DualRam
    generic(
        RAM_TYPE        : string:="block";
        DEPTH_LOG2      : integer:=10;
        WIDTH           : integer:=20
        );
    port (
        iWR_CLK         : in    std_logic;
        iWR_EN          : in    std_logic;
        iWR_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        iWR_DATA        : in    std_logic_vector((WIDTH-1) downto 0);
        
        iRD_CLK         : in    std_logic;
        iRD_EN          : in    std_logic;
        iRD_ADDR        : in    std_logic_vector((DEPTH_LOG2-1) downto 0);
        oRD_DATA        : out   std_logic_vector((WIDTH-1) downto 0)
    );
    end component;
    
begin
    
    ---------------------------------------------------
    -- Ho
    ---------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hfr_d1  <= iHfr;
                hfr_d2  <= hfr_d1;
                hf_d1   <= iHf;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hfr_d1="01") then
                    ho  <= p_hKL;
                elsif (hfr_d1="10") then
                    ho  <= hf_d1;
                else
                    ho  <= p_hKH;
                end if;
            end if;
        end if;
    end process;    
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                ho_d3   <= ho;
                ho_d4   <= ho_d3;
                ho_d5   <= ho_d4;
                ho_d6   <= ho_d5;
                ho_d7   <= ho_d6;
                ho_d8   <= ho_d7;
                ho_d9   <= ho_d8;
                ho_d10  <= ho_d9;
            end if;
        end if;
    end process;
    
    ---------------------------------------------------
    -- So
    ---------------------------------------------------  
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alpha   <= "10000000000" - iEpsilon_HSV;
                alpha_HS<= "10000000000" - iEpsilon_HS;
                sk_epsHS<= iSk * iEpsilon_HS;   -- 12b * 11b
                
                sf_d1   <= iSf;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                alpha_d2    <= alpha;
                if (alpha_HS(10)='1') then
                    alpha_HS_d2 <= (others=>'1');   -- 1024 is not in the divider table, use 1023 instead
                else
                    alpha_HS_d2 <= alpha_HS(9 downto 0);
                end if;
                sk_epsHS_d2 <= sk_epsHS;
                
                sf_d2   <= sf_d1;
            end if;
        end if;
    end process;   

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hfr_d2="10") then
                    sf_minus_sk_epsHS   <= (others=>'0');
                elsif (sf_d2<=sk_epsHS_d2(21 downto 10) or sk_epsHS_d2(22)='1') then
                    sf_minus_sk_epsHS   <= (others=>'0');
                else
                    sf_minus_sk_epsHS   <= sf_d2 - sk_epsHS_d2(21 downto 10);
                end if;
                
--                alpha_HS_rcpr   <= div_table_aHS(conv_integer(alpha_HS_d2));    -- 18 bit
                alpha_d3        <= alpha_d2;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                sf_minus_sk_epsHS_d4    <= sf_minus_sk_epsHS;
                alpha_HS_rcpr_d4        <= alpha_HS_rcpr;
                alpha_d4    <= alpha_d3;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                so_mul_in1  <= sf_minus_sk_epsHS_d4 * alpha_d4;    -- 12b * 11b
                so_mul_in2  <= '0' & alpha_HS_rcpr_d4;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                so_mul_in1_d6   <= so_mul_in1;
                so_mul_in2_d6   <= so_mul_in2;
            end if;
        end if;
    end process;
                    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                so_mul_out  <= so_mul_in1_d6 * so_mul_in2_d6;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                so_mul_out_d8   <= so_mul_out;
            end if;
        end if;
    end process;
    
    -- although alpha_d4 is 11b while so_mul_in2 is 19b, we should only trim 20b here instead of 30b.
    -- this is because it is divided by 1024 for calculating alpha_HS_rcpr, therefore we should compensate it back
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (so_mul_out_d8(41 downto 30)/=x"000" or so_mul_out_d8(29 downto 20)="1111111111") then
                    so_mul_out_over <= '1';
                else
                    so_mul_out_over <= '0';
                end if;
                so_mul_out_d9   <= so_mul_out_d8;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (so_mul_out_over='1') then
                    so  <= "1111111111" & "00";
                else
                    so  <= so_mul_out_d9(29 downto 18) + so_mul_out_d9(17);
                end if;
            end if;
        end if;
    end process;

    ---------------------------------------------------
    -- Vo
    ---------------------------------------------------  
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vk_eps  <= iEpsilon_HSV * iVk;
                vf_d1   <= iVf;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vk_eps_d2   <= vk_eps;
                vf_d2       <= vf_d1;
                -- actually, we could use alpha_10b for alpha_vo as well
                if (alpha(10)='1') then
                    alpha_vo<= (others=>'1');   -- 1024 is not in the divider table, use 1023 instead
                else
                    alpha_vo<= alpha(9 downto 0);
                end if;
            end if;
        end if;
    end process;   
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vf_d2<=vk_eps_d2(21 downto 10) or vk_eps_d2(22)='1') then
                    vf_under<= '1';
                else
                    vf_under<= '0';
                end if;
                vk_eps_d3   <= vk_eps_d2;
                vf_d3       <= vf_d2;
                
--                alpha_rcpr  <= div_table_alpha(conv_integer(alpha_vo)); -- 18 bit
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vf_under='1') then
                    vf_minus_vk_eps <= (others=>'0');
                else
                    vf_minus_vk_eps <= vf_d3 - vk_eps_d3(21 downto 10);
                end if;
                vo_coffi    <= '0' & alpha_rcpr;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vf_minus_vk_eps_d5  <= vf_minus_vk_eps;
                vo_coffi_d5         <= vo_coffi;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vo_mul_out  <= vf_minus_vk_eps_d5 * vo_coffi_d5;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vo_mul_out_d7   <= vo_mul_out;
            end if;
        end if;
    end process;
       
    -- 18 bits fractions of div_table_alpha
    -- alpha is normalized with 10 bits fractions
    -- therefore it is only necessary to trim 8 bits fractions
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vo_mul_out_d7(30 downto 20)/="00000000000" or vo_mul_out_d7(19 downto 10)="1111111111") then
                    vo_mul_out_over <= '1';
                else
                    vo_mul_out_over <= '0';
                end if;
                vo_mul_out_d8   <= vo_mul_out_d7;
            end if;
        end if;
    end process;
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (vo_mul_out_over='1') then
                    vo  <= "1111111111" & "00";
                else
                    vo  <= vo_mul_out_d8(19 downto 8) + vo_mul_out_d8(7);
                end if;
            end if;
        end if;
    end process;

    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                vo_d10  <= vo;
            end if;
        end if;
    end process;
            
    ---------------------------------------------------
    -- Alpha Remap
    ---------------------------------------------------
    -- map alpha value in range of 0~1024 to 0~1023
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (alpha(10)='1') then
                    alpha_10b   <= "1111111111";    -- representing 1.000
                elsif (alpha(9)='1') then           -- >=512
                    alpha_10b   <= alpha(9 downto 0) - '1';
                else
                    alpha_10b   <= alpha(9 downto 0);
                end if;
            end if;
        end if;
    end process;
                    
    ---------------------------------------------------
    -- Pipe Line Delay
    ---------------------------------------------------
    alpha_dly(2)    <= alpha_10b;
    hue_dly(1)      <= hf_d1;
    satur_dly(2)    <= sf_d2;
    value_dly(3)    <= vf_d3;
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                tau_dly(1)              <= iTAU;
                tau_dly(10 downto 2)    <= tau_dly(9 downto 1);
                alpha_dly(10 downto 3)  <= alpha_dly(9 downto 2);
                hue_dly(10 downto 2)    <= hue_dly(9 downto 1);
                satur_dly(10 downto 3)  <= satur_dly(9 downto 2);
                value_dly(10 downto 4)  <= value_dly(9 downto 3);
            end if;
        end if;
    end process;
    
    -- output latch
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oTAU    <= tau_dly(10);
                oAlpha  <= alpha_dly(10);
                if (iFG_BYPASS='1') then
                    oHo     <= hue_dly(10);
                    oSo     <= satur_dly(10);
                    oVo     <= value_dly(10);
                else
                    oHo     <= ho_d10;
                    oSo     <= so;
                    oVo     <= vo_d10;
                end if;
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- RAM Initialization
    ------------------------------------------------------------
--    process(iDIV_CLK)
--    begin
--        if (iDIV_CLK'event and iDIV_CLK='1') then
--            if (iDIV_WEN='1') then
--                div_table_aHS(conv_integer(iDIV_WADDR))     <= iDIV_WDATA;
--                div_table_alpha(conv_integer(iDIV_WADDR))   <= iDIV_WDATA;
--            end if;
--        end if;
--    end process;
    
    div_table_aHS: DualRam
    generic map(
        RAM_TYPE        => "block",
        DEPTH_LOG2      => 10,
        WIDTH           => 18
        )
    port map(
        iWR_CLK         => iDIV_CLK,
        iWR_EN          => iDIV_WEN,
        iWR_ADDR        => iDIV_WADDR,
        iWR_DATA        => iDIV_WDATA,
        
        iRD_CLK         => iCLK,
        iRD_EN          => iCLK_EN,
        iRD_ADDR        => alpha_HS_d2,
        oRD_DATA        => alpha_HS_rcpr
    );

    div_table_alpha: DualRam
    generic map(
        RAM_TYPE        => "block",
        DEPTH_LOG2      => 10,
        WIDTH           => 18
        )
    port map(
        iWR_CLK         => iDIV_CLK,
        iWR_EN          => iDIV_WEN,
        iWR_ADDR        => iDIV_WADDR,
        iWR_DATA        => iDIV_WDATA,
        
        iRD_CLK         => iCLK,
        iRD_EN          => iCLK_EN,
        iRD_ADDR        => alpha_vo,
        oRD_DATA        => alpha_rcpr
    );

end rtl;

