-----------------------------------------------------------------------------------------
-- Description
--      top file of chroma key processing
--  
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/10/12  Support Alpha Enhancing in alpha_backend_proc
-- 1.3  KZ          2016/11/01  Correct the generation of hue_shf_en_i and sat_cmpr_en_i
-- 1.4  KZ          2016/11/29  Update based on the revised algorithm, including the following modules
--                              pixel_identify,tau_bg_extract,tau_cal_epsilon and tau_fg_generation
--                              Re-organize the order of hue shifting and saturation compression, and
--                              update the pixels categoris for these two processings.
-- 1.5  KZ          2016/12/23  Update the delay latency to match the change in tau_cal_epsilon and tau_fg_generation
--                  2016/12/29  Reduce the fanouts of iCLK_EN, add port oCLK_EN
-- 1.6  KZ          2017/01/25  Disable gLUT_RAM_READ for improving timing performance
-- 1.7  KZ          2017/02/13  Support alpha blur processing
-- 1.8  KZ          2017/02/16  Add iFG_BYPASS in tau_fg_generation
-- 1.9  KZ          2017/03/28  Support new alpha backend processing (3 Look-up Tables)
-- 1.10 KZ          2017/04/06  Add ports for initializing math tables
-- 1.11 KZ          2017/12/28  Disable alpha morphology and blur processing when chroma_key_en is low
-- 1.12 WYK         2020/02/25  Add the delay of vid_one_line_delay module
--                              Add the port oTOTAL_DELAY
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.chroma_key_top_pkg.all;
use work.alpha_maptable_pkg.all;

entity chroma_key_top is
generic(
    gALPHA_ERS  : std_logic:='1';   -- Alpha Earesing Processing
    gALPHA_MRPH : std_logic:='1';   -- Alpha Morphology Processing
    gHSV_ALIGN  : std_logic:='1'    -- Enable HSV alignment with Alpha after backend processing
    );
port(
    iCLK        : in    std_logic;
    iCLK_EN     : in    std_logic;
    -- Inputs
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iACT        : in    std_logic;                      -- Active Video Flag
    iHf         : in    std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    iSf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    iVf         : in    std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    -- Outputs
    oCLK_EN     : out   std_logic;                      -- Output Clock Enable
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oACT        : out   std_logic;                      -- Active Video Flag
    oHf         : out   std_logic_vector(11 downto 0);  -- 0.00~359.75  (10 int + 2 frac)
    oSf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    oVf         : out   std_logic_vector(11 downto 0);  -- 0.00~1023.00 (10 int + 2 frac)
    oAlpha      : out   std_logic_vector(9 downto 0);   -- 0~1023 <=> 0.000~1.000
    -- Parameters
    iBYPASS     : in    std_logic;                      -- Bypass all the processings
    iLUT_RAM_CLK: in    std_logic;                      -- LUT RAM Clock
    iCK_CTRL    : in    tCHROMA_KEY_CTRL;
    oCK_STATUS  : out   tCHROMA_KEY_STATUS;
    -- Divider RAM Initialization
    iDIV_CLK    : in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0);
    -- total delay
    oTOTAL_DELAY: out   std_logic_vector(13 downto 0);
    -- Debug Ports
    oDEBUG      : out   std_logic_vector(31 downto 0)
);
end chroma_key_top;

