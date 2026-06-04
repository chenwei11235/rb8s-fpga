-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  KZ          2016/08/31  Initial Draft
-- 1.2  KZ          2016/10/08  Support SD for alpha_fill
-- 1.3  KZ          2016/10/24  Support RGB and HSV ProcAmp
-- 1.4  KZ          2016/12/29  Add one-clock latch for inputs of hsv_rgb_yc to reduce the fanouts of hsv_ce
-- 1.5  KZ          2017/01/19  Separate iBYPASS for each function block
-- 1.6  KZ          2017/04/01  Add module vid_line_pixel for debugging
-- 1.7  KZ          2017/04/06  Add ports for initializing math tables
-- 1.8  WYK         2020/02/24  Add the generic map gLUT_TABLE
--                              Add the port fvh_in and fvh_out for every module
--                              Add the chroma_key_top_pkg
--                              Add the oTOTAL_DELAY port
-----------------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.vam_proc_pkg.all;
use work.chroma_key_top_pkg.all;
use work.lut_convert_pkg.all;

entity color_proc_top is
generic(
    gRGB_PROC_EN    : std_logic:='1';   -- RGB gain & offset processing
    gHSV_PROC_EN    : std_logic:='1';   -- H rotating, SV gain & offset processing
    gCHROMA_KEY_EN  : std_logic:='1';   -- chroma key enable
    gRGBA_MIXER     : std_logic:='1';   -- RGB/A Mixer at Tx side, for debugging CHROMA KEY
    gVID_INFO_EN    : std_logic:='1'    -- video info generation enable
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
    oCE_YC      : out   std_logic;                      -- clock enable for YC bus
    oY          : out   std_logic_vector(9 downto 0);
    oC          : out   std_logic_vector(9 downto 0);
    oALPHA      : out   std_logic_vector(9 downto 0);
    oVID_YnC    : out   std_logic_vector(1 downto 0);
    oVID_TRS    : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0);
    oVID_PIC    : out   std_logic;
    -- Controls
    iLUT_RAM_CLK: in    std_logic;
    iCP_CTRL    : in    tPROC_IN_CTRL;
    oCK_STATUS  : out   tCHROMA_KEY_STATUS;
    -- Math RAMs Initialization
    iMAT_RAM_CLK: in    std_logic;
    iDIV_WEN    : in    std_logic;
    iDIV_WADDR  : in    std_logic_vector(9 downto 0);
    iDIV_WDATA  : in    std_logic_vector(17 downto 0);
    iHUE_WEN    : in    std_logic;
    iHUE_WADDR  : in    std_logic_vector(10 downto 0);
    iHUE_WDATA  : in    std_logic_vector(12 downto 0);
    -- total delay
    oTOTAL_DELAY: out   std_logic_vector(13 downto 0);
    -- Debug
    oDEBUG      : out   std_logic_vector(31 downto 0)
);
end color_proc_top;

architecture rtl of color_proc_top is

    signal hsv_ce           : std_logic;
    signal hsv_fvh          : std_logic_vector(2 downto 0);
    signal hsv_act          : std_logic;
    signal hsv_hf           : std_logic_vector(11 downto 0);
    signal hsv_sf           : std_logic_vector(11 downto 0);
    signal hsv_vf           : std_logic_vector(11 downto 0);
    
    signal ck_ce            : std_logic;
    signal ck_fvh           : std_logic_vector(2 downto 0);
    signal ck_act           : std_logic;
    signal ck_hf            : std_logic_vector(11 downto 0);
    signal ck_sf            : std_logic_vector(11 downto 0);
    signal ck_vf            : std_logic_vector(11 downto 0);
    signal ck_alpha         : std_logic_vector(9 downto 0);
    
    signal ck_out_ce        : std_logic;
    signal ck_out_fvh       : std_logic_vector(2 downto 0);
    signal ck_out_act       : std_logic;
    signal ck_out_hf        : std_logic_vector(11 downto 0);
    signal ck_out_sf        : std_logic_vector(11 downto 0);
    signal ck_out_vf        : std_logic_vector(11 downto 0);
    signal ck_out_alpha     : std_logic_vector(9 downto 0);
            
    signal yc_ce            : std_logic;     
    signal yc_y             : std_logic_vector(9 downto 0);
    signal yc_c             : std_logic_vector(9 downto 0);
    signal yc_a             : std_logic_vector(9 downto 0);
    
    signal vid_info_din     : std_logic_vector(19 downto 0);
    signal vid_info_dout    : std_logic_vector(19 downto 0);
    signal vid_info_ync     : std_logic_vector(1 downto 0);
    signal vid_info_trs     : std_logic;
    signal vid_info_fvh     : std_logic_vector(2 downto 0);
    signal vid_info_pic     : std_logic;
    signal vid_info_alpha   : std_logic_vector(9 downto 0);
    
    signal vid_data_out     : std_logic_vector(19 downto 0);
    signal vid_alpha_out    : std_logic_vector(9 downto 0);
    signal vid_ync_out      : std_logic_vector(1 downto 0);
    signal vid_trs_out      : std_logic;
    signal vid_fvh_out      : std_logic_vector(2 downto 0);
    signal vid_pic_out      : std_logic;

    signal yc2hsv_bypass    : std_logic_vector(3 downto 0);
    signal hsv2yc_bypass    : std_logic_vector(1 downto 0);
    signal ck_bypass        : std_logic;
    
    signal chroma_key_delay : std_logic_vector(13 downto 0);
    
    signal timing_line      : std_logic_vector(10 downto 0);
    signal timing_pixel     : std_logic_vector(11 downto 0);

