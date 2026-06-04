-----------------------------------------------------------------------------------------
-- Description
--      RGB to HSV Converter
--  --------------------------------------------
--      max=max(R,G,B) 
--      min=min(R,G,B) 
--
--      hue = 0                             if max=min
--            60 * (g-b)/(max-min) + 0      if max=r and g>=b
--            60 * (g-b)/(max-min) + 360    if max=r and g<b
--            60 * (b-r)/(max-min) + 120    if max=g
--            60 * (r-g)/(max-min) + 240    if max=b
--
--      S=(max-min)/max 
--
--      V= max(R,G,B) 
--
--  --------------------------------------------
--
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2017/04/02  Add greater_b2r to include all conditions of the judgments
-- 1.3  KZ          2017/04/06  Initialize the math tables to avoid random noise data after FPGA cold reboots
-- 1.4  WYK         2020/02/24  Add the port iVID_FVH and oVID_FVH
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

--library work;
--use work.divider_table_pkg.all;

entity rgb2hsv is
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    iBYPASS     : in    std_logic;          -- bypass RGB to HSV directly
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iR          : in    std_logic_vector(9 downto 0);
    iG          : in    std_logic_vector(9 downto 0);
    iB          : in    std_logic_vector(9 downto 0);
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;
    oH          : out   std_logic_vector(11 downto 0);   -- 0.00~359.75  (10 int + 2 frac)
    oS          : out   std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
    oV          : out   std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
    -- Divider RAM Initialization
    iDIV_CLK    : in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0)
);
end rgb2hsv;

architecture rtl of rgb2hsv is

    ------------------------------------------------------------
    -- Pipe Line Delay
    ------------------------------------------------------------
    type tFVH_DLY is array (9 downto 1) of std_logic_vector(2 downto 0);
    signal fvh_dly          : tFVH_DLY;    
    signal act_dly          : std_logic_vector(9 downto 1);
    type tRGB_DLY is array (9 downto 1) of std_logic_vector(29 downto 0);
    signal rgb_dly          : tRGB_DLY;
    
    ------------------------------------------------------------
    -- Compare RGB
    ------------------------------------------------------------    
    signal greater_r2g      : std_logic;
    signal greater_r2b      : std_logic;
    signal greater_g2b      : std_logic;
    signal greater_b2r      : std_logic;
    signal r_d1             : std_logic_vector(9 downto 0);
    signal g_d1             : std_logic_vector(9 downto 0);
    signal b_d1             : std_logic_vector(9 downto 0);
    signal max_r            : std_logic;
    signal max_g            : std_logic;
    signal max_b            : std_logic;
    signal min_r            : std_logic;
    signal min_g            : std_logic;
    signal min_b            : std_logic;
    
    signal max_rgb          : std_logic_vector(9 downto 0);
    signal min_rgb          : std_logic_vector(9 downto 0);
    signal r_d2             : std_logic_vector(9 downto 0);
    signal g_d2             : std_logic_vector(9 downto 0);
    signal b_d2             : std_logic_vector(9 downto 0);
    signal max_r_d2         : std_logic;
    signal max_g_d2         : std_logic;
    signal max_b_d2         : std_logic;
    signal greater_r2g_d2   : std_logic;
    signal greater_r2b_d2   : std_logic;
    signal greater_g2b_d2   : std_logic;
    signal greater_b2r_d2   : std_logic;

    signal max_minus_min    : std_logic_vector(9 downto 0);
    signal r_d3             : std_logic_vector(9 downto 0);
    signal g_d3             : std_logic_vector(9 downto 0);
    signal b_d3             : std_logic_vector(9 downto 0);
    signal max_r_d3         : std_logic;
    signal max_g_d3         : std_logic;
    signal max_b_d3         : std_logic;
    signal greater_r2g_d3   : std_logic;
    signal greater_r2b_d3   : std_logic;
    signal greater_g2b_d3   : std_logic;
    signal greater_b2r_d3   : std_logic;
    
    ------------------------------------------------------------
    -- Hue Calculation
    ------------------------------------------------------------      