architecture rtl of chroma_key_top is

    signal chroma_key_en        : std_logic;
    signal hue_shf_en           : std_logic;
    signal sat_cmpr_en          : std_logic;
    signal alp_mrph_en          : std_logic;
    signal alp_blur_en          : std_logic;
    
    signal ce_in1               : std_logic;
    signal ce_in2               : std_logic;
    signal ce_in3               : std_logic;
    signal ce_in4               : std_logic;
    signal ce_in5               : std_logic;
    signal ce_in6               : std_logic;
    signal ce_in7               : std_logic;
    signal fvh_in               : std_logic_vector(2 downto 0);
    signal act_in               : std_logic;
    signal hf_in                : std_logic_vector(11 downto 0);
    signal sf_in                : std_logic_vector(11 downto 0);
    signal vf_in                : std_logic_vector(11 downto 0);
    attribute dont_touch                : string;   -- vivado
    attribute dont_touch of ce_in1      : signal is "true";
    attribute dont_touch of ce_in2      : signal is "true";
    attribute dont_touch of ce_in3      : signal is "true";
    attribute dont_touch of ce_in4      : signal is "true";
    attribute dont_touch of ce_in5      : signal is "true";
    attribute dont_touch of ce_in6      : signal is "true";
    attribute dont_touch of ce_in7      : signal is "true";
    attribute equivalent_register_removal           : string;   -- ISE
    attribute equivalent_register_removal of ce_in1 : signal is "false";
    attribute equivalent_register_removal of ce_in2 : signal is "false";
    attribute equivalent_register_removal of ce_in3 : signal is "false";
    attribute equivalent_register_removal of ce_in4 : signal is "false";
    attribute equivalent_register_removal of ce_in5 : signal is "false";
    attribute equivalent_register_removal of ce_in6 : signal is "false";
    attribute equivalent_register_removal of ce_in7 : signal is "false";
    
    signal pxid_flag_theta      : std_logic;
    signal pxid_flag_theta_hs   : std_logic;
    signal pxid_flag_pi         : std_logic;
    signal pxid_flag_tau        : std_logic;
    signal pxid_fvh             : std_logic_vector(2 downto 0);
    signal pxid_act             : std_logic;
    signal pxid_hf              : std_logic_vector(11 downto 0);
    signal pxid_sf              : std_logic_vector(11 downto 0);
    signal pxid_vf              : std_logic_vector(11 downto 0);
    
    signal bg_tau               : std_logic;
    signal bg_hf                : std_logic_vector(11 downto 0);
    signal bg_sf                : std_logic_vector(11 downto 0);
    signal bg_vf                : std_logic_vector(11 downto 0);
    signal bg_hk                : std_logic_vector(11 downto 0);
    signal bg_sk                : std_logic_vector(11 downto 0);
    signal bg_vk                : std_logic_vector(11 downto 0);
    signal bg_hf_range          : std_logic_vector(1 downto 0);
    
    signal eps_tau              : std_logic;
    signal eps_hf               : std_logic_vector(11 downto 0);
    signal eps_sf               : std_logic_vector(11 downto 0);
    signal eps_vf               : std_logic_vector(11 downto 0);
    signal eps_hk               : std_logic_vector(11 downto 0);
    signal eps_sk               : std_logic_vector(11 downto 0);
    signal eps_vk               : std_logic_vector(11 downto 0);
    signal eps_hf_range         : std_logic_vector(1 downto 0);
    signal eps_HSV              : std_logic_vector(10 downto 0);
    signal eps_HS               : std_logic_vector(10 downto 0);
    signal eps_V                : std_logic_vector(10 downto 0);
    
    signal fg_tau               : std_logic;
    signal fg_ho                : std_logic_vector(11 downto 0);
    signal fg_so                : std_logic_vector(11 downto 0);
    signal fg_vo                : std_logic_vector(11 downto 0);
    signal fg_alpha             : std_logic_vector(9 downto 0);
    
    signal delay_fvh            : std_logic_vector(2 downto 0);
    signal delay_act            : std_logic;
    signal delay_flag_pi        : std_logic;
    signal delay_hf             : std_logic_vector(11 downto 0);
    signal delay_sf             : std_logic_vector(11 downto 0);
    signal delay_vf             : std_logic_vector(11 downto 0);
    
    signal hue_mux              : std_logic_vector(11 downto 0);
    signal satur_mux            : std_logic_vector(11 downto 0);
    signal value_mux            : std_logic_vector(11 downto 0);
    signal alpha_mux            : std_logic_vector(9 downto 0);
    signal fvh_mux              : std_logic_vector(2 downto 0);
    signal act_mux              : std_logic;
    
    signal sat_cmpr_en_i        : std_logic;
    signal sat_cmpr_so          : std_logic_vector(11 downto 0);
    signal hue_shf_en_i         : std_logic;
    signal hue_shf_ho           : std_logic_vector(11 downto 0);

    signal ck_fvh               : std_logic_vector(2 downto 0);
    signal ck_act               : std_logic;
    signal ck_hue               : std_logic_vector(11 downto 0);
    signal ck_satur             : std_logic_vector(11 downto 0);
    signal ck_value             : std_logic_vector(11 downto 0);
    signal ck_alpha             : std_logic_vector(9 downto 0);
    
    signal alpha_outlines_i     : std_logic_vector(2 downto 0);
    signal alpha_outlines_dly   : std_logic_vector(2 downto 0);
    signal alpha_outlines       : tD1_table;
    signal alpha_fg             : std_logic;
    signal alpha_bg             : std_logic;
    signal alpha_edge           : std_logic;
    signal alpha_be_act         : std_logic;
    signal alpha_backend        : std_logic_vector(9 downto 0);
    signal hsv_align_din        : std_logic_vector(39 downto 0);
    signal hsv_align_dout       : std_logic_vector(39 downto 0);
    signal hsv_delay_1          : std_logic_vector(11 downto 0);
    
    signal alpha_blur_out       : std_logic_vector(9 downto 0);
    signal hsv_align_dout2      : std_logic_vector(39 downto 0);
    signal hsv_delay_2          : std_logic_vector(11 downto 0);
    
