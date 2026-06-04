--*******************************************************************************************************************
-- Description:
--      
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/04/02  ZK          Initial version
--  1.2     2018/07/15  ZK          Add gCAL_BITS  
--  1.3     2019/04/16  ligx        Add Ports iPROC_IN_VID_ALPHA/iPROC_OUT_VID_ALPHA
--  1.4     2019/04/29  ligx        Add generic gGRP1_ALPHA_EN/gGRP2_ALPHA_EN
--  1.5     2025/05/14  CW          Add module Downscaler output ports oHDVID_FVH,oHDVID_CE,oHDVID_DATA,oHDVID_STD to top file
--*******************************************************************************************************************

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

library work;
use work.array_data_pkg.all;
use work.chromaticity_pkg.all;

entity adv_proc_top is
generic(
    -- General
    gCAL_BITS           : integer:=10;                  -- calculation precision, 10 or 12 bits
    -- Group 1
    gGRP1_EN            : std_logic:='1';
    gGRP1_4K_EN         : std_logic:='1';
    gGRP1_CHRM_EN       : std_logic_vector(3 downto 0):="1111";
    gGRP1_ALPHA_EN      : std_logic_vector(3 downto 0):="1111";
    -- Group 2
    gGRP2_EN            : std_logic:='1';
    gGRP2_4K_EN         : std_logic:='1';
    gGRP2_CHRM_EN       : std_logic_vector(3 downto 0):="1111";
    gGRP2_ALPHA_EN      : std_logic_vector(3 downto 0):="1111"
    );
port(
    iREG_CLK            : in    std_logic;
    iVID_CLK            : in    std_logic;              -- all channels share the same master clock
    -- Input Bus
    iPROC_IN_VID_CE     : in    tD1_x16;
    iPROC_IN_VID_DATA   : in    tD96_x16;
    iPROC_IN_VID_ALPHA  : in    tD48_x16;
    iPROC_IN_VID_FVH    : in    tD3_x16;
    iPROC_IN_VID_STD    : in    tD9_x16;
    iPROC_OUT_VID_CE    : in    tD1_x16;
    iPROC_OUT_VID_DATA  : in    tD96_x16;
    iPROC_OUT_VID_ALPHA : in    tD48_x16;
    iPROC_OUT_VID_FVH   : in    tD3_x16;
    iPROC_OUT_VID_STD   : in    tD9_x16;
    -- Group 1
    iADV1_VID_SRC       : in    std_logic;              -- '0' select proc in 1-4; '1': select proc out 1-4
    iADV1_PROC_EN       : in    std_logic;                 
    iADV1_CHROMA_CTRL   : in    tCHROMA_PROC_CTRL;
    oADV1_CHROMA_STATUS : out   tCHROMA_PROC_STATUS;
    oADV1_VID_CE        : out   tD1_x4;
    oADV1_VID_DATA      : out   tD96_x4;
    oADV1_VID_ALPHA     : out   tD48_x4;
    oADV1_VID_FVH       : out   tD3_x4;
    oADV1_VID_STD       : out   tD9_x4;

    oHDVID1_FVH          : out   std_logic_vector(2 downto 0);
    oHDVID1_CE           : out   std_logic;
    oHDVID1_DATA         : out   std_logic_vector(19 downto 0);
    oHDVID1_STD          : out   std_logic_vector(8 downto 0);

    oHDVID2_FVH          : out   std_logic_vector(2 downto 0);
    oHDVID2_CE           : out   std_logic;
    oHDVID2_DATA         : out   std_logic_vector(19 downto 0);
    oHDVID2_STD          : out   std_logic_vector(8 downto 0);

    -- Group 2
    iADV2_VID_SRC       : in    std_logic;              -- '0' select proc in 5-8; '1': select proc out 5-8
    iADV2_PROC_EN       : in    std_logic;                 
    iADV2_CHROMA_CTRL   : in    tCHROMA_PROC_CTRL;
    oADV2_CHROMA_STATUS : out   tCHROMA_PROC_STATUS;
    oADV2_VID_CE        : out   tD1_x4;
    oADV2_VID_DATA      : out   tD96_x4;
    oADV2_VID_ALPHA     : out   tD48_x4;
    oADV2_VID_FVH       : out   tD3_x4;
    oADV2_VID_STD       : out   tD9_x4
);
end adv_proc_top;

architecture rtl of adv_proc_top is  
    
    signal adv1_vid_ce      : tD1_x4;
    signal adv1_vid_data    : tD96_x4;
    signal avd1_vid_alpha   : tD48_x4;
    signal adv1_vid_fvh     : tD3_x4;
    signal adv1_vid_std     : tD9_x4;


    signal adv2_vid_ce      : tD1_x4;
    signal adv2_vid_data    : tD96_x4;
    signal avd2_vid_alpha   : tD48_x4;
    signal adv2_vid_fvh     : tD3_x4;
    signal adv2_vid_std     : tD9_x4;    
     
