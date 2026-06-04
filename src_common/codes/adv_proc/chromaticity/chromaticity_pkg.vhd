library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

package chromaticity_pkg is
    
    type tCOEFF_ARRAY is array(0 to 8) of std_logic_vector(15 downto 0);
        
    type tCHROMA_PROC_CTRL is record
        proc_bypass     : std_logic;
        out_clip_en     : std_logic;
        lut_gbrS_en     : std_logic;
        gbr_S2D_en      : std_logic;
        lut_gbrD_en     : std_logic;
        
        lut_gbrS_wen    : std_logic;
        lut_gbrS_waddr  : std_logic_vector(11 downto 0);
        lut_gbrS_wdata  : std_logic_vector(11 downto 0);
        lut_gbrD_wen    : std_logic;
        lut_gbrD_waddr  : std_logic_vector(11 downto 0);
        lut_gbrD_wdata  : std_logic_vector(11 downto 0);

-- Add 3D lut init interface.    2025/03/04  CW        
        lut_3d_en       : std_logic;                          
        lut_3d_wen      : std_logic;                          
        lut_3d_waddr    : std_logic_vector(15 downto 0);
        lut_3d_wdata    : std_logic_vector(29 downto 0);

-- Add UHD2HD_Downscaler interface.    2025/03/18  CW        
        uhd2hd_en       : std_logic;                          
-- Add ADV input clip_down and clip_up.    2025/07/18  CW        
        clip_down       : std_logic;                          
        clip_up         : std_logic;                          

    
        coeff_yc2gbr    : tCOEFF_ARRAY;
        coeff_S2D       : tCOEFF_ARRAY;
        coeff_gbr2yc    : tCOEFF_ARRAY;
    end record;
    
    type tCHROMA_PROC_STATUS is record
        undefined       : std_logic_vector(31 downto 0);
    end record;
    
end chromaticity_pkg;

