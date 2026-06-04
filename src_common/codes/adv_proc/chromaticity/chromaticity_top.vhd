--*******************************************************************************************************************
-- Description:
--      chromaticity processing for four SD/HD/3G channels
--      the channel 1 supports 4K processing, and if it is 4K, it will occupy the other three channels.
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/03/27  ZK          Initial version
--  1.2     2018/04/06  ZK          Correct the bus assignment for non-4K standard
--  1.3     2018/04/10  ZK          Use individual HDR control for source side and destination side
--  1.4     2018/07/15  ZK          Add gCAL_BITS and support 12 bit precision for the processing
--                                  Remove the useless registers of src_chroma_hdr and dst_chroma_hdr
--  1.5     2018/07/15  ZK          Append the sign flag to the LSB for the coeff parameters
--  1.6     2019/04/29  ligx        Add alpha delay
--  1.7     2020/03/06  WYK         Add the port iVID_ALPHA and oVID_ALPHA
--  1.8     2020/03/13  WYK         Change design,delete the port iVID_ALPHA and oVID_ALPHA
--  1.9     2025/03/04  CW          Add module lut3d_rgb_optimized to support 3D lut. Disable lut_gbrS_en,gbr_S2D_en,lut_gbrD_en
--  2.0     2025/03/18  CW          Add module UHD2HD_Downscaler to support UHD to HD Downscaler
--  2.1     2025/05/14  CW          Add module Downscaler output ports oHDVID_FVH,oHDVID_CE,oHDVID_DATA to chromaticity_top top file
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;
use work.chromaticity_pkg.all;
use work.MatrixMultPkg.all;
use work.smpte_4k_pkg.all;

entity chromaticity_top is
generic(
    gVID_CH_EN          : std_logic_vector(3 downto 0):="1111";
    gVID_ALPHA_EN       : std_logic_vector(3 downto 0):="1111";
    gCAL_BITS           : integer:=10;                  -- calculation precision, 10 or 12 bits
    gSUPPORT_4K         : std_logic:='1'
    );
port(
    iVID_CLK            : in    std_logic;              -- all channels share the same master clock
    iVID_IN_CE          : in    tD1_x4;
    iVID_IN_DATA        : in    tD96_x4;
    iVID_IN_ALPHA       : in    tD48_x4;
    iVID_IN_FVH         : in    tD3_x4;
    iVID_IN_STD         : in    tD9_x4;
    oVID_OUT_CE         : out   tD1_x4;
    oVID_OUT_DATA       : out   tD96_x4;
    oVID_OUT_ALPHA      : out   tD48_x4;
    oVID_OUT_FVH        : out   tD3_x4;

    oHDVID_FVH          : out   std_logic_vector(2 downto 0);
    oHDVID_CE           : out   std_logic;
    oHDVID_DATA         : out   std_logic_vector(19 downto 0);
    oHDVID_STD          : out   std_logic_vector(8 downto 0);

    iADV_PROC_EN        : in    std_logic;
    iREG_CLK            : in    std_logic;
    iCHROMA_PROC_CTRL   : in    tCHROMA_PROC_CTRL;
    oCHROMA_PROC_STATUS : out   tCHROMA_PROC_STATUS
);
end chromaticity_top;

architecture rtl of chromaticity_top is
    
    -- Parameters
    signal proc_bypass      : std_logic;
    signal out_clip_en      : std_logic;
    signal lut_gbrS_en      : std_logic;
    signal gbr_S2D_en       : std_logic;
    signal gbr_S2D_bypass   : std_logic;
    signal lut_gbrD_en      : std_logic;
        
    signal lut_clk          : std_logic;
    signal lut_gbrS_wen     : std_logic;
    signal lut_gbrS_waddr   : std_logic_vector(11 downto 0);
    signal lut_gbrS_wdata   : std_logic_vector(11 downto 0);
    signal lut_gbrD_wen     : std_logic;
    signal lut_gbrD_waddr   : std_logic_vector(11 downto 0);
    signal lut_gbrD_wdata   : std_logic_vector(11 downto 0);

-- Add 3D lut init interface.    2025/03/04  CW        
    signal lut_3d_bypass    : std_logic;
    signal lut_3d_en        : std_logic;
    signal lut_3d_wen       : std_logic;
    signal lut_3d_waddr     : std_logic_vector(15 downto 0);
    signal lut_3d_wdata     : std_logic_vector(29 downto 0);
    
