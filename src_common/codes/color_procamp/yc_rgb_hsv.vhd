-----------------------------------------------------------------------------------------
-- Description
--      Including the following processing modules
--      1. YCbCr 422 -> 444 interpolation (just double if iBYPASS='1')
--      2. YCbCr-> GBR
--      3. RGB ProcAmp
--      4. RGB -> HSV
--      5. HSV ProcAmp
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/10/24  Add modules for RGB and HSV procamp
-- 1.3  KZ          2016/12/29  Add one-clock latch for outputs to reduce the fanouts of clk_en
--                  2017/01/05  Separate iBYPASS for each function block
-- 1.4  KZ          2017/04/06  Add ports for initializing math tables
-- 1.5  WYK         2020/02/24  Use the ycbcr2gbr_proc in RB8 instead of ycbcr2gbr_proc in RB6
-- 1.6  WYK         2020/02/24  Add the port iVID_FVH and oVID_FVH
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.proc_rgb_pkg.all;
use work.proc_hsv_pkg.all;
use work.MatrixMultPkg.all;
use work.lut_convert_pkg.all;

entity yc_rgb_hsv is
generic(
    gLUT_TABLE  : tLUT_TABLE;
    gRGB_PROC_EN: std_logic:='1';
    gHSV_PROC_EN: std_logic:='1'
    );
port(
    iCLK        : in    std_logic;
    iHD0SD1     : in    std_logic;
    -- Inputs
    iCE_YC      : in    std_logic;                      -- clock enable for YC bus
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iY          : in    std_logic_vector(9 downto 0);
    iC          : in    std_logic_vector(9 downto 0);
    -- Outputs
    oCE_HSV     : out   std_logic;                      -- clock enable for HSV bus
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;                      -- active video flag
    oH          : out   std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    oS          : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    oV          : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    -- Controls
    iBYPASS     : in    std_logic;                      -- bypass all the processings
    iBYPASSi    : in    std_logic_vector(3 downto 0);   -- bypass each module seperately
    iGAMMA_EN   : in    std_logic;                      -- Gamma Correction Enable
    iRGB_CTRL   : in    tPROC_RGB_CTRL;                 -- Control Registers for RGB space
    iHSV_CTRL   : in    tPROC_HSV_CTRL;                 -- Control Registers for HSV space
    -- Divider RAM Initialization
    iDIV_CLK    : in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0)
);
end yc_rgb_hsv;

architecture rtl of yc_rgb_hsv is

