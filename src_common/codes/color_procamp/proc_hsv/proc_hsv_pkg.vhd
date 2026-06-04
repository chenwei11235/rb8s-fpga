library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package proc_hsv_pkg is

    ---------------------------------------------------------------------------
    --      Record
    ---------------------------------------------------------------------------
    type tPROC_HSV_CTRL is record
        
        hsv_s_gain_en       : std_logic;      -- procamp_en[0]
        hsv_s_offset_en     : std_logic;      -- procamp_en[1]
        hsv_v_gain_en       : std_logic;      -- procamp_en[2]
        hsv_v_offset_en     : std_logic;      -- procamp_en[3]
        hsv_h_adj_en        : std_logic;      -- procamp_en[4]
        
        s_gain              : std_logic_vector(10 downto 0);    -- (4 int + 7 frac)
        s_offset            : std_logic_vector(10 downto 0);    -- (b10: sign; b9..0: abs offset)
        v_gain              : std_logic_vector(10 downto 0);    -- (4 int + 7 frac)
        v_offset            : std_logic_vector(10 downto 0);    -- (b10: sign; b9..0: abs offset)
        hue_offset          : std_logic_vector(8 downto 0);     -- (0~359)

    end record;

    ---------------------------------------------------------------------------
    --      Components
    ---------------------------------------------------------------------------


end package;
 
 