-- Add UHD2HD Downscaler enable.    2025/03/18  CW  
    signal uhd2hd_en        : std_logic;
    
    signal coeff_yc2gbr     : D3x3x18array;
    signal coeff_S2D        : D3x3x18array;
    signal coeff_gbr2yc     : D3x3x18array;
        
    -- 4K Bus Spliting
    signal splt_fvh         : std_logic_vector(2 downto 0);
    signal splt_data        : tD24_x4;
    signal splt_alpha       : tD10_x4;
    
    -- Chromaticity Processing
    signal vid_in_ce        : tD1_x4;
    signal vid_in_fvh       : tD3_x4;
    signal vid_in_data      : tD20_x4;
    signal vid_in_alpha     : tD10_x4;
    
    signal vid_gbrS_ce      : tD1_x4;
    signal vid_gbrS_fvh     : tD3_x4;
    signal vid_gbrS_data    : tD36_x4;

    signal vid_gbrD_ce      : tD1_x4;
    signal vid_gbrD_fvh     : tD3_x4;
    signal vid_gbrD_data    : tD36_x4;

-- Add 3D lut init interface.    2025/03/04  CW        
    signal vid_3d_ce      : std_logic;--tD1_x4;
    signal vid_3d_fvh     : std_logic_vector(2 downto 0);--tD3_x4;
    signal vid_3d_r_data    : std_logic_vector(9 downto 0);--tD10_x4;
    signal vid_3d_g_data    : std_logic_vector(9 downto 0);--tD10_x4;
    signal vid_3d_b_data    : std_logic_vector(9 downto 0);--tD10_x4;
    signal vid_3d_gbr       : std_logic_vector(35 downto 0);

-- Add clip_down and clip_up control bit for adv YUV INPUT.    2025/07/18  CW        
    signal clip_down         : std_logic;
    signal clip_up           : std_logic;


-- Add UHD2HD Downscaler interface.    2025/03/18  CW      
    signal uhd2hd_ce        : std_logic;
    signal uhd2hd_std       : std_logic_vector(8 downto 0);
    signal uhd2hd_fvh       : std_logic_vector(2 downto 0);
    signal uhd2hd_r_data    : std_logic_vector(9 downto 0);
    signal uhd2hd_g_data    : std_logic_vector(9 downto 0);
    signal uhd2hd_b_data    : std_logic_vector(9 downto 0);
    signal uhd2hd_gbr       : std_logic_vector(35 downto 0);

    signal hd_proc_ce      : std_logic;
    signal hd_proc_fvh     : std_logic_vector(2 downto 0);
    signal hd_proc_data    : std_logic_vector(19 downto 0);    

    signal p2i_en           : std_logic;
    signal hd_std           : std_logic_vector(8 downto 0);
    signal p2i_clk_ce       : std_logic;
    signal p2i_std          : std_logic_vector(8 downto 0); 
    signal p2i_data         : std_logic_vector(19 downto 0);       
    signal base_std         : std_logic_vector(8 downto 0);
                
    signal vid_proc_ce      : tD1_x4;
    signal vid_proc_fvh     : tD3_x4;
    signal vid_proc_data    : tD20_x4;
    signal vid_proc_alpha   : tD10_x4;
    
    signal vid_out_ce       : tD1_x4;
    signal vid_out_fvh      : tD3_x4;
    signal vid_out_data     : tD96_x4;
    signal vid_out_alpha_dly: tD40_x4;
    signal vid_out_alpha    : tD48_x4;
    
    signal vid_merg_fvh     : std_logic_vector(2 downto 0);
    signal vid_merg_data    : std_logic_vector(95 downto 0);
    signal vid_merg_alpha   : std_logic_vector(47 downto 0);   
    
-- 定义中间信号
    signal dout_rgb_temp : std_logic_vector(35 downto 0);
    
--    attribute keep : string;       -- 声明keep属性类型
--    attribute keep of proc_bypass, lut_3d_en, uhd2hd_en,lut_3d_bypass,lut_3d_wen,vid_in_data,out_clip_en : signal is "true";  -- 应用属性到信号
--    attribute keep of clip_down,clip_up,hd_proc_data: signal is "true";  -- 应用属性到信号
     
