-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/09/26  Initial Draft
-- 1.2  WYK         2020/02/25  Add the port oTOTAL_DELAY
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.alpha_maptable_pkg.all;

package chroma_key_top_pkg is

    ---------------------------------------------------------------------------
    --      Record
    ---------------------------------------------------------------------------
    type tCHROMA_KEY_CTRL is record
    
        ----------------------------------------------------------
        -- General Processing
        ----------------------------------------------------------      
        chroma_key_en       : std_logic;        -- procamp_en[16]
        hue_shf_en          : std_logic;        -- procamp_en[17]
        sat_cmpr_en         : std_logic;        -- procamp_en[18]
--        alp_ers_en          : std_logic;        -- procamp_en[19]
        alp_mrph_en         : std_logic;        -- procamp_en[20]
--        alp_eha_en          : std_logic;        -- procamp_en[21]
        alp_blur_en_n       : std_logic;        -- procamp_en[22]
        fg_bypass           : std_logic;        -- procamp_en[23]
        alpha_map_en        : tD1_table;        -- procamp_en[26..24]
        alpha_ol_disp       : std_logic;        -- procamp_en[27..24]
        
        ----------------------------------------------------------
        -- Chroma Key Processing
        ----------------------------------------------------------
        -- the info from absorbed background (10 int + 2 frac)
        hiMAX               : std_logic_vector(11 downto 0);    -- 取样背景色色相最大值
        hiMIN               : std_logic_vector(11 downto 0);    -- 取样背景色色相最小值
        siMAX               : std_logic_vector(11 downto 0);    -- 取样背景色饱和度最大值
        siMIN               : std_logic_vector(11 downto 0);    -- 取样背景色饱和度最小值
        viMAX               : std_logic_vector(11 downto 0);    -- 取样背景色明度最大值
        viMIN               : std_logic_vector(11 downto 0);    -- 取样背景色明度最小值
        hKH                 : std_logic_vector(11 downto 0);    -- 取样背景色色相上界
        hKL                 : std_logic_vector(11 downto 0);    -- 取样背景色色相下界
        hSH                 : std_logic_vector(11 downto 0);    -- 溢色处理色相上界
        hSL                 : std_logic_vector(11 downto 0);    -- 溢色处理色相下界
        sKL                 : std_logic_vector(11 downto 0);    -- 取样背景色饱和度下界，通常默认取0
        vKL                 : std_logic_vector(11 downto 0);    -- 取样背景色明度下界，通常默认取0
        
        -- morphology process
        alp_mrph_model      : std_logic_vector(1 downto 0);     -- 形态学处理模型,0/1/2
        alp_mrph_mode       : std_logic;                        -- 形态学处理模式，0=腐蚀；1=膨胀
        alp_pure_prtct      : std_logic;                        -- 纯Alpha保护
        
        -- blur process
        alp_blur_mode       : std_logic_vector(1 downto 0);
        
        -- hue shifting table
        -- address = hue (9 int + 2 frac)
        -- data    = hue (9 int + 2 frac)
        hue_sft_ram_wen     : std_logic;
        hue_sft_ram_waddr   : std_logic_vector(10 downto 0);
        hue_sft_ram_wdata   : std_logic_vector(10 downto 0);
        hue_sft_ram_raddr   : std_logic_vector(10 downto 0);

        -- saturation compressing table
        -- address = hue (9 int + 2 frac)
        -- data    = cmpr coff (1 int + 10 frac)
        sat_cmpr_ram_wen    : std_logic;
        sat_cmpr_ram_waddr  : std_logic_vector(10 downto 0);
        sat_cmpr_ram_wdata  : std_logic_vector(10 downto 0);
        sat_cmpr_ram_raddr  : std_logic_vector(10 downto 0);

        -- alpha map table (x3)
        -- address = alpha (10 frac)
        -- data    = alpha (10 frac)
        alpha_map_wen       : tD1_table;
        alpha_map_waddr     : tD10_table;
        alpha_map_wdata     : tD10_table;
        alpha_map_raddr     : tD10_table;
        
--        -- alpha erasing table
--        -- address = alpha (10 frac)
--        -- data    = alpha (10 frac)
--        alp_ers_ram_wen     : std_logic;
--        alp_ers_ram_waddr   : std_logic_vector(9 downto 0);
--        alp_ers_ram_wdata   : std_logic_vector(9 downto 0);
--        alp_ers_ram_raddr   : std_logic_vector(9 downto 0);
--        
--        -- alpha ehancing table
--        -- address = alpha (10 frac)
--        -- data    = alpha (10 frac)
--        alp_eha_ram_wen     : std_logic;
--        alp_eha_ram_waddr   : std_logic_vector(9 downto 0);
--        alp_eha_ram_wdata   : std_logic_vector(9 downto 0);
--        alp_eha_ram_raddr   : std_logic_vector(9 downto 0);

    end record;
    
    type tCHROMA_KEY_STATUS is record
    
        hue_sft_ram_rdata   : std_logic_vector(10 downto 0);
        sat_cmpr_ram_rdata  : std_logic_vector(10 downto 0);
        alpha_map_rdata     : tD10_table;
