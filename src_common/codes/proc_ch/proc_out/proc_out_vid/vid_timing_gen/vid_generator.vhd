-----------------------------------------------------------------------------------------
-- Description
--       iVID_MODE [2:0]
--          "000": black; "001": Color Bars; "010": fade; 
--          "110": test counter; "111": test counter (frame counter freezed)
--      iVID_MODE [3] : motion box enabled
--
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/09/29  Initial Draft
-- 1.2  ZK      2018/01/03  Correct the tsg mode assignment
-- 1.3  ZK      2018/01/05  Update the interface of video_info
-- 1.4  ZK      2018/01/10  Add motion_box
-- 1.5  ZK      2018/01/23  Modify the video interface to 20b/13M5 for SD standard for tsg_simple and motion_box
-- 1.6  ZK      2018/01/24  Support 4K format
-- 1.7  ZK      2018/02/01  Update motion_box to support 4K
-- 1.8  ZK      2018/03/14  Add port iSTD_SD for the module video_info
-- 1.9  ZK      2018/04/14  Update the ports of video_info and SD20TO10BIT 
-- 1.10	ligx    2018/12/14  Add port iVID_FORCE_BLK
-----------------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.STD_LOGIC_ARITH.all;
use IEEE.STD_LOGIC_UNSIGNED.all;
 
library work;
use work.smpte_4k_pkg.all;

entity vid_generator is
generic(
    gSD525_MODE     : std_logic:='1';   -- '0': 480 active lines; '1': 487 active lines
    gSD_BUS_20b     : std_logic:='1';   -- set the output bus format for SD standard
    gSUPPORT_4K     : std_logic:='1';   -- support 4K standard
    gMOTION_BOX_EN  : std_logic:='0'    -- enable motion box module
    );
port( 
    -- inputs   
    iVID_CLK        : in    std_logic;
    iVID_CE_SEL     : in    std_logic;                          -- '0': use iCLK_EN_IN; '1': use internal freerun enable
    iVID_CE         : in    std_logic;                          -- Must be 13M5 for SD, no matter the setting of gSD_BUS_20b  
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_MODE       : in    std_logic_vector(3 downto 0);       -- see description above
    iVID_FORCE_BLK  : in    std_logic;                          -- force output black
    iPHASE_RST      : in    std_logic;
    iPHASE_LINE     : in    std_logic_vector(11 downto 0);
    iPHASE_PIXEL    : in    std_logic_vector(12 downto 0);
    -- outputs  
    oVID_CE         : out   std_logic;                          -- 74M/148M for HD/3G, 13.5M/27M for SD based on gSD_BUS_20b
    oVID_FVH        : out   std_logic_vector(2 downto 0);       -- H: active low for active video pixel
    oVID_DATA       : out   std_logic_vector(95 downto 0);
    oVID_ALPHA      : out   std_logic_vector(47 downto 0)
);
end vid_generator;

