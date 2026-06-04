--*******************************************************************************************************************
-- Description:
-- 
--	Add the color_proc_top_rb8 module above color_proc_top
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2020/03/06  WYK         Initial version
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.vam_proc_pkg.all;
use work.chroma_key_top_pkg.all;
use work.lut_convert_pkg.all;

entity color_proc_top_rb8 is
generic(
    gRGB_PROC_EN    : std_logic:='1';   -- RGB gain & offset processing
    gHSV_PROC_EN    : std_logic:='1';   -- H rotating, SV gain & offset processing
    gCHROMA_KEY_EN  : std_logic:='1';   -- chroma key enable
    gRGBA_MIXER     : std_logic:='1';   -- RGB/A Mixer at Tx side, for debugging CHROMA KEY
    gVID_INFO_EN    : std_logic:='1'    -- video info generation enable
    );
port 
( 
	iCLK					: in 	std_logic;
	-- Inputs
    iVID_CE                 : in    std_logic;                      -- 13M5/74M/148M
    iVID_DATA               : in    std_logic_vector(19 downto 0);
    iVID_ALPHA              : in    std_logic_vector(9 downto 0);   -- no use
    iVID_FVH                : in    std_logic_vector(2 downto 0);
    iVID_PRES               : in    std_logic;
    iVID_STD                : in    std_logic_vector(8 downto 0);
    iVID_STD_MATCH          : in    std_logic;
	-- Outputs
    oVID_CE                 : out   std_logic;                      -- 13M5/74M/148M
    oVID_DATA               : out   std_logic_vector(19 downto 0);
    oVID_ALPHA              : out   std_logic_vector(9 downto 0);   
    oVID_FVH                : out   std_logic_vector(2 downto 0);
    oVID_PRES               : out   std_logic;
    oVID_STD                : out   std_logic_vector(8 downto 0);
    oVID_STD_MATCH          : out   std_logic;
    oVID_YnC    			: out   std_logic_vector(1 downto 0);
    oVID_TRS    			: out   std_logic;
    oVID_PIC    			: out   std_logic;
    -- Controls
    iLUT_RAM_CLK			: in    std_logic;		-- pcie 250MHz
    iCP_CTRL    			: in    tPROC_IN_CTRL;
    oCK_STATUS  			: out   tCHROMA_KEY_STATUS;
    -- Math RAMs Initialization
    iMATH_RAM_CLK			: in    std_logic;		-- just use a low speed clk
	iMATH_RAM_RST			: in    std_logic;
    -- Debug
    oDEBUG      			: out   std_logic_vector(31 downto 0)
);
end color_proc_top_rb8;

architecture Behavioral of color_proc_top_rb8 is
                                
	signal math_ram_rst		   : std_logic;
	signal math_ram_clk		   : std_logic;
	signal math_div_wen        : std_logic;
	signal math_div_waddr      : std_logic_vector(9 downto 0);
	signal math_div_wdata      : std_logic_vector(17 downto 0);
	signal math_hue_wen        : std_logic;
	signal math_hue_waddr      : std_logic_vector(10 downto 0);
	signal math_hue_wdata      : std_logic_vector(12 downto 0);
	signal video_rx_std_sd	   : std_logic;
--	signal vid_info            : std_logic_vector(10 downto 0);
--	signal vid_info_delay      : std_logic_vector(10 downto 0);
	signal color_proc_delay    : std_logic_vector(13 downto 0);
	
--	attribute mark_debug   : string;
--	attribute mark_debug of iVID_DATA      : signal is "true";
--	attribute mark_debug of iVID_ALPHA      : signal is "true";
--	attribute mark_debug of iVID_FVH      : signal is "true";
--	attribute mark_debug of iVID_PRES      : signal is "true";
--	attribute mark_debug of iVID_STD      : signal is "true";
--	attribute mark_debug of iVID_STD_MATCH      : signal is "true";
--	attribute mark_debug of oVID_DATA      : signal is "true";
--	attribute mark_debug of oVID_ALPHA      : signal is "true";
--	attribute mark_debug of oVID_FVH      : signal is "true";
--	attribute mark_debug of oVID_PRES      : signal is "true";
--	attribute mark_debug of oVID_STD      : signal is "true";
--	attribute mark_debug of oVID_STD_MATCH      : signal is "true";