begin

    -- bypass bits assignment
    yc2hsv_bypass(0)    <= iCP_CTRL.dbg_bypass(0);
    yc2hsv_bypass(1)    <= iCP_CTRL.dbg_bypass(1);
    yc2hsv_bypass(2)    <= iCP_CTRL.dbg_bypass(2);
    yc2hsv_bypass(3)    <= iCP_CTRL.dbg_bypass(3);
    
    hsv2yc_bypass(0)    <= iCP_CTRL.dbg_bypass(4);
    hsv2yc_bypass(1)    <= iCP_CTRL.dbg_bypass(5);
    
    ck_bypass           <= iCP_CTRL.dbg_bypass(6);
    
    ------------------------------------------------------------
    -- YC->RGB->HSV Convertion and ProcAmp
    ------------------------------------------------------------
    yc_rgb_hsv_proc: entity work.yc_rgb_hsv
    generic map(
        gLUT_TABLE  => cLUT_TABLE_E2O,
        gRGB_PROC_EN=> gRGB_PROC_EN,
        gHSV_PROC_EN=> gHSV_PROC_EN
    )
    port map(
        iCLK        => iCLK,
        iHD0SD1     => iHD0SD1,
        -- Inputs
        iCE_YC      => iCE_YC,                  -- clock enable for YC bus
        iVID_FVH    => iVID_FVH,
        iY          => iY,
        iC          => iC,
        -- Outputs
        oCE_HSV     => hsv_ce,                  -- clock enable for HSV bus
        oVID_FVH    => hsv_fvh,
        oACT        => hsv_act,                 -- active video flag
        oH          => hsv_hf,                  -- 0.00~359.75  (10 int + 2 frac)
        oS          => hsv_sf,                  -- 0.00~1023.00 (10 int + 2 frac)
        oV          => hsv_vf,                  -- 0.00~1023.00 (10 int + 2 frac)
        -- Controls
        iBYPASS     => iCP_CTRL.cp_bypass,      -- bypass all the processings
        iBYPASSi    => yc2hsv_bypass,           -- bypass each module seperately
        iGAMMA_EN   => iCP_CTRL.gamma_corr_en,  -- Gamma Correction Enable
        iRGB_CTRL   => iCP_CTRL.rx_rgb_ctrl,    -- Control Registers for RGB space
        iHSV_CTRL   => iCP_CTRL.rx_hsv_ctrl,    -- Control Registers for HSV space
        -- Divider RAM Initialization
        iDIV_CLK    => iMAT_RAM_CLK,
        iDIV_WEN    => iDIV_WEN,
        iDIV_WADDR  => iDIV_WADDR,
        iDIV_WDATA  => iDIV_WDATA
    ); 

    ------------------------------------------------------------
    -- Chroma Key ProcAmp
    ------------------------------------------------------------
    chroma_key_gen: if gCHROMA_KEY_EN='1' generate
        
        chroma_key_inst: entity work.chroma_key_top
        generic map(
            gALPHA_ERS  => '1',     -- Alpha Earesing Processing
            gALPHA_MRPH => '1',     -- Alpha Morphology Processing
            gHSV_ALIGN  => '1'      -- Enable HSV alignment with Alpha after backend processing
        )
        port map(
            iCLK        => iCLK,
            iCLK_EN     => hsv_ce,
            -- Inputs
            iVID_FVH    => hsv_fvh,
            iACT        => hsv_act,             -- Active Video Flag
            iHf         => hsv_hf,              -- 0.00~359.75  (10 int + 2 frac)
            iSf         => hsv_sf,              -- 0.00~1023.00 (10 int + 2 frac)
            iVf         => hsv_vf,              -- 0.00~1023.00 (10 int + 2 frac)
            -- Outputs
            oCLK_EN     => ck_ce,               -- Output Clock Enable
            oVID_FVH    => ck_fvh,              
            oACT        => ck_act,              -- Active Video Flag
            oHf         => ck_hf,               -- 0.00~359.75  (10 int + 2 frac)
            oSf         => ck_sf,               -- 0.00~1023.00 (10 int + 2 frac)
            oVf         => ck_vf,               -- 0.00~1023.00 (10 int + 2 frac)
            oAlpha      => ck_alpha,            -- 0~1023 <=> 0.000~1.000
            -- Parameters
            iBYPASS     => iCP_CTRL.cp_bypass,  -- bypass all the processings
            iLUT_RAM_CLK=> iLUT_RAM_CLK,        -- LUT RAM Clock
            iCK_CTRL    => iCP_CTRL.chroma_key_ctrl,
            oCK_STATUS  => oCK_STATUS,--oCP_STATUS.chroma_key_status,
            -- Divider RAM Initialization
            iDIV_CLK    => iMAT_RAM_CLK,
            iDIV_WEN    => iDIV_WEN,
            iDIV_WADDR  => iDIV_WADDR,
            iDIV_WDATA  => iDIV_WDATA,
            -- total delay
            oTOTAL_DELAY=> chroma_key_delay,
            -- Debug Ports
            oDEBUG      => oDEBUG
        );
        -- this is to reduce the fanout of hsv_ce
        process(iCLK)
        begin
            if (iCLK'event and iCLK='1') then
                if (ck_bypass='0') then
                    ck_out_ce   <= ck_ce;
                    ck_out_fvh  <= ck_fvh;
                    ck_out_act  <= ck_act;
                    ck_out_hf   <= ck_hf;
                    ck_out_sf   <= ck_sf;
                    ck_out_vf   <= ck_vf;
                    ck_out_alpha<= ck_alpha;
                else
                    ck_out_ce   <= hsv_ce;
                    ck_out_fvh  <= hsv_fvh;
                    ck_out_act  <= hsv_act;
                    ck_out_hf   <= hsv_hf;
                    ck_out_sf   <= hsv_sf;
                    ck_out_vf   <= hsv_vf;
                    ck_out_alpha<= (others=>'1');
                end if;
            end if;
        end process;
    end generate chroma_key_gen;
    
    chroma_key_bypass: if gCHROMA_KEY_EN='0' generate
        ck_out_ce   <= hsv_ce;
        ck_out_fvh  <= hsv_fvh;
        ck_out_act  <= hsv_act;
        ck_out_hf   <= hsv_hf;
        ck_out_sf   <= hsv_sf;
        ck_out_vf   <= hsv_vf;
        ck_out_alpha<= (others=>'1');   
    end generate chroma_key_bypass;
            
    ------------------------------------------------------------
    -- HSV->RGB->YC Convertion and ProcAmp
    ------------------------------------------------------------
    hsv_rgb_yc_proc: entity work.hsv_rgb_yc
    generic map(
        gLUT_TABLE  => cLUT_TABLE_O2E,
        gRGBA_MIXER => gRGBA_MIXER
        )
    port map(
        iCLK        => iCLK,
        iHD0SD1     => iHD0SD1,
        -- Inputs
        iCE_HSV     => ck_out_ce,       -- clock enable for HSV bus
        iVID_FVH    => ck_out_fvh,
        iACT        => ck_out_act,
        iHf         => ck_out_hf,       -- 0.00~359.75  (10 int + 2 frac)
        iSf         => ck_out_sf,       -- 0.00~1023.00 (10 int + 2 frac)
        iVf         => ck_out_vf,       -- 0.00~1023.00 (10 int + 2 frac)
        iAf         => ck_out_alpha,    -- alpha input
        -- Outputs
        oCE_YC      => yc_ce,           -- clock enable for YC bus
        oVID_FVH    => open,
        oY          => yc_y,
        oC          => yc_c,
        oALPHA      => yc_a,
        -- Controls
        iBYPASS     => iCP_CTRL.cp_bypass,      -- bypass all the processings
        iBYPASSi    => hsv2yc_bypass,           -- bypass each module seperately
        iGAMMA_EN   => iCP_CTRL.gamma_corr_en,  -- Gamma Correction Enable
        iRGB_CTRL   => iCP_CTRL.tx_rgb_ctrl,    -- Control Registers for RGB space
        iHSV_CTRL   => iCP_CTRL.tx_hsv_ctrl,    -- Control Registers for HSV space
         -- Hue RAM Initialization
        iHUE_CLK    => iMAT_RAM_CLK,
        iHUE_WEN    => iHUE_WEN,
        iHUE_WADDR  => iHUE_WADDR,
        iHUE_WDATA  => iHUE_WDATA
    );

    ------------------------------------------------------------
    -- YC Delay
    ------------------------------------------------------------
    -- YC delay for aligning alpha after backend processing
    
    
    ------------------------------------------------------------
    -- Video Timing Generation
    ------------------------------------------------------------
    -- Generate video timing info and alpha debug
    vid_info_gen: if gVID_INFO_EN='1' generate
        
        -- 5 clocks delay
        vid_info_din    <= yc_y & yc_c;
        vid_info_inst: entity work.rb6_video_info
        port map (
            iCLK        => iCLK,
            iCLK_EN     => yc_ce,           -- 27M/74M/148M
            iVID_IN     => vid_info_din,    -- low 10b for SD
            oVID_OUT    => vid_info_dout,
            oVID_YnC    => vid_info_ync,
            oVID_TRS    => vid_info_trs,
            oVID_FVH    => vid_info_fvh,
            oVID_PIC    => vid_info_pic
        );
        
        alpha_delay: entity work.pipe_delay
        generic map(
            gBUS_WID    => 10,
            gDELAYS     => 5
        )
        port map(
            iCLK        => iCLK,
            iCLK_EN     => yc_ce,
            -- bus delay
            iDIN_BUS    => yc_a,
            oDOUT_BUS   => vid_info_alpha,
            -- bit delay
            iDIN_BIT    => '0',
            oDOUT_BIT   => open
        );
        
        -- alpha debug
        alpha_fill_debug: entity work.alpha_fill
        port map(
            iCLK        => iCLK,
            iCLK_EN     => yc_ce,           -- 27M/74M/148M
            iHD0SD1     => iHD0SD1,
            -- Input Bus
            iVID_DATA   => vid_info_dout,   -- low 10b for SD
            iVID_ALPHA  => vid_info_alpha,
            iVID_YnC    => vid_info_ync,
            iVID_TRS    => vid_info_trs,
            iVID_FVH    => vid_info_fvh,    -- H is active video flag
            iVID_PIC    => vid_info_pic,
            -- Output Bus
            oVID_DATA   => vid_data_out,
            oVID_ALPHA  => vid_alpha_out,
            oVID_YnC    => vid_ync_out,     -- delayed out
            oVID_TRS    => vid_trs_out,     -- delayed out
            oVID_FVH    => vid_fvh_out,     -- delayed out
            oVID_PIC    => vid_pic_out,     -- delayed out
            -- Controls
            iALPHA_FILL => iCP_CTRL.alpha_fill_en
        );

        oCE_YC      <= yc_ce;
        oY          <= vid_data_out(19 downto 10);
        oC          <= vid_data_out(9 downto 0);
        oALPHA      <= vid_alpha_out;
        oVID_YnC    <= vid_ync_out;
        oVID_TRS    <= vid_trs_out;
        oVID_FVH    <= vid_fvh_out;
        oVID_PIC    <= vid_pic_out;
            
    end generate vid_info_gen;
    
    vid_info_bypass: if gVID_INFO_EN='0' generate
        oCE_YC  <= yc_ce;
        oY      <= yc_y;
        oC      <= yc_c;
        oALPHA  <= yc_a;
    end generate vid_info_bypass; 

    ------------------------------------------------------------
    -- total delay
    ------------------------------------------------------------
    oTOTAL_DELAY <= chroma_key_delay + conv_std_logic_vector(75,14);
    
    ------------------------------------------------------------
    -- Video Line/Pixel Counter (for debug only)
    ------------------------------------------------------------
    vid_line_pixel_inst: entity work.vid_line_pixel
    port map(
        iCLK        => iCLK,
        iCLK_EN     => iCE_YC,      -- 27M/74M/148M
        iVID_IN     => (iY & iC),   -- low 10b for SD
        oVID_OUT    => open,
        oVID_YnC    => open,
        oVID_TRS    => open,
        oVID_FVH    => open,
        oVID_LINE   => timing_line,
        oVID_PIXEL  => timing_pixel
    );
        
    
end rtl;

