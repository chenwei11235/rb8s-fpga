-----------------------------------------------------------------------------------------
-- Description
--      Including the following processing modules
--      1. HSV -> RGB
--      2. RGB Mixer
--      3. GBR -> YCbCr
--      4. YCbCr 444 -> 422     
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/17  Initial Draft
-- 1.2  KZ          2016/12/29  Add one-clock latch for inputs of gbr2ycbcr_proc to reduce the fanouts of iCE_HSV
-- 1.3  KZ          2017/01/19  Separate iBYPASS for each function block
-- 1.4  KZ          2017/04/06  Add ports for initializing math tables
-- 1.5  WYK         2020/03/13  Add the module Alpha Delay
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

entity hsv_rgb_yc is
generic(
    gLUT_TABLE  : tLUT_TABLE;
    gRGBA_MIXER : std_logic:='1'
    );
port(
    iCLK        : in    std_logic;
    iHD0SD1     : in    std_logic;
    -- Inputs
    iCE_HSV     : in    std_logic;                      -- clock enable for HSV bus
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;
    iHf         : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    iSf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iVf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iAf         : in    std_logic_vector(9 downto 0);   -- alpha input
    -- Outputs
    oCE_YC      : out   std_logic;                      -- clock enable for YC bus
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oY          : out   std_logic_vector(9 downto 0);
    oC          : out   std_logic_vector(9 downto 0);
    oALPHA      : out   std_logic_vector(9 downto 0);
    -- Controls
    iBYPASS     : in    std_logic;                      -- bypass all the processing
    iBYPASSi    : in    std_logic_vector(1 downto 0);   -- bypass each module seperately
    iGAMMA_EN   : in    std_logic;                      -- Gamma Correction Enable
    iRGB_CTRL   : in    tPROC_RGB_CTRL;                 -- Control Registers for RGB space
    iHSV_CTRL   : in    tPROC_HSV_CTRL;                 -- Control Registers for HSV space
    -- Hue RAM Initialization
    iHUE_CLK    : in    std_logic;
    iHUE_WEN    : in    std_logic;
    iHUE_WADDR  : in    std_logic_vector(10 downto 0);
    iHUE_WDATA  : in    std_logic_vector(12 downto 0)
);
end hsv_rgb_yc;

architecture rtl of hsv_rgb_yc is

--    component hsv2rgb
--    port(
--        iCLK        : in    std_logic;
--        iCLK_EN     : in    std_logic;
--        iBYPASS     : in    std_logic;
--        iVID_FVH    : in    std_logic_vector(2 downto 0);
--        iACT        : in    std_logic;
--        iH_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
--        iS_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
--        iV_IN       : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
--        iA_IN       : in    std_logic_vector(9 downto 0);   -- alpha input 
--        oVID_FVH    : out   std_logic_vector(2 downto 0);
--        oACT        : out   std_logic;
--        oR_OUT      : out   std_logic_vector(9 downto 0);
--        oG_OUT      : out   std_logic_vector(9 downto 0);
--        oB_OUT      : out   std_logic_vector(9 downto 0);
--        oA_OUT      : out   std_logic_vector(9 downto 0);
--        -- Hue RAM Initialization
--        iHUE_CLK    : in    std_logic;
--        iHUE_WEN    : in    std_logic;
--        iHUE_WADDR  : in    std_logic_vector(10 downto 0);
--        iHUE_WDATA  : in    std_logic_vector(12 downto 0)
--    );
--    end component;
    
--    component rgba_mixer
--    port(
--        iCLK        : in    std_logic;
--        iCLK_EN     : in    std_logic;
--        -- Inputs
--        iVID_FVH    : in    std_logic_vector(2 downto 0);
--        iACT        : in    std_logic;
--        iRGBA       : in    std_logic_vector(39 downto 0);
--        -- Outputs
--        oVID_FVH    : out   std_logic_vector(2 downto 0);
--        oACT        : out   std_logic;
--        oRGBA       : out   std_logic_vector(39 downto 0);
--        -- Mixer
--        iMIX_EN     : in    std_logic;
--        iMIX_BG_RGB : in    std_logic_vector(29 downto 0)
--    );
--    end component;

