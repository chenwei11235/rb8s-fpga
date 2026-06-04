-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date                Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2018/02/27        Initial Draft
-- 1.2  ligx      2018/03/07        Add tAUDIO_PROC_OUT_CTRL;
--                                  rename tAUDIO_PROC_CTRL to tAUDIO_PROC_IN_CTRL;tAUDIO_PROC_STATUS to tAUDIO_PROC_IN_STATUS;
-- 1.3	ligx      2018/03/19        Correct the signal types for aud_emb_en etc
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
library work;
use work.array_data_pkg.all;

package audio_proc_pkg is
    type tAUDIO_PROC_IN_CTRL is record
        emb_aud_src_sel : std_logic_vector(2 downto 0);
        aud_src_sel     : tD7_x16;
        aud_src_mode    : tD2_x16;
        aud_src_tsg_en  : std_logic_vector(7 downto 0);    --for debug
    end record;    
    
    type tAUDIO_PROC_IN_STATUS is record
        aud_pres        : std_logic_vector(15 downto 0);
        aud_nonPCM_bit  : std_logic_vector(15 downto 0);  
    end record;
    
    type tAUDIO_PROC_OUT_CTRL is record
        aud_emb_en          : std_logic_vector(3 downto 0);  --group0-3
        aud_emb_nonPCM_bit  : std_logic_vector(7 downto 0);
        aud_emb_Vbit        : std_logic_vector(7 downto 0);
        aud_force_mute      : std_logic;
        vid_switch_cut      : std_logic;
        aud_fade_disable    : std_logic;
        aud_fade_step_up    : std_logic_vector(18 downto 0);
        aud_fade_step_dn    : std_logic_vector(18 downto 0);             
    end record;
    
end package;