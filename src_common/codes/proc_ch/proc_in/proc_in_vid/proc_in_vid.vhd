--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/02/26  ZK          Initial version
--  1.2     2018/03/14  ZK          Modify the proc_vid_std to follow iBLACK_VID_STD
--  1.3     2018/04/09  ZK          Modify the ports in frmt_err
--  1.4     2018/04/16  ZK          Add generic parameter gSD525_MODE in two modules
--  1.5     2018/07/17  ZK          Add module video_legalization and port iVID_CLIP_EN
--  1.6     2018/08/06  ZK          Add port iSTD_4K in video_legalization
--  1.7     2018/10/12  ZK          Filter out UHD standard for frmt_err module
--  1.8     2019/02/13  ZK          Make black video phase to input video in a closed distance
--  1.9     2019/04/28  ligx        Add Alpha process
--  1.10    2019/05/09  ZK          Add port oPROC_VID_STD_MATCH
--  1.11    2020/02/18 ligx         Removed alpha extension
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;
use work.array_data_pkg.all;

entity proc_in_vid is
generic(
    gSUPPORT_4K         : std_logic:='0';
    gSUPPORT_ALPHA      : std_logic:='0'
    );
port (
    -- General
    iSYS_RESET          : in    std_logic;
    -- Video Inputs
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;                       -- 27M/74M/148M
    iVID_DATA           : in    std_logic_vector(95 downto 0);  -- 10b for SD; 20b for HD/3G; 80b for 4K
    iVID_ALPHA          : in    std_logic_vector(47 downto 0);
    iVID_PRES           : in    std_logic;
    iVID_STD            : in    std_logic_vector(8 downto 0);
    -- Quad Link 2SI multiplexed to UHD
    iQL2SI_EN           : in    std_logic;
    iQL2SI_UHD_CE       : in    std_logic;
    iQL2SI_UHD_DATA     : in    std_logic_vector(95 downto 0);
    iQL2SI_UHD_ALPHA    : in    std_logic_vector(47 downto 0);
    iQL2SI_UHD_PRES     : in    std_logic;
    iQL2SI_UHD_STD      : in    std_logic_vector(8 downto 0);
    -- Black Signals Generator
    iBLACK_VID_STD      : in    std_logic_vector(8 downto 0);
    iBLACK_VID_CE_GRP   : in    std_logic_vector(7 downto 0);
    -- Video Legalization
    iVID_CLIP_EN        : in    std_logic;
    -- Video Outputs
    oPROC_VID_CE        : out   std_logic;                       -- 13M5/74M/148M
    oPROC_VID_DATA      : out   std_logic_vector(95 downto 0);
    oPROC_VID_ALPHA     : out   std_logic_vector(47 downto 0);    
    oPROC_VID_FVH       : out   std_logic_vector(2 downto 0);
    oPROC_VID_PRES      : out   std_logic;
    oPROC_VID_STD       : out   std_logic_vector(8 downto 0);
    oPROC_VID_STD_MATCH : out   std_logic;
    -- Error Status
    iFRMT_ERR_MASK      : in    std_logic_vector(3 downto 0);
    iFRMT_ERR_CLR       : in    std_logic;
    oFRMT_ERR_CNT       : out   std_logic_vector(15 downto 0);
    oFRMT_ERR_VALUE     : out   std_logic_vector(3 downto 0);
    oFRMT_ERR_FLAG      : out   std_logic
);
end proc_in_vid;

architecture rtl of proc_in_vid is

    signal sd_20b_ce            : std_logic;
    signal sd_20b_data          : std_logic_vector(19 downto 0);
    signal sd_20b_alpha         : std_logic_vector(9 downto 0);
    signal vid_conv_ce          : std_logic;
    signal vid_conv_data        : std_logic_vector(95 downto 0);
    signal vid_conv_alpha       : std_logic_vector(47 downto 0);

    signal black_vid_ce         : std_logic;
    signal black_gen_ce         : std_logic;
    signal black_gen_fvh        : std_logic_vector(2 downto 0);
    signal black_gen_data       : std_logic_vector(95 downto 0);
    signal black_vid_insert     : std_logic;
    signal black_vid_rst        : std_logic;
    signal vid_prtc_ce          : std_logic;
    signal vid_prtc_data        : std_logic_vector(95 downto 0);
    signal vid_prtc_alpha       : std_logic_vector(47 downto 0);
        
    signal vid_info_ce          : std_logic;
    signal vid_info_din         : std_logic_vector(95 downto 0);
    signal vid_info_alphain     : std_logic_vector(47 downto 0);
    signal vid_info_dout        : std_logic_vector(95 downto 0);
    signal vid_info_alphaout    : std_logic_vector(47 downto 0);
    signal vid_info_fvh         : std_logic_vector(2 downto 0);
    signal vid_info_fvh_d1      : std_logic_vector(2 downto 0);
    signal vid_frm_st           : std_logic;
    signal vid_frm_st_d1        : std_logic;
    signal vid_frm_st_ext       : std_logic;
    
    signal vid_clip_fvh         : std_logic_vector(2 downto 0);
    signal vid_clip_dout        : std_logic_vector(95 downto 0);
    signal vid_clip_aout        : std_logic_vector(47 downto 0);
    signal vid_alpha_ext_in     : tD10_x4;
    signal vid_alpha_ext_out    : tD10_x4;
    
    signal vid_std_in           : std_logic_vector(8 downto 0);
    signal proc_ql2si           : std_logic;
    signal proc_vid_pres        : std_logic;
    signal proc_vid_std         : std_logic_vector(8 downto 0);
    signal proc_vid_std_sd      : std_logic;
    signal proc_vid_std_4k      : std_logic;
    signal proc_vid_std_p       : std_logic;
    signal proc_vid_ce          : std_logic;
    signal proc_vid_data        : std_logic_vector(95 downto 0);
    signal proc_vid_fvh         : std_logic_vector(2 downto 0); 
    
    attribute mark_debug    : string;     