--    component gbr2ycbcr_proc
--    port (
--        iCLK        : in    std_logic;
--        iCLK_EN     : in    std_logic;                      -- 13M for SD
--        iHD0SD1     : in    std_logic;
--        iBYPASS     : in    std_logic;
--        iLUT_CONV   : in    std_logic;                      -- Gamma Correction Enable
--        iVID_ACT    : in    std_logic;                      -- flag for active video area
--        iVID_GBR    : in    std_logic_vector(29 downto 0);  -- GBR data
--        iVID_ALPHA  : in    std_logic_vector(9 downto 0);   -- Alpha data
--        oCLK_EN     : out   std_logic;                      -- 27M/74M/148M
--        oVID_YC     : out   std_logic_vector(19 downto 0);  -- YC Output, high/low 10b for SD
--        oVID_ALPHA  : out   std_logic_vector(9 downto 0)
--    );
--    end component;
    
    signal rgb2yuv_byps     : std_logic;
    signal hsv2rgb_byps     : std_logic;

    signal coeff_in     : D3x3x18array;
    constant lut_ram    : tLUT_TABLE := gLUT_TABLE;
    signal lut_waddr    : std_logic_vector(9 downto 0);
    signal lut_wdata    : std_logic_vector(9 downto 0);
    signal lut_waddr_reg: std_logic_vector(11 downto 0);
    signal lut_wdata_reg: std_logic_vector(11 downto 0);

    signal hsv2rgb_fvh      : std_logic_vector(2 downto 0);
    signal hsv2rgb_act      : std_logic;
    signal hsv2rgb_r        : std_logic_vector(9 downto 0);
    signal hsv2rgb_g        : std_logic_vector(9 downto 0);
    signal hsv2rgb_b        : std_logic_vector(9 downto 0);
    signal hsv2rgb_a        : std_logic_vector(9 downto 0);
    
    signal mixer_en         : std_logic;
    signal mixer_in_fvh     : std_logic_vector(2 downto 0);
    signal mixer_in_act     : std_logic;
    signal mixer_in_data    : std_logic_vector(39 downto 0);
    signal mixer_out_act_i  : std_logic;
    signal mixer_out_data_i : std_logic_vector(39 downto 0);
    signal mixer_out_fvh    : std_logic_vector(2 downto 0);
    signal mixer_out_act    : std_logic;
    signal mixer_out_data   : std_logic_vector(39 downto 0);
    
    signal rgb2yc_ce        : std_logic;
    signal rgb2yc_fvh       : std_logic_vector(2 downto 0);
    signal rgb2yc_act       : std_logic;
    signal rgb2yc_gbr       : std_logic_vector(35 downto 0);
    signal rgb2yc_g         : std_logic_vector(9 downto 0);
    signal rgb2yc_b         : std_logic_vector(9 downto 0);
    signal rgb2yc_r         : std_logic_vector(9 downto 0);
    signal rgb2yc_a         : std_logic_vector(9 downto 0);
    
    signal clk_en_yc        : std_logic;
    signal vid_data_fvh     : std_logic_vector(2 downto 0);
    signal vid_data_yc      : std_logic_vector(19 downto 0);
    signal vid_data_alpha   : std_logic_vector(9 downto 0);

