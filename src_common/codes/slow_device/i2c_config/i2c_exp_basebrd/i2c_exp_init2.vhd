-----------------------------------------------------------------------------------------
-- Description
--      Initialization for Audio Volumn Chip TLV320AIC32, HDMI Rx Chip ADV7619
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2018/04/19  Initial Draft
-- 1.2  ligx    2018/04/20  Add si9136 audio initial
-- 1.3  wyk		2018/04/24	Add enable active mode
-- 1.4  ligx    2018/08/01  Add Initial ADV7619 EDID DATA and enable it
-- 1.5  ligx    2018/08/07  Modified EDID DATA for RB8
-- 1.6	ligx	2018/08/10  Correct HDMI1.3 edit data; Monitor Name is RB8HDMI13
--							Add HPA_AUTO_INT_EDID register for automatic generate hotplug after poweron
-- 1.7  ligx    2018/08/14  Add AD1937 initial command
-- 1.8  ligx    2018/11/12  Add CS5368\CS4385 initial for Analog Audio A/D,D/A
-- 1.9  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-- 1.10 ZK      2019/05/22  Default to enable Headphone volumn after power up
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_exp_init2 is
generic(
    gSLV_ADDR_9548      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_TLV320A   : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_SIL9136   : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_AD1937    : std_logic_vector(7 downto 0):=x"00"; --VAOP AD DA chip
    gSLV_ADDR_CS5368    : std_logic_vector(7 downto 0):=x"00"; --Analog Audio A/D 
    gSLV_ADDR_CS4385    : std_logic_vector(7 downto 0):=x"00"  --VAOP Audio D/A
);
port (
    iCLK50M     : in    std_logic;
    iTIMER_1MS  : in    std_logic;
    iSYS_RESET  : in    std_logic;
    iINIT_REQ   : in    std_logic;      -- low-to-high to request an initialization
    
    oCMD_FLAG   : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG   : out   std_logic; 
    oSLV_ADDR   : out   std_logic_vector(7 downto 0);
    oREG_ADDR   : out   std_logic_vector(7 downto 0);
    oW0R1       : out   std_logic;
    oWDATA      : out   std_logic_vector(7 downto 0);
    iBUS_BUSY   : in    std_logic       -- bus busy flag
);
end i2c_exp_init2;