--    constant div_table_hue  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
--    signal div_table_hue  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal hue_denominator  : std_logic_vector(17 downto 0);
    signal hue_numerator    : std_logic_vector(9 downto 0);
    signal hue_neg          : std_logic;
    signal max_r_d4         : std_logic;
    signal max_g_d4         : std_logic;
    signal max_b_d4         : std_logic;
    
    signal hue_di_result    : std_logic_vector(27 downto 0);
    signal hue_neg_d5       : std_logic;
    signal max_r_d5         : std_logic;
    signal max_g_d5         : std_logic;
    signal max_b_d5         : std_logic;
    
    signal hue_di_over      : std_logic;
    signal hue_di_trim      : std_logic_vector(11 downto 0);
    signal hue_neg_d6       : std_logic;
    signal max_r_d6         : std_logic;
    signal max_g_d6         : std_logic;
    signal max_b_d6         : std_logic;
    
    signal hue_di_by60      : std_logic_vector(17 downto 0);
    signal hue_neg_d7       : std_logic;
    signal max_r_d7         : std_logic;
    signal max_g_d7         : std_logic;
    signal max_b_d7         : std_logic;
    
    signal hue_round        : std_logic_vector(9 downto 0);
    signal hue_neg_d8       : std_logic;
    signal max_r_d8         : std_logic;
    signal max_g_d8         : std_logic;
    signal max_b_d8         : std_logic;
    signal hue_out          : std_logic_vector(10 downto 0);
    
    ------------------------------------------------------------
    -- Saturation Calculation
    ------------------------------------------------------------    