begin

    ----------------------------------------------------------------------------------
    -- Paramters
    ----------------------------------------------------------------------------------  
    proc_bypass     <= not iADV_PROC_EN;--iCHROMA_PROC_CTRL.proc_bypass;
    out_clip_en     <= iCHROMA_PROC_CTRL.out_clip_en;
    lut_gbrS_en     <= '0';--iCHROMA_PROC_CTRL.lut_gbrS_en;
    gbr_S2D_en      <= '0';--iCHROMA_PROC_CTRL.gbr_S2D_en;
    gbr_S2D_bypass  <= proc_bypass or (not gbr_S2D_en);
    lut_gbrD_en     <= '0';--iCHROMA_PROC_CTRL.lut_gbrD_en;
        
    lut_clk         <= iREG_CLK;
    lut_gbrS_wen    <= iCHROMA_PROC_CTRL.lut_gbrS_wen;
    lut_gbrS_waddr  <= iCHROMA_PROC_CTRL.lut_gbrS_waddr;
    lut_gbrS_wdata  <= iCHROMA_PROC_CTRL.lut_gbrS_wdata;
    lut_gbrD_wen    <= iCHROMA_PROC_CTRL.lut_gbrD_wen;
    lut_gbrD_waddr  <= iCHROMA_PROC_CTRL.lut_gbrD_waddr;
    lut_gbrD_wdata  <= iCHROMA_PROC_CTRL.lut_gbrD_wdata;

-- Add 3D lut init interface and bypass control .    2025/03/04  CW        
    lut_3d_en       <= iCHROMA_PROC_CTRL.lut_3d_en;
    lut_3d_wen      <= iCHROMA_PROC_CTRL.lut_3d_wen;
    lut_3d_waddr    <= iCHROMA_PROC_CTRL.lut_3d_waddr;
    lut_3d_wdata    <= iCHROMA_PROC_CTRL.lut_3d_wdata;
    lut_3d_bypass   <= proc_bypass or (not lut_3d_en);

-- Add UHD2HD Downscaler enable .    2025/03/18  CW        
    uhd2hd_en       <= iCHROMA_PROC_CTRL.uhd2hd_en;
    