architecture RTL of i2c_exp_init2 is    
    signal init_req_d1  : std_logic;
    signal init_req_d2  : std_logic;
    signal init_start   : std_logic;    
    signal cmd_rom_addr : std_logic_vector(9 downto 0);
    signal cmd_rom_data : std_logic_vector(7 downto 0);
        
    component i2c_cmd_seq_w
    port (
        iSYS_RESET      : in    std_logic;
        iCLK50M         : in    std_logic;     
        iTIMER_1MS      : in    std_logic;
        iCMD_START      : in    std_logic;                      -- one clock high to start the command sequence
        iCMD_BYTES      : in    std_logic_vector(9 downto 0);   -- byte number of commands, minus 1
        oCMD_ROM_ADDR   : out   std_logic_vector(9 downto 0);
        iCMD_ROM_DATA   : in    std_logic_vector(7 downto 0);
        
        oCMD_FLAG       : out   std_logic;                      -- high to indicate the command is executing
        oCMD_TRIG       : out   std_logic; 
        oSLV_ADDR       : out   std_logic_vector(7 downto 0);
        oREG_ADDR       : out   std_logic_vector(7 downto 0);
        oW0R1           : out   std_logic;
        oWDATA          : out   std_logic_vector(7 downto 0);
        iBUS_BUSY       : in    std_logic                       -- bus busy flag
    );
    end component;

    constant cCMD_BYTES : integer:= 337 * 3;    -- each command is composed of three bytes,should be less than 1024
    type tCMD_ROM is array (0 to cCMD_BYTES-1) of std_logic_vector(7 downto 0);
    constant cCMD_INIT_ROM : tCMD_ROM :=(
            -- Slave        Register    Register
            -- Address      Address     Value
            -- TLV320AIC32  
            gSLV_ADDR_9548,     x"00",      x"20",       --turn to channel 6 
            gSLV_ADDR_TLV320A,  x"00",      x"00",
--            gSLV_ADDR_TLV320A,  x"33",      x"FF",
--            gSLV_ADDR_TLV320A,  x"41",      x"FF",
--            gSLV_ADDR_TLV320A,  x"2F",      x"FF",
--            gSLV_ADDR_TLV320A,  x"40",      x"FF",
                    -- headphone volum initialization to 0dB
            gSLV_ADDR_TLV320A,  x"33",      x"4D",
            gSLV_ADDR_TLV320A,  x"41",      x"4D",
            gSLV_ADDR_TLV320A,  x"2F",      x"80",
            gSLV_ADDR_TLV320A,  x"40",      x"80",
                  
            gSLV_ADDR_TLV320A,  x"01",      x"00",
            gSLV_ADDR_TLV320A,  x"02",      x"00",
            gSLV_ADDR_TLV320A,  x"03",      x"10",
            gSLV_ADDR_TLV320A,  x"04",      x"04",
            gSLV_ADDR_TLV320A,  x"05",      x"00",
            gSLV_ADDR_TLV320A,  x"06",      x"00",
            gSLV_ADDR_TLV320A,  x"07",      x"0A",
            gSLV_ADDR_TLV320A,  x"08",      x"00",
            gSLV_ADDR_TLV320A,  x"09",      x"21",
            gSLV_ADDR_TLV320A,  x"0A",      x"00",
            gSLV_ADDR_TLV320A,  x"0B",      x"01",
            gSLV_ADDR_TLV320A,  x"0C",      x"00",
            gSLV_ADDR_TLV320A,  x"0D",      x"00",
            gSLV_ADDR_TLV320A,  x"0E",      x"C0",
            gSLV_ADDR_TLV320A,  x"0F",      x"00",
            gSLV_ADDR_TLV320A,  x"10",      x"00",
            gSLV_ADDR_TLV320A,  x"11",      x"FF",
            gSLV_ADDR_TLV320A,  x"12",      x"FF",
            gSLV_ADDR_TLV320A,  x"13",      x"7C",
            gSLV_ADDR_TLV320A,  x"14",      x"00",
            gSLV_ADDR_TLV320A,  x"15",      x"78",
            gSLV_ADDR_TLV320A,  x"16",      x"7C",
            gSLV_ADDR_TLV320A,  x"17",      x"00",
            gSLV_ADDR_TLV320A,  x"18",      x"78",
            gSLV_ADDR_TLV320A,  x"19",      x"80",
            gSLV_ADDR_TLV320A,  x"1A",      x"00",
            gSLV_ADDR_TLV320A,  x"1B",      x"FE",
            gSLV_ADDR_TLV320A,  x"1C",      x"00",
            gSLV_ADDR_TLV320A,  x"1D",      x"00",
            gSLV_ADDR_TLV320A,  x"1E",      x"FE",
            gSLV_ADDR_TLV320A,  x"1F",      x"00",
            gSLV_ADDR_TLV320A,  x"20",      x"18",
            gSLV_ADDR_TLV320A,  x"21",      x"18",
            gSLV_ADDR_TLV320A,  x"22",      x"00",
            gSLV_ADDR_TLV320A,  x"23",      x"00",
            gSLV_ADDR_TLV320A,  x"24",      x"00",
            gSLV_ADDR_TLV320A,  x"25",      x"E0",
            gSLV_ADDR_TLV320A,  x"26",      x"14",
            gSLV_ADDR_TLV320A,  x"27",      x"00",
            gSLV_ADDR_TLV320A,  x"28",      x"80",
            gSLV_ADDR_TLV320A,  x"29",      x"00",
            gSLV_ADDR_TLV320A,  x"2A",      x"40",
            gSLV_ADDR_TLV320A,  x"2B",      x"00",
            gSLV_ADDR_TLV320A,  x"2C",      x"00",
            gSLV_ADDR_TLV320A,  x"2D",      x"00",
            gSLV_ADDR_TLV320A,  x"2E",      x"00",
            gSLV_ADDR_TLV320A,  x"30",      x"00",
            gSLV_ADDR_TLV320A,  x"31",      x"00",
            gSLV_ADDR_TLV320A,  x"32",      x"00",
            gSLV_ADDR_TLV320A,  x"34",      x"00",
            gSLV_ADDR_TLV320A,  x"35",      x"00",
            gSLV_ADDR_TLV320A,  x"36",      x"00",
            gSLV_ADDR_TLV320A,  x"37",      x"00",
            gSLV_ADDR_TLV320A,  x"38",      x"00",
            gSLV_ADDR_TLV320A,  x"39",      x"00",
            gSLV_ADDR_TLV320A,  x"3A",      x"04",
            gSLV_ADDR_TLV320A,  x"3B",      x"00",
            gSLV_ADDR_TLV320A,  x"3C",      x"00",
            gSLV_ADDR_TLV320A,  x"3D",      x"00",
            gSLV_ADDR_TLV320A,  x"3E",      x"00",
            gSLV_ADDR_TLV320A,  x"3F",      x"00",
            gSLV_ADDR_TLV320A,  x"42",      x"00",
            gSLV_ADDR_TLV320A,  x"43",      x"00",
            gSLV_ADDR_TLV320A,  x"44",      x"00",
            gSLV_ADDR_TLV320A,  x"45",      x"00",
            gSLV_ADDR_TLV320A,  x"46",      x"00",
            gSLV_ADDR_TLV320A,  x"47",      x"00",
            gSLV_ADDR_TLV320A,  x"48",      x"04",
            gSLV_ADDR_TLV320A,  x"49",      x"00",
            gSLV_ADDR_TLV320A,  x"4A",      x"00",
            gSLV_ADDR_TLV320A,  x"4B",      x"00",
            gSLV_ADDR_TLV320A,  x"4C",      x"00",
            gSLV_ADDR_TLV320A,  x"4D",      x"00",
            gSLV_ADDR_TLV320A,  x"4E",      x"00",
            gSLV_ADDR_TLV320A,  x"4F",      x"00",
            gSLV_ADDR_TLV320A,  x"50",      x"00",
            gSLV_ADDR_TLV320A,  x"51",      x"00",
            gSLV_ADDR_TLV320A,  x"52",      x"80",
            gSLV_ADDR_TLV320A,  x"53",      x"00",
            gSLV_ADDR_TLV320A,  x"54",      x"00",
            gSLV_ADDR_TLV320A,  x"55",      x"00",
            gSLV_ADDR_TLV320A,  x"56",      x"09",
            gSLV_ADDR_TLV320A,  x"57",      x"00",
            gSLV_ADDR_TLV320A,  x"58",      x"00",
            gSLV_ADDR_TLV320A,  x"59",      x"00",
            gSLV_ADDR_TLV320A,  x"5A",      x"00",
            gSLV_ADDR_TLV320A,  x"5B",      x"00",
            gSLV_ADDR_TLV320A,  x"5C",      x"80",
            gSLV_ADDR_TLV320A,  x"5D",      x"09",
            gSLV_ADDR_TLV320A,  x"5E",      x"00",
            gSLV_ADDR_TLV320A,  x"5F",      x"00",
            gSLV_ADDR_TLV320A,  x"60",      x"00",
            gSLV_ADDR_TLV320A,  x"61",      x"00",
            gSLV_ADDR_TLV320A,  x"62",      x"00",
            gSLV_ADDR_TLV320A,  x"63",      x"00",
            gSLV_ADDR_TLV320A,  x"64",      x"00",
            gSLV_ADDR_TLV320A,  x"65",      x"01",
            gSLV_ADDR_TLV320A,  x"66",      x"02",          
            -- ADV7619: it has multiple sub-addresses, therefore define here directly
            gSLV_ADDR_9548,     x"00",      x"80",       --turn to channel 8
            x"98",  x"FF",  x"80",      --software reset
            x"00",  x"00",  x"10",      -- wait at leaset 10ms after reset
            x"98",  x"F4",  x"80",
            x"98",  x"F5",  x"7C",
            x"98",  x"F8",  x"4C",
            x"98",  x"F9",  x"64",
            x"98",  x"FA",  x"6C",
            x"98",  x"FB",  x"68",
            x"98",  x"FD",  x"44",
            x"68",  x"C0",  x"03",
            x"68",  x"1B",  x"08",
            x"98",  x"00",  x"1E",
            x"98",  x"01",  x"05",
            x"98",  x"02",  x"F5",
            x"98",  x"03",  x"82",
            x"98",  x"05",  x"38",
            x"98",  x"06",  x"A6",
            x"98",  x"0C",  x"42",
            x"98",  x"15",  x"80",
            x"98",  x"19",  x"90",
            x"98",  x"33",  x"40",
            x"44",  x"BA",  x"00",
            x"44",  x"6C",  x"00",
            x"64",  x"40",  x"81",
            x"4C",  x"B5",  x"01",
            x"4C",  x"C3",  x"00",
            x"4C",  x"CF",  x"00",
            x"98",  x"DD",  x"00",
            x"68",  x"C0",  x"03",
            x"68",  x"00",  x"08",
            x"68",  x"02",  x"03",
            x"68",  x"03",  x"98",
            x"68",  x"10",  x"A5",
            x"68",  x"45",  x"04",
            x"68",  x"97",  x"C0",
            x"68",  x"3D",  x"10",
            x"68",  x"3E",  x"69",
            x"68",  x"3F",  x"46",
            x"68",  x"4E",  x"FE",
            x"68",  x"4F",  x"08",
            x"68",  x"50",  x"00",
            x"68",  x"57",  x"A3",
            x"68",  x"58",  x"07",
            x"68",  x"6C",  x"A6",      -- HPA_AUTO_INT_EDID,selects the type of automatic control on the HPA output pins
            x"68",  x"83",  x"FC",
            x"68",  x"84",  x"03",
            x"68",  x"85",  x"10",
            x"68",  x"86",  x"9B",
            x"68",  x"89",  x"03",
            x"68",  x"9B",  x"03",
            x"68",  x"93",  x"03",
            x"68",  x"5A",  x"80",
            
            --Initial ADV7619 EDID data
            --x"6c",  x"00",  x"00",
            x"6c",  x"01",  x"FF",
            x"6c",  x"02",  x"FF",
            x"6c",  x"03",  x"FF",
            x"6c",  x"04",  x"FF",
            x"6c",  x"05",  x"FF",
            x"6c",  x"06",  x"FF",
            x"6c",  x"07",  x"00",
            x"6c",  x"08",  x"45",  --Manufacturer Name :QLT
            x"6c",  x"09",  x"94",
            x"6c",  x"0A",  x"88",  --Product Code
            x"6c",  x"0B",  x"88",
            x"6c",  x"0C",  x"01",  --Serial Number
            --x"6c",  x"0D",  x"00",
            --x"6c",  x"0E",  x"00",
            --x"6c",  x"0F",  x"00",
            
            x"6c",  x"10",  x"24",  --Week of Manufacture
            x"6c",  x"11",  x"1B",  --year of Manufacture:2018
            x"6c",  x"12",  x"01",
            x"6c",  x"13",  x"03",
            x"6c",  x"14",  x"80",
            x"6c",  x"15",  x"30",
            x"6c",  x"16",  x"1B",
            x"6c",  x"17",  x"78",
            x"6c",  x"18",  x"38",
            x"6c",  x"19",  x"E5",
            x"6c",  x"1A",  x"B5",
            x"6c",  x"1B",  x"A3",
            x"6c",  x"1C",  x"55",
            x"6c",  x"1D",  x"49",
            x"6c",  x"1E",  x"99",
            x"6c",  x"1F",  x"27",
            
            x"6c",  x"20",  x"13",
            x"6c",  x"21",  x"50",
            x"6c",  x"22",  x"54",
            --x"6c",  x"23",  x"00",
            --x"6c",  x"24",  x"00",
            --x"6c",  x"25",  x"00",
            x"6c",  x"26",  x"01",
            x"6c",  x"27",  x"01",
            x"6c",  x"28",  x"01",
            x"6c",  x"29",  x"01",
            x"6c",  x"2A",  x"01",
            x"6c",  x"2B",  x"01",
            x"6c",  x"2C",  x"01",
            x"6c",  x"2D",  x"01",
            x"6c",  x"2E",  x"01",
            x"6c",  x"2F",  x"01",
            
            x"6c",  x"30",  x"01",
            x"6c",  x"31",  x"01",
            x"6c",  x"32",  x"01",
            x"6c",  x"33",  x"01",
            x"6c",  x"34",  x"01",
            x"6c",  x"35",  x"01",
            x"6c",  x"36",  x"02",
            x"6c",  x"37",  x"3A",
            x"6c",  x"38",  x"80",
            x"6c",  x"39",  x"18",
            x"6c",  x"3A",  x"71",
            x"6c",  x"3B",  x"38",
            x"6c",  x"3C",  x"2D",
            x"6c",  x"3D",  x"40",
            x"6c",  x"3E",  x"58",
            x"6c",  x"3F",  x"2C"
            ,
            x"6c",  x"40",  x"45",
            --x"6c",  x"41",  x"00",
            x"6c",  x"42",  x"80",
            x"6c",  x"43",  x"68",
            x"6c",  x"44",  x"21",
            --x"6c",  x"45",  x"00",
            --x"6c",  x"46",  x"00",
            x"6c",  x"47",  x"1E",
            x"6c",  x"48",  x"01",
            x"6c",  x"49",  x"1D",
            x"6c",  x"4A",  x"80",
            x"6c",  x"4B",  x"18",
            x"6c",  x"4C",  x"71",
            x"6c",  x"4D",  x"38",
            x"6c",  x"4E",  x"2D",
            x"6c",  x"4F",  x"40",
            
            x"6c",  x"50",  x"58",
            x"6c",  x"51",  x"2C",
            x"6c",  x"52",  x"45",
            --x"6c",  x"53",  x"00",
            x"6c",  x"54",  x"80",
            x"6c",  x"55",  x"68",
            x"6c",  x"56",  x"21",
            --x"6c",  x"57",  x"00",
            --x"6c",  x"58",  x"00",
            x"6c",  x"59",  x"06",
            --x"6c",  x"5A",  x"00",
            --x"6c",  x"5B",  x"00",
            --x"6c",  x"5C",  x"00",
            x"6c",  x"5D",  x"FC",
            --x"6c",  x"5E",  x"00",
            x"6c",  x"5F",  x"52",  --Monitor Name: RB8HDMI13
            
            x"6c",  x"60",  x"42",
            x"6c",  x"61",  x"38",
            x"6c",  x"62",  x"48",
            x"6c",  x"63",  x"44",
            x"6c",  x"64",  x"4D",
            x"6c",  x"65",  x"49",
            x"6c",  x"66",  x"31",
            x"6c",  x"67",  x"33",
            x"6c",  x"68",  x"0A",
            x"6c",  x"69",  x"20",
            x"6c",  x"6A",  x"20",
            x"6c",  x"6B",  x"20",
            --x"6c",  x"6C",  x"00",
            --x"6c",  x"6D",  x"00",
            --x"6c",  x"6E",  x"00",
            x"6c",  x"6F",  x"10",            
           
            --x"6c",  x"70",  x"00",
            --x"6c",  x"71",  x"00",
            --x"6c",  x"72",  x"00",
            --x"6c",  x"73",  x"00",
            --x"6c",  x"74",  x"00",
            --x"6c",  x"75",  x"00",
            --x"6c",  x"76",  x"00",
            --x"6c",  x"77",  x"00",
            --x"6c",  x"78",  x"00",
            --x"6c",  x"79",  x"00",
            --x"6c",  x"7A",  x"00",
            --x"6c",  x"7B",  x"00",
            --x"6c",  x"7C",  x"00",
            --x"6c",  x"7D",  x"00",
            x"6c",  x"7E",  x"01",
            x"6c",  x"7F",  x"BC",  --check sum;
            
            x"6c",  x"80",  x"02",
            x"6c",  x"81",  x"03",
            x"6c",  x"82",  x"1E",
            x"6c",  x"83",  x"70",
            x"6c",  x"84",  x"4B",
            x"6c",  x"85",  x"04",
            x"6c",  x"86",  x"05",
            x"6c",  x"87",  x"06",
            x"6c",  x"88",  x"10",
            x"6c",  x"89",  x"13",
            x"6c",  x"8A",  x"14",
            x"6c",  x"8B",  x"15",
            x"6c",  x"8C",  x"1F",
            x"6c",  x"8D",  x"20",
            x"6c",  x"8E",  x"21",
            x"6c",  x"8F",  x"22",
            
            x"6c",  x"90",  x"23",
            x"6c",  x"91",  x"0F",
            x"6c",  x"92",  x"04",
            --x"6c",  x"93",  x"00",
            x"6c",  x"94",  x"83",
            x"6c",  x"95",  x"01",
            --x"6c",  x"96",  x"00",
            --x"6c",  x"97",  x"00",
            x"6c",  x"98",  x"65",
            x"6c",  x"99",  x"03",
            x"6c",  x"9A",  x"0C",
            --x"6c",  x"9B",  x"00",
            --x"6c",  x"9C",  x"00",
            --x"6c",  x"9D",  x"00",
            x"6c",  x"9E",  x"02",
            x"6c",  x"9F",  x"3A",
            
            x"6c",  x"A0",  x"80",
            x"6c",  x"A1",  x"18",
            x"6c",  x"A2",  x"71",
            --x"6c",  x"A3",  x"00",
            --x"6c",  x"A4",  x"00",
            --x"6c",  x"A5",  x"00",
            x"6c",  x"A6",  x"58",
            x"6c",  x"A7",  x"2C",
            --x"6c",  x"A8",  x"00",
            --x"6c",  x"A9",  x"00",
            x"6c",  x"AA",  x"80",
            --x"6c",  x"AB",  x"00",
            --x"6c",  x"AC",  x"00",
            --x"6c",  x"AD",  x"00",
            --x"6c",  x"AE",  x"00",
            x"6c",  x"AF",  x"1E", 
            
            x"6c",  x"FF",  x"B0", --checksum ;auto calculated by ADV7619 after enable edit.            
            x"64",  x"74",  x"01", --enable edid_a
            
            --si9136 audio initial
			gSLV_ADDR_SIL9136, x"40", x"C1",
            gSLV_ADDR_SIL9136, x"40", x"C0",	--soft reset
			gSLV_ADDR_SIL9136, x"C7", x"00",	--enter TPI mode
			gSLV_ADDR_SIL9136, x"1E", x"00",	--enter Active mode
            gSLV_ADDR_SIL9136, x"26", x"B1",	--mute
            gSLV_ADDR_SIL9136, x"20", x"90",
            gSLV_ADDR_SIL9136, x"1F", x"80",
            gSLV_ADDR_SIL9136, x"1F", x"91",
            gSLV_ADDR_SIL9136, x"1F", x"A2",
            gSLV_ADDR_SIL9136, x"1F", x"B3",
            gSLV_ADDR_SIL9136, x"27", x"D8",
            gSLV_ADDR_SIL9136, x"24", x"02",
            gSLV_ADDR_SIL9136, x"25", x"0B",
            gSLV_ADDR_SIL9136, x"BF", x"C2",
            gSLV_ADDR_SIL9136, x"C0", x"84",
            gSLV_ADDR_SIL9136, x"C1", x"01",
            gSLV_ADDR_SIL9136, x"C2", x"0A",
            gSLV_ADDR_SIL9136, x"C3", x"38",
            gSLV_ADDR_SIL9136, x"C4", x"17",
            gSLV_ADDR_SIL9136, x"C5", x"0F",
            gSLV_ADDR_SIL9136, x"C6", x"00",
            gSLV_ADDR_SIL9136, x"C7", x"13",
            gSLV_ADDR_SIL9136, x"C8", x"00",
            gSLV_ADDR_SIL9136, x"C9", x"00",
            gSLV_ADDR_SIL9136, x"CA", x"00",
            gSLV_ADDR_SIL9136, x"CB", x"00",
            gSLV_ADDR_SIL9136, x"CC", x"00",
            gSLV_ADDR_SIL9136, x"CD", x"00",
            gSLV_ADDR_SIL9136, x"26", x"A1",
            
            --AD1937(VAOP)
            gSLV_ADDR_9548,    x"00", x"40",       --turn to channel 7
            gSLV_ADDR_AD1937,  x"00", x"C8",
            gSLV_ADDR_AD1937,  x"01", x"01",
            gSLV_ADDR_AD1937,  x"02", x"00",
            gSLV_ADDR_AD1937,  x"03", x"00",
            gSLV_ADDR_AD1937,  x"04", x"00",
            gSLV_ADDR_AD1937,  x"05", x"00",
            gSLV_ADDR_AD1937,  x"06", x"00",
            gSLV_ADDR_AD1937,  x"07", x"00",
            gSLV_ADDR_AD1937,  x"08", x"00",
            gSLV_ADDR_AD1937,  x"09", x"00",
            gSLV_ADDR_AD1937,  x"0A", x"00",
            gSLV_ADDR_AD1937,  x"0B", x"00",
            gSLV_ADDR_AD1937,  x"0C", x"00",
            gSLV_ADDR_AD1937,  x"0D", x"00",
            gSLV_ADDR_AD1937,  x"0E", x"02",
            gSLV_ADDR_AD1937,  x"0F", x"00",
            gSLV_ADDR_AD1937,  x"10", x"00",
            
            --CS5368 for Analog Audio A/D
            gSLV_ADDR_CS5368,  x"01", x"87",
            --CS4385 for Analog Audio D/A
            gSLV_ADDR_CS4385,  x"02", x"A1",
            gSLV_ADDR_CS4385,  x"03", x"10",  
            gSLV_ADDR_CS4385,  x"02", x"80"       
    ); 
    
