-----------------------------------------------------------------------------------------
-- Description
--      
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2018/08/15  Initial Draft
-- 1.2  ligx      2018/09/05  Insert delay 10m in the PAL CVBS command
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.ALL; 

package i2c_adv7281_ctrl_pkg is

    constant gSLV_ADDR_9548     : std_logic_vector(7 downto 0):=x"E8";  -- should use channel 8
    constant gSLV_ADDR_ADV7281  : std_logic_vector(7 downto 0):=x"40";   
    
    constant cPAL_CVBS_ROM_ADDR     : integer:= 0;
    constant cPAL_CVBS_REG_SIZE     : integer:= (17+16)*3;
    constant cNTSC_CVBS_ROM_ADDR    : integer:= (cPAL_CVBS_ROM_ADDR + cPAL_CVBS_REG_SIZE);
    constant cNTSC_CVBS_REG_SIZE    : integer:= 17*3;
    constant cYC_ROM_ADDR           : integer:= (cNTSC_CVBS_ROM_ADDR + cNTSC_CVBS_REG_SIZE);
    constant cYC_REG_SIZE           : integer:= 19*3;
    constant cYUV_ROM_ADDR          : integer:= (cYC_ROM_ADDR + cYC_REG_SIZE);
    constant cYUV_REG_SIZE          : integer:= 25*3;
    
    constant cCMD_BYTES     : integer:=(cPAL_CVBS_REG_SIZE + cNTSC_CVBS_REG_SIZE + cYC_REG_SIZE + cYUV_REG_SIZE);    --234 bytes 
    constant cROM_SIZE      : integer:= cCMD_BYTES;    -- 
        
    type tCMD_ROM is array (0 to cROM_SIZE-1) of std_logic_vector(7 downto 0);
    constant cCMD_ROM : tCMD_ROM :=(
        -- Slave            Register    Register
        -- Address          Address     Value
        --
        -- Index 0: PAL CVBS
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander  
        x"00",             x"00",    x"0A",         --delay 10ms         
        gSLV_ADDR_ADV7281,  x"0F",      x"00",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"00",      x"01",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"02",      x"04",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"03",      x"0C",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"08",      x"7E",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"0C",      x"34",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"14",      x"11",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"17",      x"E1",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"18",      x"13",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"19",      x"F1",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"1D",      x"40",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"2C",      x"AE",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"4D",      x"EE",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"54",      x"C0",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"C4",      x"02",
        x"00",             x"00",    x"0A",         --delay 10ms
        gSLV_ADDR_ADV7281,  x"F3",      x"18",             
        
        -- Index 29: NTSC YUV
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander   
        gSLV_ADDR_ADV7281,  x"0F",      x"00",
        gSLV_ADDR_ADV7281,  x"00",      x"01",
        gSLV_ADDR_ADV7281,  x"02",      x"04",
        gSLV_ADDR_ADV7281,  x"03",      x"0C",
        gSLV_ADDR_ADV7281,  x"08",      x"7E",
        gSLV_ADDR_ADV7281,  x"0C",      x"34",
        gSLV_ADDR_ADV7281,  x"14",      x"11",
        gSLV_ADDR_ADV7281,  x"17",      x"C1",
        gSLV_ADDR_ADV7281,  x"18",      x"13",
        gSLV_ADDR_ADV7281,  x"19",      x"F1",
        gSLV_ADDR_ADV7281,  x"1D",      x"40",
        gSLV_ADDR_ADV7281,  x"2C",      x"AE",
        gSLV_ADDR_ADV7281,  x"4D",      x"EE",
        gSLV_ADDR_ADV7281,  x"54",      x"C0",
        gSLV_ADDR_ADV7281,  x"C4",      x"02",
        gSLV_ADDR_ADV7281,  x"F3",      x"18", 
        
        -- Index 29: YC
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander   
        gSLV_ADDR_ADV7281,  x"0F",      x"00",
        gSLV_ADDR_ADV7281,  x"00",      x"0B",
        gSLV_ADDR_ADV7281,  x"0E",      x"80",
        gSLV_ADDR_ADV7281,  x"9C",      x"00",
        gSLV_ADDR_ADV7281,  x"9C",      x"FF",
        gSLV_ADDR_ADV7281,  x"0E",      x"00",
        gSLV_ADDR_ADV7281,  x"0E",      x"80",
        gSLV_ADDR_ADV7281,  x"9C",      x"00",
        gSLV_ADDR_ADV7281,  x"9C",      x"FF",
        gSLV_ADDR_ADV7281,  x"0E",      x"00",
        gSLV_ADDR_ADV7281,  x"02",      x"04",
        gSLV_ADDR_ADV7281,  x"03",      x"0C",
        gSLV_ADDR_ADV7281,  x"0C",      x"34",
        gSLV_ADDR_ADV7281,  x"1D",      x"40",
        gSLV_ADDR_ADV7281,  x"54",      x"C0",
        gSLV_ADDR_ADV7281,  x"80",      x"51", 
        gSLV_ADDR_ADV7281,  x"81",      x"51", 
        gSLV_ADDR_ADV7281,  x"82",      x"68",
        
        -- Index 29: YUV
        gSLV_ADDR_9548,     x"00",      x"40",       -- i2c expander   
        gSLV_ADDR_ADV7281,  x"0F",      x"00",
        gSLV_ADDR_ADV7281,  x"00",      x"0C",
        gSLV_ADDR_ADV7281,  x"02",      x"04",
        gSLV_ADDR_ADV7281,  x"03",      x"0C",
        gSLV_ADDR_ADV7281,  x"04",      x"B5",
        gSLV_ADDR_ADV7281,  x"0C",      x"34",
        gSLV_ADDR_ADV7281,  x"14",      x"11",
        gSLV_ADDR_ADV7281,  x"17",      x"E1",
        gSLV_ADDR_ADV7281,  x"18",      x"13",
        gSLV_ADDR_ADV7281,  x"2B",      x"E1",
        gSLV_ADDR_ADV7281,  x"2C",      x"AE",
        gSLV_ADDR_ADV7281,  x"4D",      x"EE",
        gSLV_ADDR_ADV7281,  x"50",      x"08",
        gSLV_ADDR_ADV7281,  x"FC",      x"06",
        gSLV_ADDR_ADV7281,  x"C3",      x"87",
        gSLV_ADDR_ADV7281,  x"C4",      x"82", 
        gSLV_ADDR_ADV7281,  x"1D",      x"40", 
        gSLV_ADDR_ADV7281,  x"54",      x"C0",
        gSLV_ADDR_ADV7281,  x"08",      x"80",
        gSLV_ADDR_ADV7281,  x"E3",      x"80",
        gSLV_ADDR_ADV7281,  x"E4",      x"80",
        gSLV_ADDR_ADV7281,  x"F3",      x"14",
        gSLV_ADDR_ADV7281,  x"DE",      x"00",
        gSLV_ADDR_ADV7281,  x"DF",      x"00"        
    );      
        
end i2c_adv7281_ctrl_pkg;
