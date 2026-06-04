library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package hdmi13_pkg is
    
    type tHDMI13_IN_state  is record
        vid_std         : std_logic_vector(8 downto 0);
        vid_pres        : std_logic;        --hdmi video is present 1:present 0:not present
        connected       : std_logic;        --hdmi cable status. 0:not connected 1:connected        
        aud_pres        : std_logic_vector(3 downto 0);  --pair 
    end record;   
    
    
end package;