--    component ycbcr2gbr_proc
--    port (
--        iCLK        : in    std_logic;
--        iCLK_EN     : in    std_logic;                      -- 27M/74M/148M
--        iHD0SD1     : in    std_logic;
--        iBYPASS     : in    std_logic;                      -- '1' to bypass all the processing
--        iLUT_CONV   : in    std_logic;                      -- Gamma Correction Enable
--        iVID_YC     : in    std_logic_vector(19 downto 0);  -- Y/C,low 10b for SD
--        oCLK_EN     : out   std_logic;                      -- output clock enable, 13M for SD
--        oVID_ACT    : out   std_logic;                      -- flag for active video area
--        oVID_GBR    : out   std_logic_vector(29 downto 0)   -- GBR output, when oVID_ACT is low pass YUV (444) data
--    );
--    end component;
    
    component rgb_adj
    port(
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;
        -- Inputs
        iVID_FVH    : in    std_logic_vector(2 downto 0);
        iACT        : in    std_logic;
        iR_IN       : in    std_logic_vector(9 downto 0);
        iG_IN       : in    std_logic_vector(9 downto 0);
        iB_IN       : in    std_logic_vector(9 downto 0);
        -- Controls
        iBYPASS     : in    std_logic;
        iRGB_CTRL   : in    tPROC_RGB_CTRL;
        -- Outputs
        oVID_FVH    : out   std_logic_vector(2 downto 0);
        oACT        : out   std_logic;
        oR_OUT      : out   std_logic_vector(9 downto 0);
        oG_OUT      : out   std_logic_vector(9 downto 0);
        oB_OUT      : out   std_logic_vector(9 downto 0)
    );
    end component;

    component rgb2hsv
    port(
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;
        iBYPASS     : in    std_logic;                      -- '1' to bypass all the processing
        iVID_FVH    : in    std_logic_vector(2 downto 0);
        iACT        : in    std_logic;
        iR          : in    std_logic_vector(9 downto 0);
        iG          : in    std_logic_vector(9 downto 0);
        iB          : in    std_logic_vector(9 downto 0);
        oVID_FVH    : out   std_logic_vector(2 downto 0);
        oACT        : out   std_logic;
        oH          : out   std_logic_vector(11 downto 0);   -- 0.00~359.75  (10 int + 2 frac)
        oS          : out   std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
        oV          : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
        -- Divider RAM Initialization
        iDIV_CLK    : in    std_logic;
        iDIV_WEN    : in    std_logic;
        iDIV_WADDR  : in    std_logic_vector(9 downto 0);
        iDIV_WDATA  : in    std_logic_vector(17 downto 0)
    );
    end component;
    
    component hsv_adj
    port(
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;
        -- Inputs
        iVID_FVH    : in    std_logic_vector(2 downto 0);
        iACT        : in    std_logic;
        iHf         : in    std_logic_vector(11 downto 0);   -- 0.00~359.75  (10 int + 2 frac)
        iSf         : in    std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
        iVf         : in    std_logic_vector(11 downto 0);   -- 0.00~1023.00 (10 int + 2 frac)
        -- Controls
        iBYPASS     : in    std_logic;
        iHSV_CTRL   : in    tPROC_HSV_CTRL;
        -- Outputs
        oVID_FVH    : out   std_logic_vector(2 downto 0);
        oACT        : out   std_logic;
        oHf         : out   std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
        oSf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
        oVf         : out   std_logic_vector(11 downto 0)   -- 0.00~1023.00 (10 int + 2 frac)
    );
    end component;

    signal yuv2rgb_byps : std_logic;
    signal rgb2hsv_byps : std_logic;
    signal rgb_adj_byps : std_logic;
    signal hsv_adj_byps : std_logic;
    
    signal coeff_in     : D3x3x18array;
    constant lut_ram    : tLUT_TABLE := gLUT_TABLE;
    signal lut_waddr    : std_logic_vector(9 downto 0);
    signal lut_wdata    : std_logic_vector(9 downto 0);
    signal lut_waddr_reg: std_logic_vector(11 downto 0);
    signal lut_wdata_reg: std_logic_vector(11 downto 0);

    signal vid_yc       : std_logic_vector(19 downto 0);
    signal clk_en_gbr   : std_logic;
    signal vid_fvh_gbr  : std_logic_vector(2 downto 0);
    signal vid_act_gbr  : std_logic;
    signal vid_data_gbr : std_logic_vector(35 downto 0);
    signal vid_data_r   : std_logic_vector(9 downto 0);
    signal vid_data_g   : std_logic_vector(9 downto 0);
    signal vid_data_b   : std_logic_vector(9 downto 0);
    
    signal rgb_adj_fvh  : std_logic_vector(2 downto 0);
    signal rgb_adj_act  : std_logic;
    signal rgb_adj_r    : std_logic_vector(9 downto 0);
    signal rgb_adj_g    : std_logic_vector(9 downto 0);
    signal rgb_adj_b    : std_logic_vector(9 downto 0);
    
    signal vid_fvh_hsv  : std_logic_vector(2 downto 0);
    signal vid_act_hsv  : std_logic;
    signal vid_data_h   : std_logic_vector(11 downto 0);
    signal vid_data_s   : std_logic_vector(11 downto 0);
    signal vid_data_v   : std_logic_vector(11 downto 0);

    signal hsv_adj_act_i: std_logic;
    signal hsv_adj_h_i  : std_logic_vector(11 downto 0);
    signal hsv_adj_s_i  : std_logic_vector(11 downto 0);
    signal hsv_adj_v_i  : std_logic_vector(11 downto 0);    
    
    signal hsv_adj_fvh  : std_logic_vector(2 downto 0);
    signal hsv_adj_act  : std_logic;
    signal hsv_adj_h    : std_logic_vector(11 downto 0);
    signal hsv_adj_s    : std_logic_vector(11 downto 0);
    signal hsv_adj_v    : std_logic_vector(11 downto 0);
    