-- Add clip_down and clip_up control bit for adv YUV INPUT.    2025/07/18  CW        
    clip_down         <= iCHROMA_PROC_CTRL.clip_down;
    clip_up           <= iCHROMA_PROC_CTRL.clip_up;    

    coeff_yc2gbr(0)(0)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(0) & iCHROMA_PROC_CTRL.coeff_yc2gbr(0)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(0)(15);
    coeff_yc2gbr(0)(1)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(1) & iCHROMA_PROC_CTRL.coeff_yc2gbr(1)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(1)(15);
    coeff_yc2gbr(0)(2)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(2) & iCHROMA_PROC_CTRL.coeff_yc2gbr(2)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(2)(15);
    coeff_yc2gbr(1)(0)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(3) & iCHROMA_PROC_CTRL.coeff_yc2gbr(3)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(3)(15);
    coeff_yc2gbr(1)(1)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(4) & iCHROMA_PROC_CTRL.coeff_yc2gbr(4)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(4)(15);
    coeff_yc2gbr(1)(2)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(5) & iCHROMA_PROC_CTRL.coeff_yc2gbr(5)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(5)(15);
    coeff_yc2gbr(2)(0)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(6) & iCHROMA_PROC_CTRL.coeff_yc2gbr(6)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(6)(15);
    coeff_yc2gbr(2)(1)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(7) & iCHROMA_PROC_CTRL.coeff_yc2gbr(7)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(7)(15);
    coeff_yc2gbr(2)(2)  <= iCHROMA_PROC_CTRL.coeff_yc2gbr(8) & iCHROMA_PROC_CTRL.coeff_yc2gbr(8)(15) & iCHROMA_PROC_CTRL.coeff_yc2gbr(8)(15);

    coeff_S2D(0)(0)     <= iCHROMA_PROC_CTRL.coeff_S2D(0) & iCHROMA_PROC_CTRL.coeff_S2D(0)(15) & iCHROMA_PROC_CTRL.coeff_S2D(0)(15);
    coeff_S2D(0)(1)     <= iCHROMA_PROC_CTRL.coeff_S2D(1) & iCHROMA_PROC_CTRL.coeff_S2D(1)(15) & iCHROMA_PROC_CTRL.coeff_S2D(1)(15);
    coeff_S2D(0)(2)     <= iCHROMA_PROC_CTRL.coeff_S2D(2) & iCHROMA_PROC_CTRL.coeff_S2D(2)(15) & iCHROMA_PROC_CTRL.coeff_S2D(2)(15);
    coeff_S2D(1)(0)     <= iCHROMA_PROC_CTRL.coeff_S2D(3) & iCHROMA_PROC_CTRL.coeff_S2D(3)(15) & iCHROMA_PROC_CTRL.coeff_S2D(3)(15);
    coeff_S2D(1)(1)     <= iCHROMA_PROC_CTRL.coeff_S2D(4) & iCHROMA_PROC_CTRL.coeff_S2D(4)(15) & iCHROMA_PROC_CTRL.coeff_S2D(4)(15);
    coeff_S2D(1)(2)     <= iCHROMA_PROC_CTRL.coeff_S2D(5) & iCHROMA_PROC_CTRL.coeff_S2D(5)(15) & iCHROMA_PROC_CTRL.coeff_S2D(5)(15);
    coeff_S2D(2)(0)     <= iCHROMA_PROC_CTRL.coeff_S2D(6) & iCHROMA_PROC_CTRL.coeff_S2D(6)(15) & iCHROMA_PROC_CTRL.coeff_S2D(6)(15);
    coeff_S2D(2)(1)     <= iCHROMA_PROC_CTRL.coeff_S2D(7) & iCHROMA_PROC_CTRL.coeff_S2D(7)(15) & iCHROMA_PROC_CTRL.coeff_S2D(7)(15);
    coeff_S2D(2)(2)     <= iCHROMA_PROC_CTRL.coeff_S2D(8) & iCHROMA_PROC_CTRL.coeff_S2D(8)(15) & iCHROMA_PROC_CTRL.coeff_S2D(8)(15);

    coeff_gbr2yc(0)(0)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(0) & iCHROMA_PROC_CTRL.coeff_gbr2yc(0)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(0)(15);
    coeff_gbr2yc(0)(1)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(1) & iCHROMA_PROC_CTRL.coeff_gbr2yc(1)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(1)(15);
    coeff_gbr2yc(0)(2)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(2) & iCHROMA_PROC_CTRL.coeff_gbr2yc(2)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(2)(15);
    coeff_gbr2yc(1)(0)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(3) & iCHROMA_PROC_CTRL.coeff_gbr2yc(3)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(3)(15);
    coeff_gbr2yc(1)(1)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(4) & iCHROMA_PROC_CTRL.coeff_gbr2yc(4)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(4)(15);
    coeff_gbr2yc(1)(2)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(5) & iCHROMA_PROC_CTRL.coeff_gbr2yc(5)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(5)(15);
    coeff_gbr2yc(2)(0)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(6) & iCHROMA_PROC_CTRL.coeff_gbr2yc(6)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(6)(15);
    coeff_gbr2yc(2)(1)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(7) & iCHROMA_PROC_CTRL.coeff_gbr2yc(7)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(7)(15);
    coeff_gbr2yc(2)(2)  <= iCHROMA_PROC_CTRL.coeff_gbr2yc(8) & iCHROMA_PROC_CTRL.coeff_gbr2yc(8)(15) & iCHROMA_PROC_CTRL.coeff_gbr2yc(8)(15);
        
    ----------------------------------------------------------------------------------
    -- 4K Bus Spliting
    ----------------------------------------------------------------------------------
    spliting_4K: if (gSUPPORT_4K='1') generate
        bus_4k_spliting_inst: entity work.bus_4k_spliting
        port map(
            iVID_CLK    => iVID_CLK,
            iVID_CE     => iVID_IN_CE(0),
            iVID_DATA   => iVID_IN_DATA(0),
            iVID_ALPHA  => iVID_IN_ALPHA(0),
            iVID_FVH    => iVID_IN_FVH(0),
            oSPLT_FVH   => splt_fvh,
            oSPLT_DATA  => splt_data,
            oSPLT_ALPHA => splt_alpha
        );
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_IN_STD(0)(8)='1') then 
                    -- channel 1 is 4K, distribute it to four processing channels (12b bus for 4K foramt)
                    vid_in_ce(0)    <= iVID_IN_CE(0);
                    vid_in_fvh(0)   <= splt_fvh;
                    vid_in_data(0)  <= splt_data(0)(23 downto 14) & splt_data(0)(11 downto 2);                    
                    vid_in_ce(1)    <= iVID_IN_CE(0);
                    vid_in_fvh(1)   <= splt_fvh;
                    vid_in_data(1)  <= splt_data(1)(23 downto 14) & splt_data(1)(11 downto 2);
                    vid_in_ce(2)    <= iVID_IN_CE(0);
                    vid_in_fvh(2)   <= splt_fvh;
                    vid_in_data(2)  <= splt_data(2)(23 downto 14) & splt_data(2)(11 downto 2);
                    vid_in_ce(3)    <= iVID_IN_CE(0);
                    vid_in_fvh(3)   <= splt_fvh;
                    vid_in_data(3)  <= splt_data(3)(23 downto 14) & splt_data(3)(11 downto 2);     
                    vid_in_alpha    <= splt_alpha;               
                else
                    -- each input occupies each processing channel, support SD/HD/3G only (10b bus for non-4K format)
                    vid_in_ce(0)    <= iVID_IN_CE(0);
                    vid_in_fvh(0)   <= iVID_IN_FVH(0);
                    vid_in_data(0)  <= iVID_IN_DATA(0)(19 downto 0);  
                    vid_in_alpha(0) <= iVID_IN_ALPHA(0)(9 downto 0);                  
                    vid_in_ce(1)    <= iVID_IN_CE(1);
                    vid_in_fvh(1)   <= iVID_IN_FVH(1);
                    vid_in_data(1)  <= iVID_IN_DATA(1)(19 downto 0);
                    vid_in_alpha(1) <= iVID_IN_ALPHA(1)(9 downto 0);     
                    vid_in_ce(2)    <= iVID_IN_CE(2);
                    vid_in_fvh(2)   <= iVID_IN_FVH(2);
                    vid_in_data(2)  <= iVID_IN_DATA(2)(19 downto 0);
                    vid_in_alpha(2) <= iVID_IN_ALPHA(2)(9 downto 0);     
                    vid_in_ce(3)    <= iVID_IN_CE(3);
                    vid_in_fvh(3)   <= iVID_IN_FVH(3);
                    vid_in_data(3)  <= iVID_IN_DATA(3)(19 downto 0);
                   vid_in_alpha(3)  <= iVID_IN_ALPHA(3)(9 downto 0);     
                end if;                
            end if;
        end process;
    end generate spliting_4K;           
    
    non_4K_path:if (gSUPPORT_4K='0') generate
        vid_in_ce(0)    <= iVID_IN_CE(0);
        vid_in_fvh(0)   <= iVID_IN_FVH(0);
        vid_in_data(0)  <= iVID_IN_DATA(0)(19 downto 0);
        vid_in_alpha(0) <= iVID_IN_ALPHA(0)(9 downto 0);
        vid_in_ce(1)    <= iVID_IN_CE(1);
        vid_in_fvh(1)   <= iVID_IN_FVH(1);
        vid_in_data(1)  <= iVID_IN_DATA(1)(19 downto 0);
        vid_in_alpha(1) <= iVID_IN_ALPHA(1)(9 downto 0);
        vid_in_ce(2)    <= iVID_IN_CE(2);
        vid_in_fvh(2)   <= iVID_IN_FVH(2);
        vid_in_data(2)  <= iVID_IN_DATA(2)(19 downto 0);
        vid_in_alpha(2) <= iVID_IN_ALPHA(2)(9 downto 0);
        vid_in_ce(3)    <= iVID_IN_CE(3);
        vid_in_fvh(3)   <= iVID_IN_FVH(3);
        vid_in_data(3)  <= iVID_IN_DATA(3)(19 downto 0);
        vid_in_alpha(3) <= iVID_IN_ALPHA(3)(9 downto 0);
    end generate;
    
    ----------------------------------------------------------------------------------
    -- Chromaticity Processing
    ----------------------------------------------------------------------------------
    chromaticity_grp: for i in 0 to 3 generate
    chromaticity_ch: if (gVID_CH_EN(i)='1') generate

        -- YC to GBR
        ycbcr2gbr_proc_isnt: entity work.ycbcr2gbr_proc
        generic map(
            gCAL_BITS   => gCAL_BITS
            )
        port map(
            iVID_CLK    => iVID_CLK,
            iVID_CE     => vid_in_ce(i),
            iVID_FVH    => vid_in_fvh(i),
            iVID_YC     => vid_in_data(i),
            oVID_CE     => vid_gbrS_ce(i),
            oVID_FVH    => vid_gbrS_fvh(i),
            oVID_GBR    => vid_gbrS_data(i),
            -- Control
            iBYPASS     => proc_bypass,
            iLUT_EN     => lut_gbrS_en,
            iCLIP_DOWN  => clip_down,       --2025/07/18  CW add
            iCLIP_UP    => clip_up,         --2025/07/18  CW add
            -- YC2RGB Coff
            iCOEFF      => coeff_yc2gbr,
            -- LUT Coff
            iLUT_CLK    => lut_clk,
            iLUT_WEN    => lut_gbrS_wen,
            iLUT_WADDR  => lut_gbrS_waddr,
            iLUT_WDATA  => lut_gbrS_wdata
        );
                
        -- R'G'B'(source) to R'G'B' (destination)