begin

    chroma_key_en   <= iCK_CTRL.chroma_key_en and (not iBYPASS);
    hue_shf_en      <= iCK_CTRL.hue_shf_en  and chroma_key_en;
    sat_cmpr_en     <= iCK_CTRL.sat_cmpr_en and chroma_key_en;
    alp_mrph_en     <= iCK_CTRL.alp_mrph_en and chroma_key_en;
    alp_blur_en     <= (not iCK_CTRL.alp_blur_en_n) and chroma_key_en;
    
    -----------------------------------------------------------------
    -- Input Latch
    -----------------------------------------------------------------
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            ce_in1  <= iCLK_EN;
            ce_in2  <= iCLK_EN;
            ce_in3  <= iCLK_EN;
            ce_in4  <= iCLK_EN;
            ce_in5  <= iCLK_EN;
            ce_in6  <= iCLK_EN;
            ce_in7  <= iCLK_EN;
            fvh_in  <= iVID_FVH;
            act_in  <= iACT;
            hf_in   <= iHf;
            sf_in   <= iSf;
            vf_in   <= iVf;
        end if;
    end process;
    oCLK_EN <= ce_in1;
    
    -----------------------------------------------------------------
    -- Identify Pixels
    -----------------------------------------------------------------
    pixel_id: pixel_identify
    port map(
        iCLK        => iCLK,
        iCLK_EN     => ce_in1,
        -- Video Inputs
        iFVH        => fvh_in,
        iACT        => act_in,
        iHf         => hf_in,               -- 0.00~359.75  (10 int + 2 frac)
        iSf         => sf_in,               -- 0.00~1023.00 (10 int + 2 frac)
        iVf         => vf_in,               -- 0.00~1023.00 (10 int + 2 frac)
        -- Identifier Flags (Two Clocks delay to Inputs)
        oTHETA      => pxid_flag_theta,     -- Θ类中的所有像素，需要做饱和度压缩
        oTHETA_hs   => pxid_flag_theta_hs,  -- Θ类中需要做色相偏移处理的像素
        oPI         => pxid_flag_pi,        -- ∏类中的所有像素
        oTAU        => pxid_flag_tau,       -- Γ类中的所有像素，需要做三步处理
        oALPHA_FG   => alpha_outlines_i(0), -- alpha map中前景点集合
        oALPHA_BG   => alpha_outlines_i(1), -- alpha map中背景点集合
        oALPHA_EG   => alpha_outlines_i(2), -- alpha map中边缘点集合
        -- Video Outputs (aligned with Flags)
        oFVH        => pxid_fvh,
        oACT        => pxid_act,
        oHf         => pxid_hf,             -- 0.00~359.75  (10 int + 2 frac)
        oSf         => pxid_sf,             -- 0.00~1023.00 (10 int + 2 frac)
        oVf         => pxid_vf,             -- 0.00~1023.00 (10 int + 2 frac)
        -- Parameters (thresholds)
        p_siMAX     => iCK_CTRL.siMAX,      -- 取样背景色饱和度最大值
        p_siMIN     => iCK_CTRL.siMIN,      -- 取样背景色饱和度下界，通常默认取0
        p_viMIN     => iCK_CTRL.viMIN,      -- 取样背景色明度下界，通常默认取0
        p_hKH       => iCK_CTRL.hKH,        -- 取样背景色色相上界
        p_hKL       => iCK_CTRL.hKL,        -- 取样背景色色相下界
        p_hiMAX     => iCK_CTRL.hiMAX,      -- 取样背景色色相最大值
        p_hiMIN     => iCK_CTRL.hiMIN       -- 取样背景色色相最小值    
    );
    
    -----------------------------------------------------------------
    -- TAU Pixels Processing
    -----------------------------------------------------------------
    -- extract background from current video
    -- 1 clock delay
    tau_bg_extract_inst: tau_bg_extract
    port map(
        iCLK        => iCLK,
        iCLK_EN     => ce_in2,
        -- Inputs
        iTAU        => pxid_flag_tau,
        iHf         => pxid_hf,             -- 0.00~359.75  (10 int + 2 frac)
        iSf         => pxid_sf,             -- 0.00~1023.00 (10 int + 2 frac)
        iVf         => pxid_vf,             -- 0.00~1023.00 (10 int + 2 frac)
        -- Outputs
        oTAU        => bg_tau,
        oHf         => bg_hf,               -- current
        oSf         => bg_sf,               -- current
        oVf         => bg_vf,               -- current
        oHk         => bg_hk,               -- background
        oSk         => bg_sk,               -- background
        oVk         => bg_vk,               -- background
        oHfr        => bg_hf_range,         -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
        -- Parameters
        p_hiMAX     => iCK_CTRL.hiMAX,      -- 取样背景色色相最大值
        p_hiMIN     => iCK_CTRL.hiMIN,      -- 取样背景色色相最小值
        p_siMAX     => iCK_CTRL.siMAX,      -- 取样背景色饱和度最大值
        p_viMAX     => iCK_CTRL.viMAX       -- 取样背景色明度最大值
    );
    
    -- estimate the epsilon(alpha)
    -- 15 clocks delay
    tau_cal_epsilon_inst: tau_cal_epsilon
    port map(
        iCLK        => iCLK,
        iCLK_EN     => ce_in3,
        -- Inputs
        iTAU        => bg_tau,
        iHf         => bg_hf,               -- current
        iSf         => bg_sf,               -- current
        iVf         => bg_vf,               -- current
        iHk         => bg_hk,               -- background
        iSk         => bg_sk,               -- background
        iVk         => bg_vk,               -- background
        iHfr        => bg_hf_range,         -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
        -- Onputs
        oTAU        => eps_tau,
        oHf         => eps_hf,              -- current
        oSf         => eps_sf,              -- current
        oVf         => eps_vf,              -- current
        oHk         => eps_hk,              -- background
        oSk         => eps_sk,              -- background
        oVk         => eps_vk,              -- background
        oHfr        => eps_hf_range,        -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
        oEpsilon_HSV=> eps_HSV,             -- 0~1024 <=> 0.000~1.000
        oEpsilon_HS => eps_HS,              -- 0~1024 <=> 0.000~1.000
        oEpsilon_V  => eps_V,               -- 0~1024 <=> 0.000~1.000
        -- Parameters
        p_hKH       => iCK_CTRL.hKH,        -- 取样背景色色相上界
        p_hKL       => iCK_CTRL.hKL,        -- 取样背景色色相下界
        p_siMAX     => iCK_CTRL.siMAX,      -- 取样背景色饱和度最大值
        p_siMIN     => iCK_CTRL.siMIN,      -- 取样背景色饱和度最小值
        p_viMAX     => iCK_CTRL.viMAX,      -- 取样背景色明度最大值
        p_viMIN     => iCK_CTRL.viMIN,      -- 取样背景色明度最小值
        -- Divider RAM Initialization
        iDIV_CLK    => iDIV_CLK,
        iDIV_WEN    => iDIV_WEN,
        iDIV_WADDR  => iDIV_WADDR,
        iDIV_WDATA  => iDIV_WDATA
    );
    
    -- foreground re-generation
    -- 11 clocks delay
    tau_fg_gen_inst: tau_fg_generation
    port map(
        iCLK        => iCLK,
        iCLK_EN     => ce_in4,
        iFG_BYPASS  => iCK_CTRL.fg_bypass,
        -- Inputs
        iTAU        => eps_tau,
        iHf         => eps_hf,              -- current
        iSf         => eps_sf,              -- current
        iVf         => eps_vf,              -- current
        iHk         => eps_hk,              -- background
        iSk         => eps_sk,              -- background
        iVk         => eps_vk,              -- background
        iHfr        => eps_hf_range,        -- range of Hf, "01":iHf<p_hiMIN; "10":p_hiMIN <= iHf <=p_hiMAX; "11":iHf>p_hiMAX
        iEpsilon_HSV=> eps_HSV,             -- 0~1024 <=> 0.000~1.000
        iEpsilon_HS => eps_HS,              -- 0~1024 <=> 0.000~1.000
        iEpsilon_V  => eps_V,               -- 0~1024 <=> 0.000~1.000
        -- Onputs
        oTAU        => fg_tau,
        oHo         => fg_ho,               -- foreground
        oSo         => fg_so,               -- foreground
        oVo         => fg_vo,               -- foreground
        oAlpha      => fg_alpha,            -- 0~1023 <=> 0.000~1.000
        -- Parameters
        p_hKH       => iCK_CTRL.hKH,        -- 取样背景色色相上界
        p_hKL       => iCK_CTRL.hKL,        -- 取样背景色色相下界
        -- Divider RAM Initialization
        iDIV_CLK    => iDIV_CLK,
        iDIV_WEN    => iDIV_WEN,
        iDIV_WADDR  => iDIV_WADDR,
        iDIV_WDATA  => iDIV_WDATA
    );

    -----------------------------------------------------------------
    -- Multiplexing
    -----------------------------------------------------------------
    -- delay: (1+15+11=27)/11 clocks to align with tau processing
    delay_fvh_inst  : pipe_delay generic map (3,27) port map(iCLK,ce_in4,  pxid_fvh,      delay_fvh,  '0',           open);
    delay_act_inst  : pipe_delay generic map (2,27) port map(iCLK,ce_in4,  (others=>'0'),open,       pxid_act,       delay_act);
    delay_pi_inst   : pipe_delay generic map (2,27) port map(iCLK,ce_in4,  (others=>'0'),open,       pxid_flag_pi,   delay_flag_pi);
    delay_hf_inst   : pipe_delay generic map (12,11) port map(iCLK,ce_in4,  eps_hf,       delay_hf,   '0',            open);
    delay_sf_inst   : pipe_delay generic map (12,11) port map(iCLK,ce_in4,  eps_sf,       delay_sf,   '0',            open);
    delay_vf_inst   : pipe_delay generic map (12,11) port map(iCLK,ce_in4,  eps_vf,       delay_vf,   '0',            open);

    -- multiplexing
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (ce_in4='1') then
                if (chroma_key_en='0' or fg_tau='0') then   -- bypass or theta/pi pixels
                    hue_mux     <= delay_hf;
                    satur_mux   <= delay_sf;
                    value_mux   <= delay_vf;
                    if (delay_act='0') then
                        alpha_mux   <= (others=>'0');
                    else
                        alpha_mux   <= (others=>'1');
                    end if;
                else
                    hue_mux     <= fg_ho;
                    satur_mux   <= fg_so;
                    value_mux   <= fg_vo;
                    alpha_mux   <= fg_alpha;
                end if;
                act_mux <= delay_act;
                fvh_mux <= delay_fvh;
            end if;
        end if;
    end process;
    
    -----------------------------------------------------------------
    -- Spill Processing
    -----------------------------------------------------------------
    -- Saturation Compression
    -- 5 clocks delay
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (ce_in5='1') then
                sat_cmpr_en_i   <= sat_cmpr_en and (delay_flag_pi or fg_tau);
            end if;
        end if;
    end process;
    sat_cmpr_inst: sat_cmpr
    generic map(
        gLUT_RAM_READ   => '0'    -- enable read ram data
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in5,
        -- Inputs/Outputs
        iHo             => hue_mux,
        iSo             => satur_mux,
        oSo             => sat_cmpr_so,
        -- Controls
        iSAT_CMPR_EN    => sat_cmpr_en_i,
        -- LUT RAM
        iLUT_RAM_CLK    => iLUT_RAM_CLK,
        iLUT_RAM_WEN    => iCK_CTRL.sat_cmpr_ram_wen,
        iLUT_RAM_WADDR  => iCK_CTRL.sat_cmpr_ram_waddr,     -- 0.00~359.75
        iLUT_RAM_WDATA  => iCK_CTRL.sat_cmpr_ram_wdata,     -- 0.00~359.75
        iLUT_RAM_RADDR  => iCK_CTRL.sat_cmpr_ram_raddr,
        oLUT_RAM_RDATA  => oCK_STATUS.sat_cmpr_ram_rdata
    );
    
    -- Hue Shifting
    -- 2 clocks delay
    process(iCLK)
    begin
        if (iCLK'event and iCLK='1') then
            if (ce_in5='1') then
                hue_shf_en_i    <= hue_shf_en and delay_act;
            end if;
        end if;
    end process;
    hue_shift_inst: hue_shift
    generic map(
        gLUT_RAM_READ   => '0'                              -- enable read ram data
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in5,
        -- Inputs/Outputs
        iHo             => hue_mux,                         -- 0.00~359.75  (10 int + 2 frac)
        oHo             => hue_shf_ho,
        -- Controls
        iHUE_SFT_EN     => hue_shf_en_i,
        -- LUT RAM
        iLUT_RAM_CLK    => iLUT_RAM_CLK,
        iLUT_RAM_WEN    => iCK_CTRL.hue_sft_ram_wen,
        iLUT_RAM_WADDR  => iCK_CTRL.hue_sft_ram_waddr,      -- 0.00~359.75
        iLUT_RAM_WDATA  => iCK_CTRL.hue_sft_ram_wdata,      -- 0.00~359.75
        iLUT_RAM_RADDR  => iCK_CTRL.hue_sft_ram_raddr,
        oLUT_RAM_RDATA  => oCK_STATUS.hue_sft_ram_rdata
    );
        
    -- timing match
    ck_satur    <= sat_cmpr_so;
    delay_fvh_inst2 : pipe_delay generic map (3,5)  port map(iCLK,ce_in5,  fvh_mux,      ck_fvh,     '0',      open);
    delay_act_inst2 : pipe_delay generic map (2,5)  port map(iCLK,ce_in5,  (others=>'0'),open,       act_mux,  ck_act);
    delay_ho_inst2  : pipe_delay generic map (12,3) port map(iCLK,ce_in5,  hue_shf_ho,   ck_hue,     '0',      open);
    delay_vo_inst2  : pipe_delay generic map (12,5) port map(iCLK,ce_in5,  value_mux,    ck_value,   '0',      open);
    delay_alp_inst2 : pipe_delay generic map (10,5) port map(iCLK,ce_in5,  alpha_mux,    ck_alpha,   '0',      open); 
    
    -----------------------------------------------------------------
    -- Alpha Backend Processing
    -----------------------------------------------------------------
    -- total delay: 1+15+11+1+5=33
    delay_alpha_outlines_inst: pipe_delay generic map (3,33) port map(iCLK,ce_in6,alpha_outlines_i,alpha_outlines_dly,'0',open); 
    
    alpha_outlines(0)   <= alpha_outlines_dly(0);
    alpha_outlines(1)   <= alpha_outlines_dly(1);
    alpha_outlines(2)   <= alpha_outlines_dly(2);
    
    alpha_backend_inst: alpha_backend_proc
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in6,          -- 13M for SD
        -- Inputs
        iACT            => ck_act,          -- original active flag
        iALPHA          => ck_alpha,
        -- Outputs
        oACT            => alpha_be_act,    -- extended active flag (asserted every line)
        oALPHA          => alpha_backend,
        -- Alpha Map Table
        iALPHA_OL_DISP  => iCK_CTRL.alpha_ol_disp,      -- enable to display alpha outlines
        iALPHA_OUTLINES => alpha_outlines,
        iALPHA_MAP_EN   => iCK_CTRL.alpha_map_en,
        iLUT_RAM_CLK    => iLUT_RAM_CLK,
        iLUT_RAM_WEN    => iCK_CTRL.alpha_map_wen,
        iLUT_RAM_WADDR  => iCK_CTRL.alpha_map_waddr,
        iLUT_RAM_WDATA  => iCK_CTRL.alpha_map_wdata,
        iLUT_RAM_RADDR  => iCK_CTRL.alpha_map_raddr,
        oLUT_RAM_RDATA  => oCK_STATUS.alpha_map_rdata,
        -- Morphology Processing
        iALP_MRPH_EN    => alp_mrph_en,
        iALP_MRPH_MODE  => iCK_CTRL.alp_mrph_mode,      -- 形态学处理模式，0=腐蚀；1=膨胀
        iALP_MRPH_MODEL => iCK_CTRL.alp_mrph_model,     -- 形态学处理模型,0/1/2
        iALP_PURE_PRTCT => iCK_CTRL.alp_pure_prtct      -- pure alpha protection
    );
    oDEBUG(0)   <= alpha_be_act;
    
    -- HSV alignment with Alpha after backend processing
    hsv_align_din   <= ck_fvh & ck_act & ck_hue & ck_satur & ck_value;
    hsv_delay: vid_one_line_delay
    generic map(
        gLINE_MSR_EN    => TRUE,    -- enable line measurement based on iACT flag
        gDATA_WIDTH     => 40,
        gMAX_DELAY      => 12       -- buffer depth, 2^n
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in6,
        -- Info
        iACT            => alpha_be_act,    -- active flag, used for line measurement when gLINE_MSR_EN=TRUE
        iLINE_SIZE      => (others=>'0'),   -- pixel number of 1 line, used for line measurement  when gLINE_MSR_EN=FALSE
        -- Controls
        iPIXEL_DELAY    => x"00D",          -- pixel number to delay
        -- Inputs/Outputs
        iDATA_IN        => hsv_align_din,
        oDATA_OUT       => hsv_align_dout,
        -- total_delay                                                         
        oTOTAL_DELAY    => hsv_delay_1
    );

    -----------------------------------------------------------------
    -- Alpha Blur Processing
    -----------------------------------------------------------------
    alpha_blur_inst: alpha_blur
    generic map(
        gLINE_BUF_SIZE  => 11     -- line buffer size of 2^n
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in7,              -- 13M for SD
        -- Inputs
        iACT            => hsv_align_dout(36),  -- active flag
        iACT_EXT        => alpha_be_act,        -- active extended flag (asserted every line for horizontal active)
        iALPHA          => alpha_backend,
        -- Outputs
        oALPHA          => alpha_blur_out,      -- (it has additional 1 line delay)
        -- Controls
        iBLUR_EN        => alp_blur_en,
        iBLUR_MODE      => iCK_CTRL.alp_blur_mode
    );
    
    -- HSV alignment with Alpha after blur processing
    hsv_delay2: vid_one_line_delay
    generic map(
        gLINE_MSR_EN    => TRUE,    -- enable line measurement based on iACT flag
        gDATA_WIDTH     => 40,
        gMAX_DELAY      => 12       -- buffer depth, 2^n
        )
    port map(
        iCLK            => iCLK,
        iCLK_EN         => ce_in7,
        -- Info
        iACT            => alpha_be_act,    -- active flag, used for line measurement when gLINE_MSR_EN=TRUE
        iLINE_SIZE      => (others=>'0'),   -- pixel number of 1 line, used for line measurement  when gLINE_MSR_EN=FALSE
        -- Controls
        iPIXEL_DELAY    => x"007",          -- pixel number to delay
        -- Inputs/Outputs
        iDATA_IN        => hsv_align_dout,
        oDATA_OUT       => hsv_align_dout2,
        -- total_delay                                                         
        oTOTAL_DELAY    => hsv_delay_2
    );
    
    oTOTAL_DELAY <= ("00" & hsv_delay_1) + ("00" & hsv_delay_2) + conv_std_logic_vector(1+2+25+1+5,14);
    
    -----------------------------------------------------------------
    -- Output
    -----------------------------------------------------------------
    oAlpha          <= alpha_blur_out;
    oVID_FVH        <= hsv_align_dout2(39 downto 37);
    oACT            <= hsv_align_dout2(36);
    oHf             <= hsv_align_dout2(35 downto 24);
    oSf             <= hsv_align_dout2(23 downto 12);
    oVf             <= hsv_align_dout2(11 downto 0);

end rtl;