begin

    -------------------------------------------------
    -- Command Trigger
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            init_req_d1 <= iINIT_REQ;
            init_req_d2 <= init_req_d1;
            init_start  <= iSYS_RESET or (init_req_d1 and (not init_req_d2));
        end if;
    end process;

    -------------------------------------------------
    -- Command Sequence Control
    -------------------------------------------------
    cmd_seq_inst: i2c_cmd_seq_w
    port map (
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M,  
        iTIMER_1MS      => iTIMER_1MS,    
        iCMD_START      => init_start,                          -- one clock high to start the command sequence
        iCMD_BYTES      => conv_std_logic_vector(cCMD_BYTES,10), -- byte number of commands, minus 1
        oCMD_ROM_ADDR   => cmd_rom_addr,
        iCMD_ROM_DATA   => cmd_rom_data,
        
        oCMD_FLAG       => oCMD_FLAG,                           -- high to indicate the command is executing
        oCMD_TRIG       => oCMD_TRIG, 
        oSLV_ADDR       => oSLV_ADDR,
        oREG_ADDR       => oREG_ADDR,
        oW0R1           => oW0R1,
        oWDATA          => oWDATA,
        iBUS_BUSY       => iBUS_BUSY                            -- bus busy flag
    );
    
--  -------------------------------------------------
--  -- ROM
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_rom_data    <= cCMD_INIT_ROM(conv_integer(cmd_rom_addr));
        end if;
    end process;
    
end RTL;