--    constant div_table_sat  : tDIVIDER_TABLE:=cDIVIDER_TABLE;
--    signal div_table_sat    : tDIVIDER_TABLE:=cDIVIDER_TABLE;
    signal sat_denominator  : std_logic_vector(17 downto 0);
    signal sat_di_result    : std_logic_vector(27 downto 0);
    signal sat_di_trim      : std_logic_vector(11 downto 0);
    signal sat_di_over      : std_logic;
    signal sat_di_clip      : std_logic_vector(11 downto 0);
    signal sat_di_trim_d6   : std_logic_vector(11 downto 0);
    signal sat_di_trim_d7   : std_logic_vector(11 downto 0);
    signal sat_di_trim_d8   : std_logic_vector(11 downto 0);
    signal sat_out          : std_logic_vector(11 downto 0);
    
    ------------------------------------------------------------
    -- Value Calculation
    ------------------------------------------------------------    
    signal val_out          : std_logic_vector(11 downto 0);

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
    ------------------------------------------------------------
    -- Pipe Line Delay
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                fvh_dly(9 downto 1) <= fvh_dly(8 downto 1) & iVID_FVH;
                act_dly(9 downto 1) <= act_dly(8 downto 1) & iACT;
                rgb_dly(1)          <= (iR & iG & iB);
                rgb_dly(9 downto 2) <= rgb_dly(8 downto 1);
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Compare RGB
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (iR>=iG) then
                    greater_r2g <= '1';
                else
                    greater_r2g <= '0';
                end if;
                if (iR>=iB) then
                    greater_r2b <= '1';
                else
                    greater_r2b <= '0';
                end if;
                if (iG>=iB) then
                    greater_g2b <= '1';
                else
                    greater_g2b <= '0';
                end if;
                if (iB>=iR) then
                    greater_b2r <= '1';
                else
                    greater_b2r <= '0';
                end if;
            end if;
        end if;
    end process;
    max_r   <= (greater_r2g and greater_r2b)             or (greater_r2g and greater_g2b and greater_b2r);
    max_g   <= ((not greater_r2g) and greater_g2b)       or (greater_r2g and greater_g2b and greater_b2r);
    max_b   <= ((not greater_r2b) and (not greater_g2b)) or (greater_r2g and greater_g2b and greater_b2r);
    min_r   <= (not greater_r2g) and (not greater_r2b);
    min_g   <= greater_r2g and (not greater_g2b);
    min_b   <= greater_r2b and greater_g2b;
    r_d1    <= rgb_dly(1)(29 downto 20);
    g_d1    <= rgb_dly(1)(19 downto 10);
    b_d1    <= rgb_dly(1)(9 downto 0);
                
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (max_r='1') then
                    max_rgb <= r_d1;
                elsif (max_g='1') then
                    max_rgb <= g_d1;
                else
                    max_rgb <= b_d1;
                end if;
                if (min_r='1') then
                    min_rgb <= r_d1;
                elsif (min_g='1') then
                    min_rgb <= g_d1;
                else
                    min_rgb <= b_d1;
                end if;
                max_r_d2        <= max_r;
                max_g_d2        <= max_g;
                max_b_d2        <= max_b;
                greater_r2g_d2  <= greater_r2g;
                greater_r2b_d2  <= greater_r2b;
                greater_g2b_d2  <= greater_g2b;
                greater_b2r_d2  <= greater_b2r;
            end if;
        end if;
    end process;
    r_d2    <= rgb_dly(2)(29 downto 20);
    g_d2    <= rgb_dly(2)(19 downto 10);
    b_d2    <= rgb_dly(2)(9 downto 0);
    
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                max_minus_min   <= max_rgb - min_rgb;
                max_r_d3        <= max_r_d2;
                max_g_d3        <= max_g_d2;
                max_b_d3        <= max_b_d2;
                greater_r2g_d3  <= greater_r2g_d2;
                greater_r2b_d3  <= greater_r2b_d2;
                greater_g2b_d3  <= greater_g2b_d2;
                greater_b2r_d3  <= greater_b2r_d2;
            end if;
        end if;
    end process;
    r_d3    <= rgb_dly(3)(29 downto 20);
    g_d3    <= rgb_dly(3)(19 downto 10);
    b_d3    <= rgb_dly(3)(9 downto 0);
    
    ------------------------------------------------------------
    -- Hue Calculation
    ------------------------------------------------------------
    --  hue = 0                             if max=min
    --        60 * (g-b)/(max-min) + 0      if max=r and g>=b
    --        60 * (g-b)/(max-min) + 360    if max=r and g<b
    --        60 * (b-r)/(max-min) + 120    if max=g
    --        60 * (r-g)/(max-min) + 240    if max=b
    
    -- Step 1: get the numerator and denominator
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
--                hue_denominator  <= div_table_hue(conv_integer(max_minus_min));   -- 18 bit
                if (max_r_d3='1') then
                    if (greater_g2b_d3='1') then
                        hue_numerator   <= g_d3 - b_d3;
                        hue_neg         <= '0'; -- positive data
                    else
                        hue_numerator   <= b_d3 - g_d3;
                        hue_neg         <= '1'; -- negative data
                    end if;
                elsif (max_g_d3='1') then
                    if (greater_b2r_d3='1') then
                        hue_numerator   <= b_d3 - r_d3;
                        hue_neg         <= '0'; -- positive data
                    else
                        hue_numerator   <= r_d3 - b_d3;
                        hue_neg         <= '1'; -- negative data
                    end if;
                else
                    if (greater_r2g_d3='1') then
                        hue_numerator   <= r_d3 - g_d3;
                        hue_neg         <= '0'; -- positive data
                    else
                        hue_numerator   <= g_d3 - r_d3;
                        hue_neg         <= '1'; -- negative data
                    end if;
                end if;
                max_r_d4    <= max_r_d3;
                max_g_d4    <= max_g_d3;
                max_b_d4    <= max_b_d3;
            end if;
        end if;
    end process;
    
    -- Step 2: get the result by (numerator x denominator)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then                
                hue_di_result<=hue_numerator * hue_denominator;   -- 10b x 18b
                hue_neg_d5  <= hue_neg;
                max_r_d5    <= max_r_d4;
                max_g_d5    <= max_g_d4;
                max_b_d5    <= max_b_d4;
            end if;
        end if;
    end process;
    
    -- Step 3: trim the result: keep 2.10s for the result (2 int + 10 frac)
    --      the absolute value of the result should be smaller than 4 (x1024)
    hue_di_over  <= '1' when hue_di_result(27 downto 20)/="00000000" else '0';
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (hue_di_over='1') then
                    hue_di_trim <= (others=>'1');   -- max value
                else
                    hue_di_trim <= hue_di_result(19 downto 8);  --(2 int + 10 frac)
                end if;
                hue_neg_d6  <= hue_neg_d5;
                max_r_d6    <= max_r_d5;
                max_g_d6    <= max_g_d5;
                max_b_d6    <= max_b_d5;
            end if;
        end if;
    end process;
    
    -- Step 4: mulitplex by 60
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hue_di_by60 <= hue_di_trim * conv_std_logic_vector(60,6);
                hue_neg_d7  <= hue_neg_d6;
                max_r_d7    <= max_r_d6;
                max_g_d7    <= max_g_d6;
                max_b_d7    <= max_b_d6;
            end if;
        end if;
    end process;
    
    -- Step 5: round the result and narrow to +/-240 (10 int + 2 frac)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                hue_round   <= hue_di_by60(17 downto 8) + hue_di_by60(7);
                hue_neg_d8  <= hue_neg_d7;
                max_r_d8    <= max_r_d7;
                max_g_d8    <= max_g_d7;
                max_b_d8    <= max_b_d7;
            end if;
        end if;
    end process;
    
    -- Step 6: final adjustment
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (max_r_d8='1' and max_g_d8='1' and max_b_d8='1') then    -- max=min
                    hue_out <= (others=>'0');
                elsif (max_r_d8='1') then
                    if (hue_neg_d8='0') then
                        hue_out <= ('0' & hue_round);
                    else
                        hue_out <= conv_std_logic_vector(360*4,11) - ('0' & hue_round);
                    end if;
                elsif (max_g_d8='1') then
                    if (hue_neg_d8='0') then
                        hue_out <= conv_std_logic_vector(120*4,11) + ('0' & hue_round);
                    else
                        hue_out <= conv_std_logic_vector(120*4,11) - ('0' & hue_round);
                    end if;
                else
                    if (hue_neg_d8='0') then
                        hue_out <= conv_std_logic_vector(240*4,11) + ('0' & hue_round);
                    else
                        hue_out <= conv_std_logic_vector(240*4,11) - ('0' & hue_round);
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Saturation Calculation
    ------------------------------------------------------------    
    -- S=(max-min)/max
    -- (timing: d3)