architecture Behavioral of vid_generator is

    signal vid_std      : std_logic_vector(8 downto 0);
    signal vid_std_sd   : std_logic;
    signal vid_std_4k   : std_logic;
    
    signal tsg_bars_en  : std_logic;
    signal tsg_fade_en  : std_logic;
    signal tsg_tcnt_en  : std_logic;
    signal tsg_tcnt_frz : std_logic;
    
    signal tsg_clk_en_i : std_logic;
    signal tsg_data_i   : std_logic_vector(79 downto 0);
    signal motion_data_i: std_logic_vector(79 downto 0);
    signal motion_data  : std_logic_vector(79 downto 0);
    signal motion_en    : std_logic;
    signal sd10b_clk_en : std_logic;
    signal sd10b_data   : std_logic_vector(19 downto 0);
    signal tsg_clk_en   : std_logic;
    signal tsg_data     : std_logic_vector(95 downto 0);
    signal vid_data     : std_logic_vector(95 downto 0);
    signal vid_fvh      : std_logic_vector(2 downto 0);
    signal vid_alpha    : std_logic_vector(47 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of oVID_CE     : signal is "true";
--    attribute mark_debug of oVID_FVH    : signal is "true";
--    attribute mark_debug of oVID_ALPHA  : signal is "true";
                       
begin

    vid_std         <= iVID_STD;
    vid_std_sd      <= vidStd_is_rate_SD(vid_std);
    vid_std_4k      <= vid_std(8) and gSUPPORT_4K;
    
    tsg_bars_en     <= '1' when iVID_MODE(2 downto 0)="001" else '0';
    tsg_fade_en     <= '1' when iVID_MODE(2 downto 0)="010" else '0';
    tsg_tcnt_en     <= '1' when iVID_MODE(2 downto 1)="11" else '0';
    tsg_tcnt_frz    <= iVID_MODE(0);
    motion_en       <= iVID_MODE(3);
      
    tsg_simple_inst: entity work.tsg_simple
    port map(
        iVID_STD    => vid_std,
        iBARS_EN    => tsg_bars_en,     -- '1': color bars
        iFADE_EN    => tsg_fade_en,     -- '1': enable fade feature
        iTCNT_EN    => tsg_tcnt_en,     -- '1': enable test counter
        iTCNT_FRZ   => tsg_tcnt_frz,
        iFORCE_BLK  => iVID_FORCE_BLK,
        iCLK148M    => iVID_CLK,        -- 148M clock
        iCLK_EN_SEL => iVID_CE_SEL,     -- '0': use iCLK_EN_IN; '1': use internal freerun enable
        iCLK_EN_IN  => iVID_CE,
        
        iPHASE_RST  => iPHASE_RST,      -- one clock high (enable) to reset phase
        iLINE_OFFSET=> iPHASE_LINE,
        iPXL_OFFSET => iPHASE_PIXEL,
        
        oCLK_EN_OUT => tsg_clk_en_i,
        oVID_TSG    => tsg_data_i
    );
    
    tsg_motion_box: entity work.motion_box
    generic map(
        gFPGA_SELF      => TRUE
        )
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CLK_EN     => tsg_clk_en_i,        -- 148M/74M/27M
        iVID_DATA       => tsg_data_i,          -- Y/C for HD/3G, Low 10b for SD
        iVID_STD        => iVID_STD,
        oVID_DOUT       => motion_data_i,
        
        iMOTION_EN      => motion_en,           -- '1' to enable motion box
        iMOTION_SIZE    => (others=>'0'),       -- motion box size
        iMOTION_RATE    => (others=>'0')        -- motion rate, smaller favors slower
    );
    motion_data <= motion_data_i when gMOTION_BOX_EN='1' else tsg_data_i;
    
    sd_bus_conv: entity work.SD20TO10BIT
    port map(
        iCLK_VID    => iVID_CLK,
        iCLK_EN     => tsg_clk_en_i,
        iVID_FVH    => (others=>'0'),   -- npt care
        iVID_DATA   => motion_data(19 downto 0),
        iVID_ALPHA  => (others=>'0'),
        oDATA_EN    => sd10b_clk_en,
        oVID_FVH    => open,
        oVID_DATA   => sd10b_data(9 downto 0),
        oVID_ALPHA  => open
    );
    sd10b_data(19 downto 10)    <= sd10b_data(9 downto 0);

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_sd='1' and gSD_BUS_20b='0') then
                tsg_clk_en  <= sd10b_clk_en;
                tsg_data    <= conv_std_logic_vector(0,96-20) & sd10b_data;
            elsif (vid_std_4k='1') then -- for 12b depth format
                tsg_clk_en  <= tsg_clk_en_i;
                tsg_data    <= motion_data(79 downto 70) & "00" & motion_data(69 downto 60) & "00" & 
                               motion_data(59 downto 50) & "00" & motion_data(49 downto 40) & "00" & 
                               motion_data(39 downto 30) & "00" & motion_data(29 downto 20) & "00" & 
                               motion_data(19 downto 10) & "00" & motion_data(9 downto 0) & "00";
            else
                tsg_clk_en  <= tsg_clk_en_i;
                tsg_data    <= conv_std_logic_vector(0,96-20) & motion_data(19 downto 0);
            end if;
        end if;
    end process;

    video_info_inst: entity work.video_info
    generic map(
        gSD525_MODE => gSD525_MODE,     -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b => gSD_BUS_20b      -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
    port map(
        iSTD_4K     => vid_std_4k,
        iSTD_SD     => vid_std_sd,
        iCLK        => iVID_CLK,
        iCLK_EN     => tsg_clk_en,
        iVID_IN     => tsg_data,
        iALPHA_IN   => (others=>'0'),
        oVID_OUT    => vid_data,
        oALPHA_OUT  => open,
        oVID_YnC    => open,
        oVID_TRS    => open,
        oVID_FVH    => vid_fvh
    );
    -- assign alpha same as Y
    vid_alpha   <= vid_data(95 downto 84) & vid_data(71 downto 60) & vid_data(47 downto 36) & vid_data(23 downto 12);
    
    oVID_CE     <= tsg_clk_en;
    oVID_FVH    <= vid_fvh;
    oVID_DATA   <= vid_data;
    oVID_ALPHA  <= vid_alpha;
    
end Behavioral;
