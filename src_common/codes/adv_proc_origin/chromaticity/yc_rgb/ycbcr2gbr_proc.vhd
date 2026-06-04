--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/01  ZK          Initial version
--  1.2     2018/04/06  ZK          Add debug signals
--  1.3     2018/07/15  ZK          Add gCAL_BITS and support 12 bit precision processing
--  1.4     2018/07/15  ZK          Append the sign flag to the LSB for YUV444 data
--  1.5     2020/03/05  WYK         Add the delay of oACT_OUT
--*******************************************************************************************************************
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.MatrixMultPkg.all;

entity ycbcr2gbr_proc is
generic(
    gCAL_BITS   : integer:=10                           -- calculation precision, 10 or 12 bits
    );
port (
    iVID_CLK    : in    std_logic;
    iVID_CE     : in    std_logic;                      -- 13M/74M/148M
    iVID_FVH    : in    std_logic_vector(2 downto 0);
    iVID_YC     : in    std_logic_vector(19 downto 0);
    oVID_CE     : out   std_logic;
    oACT_OUT    : out   std_logic;
    oVID_FVH    : out   std_logic_vector(2 downto 0); 
    oVID_GBR    : out   std_logic_vector(35 downto 0);-- the 2 lsb of each component is the fraction
    -- Control
    iBYPASS     : in    std_logic;                      -- '1' to bypass all the processing
    iLUT_EN     : in    std_logic;                      -- gammar LUT enable
    iHDR2SDR_EN : in    std_logic;
    iPQ2HLG_EN  : in    std_logic;
    -- YC2RGB Coff
    iCOEFF      : in    D3x3x18array;
    -- LUT Coff
    iLUT_CLK    : in    std_logic;
    iLUT_WEN    : in    std_logic;
    iLUT_WADDR  : in    std_logic_vector(11 downto 0);
    iLUT_WDATA  : in    std_logic_vector(11 downto 0)
);
end ycbcr2gbr_proc;

architecture rtl of ycbcr2gbr_proc is

    signal vid_fvh_noffset  : std_logic_vector(2 downto 0);
    signal vid_yc_noffset   : std_logic_vector(19 downto 0);
       
    signal vid_fvh_422      : std_logic_vector(2 downto 0);
    signal vid_y_422        : std_logic_vector(9 downto 0);
    signal vid_c_422        : std_logic_vector(9 downto 0);
    signal vid_fvh_444      : std_logic_vector(2 downto 0);
    signal vid_y_444        : std_logic_vector(9 downto 0);
    signal vid_cb_444       : std_logic_vector(9 downto 0);
    signal vid_cr_444       : std_logic_vector(9 downto 0);
    
    signal vid_act_gbr      : std_logic;
    signal vid_act_gbr_d1   : std_logic;
    signal vid_act_gbr_d2   : std_logic;
    signal vid_act_gbr_d3   : std_logic;
    
    signal vid_fvh_gbr      : std_logic_vector(2 downto 0);
    signal vid_data_gbr     : std_logic_vector(35 downto 0);
    signal vid_fvh_gbr_d1   : std_logic_vector(2 downto 0);
    signal vid_data_gbr_d1  : std_logic_vector(35 downto 0);
    
    signal vid_fvh_hlg      : std_logic_vector(2 downto 0);
    signal vid_data_hlg     : std_logic_vector(35 downto 0);
    signal vid_fvh_hlg_d1   : std_logic_vector(2 downto 0);
    signal vid_data_hlg_d1  : std_logic_vector(35 downto 0);
    
    signal vid_cvt_ce       : std_logic;
    signal vid_cvt_fvh      : std_logic_vector(2 downto 0);
    signal vid_cvt_gbr      : std_logic_vector(35 downto 0);
    
    signal lut_bypass       : std_logic;
    signal vid_ce_lut       : std_logic;
    signal vid_fvh_lut      : std_logic_vector(2 downto 0);
    signal vid_data_lut     : std_logic_vector(35 downto 0);
    
    signal hdr2sdr_bypass   : std_logic_vector(2 downto 0); 