--    process(iCLK)
--    begin
--        if (iCLK'event and iCLK='1') then
--            if (iCLK_EN='1') then
--                sat_denominator  <= div_table_sat(conv_integer(max_rgb));
--            end if;
--        end if;
--    end process;
    -- (timing: d4)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then                
                sat_di_result   <= max_minus_min * sat_denominator;   -- 10b x 18b
            end if;
        end if;
    end process;
    -- (timing: d5)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (sat_di_result(27 downto 18)/="0000000000" or sat_di_result(17 downto 8)="1111111111") then   -- max value is 1023.00, not 1023.75
                    sat_di_over  <= '1';
                else
                    sat_di_over  <= '0';
                end if;
                sat_di_trim <= sat_di_result(17 downto 6) + sat_di_result(5);
            end if;
        end if;
    end process;        
    -- (timing: d6)
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (sat_di_over='1') then
                    sat_di_clip <= "1111111111" & "00";
                else
                    sat_di_clip <= sat_di_trim;
                end if;
            end if;
        end if;
    end process;
    -- output delay
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                sat_di_trim_d7  <= sat_di_clip;
                sat_di_trim_d8  <= sat_di_trim_d7;
                sat_out         <= sat_di_trim_d8;
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Value Calculation
    ------------------------------------------------------------    
    -- V= max(R,G,B) 
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                if (max_r_d8='1') then
                    val_out <= rgb_dly(8)(29 downto 20) & "00";
                elsif (max_g_d8='1') then
                    val_out <= rgb_dly(8)(19 downto 10) & "00";
                else
                    val_out <= rgb_dly(8)(9 downto 0) & "00";
                end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------
    -- Latch Out
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (iCLK_EN='1') then
                oVID_FVH<= fvh_dly(9); 
                oACT    <= act_dly(9);
                if (iBYPASS='0' and act_dly(9)='1') then
                    oH  <= ('0' & hue_out);
                    oS  <= sat_out;
                    oV  <= val_out;
                else
                    oH  <= rgb_dly(9)(29 downto 20) & "00";
                    oS  <= rgb_dly(9)(19 downto 10) & "00";
                    oV  <= rgb_dly(9)(9 downto 0)   & "00";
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
--                div_table_hue(conv_integer(iDIV_WADDR)) <= iDIV_WDATA;
--                div_table_sat(conv_integer(iDIV_WADDR)) <= iDIV_WDATA;
--            end if;
--        end if;
--    end process;
    
    div_table_hue: DualRam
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
        iRD_ADDR        => max_minus_min,
        oRD_DATA        => hue_denominator
    );

    div_table_sat: DualRam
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
        iRD_ADDR        => max_rgb,
        oRD_DATA        => sat_denominator
    );
end rtl;

