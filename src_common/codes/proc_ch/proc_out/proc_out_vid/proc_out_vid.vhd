--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/12/21  ZK          Initial version
--  1.2     2018/01/10  ZK          Add debug codes
--  1.3     2018/01/17  ZK          Support motion box module and add some debug codes
--  1.4     2018/01/25  ZK          Update vid_generator/video_info to support 4K interface
--                                  Generate 13.5M clock enable for vid_generator at SD standard
--  1.5     2018/02/01  ZK          Multiplex iPROC_OUT_VID_DATA to oVID_DATA directly for 4K formats
--  1.6     2018/02/05  ZK          Multiplex vid_gen_ce_out/vid_gen_fvh_out to support Quad Link SQ mode
--  1.7     2018/03/07  ZK          Remove unused comments
--  1.8     2018/03/13  ZK          Support phase control
--  1.9     2018/04/04  ZK          Add port iPROC_OUT_VID_CE for aligning to iPROC_OUT_VID_DATA
--  1.10    2018/04/14  ZK          Simplify the processing path and support VBLK cropping and extending for 525i
--  1.11    2018/07/17  ZK          Add module video_legalization and port iVID_CLIP_EN
--  1.12    2018/08/06  ZK          Add port iSTD_4K in video_legalization
--  1.13    2018/12/14  ligx        set port iVID_FORCE_BLK of vid_generator to '0'   
--  1.14    2019/03/27  ligx        Add port oVID_ALPHA 
--  1.15    2019/04/28  ligx        Add generic gSUPPORT_ALPHA   
--  1.16    2019/11/14  ligx        Add port iCHECK_FAIL_FLAG 
--  1.17    2020/02/18  ligx        Corrected fill not aligning with key
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.smpte_pkg_conv.all;
use work.array_data_pkg.all;

entity proc_out_vid is
generic(
    gSUPPORT_4K         : std_logic:='0';
    gSUPPORT_ALPHA      : std_logic:='0'
    );
port (
    -- General
    iSYS_RESET          : in    std_logic;
    iPROC_CLK150M       : in    std_logic;                      -- proc clock 150MHz or higher
    iPROC_VID_CE        : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    iVID_PPS_IN         : in    std_logic_vector(1 downto 0);   -- b0 for integer rate; b1 for fractional rate 
    -- Controls & Status
    iVID_STD            : in    std_logic_vector(8 downto 0);
    iVID_PHASE_LINE     : in    std_logic_vector(11 downto 0);
    iVID_PHASE_PIXEL    : in    std_logic_vector(12 downto 0);
    iVID_CLIP_EN        : in    std_logic;
    iCHECK_FAIL_FLAG    : in    std_logic;                      -- licensed
    -- External Timing
    iVID_FOLLOW_EXT     : in    std_logic;                      -- '1' to use external timing for this proc channel
    iVID_CE_EXT         : in    std_logic;                      -- external timing
    iVID_FVH_EXT        : in    std_logic_vector(2 downto 0);
    oVID_CE_INT         : out   std_logic;                      -- internal timing
    oVID_FVH_INT        : out   std_logic_vector(2 downto 0);
    -- Interface between frame buffer
    oPROC_OUT_VID_CLK   : out   std_logic;
    oPROC_OUT_VID_CE    : out   std_logic;                      -- 13M5/74M/148M
    oPROC_OUT_VID_FVH   : out   std_logic_vector(2 downto 0);
    oPROC_OUT_VID_STD   : out   std_logic_vector(8 downto 0);
    iPROC_OUT_VID_CE    : in    std_logic;
    iPROC_OUT_VID_DATA  : in    std_logic_vector(95 downto 0);
    iPROC_OUT_VID_ALPHA : in    std_logic_vector(47 downto 0);  
    iPROC_OUT_VID_FVH   : in    std_logic_vector(2 downto 0);
    -- Video Output
    oVID_CE             : out   std_logic;                      -- 27M/74M/148M
    oVID_DATA           : out   std_logic_vector(95 downto 0);  
    oVID_ALPHA          : out   std_logic_vector(47 downto 0); --used lower 40b
    oVID_FVH            : out   std_logic_vector(2 downto 0)
);
end proc_out_vid;