--        gbr_S2D_inst: entity work.yuv2gbr
--        generic map(
--            gUV_SIGNED  => '0'      -- signed for UV matrix; unsigned for normal matrix
--            )
--        port map(
--            iBYPASS     => gbr_S2D_bypass,
--            iCOEFF      => coeff_S2D,
--            iVID_CLK    => iVID_CLK,
--            iVID_CE     => vid_gbrS_ce(i),
--            iVID_FVH    => vid_gbrS_fvh(i),
--            iVID_YUV    => vid_gbrS_data(i),
--            oVID_FVH    => vid_gbrD_fvh(i),
--            oVID_GBR    => vid_gbrD_data(i)
--        );
--        vid_gbrD_ce(i)  <= vid_gbrS_ce(i);

-- Add module lut3d_rgb_optimized to support 3D lut.    2025/03/04  CW
--        lut3d_rgb_inst: entity  work.lut3d_rgb_optimized
--        port map(
--            -- 系统接口
--            clk         => iVID_CLK,
--            iBYPASS     => lut_3d_bypass,
--            -- 视频输入接口
--            iVID_CE     => vid_gbrS_ce(i),
--            iVID_FVH    => vid_gbrS_fvh(i),
--            r_in        => vid_gbrS_data(i)(11 downto 2),
--            g_in        => vid_gbrS_data(i)(35 downto 26),
--            b_in        => vid_gbrS_data(i)(23 downto 14),
--            -- 视频输出接口
--            oVID_CE     => vid_3d_ce(i),
--            oVID_FVH    => vid_3d_fvh(i),
--            r_out       => vid_3d_r_data(i),
--            g_out       => vid_3d_g_data(i),
--            b_out       => vid_3d_b_data(i),
--            -- BRAM初始化接口
--            init_addr   => lut_3d_waddr(12 downto 0),   -- 15bit地址空间
--            init_data   => lut_3d_wdata(29 downto 0),   -- 30bit数据(RGB各10bit)
--            init_clk    => lut_clk,                     -- 写使能
--            init_we     => lut_3d_wen,                  -- 写使能
--            init_bsel   => lut_3d_waddr(15 downto 13)   -- BRAM块选择(0-7)
            
--        );