begin

    -------------------------------------------------------------------------
    -- Group 1
    --------------------------------------------------------------------------
    adv1_gen: if (gGRP1_EN='1') generate
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                vid_mux: for i in 0 to 3 loop
                    if (iADV1_VID_SRC='0') then
                        adv1_vid_ce(i)      <= iPROC_IN_VID_CE(i);
                        adv1_vid_data(i)    <= iPROC_IN_VID_DATA(i);
                        avd1_vid_alpha(i)   <= iPROC_IN_VID_ALPHA(i);
                        adv1_vid_fvh(i)     <= iPROC_IN_VID_FVH(i);
                        adv1_vid_std(i)     <= iPROC_IN_VID_STD(i);
                    else
                        adv1_vid_ce(i)      <= iPROC_OUT_VID_CE(i);
                        adv1_vid_data(i)    <= iPROC_OUT_VID_DATA(i);
                        avd1_vid_alpha(i)   <= iPROC_OUT_VID_ALPHA(i);
                        adv1_vid_fvh(i)     <= iPROC_OUT_VID_FVH(i);
                        adv1_vid_std(i)     <= iPROC_OUT_VID_STD(i);
                    end if;
                end loop;
            end if;
        end process;
        
        chromaticity_top_inst: entity work.chromaticity_top
        generic map(
            gVID_CH_EN      => gGRP1_CHRM_EN,
            gCAL_BITS       => gCAL_BITS,
            gSUPPORT_4K     => gGRP1_4K_EN,
            gVID_ALPHA_EN   => gGRP1_ALPHA_EN
            )
        port map(
            iVID_CLK            => iVID_CLK,
            iVID_IN_CE          => adv1_vid_ce,
            iVID_IN_DATA        => adv1_vid_data,
            iVID_IN_ALPHA       => avd1_vid_alpha,
            iVID_IN_FVH         => adv1_vid_fvh,
            iVID_IN_STD         => adv1_vid_std,

            oHDVID_FVH          => oHDVID1_FVH,
            oHDVID_CE           => oHDVID1_CE,
            oHDVID_DATA         => oHDVID1_DATA,
            oHDVID_STD          => oHDVID1_STD,

            oVID_OUT_CE         => oADV1_VID_CE,
            oVID_OUT_DATA       => oADV1_VID_DATA,
            oVID_OUT_ALPHA      => oADV1_VID_ALPHA,
            oVID_OUT_FVH        => oADV1_VID_FVH,
            
            iREG_CLK            => iREG_CLK,
            iADV_PROC_EN        => iADV1_PROC_EN,
            iCHROMA_PROC_CTRL   => iADV1_CHROMA_CTRL,
            oCHROMA_PROC_STATUS => oADV1_CHROMA_STATUS
        );
        oADV1_VID_STD   <= adv1_vid_std;
    
    end generate adv1_gen;
    
   -------------------------------------------------------------------------
    -- Group 2
    --------------------------------------------------------------------------
    adv2_gen: if (gGRP2_EN='1') generate
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                vid_mux: for i in 0 to 3 loop
                    if (iADV2_VID_SRC='0') then
                        adv2_vid_ce(i)      <= iPROC_IN_VID_CE(i+4);
                        adv2_vid_data(i)    <= iPROC_IN_VID_DATA(i+4);
                        avd2_vid_alpha(i)   <= iPROC_IN_VID_ALPHA(i+4);
                        adv2_vid_fvh(i)     <= iPROC_IN_VID_FVH(i+4);
                        adv2_vid_std(i)     <= iPROC_IN_VID_STD(i+4);
                    else
                        adv2_vid_ce(i)      <= iPROC_OUT_VID_CE(i+4);
                        adv2_vid_data(i)    <= iPROC_OUT_VID_DATA(i+4);
                        avd2_vid_alpha(i)   <= iPROC_OUT_VID_ALPHA(i+4);
                        adv2_vid_fvh(i)     <= iPROC_OUT_VID_FVH(i+4);
                        adv2_vid_std(i)     <= iPROC_OUT_VID_STD(i+4);
                    end if;
                end loop;
            end if;
        end process;
        
        chromaticity_top_inst: entity work.chromaticity_top
        generic map(
            gVID_CH_EN      => gGRP2_CHRM_EN,
            gCAL_BITS       => gCAL_BITS,
            gSUPPORT_4K     => gGRP2_4K_EN,
            gVID_ALPHA_EN   => gGRP2_ALPHA_EN
            )
        port map(
            iVID_CLK            => iVID_CLK,
            iVID_IN_CE          => adv2_vid_ce,
            iVID_IN_DATA        => adv2_vid_data,            
            iVID_IN_ALPHA       => avd2_vid_alpha,
            iVID_IN_FVH         => adv2_vid_fvh,
            iVID_IN_STD         => adv2_vid_std,
            
            oHDVID_FVH          => oHDVID2_FVH,
            oHDVID_CE           => oHDVID2_CE,
            oHDVID_DATA         => oHDVID2_DATA,
            oHDVID_STD          => oHDVID2_STD,
            
            oVID_OUT_CE         => oADV2_VID_CE,
            oVID_OUT_DATA       => oADV2_VID_DATA,
            oVID_OUT_ALPHA      => oADV2_VID_ALPHA,
            oVID_OUT_FVH        => oADV2_VID_FVH,
            
            iREG_CLK            => iREG_CLK,
            iADV_PROC_EN        => iADV2_PROC_EN,
            iCHROMA_PROC_CTRL   => iADV2_CHROMA_CTRL,
            oCHROMA_PROC_STATUS => oADV2_CHROMA_STATUS
        );
        oADV2_VID_STD   <= adv2_vid_std;
    
    end generate adv2_gen;
                   
end rtl;