begin

	math_ram_clk 	<= iMATH_RAM_CLK;
	math_ram_rst 	<= iMATH_RAM_RST;
	
    math_table_init_inst: entity work.math_table_init
    port map(
        iRST            => math_ram_rst,
        iRAM_CLK        => math_ram_clk,
        oDIV_RAM_WEN    => math_div_wen,
        oDIV_RAM_WADDR  => math_div_waddr,
        oDIV_RAM_WDATA  => math_div_wdata,
        oHUE_RAM_WEN    => math_hue_wen,
        oHUE_RAM_WADDR  => math_hue_waddr,
        oHUE_RAM_WDATA  => math_hue_wdata
    );

    video_rx_std_sd 	<=  '1' when  iVID_STD(5) = '1'  else
							'0';
    
    color_proc_inst: entity work.color_proc_top
    generic map(
        gRGB_PROC_EN    => gRGB_PROC_EN,   -- RGB gain & offset processing
        gHSV_PROC_EN    => gHSV_PROC_EN,   -- H rotating, SV gain & offset processing
        gCHROMA_KEY_EN  => gCHROMA_KEY_EN,   -- chroma key enable
        gRGBA_MIXER     => gRGBA_MIXER,   -- RGB/A Mixer at Tx side, for debugging CHROMA KEY
        gVID_INFO_EN    => gVID_INFO_EN    -- video info generation enable
        )
    port map(
        iCLK        	=> iCLK,		
        iHD0SD1     	=> video_rx_std_sd,
        -- Inputs	
        iCE_YC      	=> iVID_CE,        -- clock enable for YC bus
        iVID_FVH    	=> iVID_FVH,
        iY          	=> iVID_DATA(19 downto 10),
        iC          	=> iVID_DATA(9 downto 0),
        -- Outputs	
        oCE_YC      	=> oVID_CE,
        oY          	=> oVID_DATA(19 downto 10),
        oC          	=> oVID_DATA(9 downto 0),
        oALPHA      	=> oVID_ALPHA,
        oVID_YnC    	=> oVID_YnC,
        oVID_TRS    	=> oVID_TRS, 
        oVID_FVH    	=> oVID_FVH,
        oVID_PIC    	=> oVID_PIC,
        -- Controls
        iLUT_RAM_CLK	=> iLUT_RAM_CLK,                -- pcie 250MHz
        iCP_CTRL    	=> iCP_CTRL,
        oCK_STATUS  	=> oCK_STATUS,
        -- Math RAMs Initialization
        iMAT_RAM_CLK	=> math_ram_clk,
        iDIV_WEN    	=> math_div_wen,
        iDIV_WADDR  	=> math_div_waddr,
        iDIV_WDATA  	=> math_div_wdata,
        iHUE_WEN    	=> math_hue_wen,
        iHUE_WADDR  	=> math_hue_waddr,
        iHUE_WDATA  	=> math_hue_wdata,
        -- total delay
        oTOTAL_DELAY    => color_proc_delay,
        -- Debug	
        oDEBUG      	=> open
    ); 

    -----------------------------------------------------------
    -- There should be a delay of color_proc_delay clocks in theory
    -- but the effect is not significant
    -----------------------------------------------------------
    oVID_PRES       <= iVID_PRES;
    oVID_STD        <= iVID_STD;
    oVID_STD_MATCH  <= iVID_STD_MATCH;

--    vid_info <= iVID_PRES & iVID_STD & iVID_STD_MATCH;
--    vid_info_delay_inst: entity work.pipe_delay
--    generic map(
--        gBUS_WID    => 11,
--        gDELAYS     => 5
--    )
--    port map(
--        iCLK        => iCLK,
--        iCLK_EN     => iVID_CE,
--        -- bus delay
--        iDIN_BUS    => vid_info,
--        oDOUT_BUS   => vid_info_delay,
--        -- bit delay
--        iDIN_BIT    => '0',
--        oDOUT_BIT   => open
--    );
    
--    oVID_PRES           <= vid_info_delay(10);
--    oVID_STD            <= vid_info_delay(9 downto 1);
--    oVID_STD_MATCH      <= vid_info_delay(0);
    
end Behavioral;