begin

    rgb2yuv_byps    <= iBYPASS or iBYPASSi(0);
    hsv2rgb_byps    <= iBYPASS or iBYPASSi(1);
    
    ------------------------------------------------------------
    -- HSV to RGB Convertion
    ------------------------------------------------------------
    hsv2rgb_inst: entity work.hsv2rgb
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCE_HSV,
        iBYPASS     => hsv2rgb_byps,    --iBYPASS,
        iVID_FVH    => iVID_FVH,
        iACT        => iACT,
        iH_IN       => iHf,             -- 0.00~359.75  (10 int + 2 frac)
        iS_IN       => iSf,             -- 0.00~1023.00 (10 int + 2 frac)
        iV_IN       => iVf,             -- 0.00~1023.00 (10 int + 2 frac)
        iA_IN       => iAf,             -- alpha input 
        oVID_FVH    => hsv2rgb_fvh,
        oACT        => hsv2rgb_act,
        oR_OUT      => hsv2rgb_r,
        oG_OUT      => hsv2rgb_g,
        oB_OUT      => hsv2rgb_b,
        oA_OUT      => hsv2rgb_a,
        -- Hue RAM Initialization
        iHUE_CLK    => iHUE_CLK,
        iHUE_WEN    => iHUE_WEN,
        iHUE_WADDR  => iHUE_WADDR,
        iHUE_WDATA  => iHUE_WDATA
    );

    ------------------------------------------------------------
    -- RGBA Mixer (for debugging only)
    ------------------------------------------------------------
    mixer_in_fvh    <= hsv2rgb_fvh;
    mixer_in_act    <= hsv2rgb_act;
    mixer_in_data   <= hsv2rgb_r & hsv2rgb_g & hsv2rgb_b & hsv2rgb_a;
    mixer_en        <= iRGB_CTRL.rgba_mixer_en;
    
    mixer_gen: if gRGBA_MIXER='1' generate
        rgba_mixer_inst: entity work.rgba_mixer
        port map(
            iCLK        => iCLK,
            iCLK_EN     => iCE_HSV,
            -- Inputs
            iVID_FVH    => mixer_in_fvh,
            iACT        => mixer_in_act,
            iRGBA       => mixer_in_data,
            -- Outputs
            oVID_FVH    => mixer_out_fvh,
            oACT        => mixer_out_act,
            oRGBA       => mixer_out_data,
            -- Mixer
            iMIX_EN     => mixer_en,
            iMIX_BG_RGB => iRGB_CTRL.rgba_mixer_bg
        );
    end generate mixer_gen;
    
    mixer_bypass: if gRGBA_MIXER='0' generate
        mixer_out_fvh   <= mixer_in_fvh;
        mixer_out_act   <= mixer_in_act;
        mixer_out_data  <= mixer_in_data;
    end generate mixer_bypass;
    
    ------------------------------------------------------------
    -- GBR to YC Convertion
    ------------------------------------------------------------
    -- this is to reduce the fanout of iCE_HSV
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            rgb2yc_ce   <= iCE_HSV;
            rgb2yc_fvh  <= mixer_out_fvh;
            rgb2yc_act  <= mixer_out_act;
            rgb2yc_g    <= mixer_out_data(29 downto 20);
            rgb2yc_b    <= mixer_out_data(19 downto 10);
            rgb2yc_r    <= mixer_out_data(39 downto 30);
            rgb2yc_a    <= mixer_out_data(9 downto 0);
        end if;
    end process;
    rgb2yc_gbr  <= rgb2yc_g & "00" & rgb2yc_b & "00" & rgb2yc_r & "00";
    
    ------------------------------------------------------------
    -- GBR to YC Convertion
    ------------------------------------------------------------
    -- YCbCr To GBR Coefficients
    -- GBR To YCbCr Coefficients
    coeff_in(0)(0) <= "000001001011001000" when iHD0SD1='1' else "000001011011100011";
    coeff_in(0)(1) <= "000000001110100110" when iHD0SD1='1' else "000000001001001111";
    coeff_in(0)(2) <= "000000100110010001" when iHD0SD1='1' else "000000011011001101";
    coeff_in(1)(0) <= "111111010100101000" when iHD0SD1='1' else "111111001101100010";
    coeff_in(1)(1) <= "000001000001011101" when iHD0SD1='1' else "000001000001011101";
    coeff_in(1)(2) <= "111111101001111010" when iHD0SD1='1' else "111111110001000000";
    coeff_in(2)(0) <= "111111001001001100" when iHD0SD1='1' else "111111000100100010";
    coeff_in(2)(1) <= "111111110101010110" when iHD0SD1='1' else "111111111010000000";
    coeff_in(2)(2) <= "000001000001011101" when iHD0SD1='1' else "000001000001011101";
    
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
    
    gbr2ycbcr_proc_inst: entity work.gbr2ycbcr_proc
    generic map(
        gCAL_BITS   => 10
        )
    port map(
        iVID_CLK    => iCLK,
        iVID_CE     => rgb2yc_ce,
        iVID_FVH    => rgb2yc_fvh,
        iVID_GBR    => rgb2yc_gbr,
        oVID_CE     => clk_en_yc,
        oVID_FVH    => vid_data_fvh,
        oVID_YC     => vid_data_yc,
        -- Control
        iBYPASS     => rgb2yuv_byps,
        iCLIP_EN    => '1',
        iLUT_EN     => iGAMMA_EN,
--        iSDR2HDR_EN => '0',
        -- YC2RGB Coff
        iCOEFF      => coeff_in,
        -- LUT Coff
        iLUT_CLK    => iCLK,
        iLUT_WEN    => '1',
        iLUT_WADDR  => lut_waddr_reg,
        iLUT_WDATA  => lut_wdata_reg
    );    

    -- Alpha Delay  (3+7+1+1)delay above 4 modules
    dly_alpha_inst: entity work.pipe_delay
    generic map(
        gBUS_WID    => 10,
        gDELAYS     => 12
    )
    port map(
        iCLK        => iCLK,
        iCLK_EN     => rgb2yc_ce,
        -- bus delay
        iDIN_BUS    => rgb2yc_a,
        oDOUT_BUS   => vid_data_alpha,
        -- bit delay
        iDIN_BIT    => '0',
        oDOUT_BIT   => open
    );

--    rgb2yc:gbr2ycbcr_proc
--    port map(
--        iCLK        => iCLK,
--        iCLK_EN     => rgb2yc_ce,           -- 13M for SD
--        iBYPASS     => rgb2yuv_byps,    --iBYPASS,
--        iHD0SD1     => iHD0SD1,
--        iLUT_CONV   => iGAMMA_EN,           -- Gamma Correction Enable
--        iVID_ACT    => rgb2yc_act,
--        iVID_GBR    => rgb2yc_gbr,          -- Y/C,low 10b for SD
--        iVID_ALPHA  => rgb2yc_a,
--        oCLK_EN     => clk_en_yc,           -- 27M/74M/148M
--        oVID_YC     => vid_data_yc,         -- RGB output, when oVID_ACT is low pass YUV (444) data
--        oVID_ALPHA  => vid_data_alpha
--    );

    ------------------------------------------------------------
    -- Outputs
    ------------------------------------------------------------
    oCE_YC      <= clk_en_yc;                    -- clock enable for YC bus
    oVID_FVH    <= vid_data_fvh;
    oY          <= vid_data_yc(19 downto 10);
    oC          <= vid_data_yc(9 downto 0);
    oALPHA      <= vid_data_alpha;
    
end rtl;

