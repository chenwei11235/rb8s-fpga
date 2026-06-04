
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package ddr_intf_pkg is
    
    constant cDDR_CHIP_NUM      : integer:=4;
    constant cDDR_DATA_WIDTH    : integer:=16;
    constant cDDR_BURST_LENGTH  : integer:=8;
    constant cDDR_COL_ADDR_WIDTH: integer:=14;
    constant cDDR_ROW_ADDR_WIDTH: integer:=14;
    
    -- app interface
    constant cAPP_DATA_WIDTH    : integer:=cDDR_CHIP_NUM*cDDR_DATA_WIDTH*cDDR_BURST_LENGTH;
    constant cAPP_ADDR_WIDTH    : integer:=cDDR_COL_ADDR_WIDTH+cDDR_ROW_ADDR_WIDTH;
        
    -- mig_arbiter
    constant cARBITER_CHAN_MAX  : integer:=4;   -- 2^N for write and read channels respectively (Not support other values!)
    constant cARBITER_CHAN_INT  : integer:=(2**cARBITER_CHAN_MAX);
    constant cARBITER_WCHAN_EN  : std_logic_vector(cARBITER_CHAN_INT-1 downto 0):="1111111111111111";
    constant cARBITER_RCHAN_EN  : std_logic_vector(cARBITER_CHAN_INT-1 downto 0):="1111111111111111";
--    constant cARBITER_WCHAN_EN  : std_logic_vector(cARBITER_CHAN_INT-1 downto 0):="0000000000001111";
--    constant cARBITER_RCHAN_EN  : std_logic_vector(cARBITER_CHAN_INT-1 downto 0):="0000000000001111";
    type tARBITER_CMD  is array (0 to cARBITER_CHAN_INT-1) of std_logic;
    type tARBITER_ADDR is array (0 to cARBITER_CHAN_INT-1) of std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    type tARBITER_DATA is array (0 to cARBITER_CHAN_INT-1) of std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    type tARBITER_DATA_128b is array (0 to cARBITER_CHAN_INT-1) of std_logic_vector(127 downto 0);
    type tARBITER_DATA_MCNT is array (0 to cARBITER_CHAN_INT-1) of std_logic_vector(1 downto 0);
    
end ddr_intf_pkg;



