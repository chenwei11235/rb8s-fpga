-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  KZ      2017/08/22  Initial Draft
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package mem_end_cap_pkg is

    type tMEM_END_CTRL is record
        
        dbg_reg_ctrl1       : std_logic_vector(31 downto 0);
        dbg_reg_ctrl2       : std_logic_vector(31 downto 0);
        
    end record;
    
    type tMEM_END_STATUS is record
    
        dbg_reg_status1     : std_logic_vector(31 downto 0);
        dbg_reg_status2     : std_logic_vector(31 downto 0);
        
    end record;
        
end package;