architecture rtl of proc_out_vid is

    signal vid_std_sd           : std_logic;
    signal vid_std_hd           : std_logic;
    signal vid_std_3g           : std_logic;
    signal vid_std_4kl          : std_logic;
    signal vid_std_4kh          : std_logic;
    signal vid_std_4k           : std_logic;
    signal vid_rate_int         : std_logic;
    
    signal vid_gen_ce           : std_logic;
    signal vid_gen_ce_out_int   : std_logic;
    signal vid_gen_fvh_out_int  : std_logic_vector(2 downto 0);
    signal vid_gen_ce_out       : std_logic;
    signal vid_gen_fvh_out      : std_logic_vector(2 downto 0);
    signal vid_gen_phase_rst    : std_logic;
    signal vid_gen_phase_line   : std_logic_vector(11 downto 0);
    signal vid_gen_phase_pixel  : std_logic_vector(12 downto 0);
    
    signal vid_clip_ce          : std_logic;
    signal vid_clip_vdin        : std_logic_vector(95 downto 0);
    signal vid_clip_adin        : std_logic_vector(47 downto 0);
    signal vid_clip_fvhin       : std_logic_vector(2 downto 0);
    signal vid_clip_vdout       : std_logic_vector(95 downto 0);
    signal vid_clip_adout       : std_logic_vector(47 downto 0);
    signal vid_clip_fvhout      : std_logic_vector(2 downto 0);
    signal vid_clip_fvhout_d1   : std_logic_vector(2 downto 0);
    signal vid_clip_vdout_d1    : std_logic_vector(95 downto 0);
    signal vid_fvh_out          : std_logic_vector(2 downto 0);
    signal vid_data_out         : std_logic_vector(95 downto 0);
    
    signal vid_alpha_contrc_in  : tD10_x4;
    signal vid_alpha_contrc_out : tD10_x4;
    signal vid_alpha_contrc     : std_logic_vector(39 downto 0);
                    
    signal vid_trs_emb_ce       : std_logic;
    signal vid_trs_emb_vdin     : std_logic_vector(95 downto 0);
    signal vid_trs_emb_adin     : std_logic_vector(47 downto 0);
    signal vid_trs_emb_fvhin    : std_logic_vector(2 downto 0);
    signal vid_trs_emb_vdout    : std_logic_vector(95 downto 0);
    signal vid_trs_emb_adout    : std_logic_vector(47 downto 0); 
    signal vid_trs_emb_fvhout   : std_logic_vector(2 downto 0);
    signal vid_trs_emb_ydin     : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_cdin     : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_ydout    : std_logic_vector(9 downto 0); 
    signal vid_trs_emb_cdout    : std_logic_vector(9 downto 0); 
        
    signal vid_sd10b_ce         : std_logic;
    signal vid_sd10b_data       : std_logic_vector(9 downto 0); 
    signal vid_sd10b_alpha      : std_logic_vector(9 downto 0);
    signal vid_sd10b_fvh        : std_logic_vector(2 downto 0);
    signal vid_crrct_fvh        : std_logic_vector(2 downto 0); 
    signal vid_crrct_data       : std_logic_vector(19 downto 0); 
    signal vid_sd_fvh           : std_logic_vector(2 downto 0); 
    signal vid_sd_data          : std_logic_vector(9 downto 0); 
    signal vid_sd_alpha         : std_logic_vector(9 downto 0); 
        
    signal vid_gen_pxl_cnt      : std_logic_vector(11 downto 0);
    signal vid_trs_pxl_cntin    : std_logic_vector(11 downto 0);
    signal vid_trs_pxl_cntout   : std_logic_vector(11 downto 0);
    signal vid_info_pxl_cnt     : std_logic_vector(11 downto 0);
    
    attribute mark_debug        : string;
--    attribute mark_debug of vid_gen_ce_out_int  : signal is "true";
--    attribute mark_debug of vid_gen_fvh_out_int : signal is "true";
--    attribute mark_debug of vid_gen_ce_out      : signal is "true";
--    attribute mark_debug of vid_gen_fvh_out     : signal is "true";
    