begin
    
    yuv2rgb_byps    <= iBYPASS or iBYPASSi(0);
    rgb2hsv_byps    <= iBYPASS or iBYPASSi(1);
    rgb_adj_byps    <= iBYPASS or iBYPASSi(2);
    hsv_adj_byps    <= iBYPASS or iBYPASSi(3);
    
    ------------------------------------------------------------
    -- YC to RGB Convertion
    ------------------------------------------------------------
    -- YCbCr To GBR Coefficients
    coeff_in(0)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
    coeff_in(0)(1)  <= "111111010100111100" when iHD0SD1='1' else "111111101000100100";
    coeff_in(0)(2)  <= "111110100110101001" when iHD0SD1='1' else "111111000101011011";
    coeff_in(1)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
    coeff_in(1)(1)  <= "000011011101110000" when iHD0SD1='1' else "000011101000001110";
    coeff_in(1)(2)  <= "000000000000000000" when iHD0SD1='1' else "000000000000000000";
    coeff_in(2)(0)  <= "000010000000000000" when iHD0SD1='1' else "000010000000000000";
    coeff_in(2)(1)  <= "000000000000000000" when iHD0SD1='1' else "000000000000000000";
    coeff_in(2)(2)  <= "000010101111011100" when iHD0SD1='1' else "000011000101000101";   
    
    process(iCLK)
    begin
        if(iCLK'event and iCLK='1')then
            if(lut_waddr = conv_std_logic_vector(1023,10))then
                lut_waddr <= (others=>'0');
            else
                lut_waddr <= lut_waddr + '1';
            end if;
        end if;
    end process;

    lut_wdata    <= lut_ram(conv_integer(lut_waddr));
    
    process(iCLK)
    begin
        if(iCLK'event and iCLK='1')then
            lut_waddr_reg <= lut_waddr & "00";
            lut_wdata_reg <= lut_wdata & "00";
        end if;
    end process;            
            
    -- ycbcr2gbr_proc
    vid_yc  <= iY & iC;
    ycbcr2gbr_proc_isnt: entity work.ycbcr2gbr_proc
    generic map(
        gCAL_BITS   => 10
        )
    port map(
        iVID_CLK    => iCLK,
        iVID_CE     => iCE_YC,
        iVID_FVH    => iVID_FVH,
        iVID_YC     => vid_yc,
        oVID_CE     => clk_en_gbr,
        oACT_OUT    => vid_act_gbr,
        oVID_FVH    => vid_fvh_gbr,
        oVID_GBR    => vid_data_gbr,
        -- Control
        iBYPASS     => yuv2rgb_byps,
        iLUT_EN     => iGAMMA_EN,
        iCLIP_DOWN  => '1',       --2025/07/18  CW add
        iCLIP_UP    => '1',         --2025/07/18  CW add
        
--        iHDR2SDR_EN => '0',
--        iPQ2HLG_EN  => '0',
        -- YC2RGB Coff
        iCOEFF      => coeff_in,
        -- LUT Coff
        iLUT_CLK    => iCLK,
        iLUT_WEN    => '1',
        iLUT_WADDR  => lut_waddr_reg,
        iLUT_WDATA  => lut_wdata_reg
    );    
    vid_data_r  <= vid_data_gbr(11 downto 2);
    vid_data_g  <= vid_data_gbr(35 downto 26);
    vid_data_b  <= vid_data_gbr(23 downto 14);    
    
--    vid_yc  <= iY & iC;
--    yc2rgb_inst:ycbcr2gbr_proc
--    port map(
--        iCLK        => iCLK,
--        iCLK_EN     => iCE_YC,              -- 27M/74M/148M
--        iHD0SD1     => iHD0SD1,
--        iBYPASS     => yuv2rgb_byps,  --iBYPASS,             -- '1' to bypass all the processing
--        iLUT_CONV   => iGAMMA_EN,           -- Gamma Correction Enable
--        iVID_YC     => vid_yc,              -- Y/C,low 10b for SD
--        oCLK_EN     => clk_en_gbr,          -- output clock enable, 13M for SD
--        oVID_ACT    => vid_act_gbr,         -- output active video flag, RGB only work when it is high
--        oVID_GBR    => vid_data_gbr         -- RGB output, when oVID_ACT is low pass YUV (444) data
--    );
--    vid_data_r  <= vid_data_gbr(9 downto 0);
--    vid_data_g  <= vid_data_gbr(29 downto 20);
--    vid_data_b  <= vid_data_gbr(19 downto 10);
    
    ------------------------------------------------------------
    -- RGB ProcAmp
    ------------------------------------------------------------
    rgb_procamp_gen: if gRGB_PROC_EN='1' generate
        rgb_procamp:rgb_adj
        port map(
            iCLK        => iCLK,
            iCLK_EN     => clk_en_gbr,
            -- Inputs
            iVID_FVH    => vid_fvh_gbr,
            iACT        => vid_act_gbr,
            iR_IN       => vid_data_r,
            iG_IN       => vid_data_g,
            iB_IN       => vid_data_b,
            -- Controls
            iBYPASS     => rgb_adj_byps, --iBYPASS,
            iRGB_CTRL   => iRGB_CTRL,
            -- Outputs
            oVID_FVH    => rgb_adj_fvh,
            oACT        => rgb_adj_act,
            oR_OUT      => rgb_adj_r,
            oG_OUT      => rgb_adj_g,
            oB_OUT      => rgb_adj_b
        );
    end generate rgb_procamp_gen;
    
    rgb_procamp_bypass: if gRGB_PROC_EN='0' generate
        rgb_adj_fvh <= vid_fvh_gbr;
        rgb_adj_act <= vid_act_gbr;
        rgb_adj_r   <= vid_data_r;
        rgb_adj_g   <= vid_data_g;
        rgb_adj_b   <= vid_data_b;
    end generate rgb_procamp_bypass;
    
    ------------------------------------------------------------
    -- RGB to HSV Convertion
    ------------------------------------------------------------
    rgb2hsv_inst: rgb2hsv
    port map(
        iCLK        => iCLK,
        iCLK_EN     => clk_en_gbr,
        iBYPASS     => rgb2hsv_byps,  --iBYPASS, 
        iVID_FVH    => rgb_adj_fvh,
        iACT        => rgb_adj_act,
        iR          => rgb_adj_r,
        iG          => rgb_adj_g,
        iB          => rgb_adj_b,
        oVID_FVH    => vid_fvh_hsv,
        oACT        => vid_act_hsv,
        oH          => vid_data_h,   -- 0~359
        oS          => vid_data_s,   -- 0~1023
        oV          => vid_data_v,   -- 0~1023
        -- Divider RAM Initialization
        iDIV_CLK    => iDIV_CLK,
        iDIV_WEN    => iDIV_WEN,
        iDIV_WADDR  => iDIV_WADDR,
        iDIV_WDATA  => iDIV_WDATA
    );

    ------------------------------------------------------------
    -- HSV ProcAmp
    ------------------------------------------------------------
    hsv_procamp_gen: if gHSV_PROC_EN='1' generate
        hsv_procamp:hsv_adj
        port map(
            iCLK        => iCLK,
            iCLK_EN     => clk_en_gbr,
            -- Inputs
            iVID_FVH    => vid_fvh_hsv,
            iACT        => vid_act_hsv,
            iHf         => vid_data_h,      -- 0.00~359.75  (10 int + 2 frac)
            iSf         => vid_data_s,      -- 0.00~1023.00 (10 int + 2 frac)
            iVf         => vid_data_v,      -- 0.00~1023.00 (10 int + 2 frac)
            -- Controls
            iBYPASS     => hsv_adj_byps, --iBYPASS,
            iHSV_CTRL   => iHSV_CTRL,
            -- Outputs
            oVID_FVH    => hsv_adj_fvh,
            oACT        => hsv_adj_act,
            oHf         => hsv_adj_h,       -- 0.00~359.75  (10 int + 2 frac)
            oSf         => hsv_adj_s,       -- 0.00~1023.00 (10 int + 2 frac)
            oVf         => hsv_adj_v        -- 0.00~1023.00 (10 int + 2 frac)
        );
    end generate hsv_procamp_gen;
    
    hsv_procamp_bypass: if gHSV_PROC_EN='0' generate 
        hsv_adj_fvh <= vid_fvh_hsv;
        hsv_adj_act <= vid_act_hsv;
        hsv_adj_h   <= vid_data_h;
        hsv_adj_s   <= vid_data_s;
        hsv_adj_v   <= vid_data_v;
    end generate hsv_procamp_bypass;
    
    ------------------------------------------------------------
    -- Outputs
    ------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            oCE_HSV <= clk_en_gbr;
            oVID_FVH<= hsv_adj_fvh;
            oACT    <= hsv_adj_act;
            oH      <= hsv_adj_h;
            oS      <= hsv_adj_s;
            oV      <= hsv_adj_v;
        end if;
    end process;
    
end rtl;

