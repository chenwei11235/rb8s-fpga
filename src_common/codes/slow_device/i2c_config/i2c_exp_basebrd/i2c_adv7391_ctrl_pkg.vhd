-----------------------------------------------------------------------------------------
-- Description
--      
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2018/08/15  Initial Draft
-- 1.2  ligx      2018/09/05  Insert delay 10m in the PAL CVBS_YC and NTSC CVBS_YC command
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package i2c_adv7391_ctrl_pkg is

    constant gSLV_ADDR_9548     : std_logic_vector(7 downto 0):=x"E8";  -- should use channel 8
    constant gSLV_ADDR_ADV7391  : std_logic_vector(7 downto 0):=x"54";   
    
    constant cPAL_CVBS_YC_ROM_ADDR  : integer:= 0;
    constant cPAL_CVBS_YC_REG_SIZE  : integer:= (11+11)*3;
    constant cPAL_YUV_ROM_ADDR      : integer:= (cPAL_CVBS_YC_ROM_ADDR + cPAL_CVBS_YC_REG_SIZE);
    constant cPAL_YUV_REG_SIZE      : integer:= 12*3;
    constant cNTSC_CVBS_YC_ROM_ADDR : integer:= (cPAL_YUV_ROM_ADDR + cPAL_YUV_REG_SIZE);
    constant cNTSC_CVBS_YC_REG_SIZE : integer:= (6+5)*3;
    constant cNTSC_YUV_ROM_ADDR     : integer:= (cNTSC_CVBS_YC_ROM_ADDR + cNTSC_CVBS_YC_REG_SIZE);
    constant cNTSC_YUV_REG_SIZE     : integer:= 6*3;
    
    constant cCMD_BYTES     : integer:=(cPAL_CVBS_YC_REG_SIZE + cPAL_YUV_REG_SIZE + cNTSC_CVBS_YC_REG_SIZE + cNTSC_YUV_REG_SIZE);  --35*3         -- 
    constant cROM_SIZE      : integer:= cCMD_BYTES;    -- 
        
    type tCMD_ROM is array (0 to cROM_SIZE-1) of std_logic_vector(7 downto 0);
    constant cCMD_ROM : tCMD_ROM :=(
        -- Slave            Register    Register
        -- Address          Address     Value
        --
        -- Index 0: PAL CVBS_YC
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander   ADDR 0    
        x"00",             x"00",    x"0A",         --delay 10ms        
        gSLV_ADDR_ADV7391,  x"17",      x"02",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"00",      x"1C",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"01",      x"00",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"80",      x"11",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"82",      x"C3",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"84",      x"00",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"8C",      x"CB",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"8D",      x"8A",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"8E",      x"09",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"8F",      x"2A",
        x"00",             x"00",    x"0A",         --delay 10ms
        
        -- Index 11: PAL YUV
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander               
        gSLV_ADDR_ADV7391,  x"17",      x"02",
        gSLV_ADDR_ADV7391,  x"00",      x"1C",
        gSLV_ADDR_ADV7391,  x"01",      x"00",
        gSLV_ADDR_ADV7391,  x"80",      x"F1",
        gSLV_ADDR_ADV7391,  x"82",      x"C0",
        gSLV_ADDR_ADV7391,  x"84",      x"00",
        gSLV_ADDR_ADV7391,  x"87",      x"03",
        gSLV_ADDR_ADV7391,  x"9C",      x"00",
        gSLV_ADDR_ADV7391,  x"9D",      x"80",
        gSLV_ADDR_ADV7391,  x"9E",      x"80",
        gSLV_ADDR_ADV7391,  x"9F",      x"80",
        
        -- Index 23: NTSC CVBS_YC
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander   
        x"00",             x"00",    x"0A",         --delay 10ms            
        gSLV_ADDR_ADV7391,  x"17",      x"02",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7391,  x"00",      x"1C",
        x"00",             x"00",    x"0A",
        gSLV_ADDR_ADV7391,  x"01",      x"00",
        x"00",             x"00",    x"0A",
        gSLV_ADDR_ADV7391,  x"80",      x"10",
        x"00",             x"00",    x"0A",
        gSLV_ADDR_ADV7391,  x"82",      x"CB",
        
        -- Index 29: NTSC YUV
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander               
        gSLV_ADDR_ADV7391,  x"17",      x"02",
        gSLV_ADDR_ADV7391,  x"00",      x"1C",
        gSLV_ADDR_ADV7391,  x"01",      x"00",
        gSLV_ADDR_ADV7391,  x"80",      x"10",
        gSLV_ADDR_ADV7391,  x"82",      x"C9"
    );      
        
end i2c_adv7391_ctrl_pkg;