--    attribute mark_debug of vid_info_alphaout    : signal is "true";
--    attribute mark_debug of vid_info_dout   : signal is "true";
--    attribute mark_debug of vid_info_fvh    : signal is "true";
--    attribute mark_debug of vid_alpha_ext_in    : signal is "true";   
begin    
    
    -----------------------------------------------------------
    -- Format Error Detection
    -----------------------------------------------------------
    -- video format error detection, support SD/HD/3G only
    frmt_err_inst: entity work.frmt_err
    generic map(
        gERR_EXT_WID    => 3    -- 2^(n-1) for extending error pulse
        )
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CLK_EN     => iVID_CE,
        iVID_DATA       => iVID_DATA(19 downto 0),
        iVID_STD        => ('0' & iVID_STD(7 downto 0)),    -- treat UHD standard as 3G
        iERR_MASK       => iFRMT_ERR_MASK,
        iERR_CNT_RST    => iFRMT_ERR_CLR,
        oERR_CNT        => oFRMT_ERR_CNT,
        oERR_VALUE      => oFRMT_ERR_VALUE,  -- Errors for F/V/SAV/EAV
        oERR_FLAG       => oFRMT_ERR_FLAG,
        -- Error Pulse Extension
        iREF_CLK        => '0',
        iTIMER_1MS      => '0',             -- one iREF_CLK clock high
        oERR_EXT        => open             -- Error extended
    );
       
    -----------------------------------------------------------
    -- Convert SD from 10b bus to 20b bus
    -----------------------------------------------------------
    sd_10to20_inst: entity work.SD10TO20BIT
    port map(
        iCLK_VID    => iVID_CLK,
        iDATA_EN    => iVID_CE,
        iVID_DATA   => iVID_DATA(9 downto 0),
        iVID_ALPHA  => iVID_ALPHA(9 downto 0),
        oCLK_EN     => sd_20b_ce,
        oVID_DATA   => sd_20b_data,
        oVID_ALPHA  => sd_20b_alpha
    );

    -----------------------------------------------------------
    -- Bus Multiplexing
    -----------------------------------------------------------    
    -- after black insertion, the standard should follow the settings instead of the detection, but we still keep the orignal presence info
    proc_ql2si      <= gSUPPORT_4K and iQL2SI_EN;  
    proc_vid_pres   <= iVID_PRES when proc_ql2si='0' else iQL2SI_UHD_PRES;
    vid_std_in      <= iVID_STD when proc_ql2si='0' else iQL2SI_UHD_STD;    
    black_vid_insert<= '1' when (proc_vid_pres='0' or vid_std_in/=iBLACK_VID_STD) else '0';
    proc_vid_std    <= iBLACK_VID_STD;
    proc_vid_std_sd <= proc_vid_std(5);
    proc_vid_std_4k <= proc_vid_std(8) and gSUPPORT_4K;
    proc_vid_std_p  <= not proc_vid_std(4);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (proc_ql2si='1') then
                vid_conv_ce     <= iQL2SI_UHD_CE;
                vid_conv_data   <= iQL2SI_UHD_DATA;
                vid_conv_alpha  <= x"00" & iQL2SI_UHD_ALPHA(47 downto 38) & iQL2SI_UHD_ALPHA(35 downto 26) &
                                   iQL2SI_UHD_ALPHA(23 downto 14) & iQL2SI_UHD_ALPHA(11 downto 2);                                   
            elsif (proc_vid_std_sd='1') then
                vid_conv_ce     <= sd_20b_ce;
                vid_conv_data   <= conv_std_logic_vector(0,96-20) & sd_20b_data;
                vid_conv_alpha  <= conv_std_logic_vector(0,48-10) & sd_20b_alpha; --b9:b0
            else
                vid_conv_ce     <= iVID_CE;
                vid_conv_data   <= iVID_DATA;
                vid_conv_alpha  <= iVID_ALPHA; --
            end if;
        end if;
    end process;

    -----------------------------------------------------------
    -- Black Signal Generation
    -----------------------------------------------------------    
    -- Generate black signal
    -- if the selected input source is lost or standard mismatched, then the output should switch to this black signal
    black_video_ce_gen:entity work.vid_ce_mux
    port map(
        iVID_STD        => iBLACK_VID_STD,
        iSD_BUS_20b     => '1',      -- '0' select 27MHz for SD; '1' select 13.5MHz for SD
        iCLK_150M       => iVID_CLK,
        iVID_CE_CLK150M => iBLACK_VID_CE_GRP,
        oVID_CE_MUX_OUT => black_vid_ce
    );
        
    black_video_generator: entity work.vid_generator
    generic map(
        gSD525_MODE     => '1',   -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b     => '1',   -- set the output bus format for SD standard
        gSUPPORT_4K     => gSUPPORT_4K,   -- support 4K standard
        gMOTION_BOX_EN  => '0'    -- enable motion box module
        )
    port map( 
        -- inputs   
        iVID_CLK        => iVID_CLK,
        iVID_CE_SEL     => '0',             -- '0': use iCLK_EN_IN; '1': use internal freerun enable
        iVID_CE         => black_vid_ce,    -- Must be 13M5 for SD, no matter the setting of gSD_BUS_20b  
        iVID_STD        => iBLACK_VID_STD,
        iVID_MODE       => "0000",          -- see description above
        iVID_FORCE_BLK  => '0',
        iPHASE_RST      => black_vid_rst,
        iPHASE_LINE     => conv_std_logic_vector(1,12),
        iPHASE_PIXEL    => (others=>'0'),
        -- outputs  
        oVID_CE         => black_gen_ce,                        -- 74M/148M for HD/3G, 13.5M/27M for SD based on gSD_BUS_20b
        oVID_FVH        => black_gen_fvh,       -- H: active low for active video pixel
        oVID_DATA       => black_gen_data,
        oVID_ALPHA      => open
    );
    black_vid_rst   <= vid_frm_st_ext and (not black_vid_insert);   -- make black video phase to input video in a closed distance
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (black_vid_insert='1') then
                vid_prtc_ce     <= black_gen_ce;
                vid_prtc_data   <= black_gen_data;
                vid_prtc_alpha  <= (others=>'1');
            else
                vid_prtc_ce     <= vid_conv_ce;
                vid_prtc_data   <= vid_conv_data;
                vid_prtc_alpha  <= vid_conv_alpha;
            end if;
        end if;
    end process;
                
    -----------------------------------------------------------
    -- FVH Information
    -----------------------------------------------------------  
    vid_info_ce         <= vid_prtc_ce;
    vid_info_din        <= vid_prtc_data;
    vid_info_alphain    <= vid_prtc_alpha;
    proc_in_vid_info_inst: entity work.video_info
    generic map(
        gSD525_MODE => '0',   -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b => '1'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
    port map(
        iSTD_4K     => proc_vid_std_4k,
        iSTD_SD     => proc_vid_std_sd,
        iCLK        => iVID_CLK,
        iCLK_EN     => vid_info_ce,         -- 27M(13.5MHz)/74M/148M
        iVID_IN     => vid_info_din,
        iALPHA_IN   => vid_info_alphain,
        oVID_OUT    => vid_info_dout,
        oALPHA_OUT  => vid_info_alphaout,
        oVID_YnC    => open,
        oVID_TRS    => open,
        oVID_FVH    => vid_info_fvh
    );
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_info_ce='1') then
                vid_info_fvh_d1 <= vid_info_fvh;
                vid_frm_st      <= (vid_info_fvh(1) and (not vid_info_fvh_d1(1))) and (proc_vid_std_p xor vid_info_fvh(2)); -- rising edge of V, field 2 for interlaced standard
                vid_frm_st_d1   <= vid_frm_st;
                vid_frm_st_ext  <= vid_frm_st or vid_frm_st_d1;
            end if;
        end if;
    end process;

    -----------------------------------------------------------
    -- Data Legalization
    -----------------------------------------------------------     
    video_legalization_inst: entity work.video_legalization
    port map(
        iCLIP_EN    => iVID_CLIP_EN,
        iSTD_4K     => proc_vid_std_4k,
        iCLK        => iVID_CLK,
        iCLK_EN     => vid_info_ce,                      -- 13.5M/74M/148M
        iVID_FVH    => vid_info_fvh,
        iVID_IN     => vid_info_dout,
        iALPHA_IN   => vid_info_alphaout,
        iSE_CHECK_FAIL => '0',
        oVID_FVH    => vid_clip_fvh,
        oVID_OUT    => vid_clip_dout,
        oALPHA_OUT  => vid_clip_aout
    );    
    
    -- output
    oPROC_VID_CE        <= vid_info_ce;
    oPROC_VID_DATA      <= vid_clip_dout;
    oPROC_VID_ALPHA     <= vid_clip_aout;
    oPROC_VID_FVH       <= vid_clip_fvh;
    oPROC_VID_PRES      <= proc_vid_pres;
    oPROC_VID_STD       <= proc_vid_std;
    oPROC_VID_STD_MATCH <= '1' when vid_std_in=iBLACK_VID_STD else '0'; 
                  
end rtl;
