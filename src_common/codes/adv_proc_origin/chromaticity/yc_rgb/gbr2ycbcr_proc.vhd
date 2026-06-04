--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/01  ZK          Initial version
--  1.2     2018/04/01  ZK          Connect oVID_CE
--  1.3     2018/07/01  15          Add gCAL_BITS and support 12 bit precision for the processing
--                                  Remove iHDR and add
--  1.4     2020/02/28  WYK         Add the module pipe_delay
--  1.5     2020/03/13  WYK         Keep the module pipe_delay outside
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.MatrixMultPkg.all;

entity gbr2ycbcr_proc is
generic(
    gCAL_BITS   : integer:=10                           -- calculation precision, 10 or 12 bits
    );
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_GBR    : in    std_logic_vector(35 downto 0);
    oVID_CE     : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_YC     : out   std_logic_vector(19 downto 0);
    -- Control
    iBYPASS     : in    std_logic;                      -- '1' to bypass all the processing
    iCLIP_EN    : in    std_logic;                      -- '1' clip to 0x40-0x3AC/0x40-0x3C0; '0': clip to 0x4-0x3FB
    iLUT_EN     : in    std_logic;                      -- gammar LUT enable
    iSDR2HDR_EN	: in    std_logic;
    -- YC2RGB Coff
    iCOEFF      : in    D3x3x18array;
    -- LUT Coff
    iLUT_CLK    : in    std_logic;
    iLUT_WEN    : in    std_logic;
    iLUT_WADDR  : in    std_logic_vector(11 downto 0);
    iLUT_WDATA  : in    std_logic_vector(11 downto 0)
);
end gbr2ycbcr_proc;

architecture rtl of gbr2ycbcr_proc is
    
    signal lut_bypass   	: std_logic;
    
    signal vid_fvh_r1  		: std_logic_vector(2 downto 0);
    signal vid_fvh_r2  		: std_logic_vector(2 downto 0);
    signal vid_fvh_r3  		: std_logic_vector(2 downto 0);
    
	signal vid_gbr_r1 		: std_logic_vector(35 downto 0);
    signal vid_gbr_r2 		: std_logic_vector(35 downto 0);
    signal vid_gbr_r3 		: std_logic_vector(35 downto 0);
    
    signal vid_fvh_444  	: std_logic_vector(2 downto 0);
    signal vid_yuv_444  	: std_logic_vector(29 downto 0);
    signal vid_fvh_422  	: std_logic_vector(2 downto 0);
    signal vid_y_422    	: std_logic_vector(9 downto 0);
    signal vid_c_422    	: std_logic_vector(9 downto 0);

begin

	----------------------------------------------------------------------------------
    -- SDR to HDR
    ----------------------------------------------------------------------------------
    SDR_to_HDR_inst: entity work.sdr_to_hdr_top
	port map(
		iBYPASS     => iBYPASS,
        iSDR2HDR_EN => iSDR2HDR_EN,
        
        iVID_CLK    => iVID_CLK,
		iVID_CE     => iVID_CE,
		iVID_FVH    => iVID_FVH,
		iVID_GBR	=> iVID_GBR,
		
		oVID_FVH    => vid_fvh_r1,
		oVID_GBR    => vid_gbr_r1
	);

	----------------------------------------------------------------------------------
    -- R'G'B' to RGB (gamma correction)
    ----------------------------------------------------------------------------------
	HLG_OETF_inst: entity work.hlg_o2e_2048
	port map(
		iBYPASS     => iBYPASS,
        iSDR2HDR_EN => iSDR2HDR_EN,
        
        iVID_CLK	=> iVID_CLK,
		iVID_CE     => iVID_CE,
		iVID_FVH    => vid_fvh_r1,
		iVID_GBR    => vid_gbr_r1,
        
		oVID_FVH    => vid_fvh_r2,
		oVID_GBR	=> vid_gbr_r2
	);

    lut_bypass  <= iBYPASS or (not iLUT_EN);
    lut_convert_inst: entity work.lut_convert
    generic map(
        gCAL_BITS   => gCAL_BITS
        )
    port map(
        iBYPASS     => lut_bypass,
        iSDR2HDR_EN => iSDR2HDR_EN,
        
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_r2,
        iVID_GBR    => vid_gbr_r2,
        
        oVID_FVH    => vid_fvh_r3,
        oVID_GBR    => vid_gbr_r3,
        
        -- LUT Coff
        iLUT_CLK    => iLUT_CLK,
        iLUT_WEN    => iLUT_WEN,
        iLUT_WADDR  => iLUT_WADDR,
        iLUT_WDATA  => iLUT_WDATA
    );
    
    ----------------------------------------------------------------------------------
    -- RGB to YC
    ----------------------------------------------------------------------------------
    gbr2yuv_inst: entity work.gbr2yuv
    port map(
        iBYPASS     => iBYPASS,
        iCOEFF      => iCOEFF,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_r3,
        iVID_GBR    => vid_gbr_r3,
        
        oVID_FVH    => vid_fvh_444,
        oVID_YUV    => vid_yuv_444
    );

    ----------------------------------------------------------------------------------
    -- YC 444 to 422
    ---------------------------------------------------------------------------------- 
    yc444to422_sample_inst:entity work.yc444to422_sample
    port map(
        iBYPASS     => iBYPASS,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_444,
        iVID_Y444   => vid_yuv_444(29 downto 20),
        iVID_CB444  => vid_yuv_444(19 downto 10),
        iVID_CR444  => vid_yuv_444(9 downto 0),
        oVID_FVH    => vid_fvh_422,
        oVID_Y422   => vid_y_422,
        oVID_C422   => vid_c_422
    );
    
    ----------------------------------------------------------------------------------
    -- YC Offset Add
    ----------------------------------------------------------------------------------
    yc_offset_add_inst: entity work.yc_offset_add
    port map(
        iBYPASS     => iBYPASS,
        iCLIP_EN    => iCLIP_EN,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_422,
        iVID_DATA   => (vid_y_422 & vid_c_422),
        oVID_FVH    => oVID_FVH,
        oVID_DATA   => oVID_YC 
    );
    oVID_CE <= iVID_CE;

end rtl;