--        vid_gbrD_ce(i)      <= vid_3d_ce(i);
--        vid_gbrD_fvh(i)     <= vid_3d_fvh(i);
--        vid_gbrD_data(i)    <= (vid_3d_g_data(i) & "00" & vid_3d_b_data(i) & "00" & vid_3d_r_data(i) & "00");

        
        -- GBR to YC
--        gbr2ycbcr_proc_inst: entity work.gbr2ycbcr_proc
--        generic map(
--            gCAL_BITS   => gCAL_BITS
--            )
--        port map(
--            iVID_CLK    => iVID_CLK,
--            iVID_CE     => vid_gbrD_ce(i),
--            iVID_FVH    => vid_gbrD_fvh(i),
--            iVID_GBR    => vid_gbrD_data(i),
--            oVID_CE     => vid_proc_ce(i),
--            oVID_FVH    => vid_proc_fvh(i), 
--            oVID_YC     => vid_proc_data(i),
--            -- Control
--            iBYPASS     => proc_bypass,
--            iCLIP_EN    => out_clip_en,
--            iLUT_EN     => lut_gbrD_en,
--            -- YC2RGB Coff
--            iCOEFF      => coeff_gbr2yc,
--            -- LUT Coff
--            iLUT_CLK    => lut_clk,
--            iLUT_WEN    => lut_gbrD_wen,
--            iLUT_WADDR  => lut_gbrD_waddr,
--            iLUT_WDATA  => lut_gbrD_wdata
--        );
        
    end generate chromaticity_ch;
    end generate chromaticity_grp;

