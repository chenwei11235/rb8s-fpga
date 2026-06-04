--*******************************************************************************************************************
--  Description:

--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.0     2018/04/13  LIGX        First draft
--  1.1     2019/02/12  ligx        Add port iBYPASS on video_bus_swap
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.VComponents.all;

library work;
use work.hdmi20_pkg.all;
use work.smpte_4k_pkg.all;
entity tx_vid_top is
    port (
        --tx video bus
        iTX_VID_RST         : in    std_logic;
        iTX_VID_CLK         : in    std_logic;  --run at 150m   
        iTX_VID_EN          : in    std_logic;  --clk & clk_en: clock of video bus,27M in sd;74.25M in hd;148.5M in 3g and 4k
        iTX_VID_DATA        : in    std_logic_vector(95 downto 0);
        iTX_VID_FVH         : in    std_logic_vector(2 downto 0);  --aligned to  iTX_VID_DATA
        iTX_VID_STD         : in    std_logic_vector(8 downto 0);
        
        iAXIS_CLK           : in    std_logic;  --axi stream clock,video clk of vphy,tx_video_clk=pixel_clk/2 in 2ppc
        oVIDEO_tdata        : out   std_logic_vector ( 71 downto 0 );--2 pixel per clk
        oVIDEO_tlast        : out   std_logic;  --indicate end of each line
        iVIDEO_tready       : in    std_logic;  --
        oVIDEO_tuser        : out   std_logic;  --indicate start of each frame
        oVIDEO_tvalid       : out   std_logic;  --   
        oVIDEO_FID          : out   std_logic
        
    );
end tx_vid_top;

architecture    RTL of tx_vid_top is

    signal  tx_video_4k     : std_logic;
    signal  tx_video_cv_en  : std_logic;
    signal  tx_video_ce_cv  : std_logic;
    signal  tx_video_data_cv: std_logic_vector(95 downto 0);
    signal  tx_video_fvh_cv : std_logic_vector(2 downto 0);
    signal  tx_video_data_in: std_logic_vector(95 downto 0);
    signal  tx_video_fvh_in : std_logic_vector(2 downto 0);    
    
    signal  vid_tx_tdata    : std_logic_vector(71 downto 0); 
    signal  vid_tx_tlast    : std_logic; 
    signal  vid_tx_tready   : std_logic;
    signal  vid_tx_tuser    : std_logic;
    signal  vid_tx_tvalid   : std_logic;
    signal  vid_tx_fid      : std_logic;
    
    signal  vid_rx_tdata    : std_logic_vector(71 downto 0); 
    signal  vid_rx_tlast    : std_logic; 
    signal  vid_rx_tready   : std_logic;
    signal  vid_rx_tuser    : std_logic;
    signal  vid_rx_tvalid   : std_logic;
    signal  vid_rx_fid      : std_logic;    
    
begin      
  
    -- convert SD bus from 27M 10b format to 13M5 20b format
    tx_video_cv_en  <= vidStd_is_rate_SD(iTX_VID_STD);
    tx_video_4k     <= iTX_VID_STD(8); --UHD AND FILM
    
    tx_video_sd_conv: entity work.sd_10to20b_fvh
    port map(
        iCONV_EN    => tx_video_cv_en,
        iCLK_VID    => iTX_VID_CLK,
        iCLK_EN     => iTX_VID_EN,
        iVID_DATA   => iTX_VID_DATA,
        iVID_FVH    => iTX_VID_FVH,
        oVID_DEN    => tx_video_ce_cv,
        oVID_DATA   => tx_video_data_cv,
        oVID_FVH    => tx_video_fvh_cv
      );
    
    tx_video_bus_swap_inst:entity work.video_bus_swap
    Port map (
        iVID_CLK        => iTX_VID_CLK,
        iVID_EN         => tx_video_ce_cv,
        iBYPASS         => '0',
        iVID_DIR_R0T1   => '1',
        iVID_DATA       => tx_video_data_cv,
        iVID_FVH        => tx_video_fvh_cv, --aligned to  iTX_VID_DATA
        iVID_STD        => iTX_VID_STD,
        oHDMI_VID_CLKEN => open,
        oHDMI_VID_DATA  => tx_video_data_in,
        oHDMI_VID_FVH   => tx_video_fvh_in
        );
        
    tx_video_to_axis_inst :entity work. tx_video_to_axis
    port map(
        iSYS_RST            =>  iTX_VID_RST,
        iTX_VID_CLK         =>  iTX_VID_CLK,        --clk&en 13.5M in sd; 74.25M in hd; 148.5M in 3g and 4k
        iTX_VID_EN          =>  tx_video_ce_cv,
        iTX_VID_DATA        =>  tx_video_data_in,   --4 pixel per clk in 4k mode,1 pixel per clk in others
        iTX_VID_FVH         =>  tx_video_fvh_in,
        iTX_VID_4K          =>  tx_video_4k,        --0: not 4k;    1: 4k
        
        iAXIS_CLK           =>  iAXIS_CLK,
        oVIDEO_tdata        =>  oVIDEO_tdata,       --2 pixel per clk
        oVIDEO_tlast        =>  oVIDEO_tlast,       --indicate end of each line
        iVIDEO_tready       =>  iVIDEO_tready,      --
        oVIDEO_tuser        =>  oVIDEO_tuser,       --indicate start of each frame
        oVIDEO_tvalid       =>  oVIDEO_tvalid,      --   
        oVIDEO_FID          =>  oVIDEO_FID
    );    
    
end RTL;