--    attribute mark_debug of iPROC_OUT_VID_CE    : signal is "true";
--    attribute mark_debug of iPROC_OUT_VID_FVH   : signal is "true";
--    attribute mark_debug of iPROC_OUT_VID_DATA  : signal is "true";
--    attribute mark_debug of vid_clip_adin  : signal is "true"; 
--    attribute mark_debug of vid_clip_adout  : signal is "true"; 
--    attribute mark_debug of vid_alpha_clip_in  : signal is "true"; 
--    attribute mark_debug of vid_sd10b_ce        : signal is "true";
--    attribute mark_debug of vid_sd10b_fvh       : signal is "true";
--    attribute mark_debug of vid_sd10b_data      : signal is "true";
--    attribute mark_debug of vid_trs_emb_ce      : signal is "true";
--    attribute mark_debug of vid_trs_emb_fvhin   : signal is "true";
--    attribute mark_debug of vid_trs_emb_ydin    : signal is "true";
--    attribute mark_debug of vid_trs_emb_cdin    : signal is "true";
--    attribute mark_debug of vid_trs_emb_fvhout  : signal is "true";
--    attribute mark_debug of vid_trs_emb_ydout   : signal is "true";
--    attribute mark_debug of vid_trs_emb_cdout   : signal is "true";
        
