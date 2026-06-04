library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package proc_rgb_pkg is

    ---------------------------------------------------------------------------
    --      Record
    ---------------------------------------------------------------------------
    type tPROC_RGB_CTRL is record
        
        rgb_r_gain_en       : std_logic;      -- procamp_en[8]
        rgb_r_offset_en     : std_logic;      -- procamp_en[9]
        rgb_g_gain_en       : std_logic;      -- procamp_en[10]
        rgb_g_offset_en     : std_logic;      -- procamp_en[11]
        rgb_b_gain_en       : std_logic;      -- procamp_en[12]
        rgb_b_offset_en     : std_logic;      -- procamp_en[13]

        ----------------------------------------------------------
        -- RGB Processing
        ----------------------------------------------------------
        r_gain              : std_logic_vector(10 downto 0);    -- (4 int + 7 frac)
        r_offset            : std_logic_vector(10 downto 0);    -- (b10: sign; b9..0: abs offset)
        g_gain              : std_logic_vector(10 downto 0);    -- (4 int + 7 frac)
        g_offset            : std_logic_vector(10 downto 0);    -- (b10: sign; b9..0: abs offset)
        b_gain              : std_logic_vector(10 downto 0);    -- (4 int + 7 frac)
        b_offset            : std_logic_vector(10 downto 0);    -- (b10: sign; b9..0: abs offset)
        
        ----------------------------------------------------------
        -- Mixer
        ----------------------------------------------------------        
        rgba_mixer_en       : std_logic;                        -- mixing enable
        rgba_mixer_bg       : std_logic_vector(29 downto 0);    -- background of the mixer, r/g/b
    end record;


end package;
 
 