--        alp_ers_ram_rdata   : std_logic_vector(9 downto 0);
--        alp_eha_ram_rdata   : std_logic_vector(9 downto 0);
        ram_rdata           : std_logic_vector(15 downto 0);
    end record;

    ---------------------------------------------------------------------------
    --      Components
    ---------------------------------------------------------------------------
    component pipe_delay
    generic (
        gBUS_WID: integer := 10;
        gDELAYS : integer := 4
    );
    port(
        iCLK        : in    std_logic;
        iCLK_EN     : in    std_logic;
        -- bus delay
        iDIN_BUS    : in    std_logic_vector(gBUS_WID-1 downto 0);
        oDOUT_BUS   : out   std_logic_vector(gBUS_WID-1 downto 0);
        -- bit delay
        iDIN_BIT    : in    std_logic;
        oDOUT_BIT   : out   std_logic
    );
    end component;

    component pixel_identify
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
    end component;
    
    component tau_bg_extract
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
    end component;
    
    component tau_cal_epsilon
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
    end component;

    component tau_fg_generation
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
    end component;
    
    component hue_shift
    generic(
        gLUT_RAM_READ   : std_logic:='1'    -- enable read ram data
        );
    port(
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;
        -- Inputs/Outputs
        iHo             : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
        oHo             : out   std_logic_vector(11 downto 0);
        -- Controls
        iHUE_SFT_EN     : in    std_logic;
        -- LUT RAM
        iLUT_RAM_CLK    : in    std_logic;
        iLUT_RAM_WEN    : in    std_logic;
        iLUT_RAM_WADDR  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
        iLUT_RAM_WDATA  : in    std_logic_vector(10 downto 0);   -- 0.00~359.75
        iLUT_RAM_RADDR  : in    std_logic_vector(10 downto 0);
        oLUT_RAM_RDATA  : out   std_logic_vector(10 downto 0)
    );
    end component;

    component sat_cmpr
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
    end component;

    component alpha_backend_proc
    port (
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;                      -- 13M for SD
        -- Inputs
        iACT            : in    std_logic;                      -- original active flag
        iALPHA          : in    std_logic_vector(9 downto 0);
        -- Outputs
        oACT            : out   std_logic;                      -- extended active flag (asserted every line)
        oALPHA          : out   std_logic_vector(9 downto 0);
        -- Alpha Map Table
        iALPHA_OL_DISP  : in    std_logic;                      -- enable to display alpha outlines
        iALPHA_OUTLINES : in    tD1_table;
        iALPHA_MAP_EN   : in    tD1_table;
        iLUT_RAM_CLK    : in    std_logic;
        iLUT_RAM_WEN    : in    tD1_table;
        iLUT_RAM_WADDR  : in    tD10_table;
        iLUT_RAM_WDATA  : in    tD10_table;
        iLUT_RAM_RADDR  : in    tD10_table;
        oLUT_RAM_RDATA  : out   tD10_table;
        -- Morphology Processing
        iALP_MRPH_EN    : in    std_logic;
        iALP_MRPH_MODE  : in    std_logic;                      -- 形态学处理模式，0=腐蚀；1=膨胀
        iALP_MRPH_MODEL : in    std_logic_vector(1 downto 0);   -- 形态学处理模型,0/1/2
        iALP_PURE_PRTCT : in    std_logic                       -- pure alpha protection
    );
    end component;
    
    component vid_one_line_delay
    generic(
        gLINE_MSR_EN    : boolean:=TRUE;    -- enable line measurement based on iACT flag
        gDATA_WIDTH     : integer:=20;
        gMAX_DELAY      : integer:=12       -- buffer depth, 2^n
        );
    port (
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;
        -- Info
        iACT            : in    std_logic;                                  -- active flag, used for line measurement when gLINE_MSR_EN=TRUE
        iLINE_SIZE      : in    std_logic_vector(gMAX_DELAY-1 downto 0);    -- pixel number of 1 line, used for line measurement  when gLINE_MSR_EN=FALSE
        -- Controls
        iPIXEL_DELAY    : in    std_logic_vector(gMAX_DELAY-1 downto 0);    -- pixel number to delay
        -- Inputs/Outputs
        iDATA_IN        : in    std_logic_vector(gDATA_WIDTH-1 downto 0);
        oDATA_OUT       : out   std_logic_vector(gDATA_WIDTH-1 downto 0);
        -- total delay
        oTOTAL_DELAY    : out   std_logic_vector(11 downto 0)
    );
    end component;
    
    component alpha_blur
    generic(
        gLINE_BUF_SIZE  : integer:=11     -- line buffer size of 2^n
        );
    port(
        iCLK            : in    std_logic;
        iCLK_EN         : in    std_logic;                      -- 13M for SD
        -- Inputs
        iACT            : in    std_logic;                      -- active flag
        iACT_EXT        : in    std_logic;                      -- active extended flag (asserted every line for horizontal active)
        iALPHA          : in    std_logic_vector(9 downto 0);
        -- Outputs
        oALPHA          : out   std_logic_vector(9 downto 0);   -- (it has additional 1 line delay)
        -- Controls
        iBLUR_EN        : in    std_logic;
        iBLUR_MODE      : in    std_logic_vector(1 downto 0)
    );
    end component;

end package;
 
 
