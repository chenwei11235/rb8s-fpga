-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/09/28  Initial Draft
-- 1.2  ZK      2017/11/20  Add h2c/c2h fifo parameters
-- 1.3  ZK      2017/12/15  Add alarm
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

package alarm_debug_cap_pkg is
    
    constant gALARM_NUM     : integer:=1024;
    
    type tDEBUG_DMA_CTRL is record
        h2c_fifo_rst   : std_logic;
        h2c_fifo_ren   : std_logic;
        c2h_fifo_rst   : std_logic;
        c2h_fifo_ren   : std_logic;
    end record;

    type tDEBUG_DMA_STATUS is record
        h2c_fifo_dcnt       : std_logic_vector(15 downto 0);
        h2c_fifo_status     : std_logic_vector(1 downto 0);
        h2c_fifo_rdata      : std_logic_vector(31 downto 0);
        h2c_debug_out       : std_logic_vector(31 downto 0);
        c2h_fifo_dcnt       : std_logic_vector(15 downto 0);
        c2h_fifo_status     : std_logic_vector(1 downto 0);
        c2h_fifo_rdata      : std_logic_vector(31 downto 0);
        c2h_debug_out       : std_logic_vector(31 downto 0);
    end record;
    
    type tALARM_DEBUG_CTRL is record
        
        dbg_reg_ctrl1   : std_logic_vector(31 downto 0);
        dbg_reg_ctrl2   : std_logic_vector(31 downto 0);
        
        debug_dma       : tDEBUG_DMA_CTRL;
    end record;
        
    type tALARM_DEBUG_STATUS is record
        
        alarm           : std_logic_vector(gALARM_NUM-1 downto 0);
        debug_dma       : tDEBUG_DMA_STATUS;
        
    end record;
        
end package;