-- Add UHD2HD Downscaler init interface and bypass control .    2025/03/18  CW           
    UHD2HD_Downscaler_inst: entity work.UHD2HD_Downscaler
          port map(
            clk_150MHz    => iVID_CLK,
            reset         => '0',
            vid_std       => iVID_IN_STD(0),
            -- 输入接口
            din_valid     => vid_gbrS_ce(0),
            fvh_in        => vid_gbrS_fvh(0),  -- 输入同步信号[F,V,H]
            pixel0_rgb    => (vid_gbrS_data(0)(11 downto 0)) & (vid_gbrS_data(0)(35 downto 24)) & (vid_gbrS_data(0)(23 downto 12)), 
            pixel1_rgb    => (vid_gbrS_data(1)(11 downto 0)) & (vid_gbrS_data(1)(35 downto 24)) & (vid_gbrS_data(1)(23 downto 12)), 
            pixel2_rgb    => (vid_gbrS_data(2)(11 downto 0)) & (vid_gbrS_data(2)(35 downto 24)) & (vid_gbrS_data(2)(23 downto 12)), 
            pixel3_rgb    => (vid_gbrS_data(3)(11 downto 0)) & (vid_gbrS_data(3)(35 downto 24)) & (vid_gbrS_data(3)(23 downto 12)), 
            -- 输出接口
            oHD_STD       => uhd2hd_std,
            dout_valid    => uhd2hd_ce,
            fvh_out       => uhd2hd_fvh,   -- 输出同步信号[F,V,H]
            dout_rgb      => dout_rgb_temp--(uhd2hd_r_data & uhd2hd_g_data & uhd2hd_b_data)
          );

        uhd2hd_r_data <= (dout_rgb_temp(35 downto 26) + dout_rgb_temp(25)) WHEN dout_rgb_temp(35 downto 26) /= "1111111111" ELSE dout_rgb_temp(35 downto 26);
        uhd2hd_g_data <= (dout_rgb_temp(23 downto 14) + dout_rgb_temp(13)) WHEN dout_rgb_temp(23 downto 14) /= "1111111111" ELSE dout_rgb_temp(23 downto 14);
        uhd2hd_b_data <= (dout_rgb_temp(11 downto 2) + dout_rgb_temp(1))  WHEN dout_rgb_temp(11 downto 2) /= "1111111111" ELSE dout_rgb_temp(11 downto 2);
