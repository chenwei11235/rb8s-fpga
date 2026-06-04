
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package nio_top_pkg is

    component clk100m_pll 
    port ( 
        --// Clock in ports
        clk_in1     : in    std_logic;
        --// Clock out ports
        clk_out1    : out   std_logic;
        clk_out2    : out   std_logic;
        clk_out3    : out   std_logic;
        clk_out4    : out   std_logic;
        --// Status and control signals
        reset       : in    std_logic;
        locked      : out   std_logic
    );
    end component;
    
end nio_top_pkg;