begin
    
    -----------------------------------------------------------
    -- Output Video Timing Generation
    -----------------------------------------------------------
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_hd  <= vidStd_is_rate_HD(iVID_STD);
    vid_std_3g  <= vidStd_is_rate_3Gb(iVID_STD);
    vid_std_4kl <= vidStd_is_rate_6Gb(iVID_STD) and gSUPPORT_4K;
    vid_std_4kh <= vidStd_is_rate_12Gb(iVID_STD) and gSUPPORT_4K;
    vid_std_4k  <= vid_std_4kl or vid_std_4kh;
    vid_rate_int<= vidStd_is_framerate_whole(iVID_STD);
    
    vid_ce_mux_inst: entity work.vid_ce_mux
    port map(
        iVID_STD        => iVID_STD,
        iSD_BUS_20b     => '1',      -- '0' select 27MHz for SD; '1' select 13.5MHz for SD
        iCLK_150M       => iPROC_CLK150M,
        iVID_CE_CLK150M => iPROC_VID_CE,
        oVID_CE_MUX_OUT => vid_gen_ce
    );
    
    -- phase control
    vid_phase_ctrl: entity work.vid_pps2frmrst
    generic map(
        gPHASE_WND  => 4,       -- phase window to tolerate the jitter of iPPS_IN
        gSD_BUS_20b => '1'      -- '1' for 20b SD (iVID_CE is 13.5MHz)
        )
    port map(
        iPPS_IN     => iVID_PPS_IN,     -- b0 for integer rate; b1 for fractional rate
        iVID_CLK    => iPROC_CLK150M,
        iVID_CE     => vid_gen_ce,
        iVID_STD    => iVID_STD,
        oVID_FRST   => vid_gen_phase_rst
    );
    
    vid_gen_phase_line  <= iVID_PHASE_LINE + '1';   -- line phase should start from 1
    vid_gen_phase_pixel <= iVID_PHASE_PIXEL;        
    vid_timing_gen: entity work.vid_generator
    generic map(
        gSD525_MODE     => '0',     -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b     => '1',
        gSUPPORT_4K     => gSUPPORT_4K,
        gMOTION_BOX_EN  => '0'
        )
    port map( 
        -- inputs   
        iVID_CLK        => iPROC_CLK150M,
        iVID_CE_SEL     => '0',                     -- '0': use iCLK_EN_IN; '1': use internal freerun enable
        iVID_CE         => vid_gen_ce,              -- Must be 13M5 for SD, no matter the setting of gSD_BUS_20b 
        iVID_STD        => iVID_STD,
        iVID_MODE       => (others=>'0'),
        iVID_FORCE_BLK  => '0',
        iPHASE_RST      => vid_gen_phase_rst,
        iPHASE_LINE     => vid_gen_phase_line,
        iPHASE_PIXEL    => vid_gen_phase_pixel,
        -- outputs  
        oVID_CE         => vid_gen_ce_out_int,      -- 74M/148M for HD/3G, 13.5M/27M for SD based on gSD_BUS_20b
        oVID_FVH        => vid_gen_fvh_out_int,     -- H: active low for active video pixel
        oVID_DATA       => open,
        oVID_ALPHA      => open
    );
    oVID_CE_INT     <= vid_gen_ce_out_int;
    oVID_FVH_INT    <= vid_gen_fvh_out_int;
        
    process(iPROC_CLK150M)
    begin
        if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
            if (iVID_FOLLOW_EXT='1') then
                vid_gen_ce_out  <= iVID_CE_EXT;
                vid_gen_fvh_out <= iVID_FVH_EXT;
            else
                vid_gen_ce_out  <= vid_gen_ce_out_int;
                vid_gen_fvh_out <= vid_gen_fvh_out_int;
            end if;
        end if;
    end process;
    oPROC_OUT_VID_CLK   <= iPROC_CLK150M;
    oPROC_OUT_VID_CE    <= vid_gen_ce_out;          -- 13M5/74M/148M
    oPROC_OUT_VID_FVH   <= vid_gen_fvh_out;
    oPROC_OUT_VID_STD   <= iVID_STD;

    -----------------------------------------------------------
    -- Buffer Output
    -----------------------------------------------------------
    -- Data Legalization
    vid_clip_ce     <= iPROC_OUT_VID_CE;
    vid_clip_vdin   <= iPROC_OUT_VID_DATA;
    vid_clip_adin   <= iPROC_OUT_VID_ALPHA;
    vid_clip_fvhin  <= iPROC_OUT_VID_FVH;
    video_legalization_inst: entity work.video_legalization
    port map(
        iCLIP_EN    => iVID_CLIP_EN,
        iSTD_4K     => vid_std_4k,
        iCLK        => iPROC_CLK150M,
        iCLK_EN     => vid_clip_ce,                      -- 13.5M/74M/148M
        iVID_FVH    => vid_clip_fvhin,
        iVID_IN     => vid_clip_vdin,
        iALPHA_IN   => vid_clip_adin,
        iSE_CHECK_FAIL => iCHECK_FAIL_FLAG,
        oVID_FVH    => vid_clip_fvhout,
        oVID_OUT    => vid_clip_vdout,
        oALPHA_OUT  => vid_clip_adout
    );
    
    support_alpha: if (gSUPPORT_ALPHA = '1') generate
    vid_alpha_contrc_in(0)    <= vid_clip_adout(39 downto 30);
    vid_alpha_contrc_in(1)    <= vid_clip_adout(29 downto 20);
    vid_alpha_contrc_in(2)    <= vid_clip_adout(19 downto 10);
    vid_alpha_contrc_in(3)    <= vid_clip_adout(9 downto 0);
    
    alpha_contract_gen: for i in 0 to 3 generate
    --contract alpha value from x"000"-x"3ff" to x"040"-x"3ac"
    --delay 2 iVID_EN
    alpha_contract_inst : entity work.alpha_contract
    port map(
        iVID_CLK        => iPROC_CLK150M,
        iVID_EN         => vid_clip_ce,
        iVID_DATA       => vid_alpha_contrc_in(i),      --3G/HD/SD 20b
        oALPHA          => vid_alpha_contrc_out(i)
    );
    end generate alpha_contract_gen;
    
    vid_alpha_contrc    <= vid_alpha_contrc_out(0)&vid_alpha_contrc_out(1)&vid_alpha_contrc_out(2)&vid_alpha_contrc_out(3);    
    end generate support_alpha;
    
    --delya two clocks to align with alpha
    process(iPROC_CLK150M)
    begin
        if(iPROC_CLK150M'event and iPROC_CLK150M='1') then
            if(vid_clip_ce = '1') then
                vid_clip_fvhout_d1  <= vid_clip_fvhout;
                vid_fvh_out         <= vid_clip_fvhout_d1;
                
                vid_clip_vdout_d1   <= vid_clip_vdout;
                vid_data_out        <= vid_clip_vdout_d1;
            end if;
        end if;
    end process;
    
    
    -- SD Processing: 20b to 10b conversion
    sd_20b_10b:entity work.SD20TO10BIT
    port map(
        iCLK_VID        => iPROC_CLK150M,
        iCLK_EN         => vid_clip_ce,
        iVID_FVH        => vid_fvh_out,
        iVID_DATA       => vid_data_out(19 downto 0),
        iVID_ALPHA      => vid_alpha_contrc(9 downto 0),
        oDATA_EN        => vid_sd10b_ce,
        oVID_FVH        => vid_sd10b_fvh,
        oVID_DATA       => vid_sd10b_data,
        oVID_ALPHA      => vid_sd10b_alpha
    );
    -- SD525 VBLK correction (modify to 487 lines)
    sd525_vblk_crrct_inst: entity work.sd525_vblk_crrct
    generic map(
        gVBLK_MODE  => '1',
        gDATA_WIDTH => 20
        )
    port map(
        iVID_CLK    => iPROC_CLK150M,
        iVID_CE     => vid_sd10b_ce,
        iVID_FVH    => vid_sd10b_fvh,
        iVID_DATA   => (vid_sd10b_alpha & vid_sd10b_data),
        oVID_FVH    => vid_crrct_fvh,
        oVID_DATA   => vid_crrct_data
    );
    vid_sd_fvh  <= vid_crrct_fvh;
    vid_sd_data <= vid_crrct_data(9 downto 0);
    vid_sd_alpha<= vid_crrct_data(19 downto 10);
    
    -- Video TRS Embed
    process(iPROC_CLK150M)
    begin
        if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
            if (vid_std_sd='1') then
                vid_trs_emb_ce      <= vid_sd10b_ce;
                vid_trs_emb_vdin    <= conv_std_logic_vector(0,96-20) & vid_sd_data & vid_sd_data;
                vid_trs_emb_adin    <= conv_std_logic_vector(0,48-10) & vid_sd_alpha;
                vid_trs_emb_fvhin   <= vid_sd_fvh;
            else
                vid_trs_emb_ce      <= vid_clip_ce;
                vid_trs_emb_vdin    <= vid_data_out;
                vid_trs_emb_adin    <= x"00"&vid_alpha_contrc;
                vid_trs_emb_fvhin   <= vid_fvh_out;
            end if;
        end if;
    end process;   
    
    vid_trs_emb_inst: entity work.vid_trs_emb
    generic map(
        gSD_BUS_20b     => '0'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
    port map(
        iVID_CLK        => iPROC_CLK150M,
        iVID_CE         => vid_trs_emb_ce,          -- 13.5M/74M/148M
        iVID_DATA       => vid_trs_emb_vdin,
        iVID_ALPHA      => vid_trs_emb_adin,
        iVID_FVH        => vid_trs_emb_fvhin,      -- H: active low for active video pixel
        iVID_STD_4K     => vid_std_4k,
        iVID_STD_SD     => vid_std_sd,
        oVID_DATA       => vid_trs_emb_vdout,
        oVID_ALPHA      => vid_trs_emb_adout, 
        oVID_FVH        => vid_trs_emb_fvhout
    );
    oVID_CE     <= vid_trs_emb_ce;
    oVID_DATA   <= vid_trs_emb_vdout;
    oVID_ALPHA  <= vid_trs_emb_adout;
    oVID_FVH    <= vid_trs_emb_fvhout;
    
    -----------------------------------------------------------
    -- debug
    -----------------------------------------------------------
    vid_trs_emb_ydin    <= vid_trs_emb_vdin(19 downto 10);
    vid_trs_emb_cdin    <= vid_trs_emb_vdin(9 downto 0);
    vid_trs_emb_ydout   <= vid_trs_emb_vdout(19 downto 10);
    vid_trs_emb_cdout   <= vid_trs_emb_vdout(9 downto 0);
    
    process(iPROC_CLK150M)
    begin
        if (iPROC_CLK150M'event and iPROC_CLK150M='1') then
            if (vid_gen_ce_out='1') then
                if (vid_gen_fvh_out(0)='1') then
                    vid_gen_pxl_cnt     <= (others=>'0');
                else
                    vid_gen_pxl_cnt     <= vid_gen_pxl_cnt + '1';
                end if;
            end if;
            
            if (vid_trs_emb_ce='1') then
                if (vid_trs_emb_fvhin(0)='1') then
                    vid_trs_pxl_cntin   <= (others=>'0');
                else
                    vid_trs_pxl_cntin   <= vid_trs_pxl_cntin + '1';
                end if;
                if (vid_trs_emb_fvhout(0)='1') then
                    vid_trs_pxl_cntout  <= (others=>'0');
                else
                    vid_trs_pxl_cntout  <= vid_trs_pxl_cntout + '1';
                end if;
            end if;
        end if;
    end process;
    
end rtl;
