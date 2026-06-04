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
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;
use work.chromaticity_pkg.all;
use work.MatrixMultPkg.all;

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
    iHDR2SDR_EN         : in    std_logic;
    iSDR2HDR_EN         : in    std_logic;
    iPQ2HLG_EN          : in    std_logic;
    oVID_OUT_CE         : out   tD1_x4;
    oVID_OUT_DATA       : out   tD96_x4;
    oVID_OUT_ALPHA      : out   tD48_x4;
    oVID_OUT_FVH        : out   tD3_x4;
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
    
    signal vid_gbr_sdr_ce   : tD1_x4;
    signal vid_gbr_sdr_fvh  : tD3_x4;
    signal vid_gbr_sdr_data : tD36_x4;
    signal hdr_sdr_bypass   : tD2_x4;
    
    signal vid_gbrD_ce      : tD1_x4;
    signal vid_gbrD_fvh     : tD3_x4;
    signal vid_gbrD_data    : tD36_x4;
    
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
     
begin
    
    ----------------------------------------------------------------------------------
    -- Paramters
    ----------------------------------------------------------------------------------  
    proc_bypass     <= iCHROMA_PROC_CTRL.proc_bypass;
    out_clip_en     <= iCHROMA_PROC_CTRL.out_clip_en;
    lut_gbrS_en     <= iCHROMA_PROC_CTRL.lut_gbrS_en;
    gbr_S2D_en      <= iCHROMA_PROC_CTRL.gbr_S2D_en;
    gbr_S2D_bypass  <= proc_bypass or (not gbr_S2D_en);
    lut_gbrD_en     <= iCHROMA_PROC_CTRL.lut_gbrD_en;
        
    lut_clk         <= iREG_CLK;
    lut_gbrS_wen    <= iCHROMA_PROC_CTRL.lut_gbrS_wen;
    lut_gbrS_waddr  <= iCHROMA_PROC_CTRL.lut_gbrS_waddr;
    lut_gbrS_wdata  <= iCHROMA_PROC_CTRL.lut_gbrS_wdata;
    lut_gbrD_wen    <= iCHROMA_PROC_CTRL.lut_gbrD_wen;
    lut_gbrD_waddr  <= iCHROMA_PROC_CTRL.lut_gbrD_waddr;
    lut_gbrD_wdata  <= iCHROMA_PROC_CTRL.lut_gbrD_wdata;
    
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
            iHDR2SDR_EN => iHDR2SDR_EN,
            iPQ2HLG_EN  => iPQ2HLG_EN,
            -- YC2RGB Coff
            iCOEFF      => coeff_yc2gbr,
            -- LUT Coff
            iLUT_CLK    => lut_clk,
            iLUT_WEN    => lut_gbrS_wen,
            iLUT_WADDR  => lut_gbrS_waddr,
            iLUT_WDATA  => lut_gbrS_wdata
        );
        
        -- R'G'B'(source) to R'G'B' (destination)
        gbr_S2D_inst: entity work.yuv2gbr
        generic map(
            gUV_SIGNED  => '0'      -- signed for UV matrix; unsigned for normal matrix
            )
        port map(
            iBYPASS     => gbr_S2D_bypass,
            iCOEFF      => coeff_S2D,
            iVID_CLK    => iVID_CLK,
            iVID_CE     => vid_gbrS_ce(i),
            iVID_FVH    => vid_gbrS_fvh(i),
            iVID_YUV    => vid_gbrS_data(i),
            oVID_FVH    => vid_gbrD_fvh(i),
            oVID_GBR    => vid_gbrD_data(i)
        );
        vid_gbrD_ce(i)  <= vid_gbrS_ce(i);
        
        -- GBR to YC
        gbr2ycbcr_proc_inst: entity work.gbr2ycbcr_proc
        generic map(
            gCAL_BITS   => gCAL_BITS
            )
        port map(
            iVID_CLK    => iVID_CLK,
            iVID_CE     => vid_gbrD_ce(i),
            iVID_FVH    => vid_gbrD_fvh(i),
            iVID_GBR    => vid_gbrD_data(i), 
            oVID_CE     => vid_proc_ce(i),
            oVID_FVH    => vid_proc_fvh(i), 
            oVID_YC     => vid_proc_data(i),
            -- Control
            iBYPASS     => proc_bypass,
            iCLIP_EN    => out_clip_en,
            iLUT_EN     => lut_gbrD_en,
            iSDR2HDR_EN => iSDR2HDR_EN,
            -- YC2RGB Coff
            iCOEFF      => coeff_gbr2yc,
            -- LUT Coff
            iLUT_CLK    => lut_clk,
            iLUT_WEN    => lut_gbrD_wen,
            iLUT_WADDR  => lut_gbrD_waddr,
            iLUT_WDATA  => lut_gbrD_wdata
        );
        
    end generate chromaticity_ch;
    end generate chromaticity_grp;
    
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
    
    oVID_OUT_CE     <= vid_out_ce;
    oVID_OUT_DATA   <= vid_out_data;
    oVID_OUT_ALPHA  <= vid_out_alpha;
    oVID_OUT_FVH    <= vid_out_fvh;
                        
end rtl;