--        uhd2hd_gbr  <= uhd2hd_g_data & uhd2hd_b_data & uhd2hd_r_data;

          
        lut3d_rgb_inst: entity  work.lut3d_rgb_optimized
        port map(
            -- 系统接口
            clk         => iVID_CLK,
            iBYPASS     => lut_3d_bypass,
            -- 视频输入接口
            iVID_CE     => uhd2hd_ce,
            iVID_FVH    => uhd2hd_fvh,
            r_in        => uhd2hd_r_data,
            g_in        => uhd2hd_g_data,
            b_in        => uhd2hd_b_data,
            -- 视频输出接口
            oVID_CE     => vid_3d_ce,
            oVID_FVH    => vid_3d_fvh,
            r_out       => vid_3d_r_data,
            g_out       => vid_3d_g_data,
            b_out       => vid_3d_b_data,
            -- BRAM初始化接口
            init_addr   => lut_3d_waddr(12 downto 0),   -- 15bit地址空间
            init_data   => lut_3d_wdata(29 downto 0),   -- 30bit数据(RGB各10bit)
            init_clk    => lut_clk,                     -- 写使能
            init_we     => lut_3d_wen,                  -- 写使能
            init_bsel   => lut_3d_waddr(15 downto 13)   -- BRAM块选择(0-7)
            
        );

        vid_3d_gbr <=  vid_3d_g_data & "00" & vid_3d_b_data & "00" & vid_3d_r_data & "00" ;        


        


        gbr2ycbcr_proc_hd: entity work.gbr2ycbcr_proc
        generic map(
            gCAL_BITS   => gCAL_BITS
            )
        port map(
            iVID_CLK    => iVID_CLK,
            iVID_CE     => vid_3d_ce,--uhd2hd_ce,
            iVID_FVH    => vid_3d_fvh,--uhd2hd_fvh,
            iVID_GBR    => vid_3d_gbr,--uhd2hd_gbr,
            oVID_CE     => hd_proc_ce,
            oVID_FVH    => hd_proc_fvh, 
            oVID_YC     => hd_proc_data,
            -- Control
            iBYPASS     => proc_bypass,
            iCLIP_EN    => out_clip_en,
            iLUT_EN     => lut_gbrD_en,
            -- YC2RGB Coff
            iCOEFF      => coeff_gbr2yc,
            -- LUT Coff
            iLUT_CLK    => lut_clk,
            iLUT_WEN    => lut_gbrD_wen,
            iLUT_WADDR  => lut_gbrD_waddr,
            iLUT_WDATA  => lut_gbrD_wdata
        );      
        
        oHDVID_FVH  <= hd_proc_fvh;
        oHDVID_CE   <= hd_proc_ce;       
        oHDVID_DATA <= hd_proc_data;
        oHDVID_STD  <= uhd2hd_std;
  
    -- align video data
    alpha_dly: for i in 0 to 3 generate
    alpha_delay_ch: if (gVID_CH_EN(i)='1') and (gVID_ALPHA_EN(0) = '1') generate   
        alpha_pipe_delay: entity work.pipe_delay
        generic map(
            gBUS_WID    => 10,
            gDELAYS     => 33
        )
        port map(
            iCLK        => iVID_CLK,
            iCLK_EN     => vid_in_ce(i),
            -- bus delay
            iDIN_BUS    => vid_in_alpha(i),
            oDOUT_BUS   => vid_proc_alpha(i),
            -- bit delay
            iDIN_BIT    => '0',
            oDOUT_BIT   => open
        );      
    end generate alpha_delay_ch;        
    end generate alpha_dly;  
    
    chromaticity_disable_grp: for i in 0 to 3 generate
    chromaticity_disable_ch: if (gVID_CH_EN(i)='0') generate
            vid_proc_ce(i)  <= vid_in_ce(i);
            vid_proc_fvh(i) <= vid_in_fvh(i);
            vid_proc_data(i)<= vid_in_data(i);
            vid_proc_alpha(i)<= vid_in_alpha(i);
    end generate chromaticity_disable_ch;
    end generate chromaticity_disable_grp;
    
    
    
    ----------------------------------------------------------------------------------
    -- 4K Bus Merging
    ----------------------------------------------------------------------------------
    merging_4K: if (gSUPPORT_4K='1') generate
        -- all the channels should be timing aligned
        bus_4k_merging: entity work.bus_4k_merging
        port map(
            iVID_CLK    => iVID_CLK,
            iVID_CE     => vid_proc_ce(0),
            iVID_FVH    => vid_proc_fvh(0),
            iVID_DATA   => vid_proc_data,
            iVID_ALPHA  => vid_proc_alpha,
            oMERG_FVH   => vid_merg_fvh,
            oMERG_DATA  => vid_merg_data,
            oMERG_ALPHA => vid_merg_alpha
        );
    end generate merging_4K;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_IN_STD(0)(8)='1') then
                vid_out_ce(0)   <= vid_proc_ce(0);
                vid_out_fvh(0)  <= vid_merg_fvh;
                vid_out_data(0) <= vid_merg_data;
                vid_out_alpha(0)<= vid_merg_alpha;
            else
                vid_out_ce(0)   <= vid_proc_ce(0);
                vid_out_fvh(0)  <= vid_proc_fvh(0);
                vid_out_data(0) <= conv_std_logic_vector(0,96-20) & vid_proc_data(0);
                vid_out_alpha(0)<= conv_std_logic_vector(0,48-10) & vid_proc_alpha(0);
            end if;
            
            vid_out_ce(1)   <= vid_proc_ce(1);
            vid_out_fvh(1)  <= vid_proc_fvh(1);
            vid_out_data(1) <= conv_std_logic_vector(0,96-20) & vid_proc_data(1);
            vid_out_alpha(1)<= conv_std_logic_vector(0,48-10) & vid_proc_alpha(1);
            
            vid_out_ce(2)   <= vid_proc_ce(2);
            vid_out_fvh(2)  <= vid_proc_fvh(2);
            vid_out_data(2) <= conv_std_logic_vector(0,96-20) & vid_proc_data(2);
            vid_out_alpha(2)<= conv_std_logic_vector(0,48-10) & vid_proc_alpha(2);
            
            vid_out_ce(3)   <= vid_proc_ce(3);
            vid_out_fvh(3)  <= vid_proc_fvh(3);
            vid_out_data(3) <= conv_std_logic_vector(0,96-20) & vid_proc_data(3);
            vid_out_alpha(3)<= conv_std_logic_vector(0,48-10) & vid_proc_alpha(3);
        end if;
    end process;   
    
    oVID_OUT_CE     <= iVID_IN_CE;
    oVID_OUT_DATA   <= iVID_IN_DATA;
    oVID_OUT_ALPHA  <= iVID_IN_ALPHA;
    oVID_OUT_FVH    <= iVID_IN_FVH;

--    oVID_OUT_CE     <= vid_out_ce when uhd2hd_en = '0' else iVID_IN_CE;
--    oVID_OUT_DATA   <= vid_out_data when uhd2hd_en = '0' else iVID_IN_DATA;
--    oVID_OUT_ALPHA  <= vid_out_alpha when uhd2hd_en = '0' else iVID_IN_ALPHA;
--    oVID_OUT_FVH    <= vid_out_fvh when uhd2hd_en = '0' else iVID_IN_FVH;

                        
end rtl;