begin
 
    ----------------------------------------------------------------------------------
    -- YC Offset Remove
    ---------------------------------------------------------------------------------- 
    yc_offset_remove_inst:entity work.yc_offset_remove
    port map(
        iBYPASS     => iBYPASS,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => iVID_FVH,
        iVID_DATA   => iVID_YC,
        oVID_FVH    => vid_fvh_noffset,
        oVID_DATA   => vid_yc_noffset
    );
       
    ----------------------------------------------------------------------------------
    -- YC 422 to 444
    ---------------------------------------------------------------------------------- 
    --  (duplicate method)
    vid_fvh_422 <= vid_fvh_noffset;
    vid_y_422   <= vid_yc_noffset(19 downto 10);
    vid_c_422   <= vid_yc_noffset(9 downto 0);
    
    yc422to444_dulplicate_inst: entity work.yc422to444_dulplicate
    port map(
        iBYPASS     => iBYPASS,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_422,
        iVID_Y422   => vid_y_422,
        iVID_C422   => vid_c_422,
        oVID_FVH    => vid_fvh_444,
        oVID_Y444   => vid_y_444,
        oVID_CB444  => vid_cb_444,
        oVID_CR444  => vid_cr_444
    );
    
    ----------------------------------------------------------------------------------
    -- YC to RGB
    ----------------------------------------------------------------------------------
    yuv2gbr_inst: entity work.yuv2gbr
    generic map(
        gUV_SIGNED  => '1'
        )
    port map(
        iBYPASS     => iBYPASS,
        iCOEFF      => iCOEFF,
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_444,
        iVID_YUV    => (vid_y_444 & "00" & vid_cb_444 & vid_cb_444(9) & vid_cb_444(9) & vid_cr_444 & vid_cr_444(9) & vid_cr_444(9)),
        oVID_FVH    => vid_fvh_gbr,
        oACT_OUT    => vid_act_gbr,
        oVID_GBR    => vid_data_gbr
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(iVID_CE = '1')then
                vid_act_gbr_d1  <= vid_act_gbr;
                vid_act_gbr_d2  <= vid_act_gbr_d1;
                vid_act_gbr_d3  <= vid_act_gbr_d2;
                
                vid_fvh_gbr_d1  <= vid_fvh_gbr;
                vid_data_gbr_d1 <= vid_data_gbr;
            end if;
        end if;
    end process;

    -------------------------------------------------
    --  PQ To HLG
    -------------------------------------------------
    PQ_to_HLG_isnt: entity work.PQ_to_HLG_top
    port map(
        iBYPASS     => iBYPASS,
        iPQ2HLG_EN 	=> iPQ2HLG_EN,
        
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_gbr_d1,
        iVID_GBR    => vid_data_gbr_d1,

        oVID_FVH    => vid_fvh_hlg,
        oVID_GBR    => vid_data_hlg
    );

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if(iVID_CE = '1')then
                vid_fvh_hlg_d1  <= vid_fvh_hlg;
                vid_data_hlg_d1 <= vid_data_hlg;
            end if;
        end if;
    end process;

    -------------------------------------------------
    --  HDR To SDR
    -------------------------------------------------
    HDR_to_SDR_isnt: entity work.hdr_to_sdr_top
    port map(
        iBYPASS     => iBYPASS,
        iHDR2SDR_EN => iHDR2SDR_EN,
        
        iVID_CLK    => iVID_CLK,
        iVID_CE     => iVID_CE,
        iVID_FVH    => vid_fvh_hlg_d1,
        iVID_GBR    => vid_data_hlg_d1,
        
        oVID_CE     => vid_cvt_ce,
        oVID_FVH    => vid_cvt_fvh,
        oVID_GBR    => vid_cvt_gbr
    );

    ----------------------------------------------------------------------------------
    -- RGB to R'G'B' (inv gamma correction)
    ----------------------------------------------------------------------------------
    lut_bypass  <= iBYPASS or (not iLUT_EN);
    lut_convert_inst: entity work.lut_convert
    generic map(
        gCAL_BITS   => gCAL_BITS
        )
    port map(
        iBYPASS     => lut_bypass,
        iSDR2HDR_EN => '0',
        
        iVID_CLK    => iVID_CLK,
        iVID_CE     => vid_cvt_ce,
        iVID_FVH    => vid_cvt_fvh,
        iVID_GBR    => vid_cvt_gbr,
        oVID_FVH    => vid_fvh_lut,
        oVID_GBR    => vid_data_lut,
        
        -- LUT Coff
        iLUT_CLK    => iLUT_CLK,
        iLUT_WEN    => iLUT_WEN,
        iLUT_WADDR  => iLUT_WADDR,
        iLUT_WDATA  => iLUT_WDATA
    );
    
    oVID_CE     <= vid_cvt_ce; 
    oVID_FVH    <= vid_fvh_lut;
    oVID_GBR    <= vid_data_lut;
    oACT_OUT    <= vid_act_gbr_d3;
    
end rtl;
