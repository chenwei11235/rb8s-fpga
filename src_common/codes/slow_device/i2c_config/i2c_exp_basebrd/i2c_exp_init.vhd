-----------------------------------------------------------------------------------------
-- Description
--     i2c_exp_init
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK     2017/12/25  config SI5338 successful ,generate 150MHZ,150MHZ,125MHZ,156.25MHZ
-- 1.3  WYK     2017/12/28  Add delay operation to config si5338
-- 1.4  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-- 1.5  ligx    2020/12/08  Update code chenwei modified that add i2c slave lmk03328
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_exp_init is
generic(
    gSLV_ADDR_9548  : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_1983  : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_03328  : std_logic_vector(7 downto 0):=x"00";     -- 2020.10.14 CHENWEI ADD CHIP LMK03328
    gSLV_ADDR_5338  : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_0318  : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR_0324  : std_logic_vector(7 downto 0):=x"00"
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
end i2c_exp_init;

architecture RTL of i2c_exp_init is    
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

--    constant cCMD_BYTES : integer:= 274 * 3;    -- each command is composed of three bytes   3+247+2delay+18+4
    constant cCMD_BYTES : integer:= 338 * 3;    -- each command is composed of three bytes   3+64+247+2delay+18+4  2020.11.9 CHENWEI ADD CHIP LMK03328
    type tCMD_ROM is array (0 to cCMD_BYTES-1) of std_logic_vector(7 downto 0);
    constant cCMD_INIT_ROM : tCMD_ROM :=(
            -- Slave        Register    Register
            -- Address      Address     Value
            -- lmh1983 init  
            gSLV_ADDR_9548,     x"00",      x"10",       --start channel 5
                 
            gSLV_ADDR_1983,     x"13",      x"20",      
            gSLV_ADDR_1983,     x"34",      x"10", 
            
            -- lmk03328 init(the num is 104)    2020.11.9 CHENWEI ADD CHIP LMK03328        
            gSLV_ADDR_03328,        x"0C",    x"1F",            --        DEV_CTL     R12     The first I2C transaction after power cycling LMK03328 should be ignored            
            gSLV_ADDR_03328,        x"0C",    x"1F",            --        DEV_CTL     R12                     
            gSLV_ADDR_03328,        x"0C",    x"DF",            --        DEV_CTL     R12                     
--            gSLV_ADDR_03328,        x"0E",    x"00",            --        INT_MASK    R14                   
--            gSLV_ADDR_03328,        x"0F",    x"00",            --        INT_FLAG_POL    R15               
--            gSLV_ADDR_03328,        x"11",    x"00",            --        INTCTL    R17                     
--            gSLV_ADDR_03328,        x"13",    x"00",            --        STATCTL    R19                     
--            gSLV_ADDR_03328,        x"14",    x"00",            --        MUTELVL1    R20                   
--            gSLV_ADDR_03328,        x"15",    x"00",            --        MUTELVL2    R21                   
--            gSLV_ADDR_03328,        x"16",    x"00",            --        OUT_MUTE    R22     Channel [7:0] Mute Control              
--            gSLV_ADDR_03328,        x"17",    x"00",            --        STATUS_MUTE    R23   STATUS [1:0] Mute Control              
--            gSLV_ADDR_03328,        x"18",    x"00",            --        DYN_DLY    R24                     
            gSLV_ADDR_03328,        x"19",    x"F5",            --        REFDETCTL    R25                   
--            gSLV_ADDR_03328,        x"1B",    x"58",            --        STAT0_INT    R27       PLL1 Loss of Lock (LOL)            
--            gSLV_ADDR_03328,        x"1C",    x"28",            --        STAT1    R28         PLL2 Loss of Lock (LOL)              
--            gSLV_ADDR_03328,        x"1D",    x"06",            --        OSCCTL1    R29                     
            gSLV_ADDR_03328,        x"1E",    x"1C",            --        PWDN    R30                       
            gSLV_ADDR_03328,        x"1F",    x"20",            --        OUTCTL_0    R31                   
            gSLV_ADDR_03328,        x"20",    x"20",            --        OUTCTL_1    R32                   
            gSLV_ADDR_03328,        x"21",    x"06",            --        OUTDIV_0_1    R33                 
            gSLV_ADDR_03328,        x"22",    x"A0",            --        OUTCTL_2    R34                   
            gSLV_ADDR_03328,        x"23",    x"20",            --        OUTCTL_3    R35                   
            gSLV_ADDR_03328,        x"24",    x"05",            --        OUTDIV_2_3    R36                 
            gSLV_ADDR_03328,        x"25",    x"00",            --        OUTCTL_4    R37                   
--            gSLV_ADDR_03328,        x"26",    x"02",            --        OUTDIV_4    R38                   
            gSLV_ADDR_03328,        x"27",    x"00",            --        OUTCTL_5    R39                   
--            gSLV_ADDR_03328,        x"28",    x"02",            --        OUTDIV_5    R40                   
            gSLV_ADDR_03328,        x"29",    x"00",            --        OUTCTL_6    R41                   
--            gSLV_ADDR_03328,        x"2A",    x"05",            --        OUTDIV_6    R42                   
            gSLV_ADDR_03328,        x"2B",    x"50",            --        OUTCTL_7    R43     PLL2              
            gSLV_ADDR_03328,        x"2C",    x"20",            --        OUTDIV_7    R44                   
            gSLV_ADDR_03328,        x"2D",    x"0A",            --        CMOSDIVCTRL    R45                 
--            gSLV_ADDR_03328,        x"2E",    x"00",            --        CMOSDIV0    R46                   
--            gSLV_ADDR_03328,        x"2F",    x"00",            --        CMOSDIV1    R47                   
--            gSLV_ADDR_03328,        x"31",    x"00",            --        STATUS_SLEW    R49                 
            gSLV_ADDR_03328,        x"32",    x"9A",            --        IPCLKSEL    R50                   
--            gSLV_ADDR_03328,        x"33",    x"03",            --        IPCLKCTL    R51                   
--            gSLV_ADDR_03328,        x"34",    x"00",            --        PLL1_RDIV    R52                   
--            gSLV_ADDR_03328,        x"35",    x"00",            --        PLL1_MDIV    R53                   
--            gSLV_ADDR_03328,        x"36",    x"00",            --        PLL2_RDIV    R54                   
--            gSLV_ADDR_03328,        x"37",    x"00",            --        PLL2_MDIV    R55                   
            gSLV_ADDR_03328,        x"38",    x"12",            --        PLL1_CTRL0    R56                 
            gSLV_ADDR_03328,        x"39",    x"06",            --        PLL1_CTRL1    R57                 
            gSLV_ADDR_03328,        x"3A",    x"00",            --        PLL1_NDIV_BY1    R58               
            gSLV_ADDR_03328,        x"3B",    x"C0",            --        PLL1_NDIV_BY0    R59               
            gSLV_ADDR_03328,        x"3C",    x"00",            --        PLL1_FRACNUM_BY2    R60           
            gSLV_ADDR_03328,        x"3D",    x"00",            --        PLL1_FRACNUM_BY1    R61           
            gSLV_ADDR_03328,        x"3E",    x"04",            --        PLL1_FRACNUM_BY0    R62           
            gSLV_ADDR_03328,        x"3F",    x"00",            --        PLL_FRACDEN_BY2    R63             
            gSLV_ADDR_03328,        x"40",    x"00",            --        PLL1_FRACDEN_BY1    R64           
            gSLV_ADDR_03328,        x"41",    x"0D",            --        PLL1_FRACDEN_BY0    R65           
            gSLV_ADDR_03328,        x"42",    x"03",            --        PLL1_MASHCTRL    R66               
            gSLV_ADDR_03328,        x"43",    x"1A",            --        PLL1_LF_R2    R67                 
            gSLV_ADDR_03328,        x"44",    x"04",            --        PLL1_LF_C1    R68                 
            gSLV_ADDR_03328,        x"45",    x"7D",            --        PLL1_LF_R3    R69                 
            gSLV_ADDR_03328,        x"46",    x"07",            --        PLL1_LF_C3    R70                 
            gSLV_ADDR_03328,        x"47",    x"16",            --        PLL2_CTRL0    R71                 
            gSLV_ADDR_03328,        x"48",    x"08",            --        PLL2_CTRL1    R72                 
            gSLV_ADDR_03328,        x"49",    x"00",            --        PLL2_NDIV_BY1    R73               
            gSLV_ADDR_03328,        x"4A",    x"C6",            --        PLL2_NDIV_BY0    R74               
            gSLV_ADDR_03328,        x"4B",    x"00",            --        PLL2_FRACNUM_BY2    R75           
            gSLV_ADDR_03328,        x"4C",    x"00",            --        PLL2_FRACNUM_BY1    R76           
            gSLV_ADDR_03328,        x"4D",    x"00",            --        PLL2_FRACNUM_BY0    R77           
            gSLV_ADDR_03328,        x"4E",    x"00",            --        PLL2_FRACDEN_BY2    R78           
            gSLV_ADDR_03328,        x"4F",    x"00",            --        PLL2_FRACDEN_BY1    R79           
            gSLV_ADDR_03328,        x"50",    x"01",            --        PLL2_FRACDEN_BY0    R80           
            gSLV_ADDR_03328,        x"51",    x"0C",            --        PLL2_MASHCTRL    R81               
            gSLV_ADDR_03328,        x"52",    x"10",            --        PLL2_LF_R2    R82                 
            gSLV_ADDR_03328,        x"53",    x"01",            --        PLL2_LF_C1    R83                 
            gSLV_ADDR_03328,        x"54",    x"04",            --        PLL2_LF_R3     R84                 
            gSLV_ADDR_03328,        x"55",    x"07",            --        PLL2_LF_C3    R85                 
--            gSLV_ADDR_03328,        x"56",    x"00",            --        XO_MARGINING    R86               
--            gSLV_ADDR_03328,        x"57",    x"00",            --        XO_PWRCTRL    R87                 
--            gSLV_ADDR_03328,        x"58",    x"00",            --        XO_OFFSET_GPIO5_STEP_1_BY1    R88 
--            gSLV_ADDR_03328,        x"59",    x"DE",            --        XO_OFFSET_GPIO5_STEP_1_BY0    R89 
--            gSLV_ADDR_03328,        x"5A",    x"01",            --        XO_OFFSET_GPIO5_STEP_2_BY1    R90 
--            gSLV_ADDR_03328,        x"5B",    x"18",            --        XO_OFFSET_GPIO5_STEP_2_BY0    R91 
--            gSLV_ADDR_03328,        x"5C",    x"01",            --        XO_OFFSET_GPIO5_STEP_3_BY1    R92 
--            gSLV_ADDR_03328,        x"5D",    x"4B",            --        XO_OFFSET_GPIO5_STEP_3_BY0    R93 
--            gSLV_ADDR_03328,        x"5E",    x"01",            --        XO_OFFSET_GPIO5_STEP_4_BY1    R94 
--            gSLV_ADDR_03328,        x"5F",    x"86",            --        XO_OFFSET_GPIO5_STEP_4_BY0    R95 
--            gSLV_ADDR_03328,        x"60",    x"01",            --        XO_OFFSET_GPIO5_STEP_5_BY1    R96 
--            gSLV_ADDR_03328,        x"61",    x"BE",            --        XO_OFFSET_GPIO5_STEP_5_BY0    R97 
--            gSLV_ADDR_03328,        x"62",    x"01",            --        XO_OFFSET_GPIO5_STEP_6_BY1    R98 
--            gSLV_ADDR_03328,        x"63",    x"FE",            --        XO_OFFSET_GPIO5_STEP_6_BY0    R99 
--            gSLV_ADDR_03328,        x"64",    x"02",            --        XO_OFFSET_GPIO5_STEP_7_BY1    R100
--            gSLV_ADDR_03328,        x"65",    x"47",            --        XO_OFFSET_GPIO5_STEP_7_BY0    R101
--            gSLV_ADDR_03328,        x"66",    x"02",            --        XO_OFFSET_GPIO5_STEP_8_BY1    R102
--            gSLV_ADDR_03328,        x"67",    x"9E",            --        XO_OFFSET_GPIO5_STEP_8_BY0    R103
--            gSLV_ADDR_03328,        x"68",    x"00",            --        XO_OFFSET_SW_BY1    R104          
--            gSLV_ADDR_03328,        x"69",    x"00",            --        XO_OFFSET_SW_BY0    R105          
--            gSLV_ADDR_03328,        x"6A",    x"05",            --        XO_TIMER    R106                  
            gSLV_ADDR_03328,        x"75",    x"80",            --        PLL1_CTRL2    R117                
            gSLV_ADDR_03328,        x"76",    x"07",            --        PLL1_CTRL3    R118                
            gSLV_ADDR_03328,        x"77",    x"05",            --        PLL1_CALCTRL0    R119              
            gSLV_ADDR_03328,        x"78",    x"00",            --        PLL1_CALCTRL1    R120              
            gSLV_ADDR_03328,        x"83",    x"00",            --        PLL2_CTRL2    R131                
            gSLV_ADDR_03328,        x"84",    x"07",            --        PLL2_CTRL3    R132                
            gSLV_ADDR_03328,        x"85",    x"05",            --        PLL2_CALCTRL0    R133              
            gSLV_ADDR_03328,        x"86",    x"00",            --        PLL2_CALCTRL1    R134              
--            gSLV_ADDR_03328,        x"89",    x"10",            --        NVMCTL    R137                    
--            gSLV_ADDR_03328,        x"8B",    x"00",            --        MEMADR_BY1    R139                
--            gSLV_ADDR_03328,        x"8C",    x"00",            --        MEMADR_BY0    R140                
--            gSLV_ADDR_03328,        x"8E",    x"00",            --        RAMDAT    R142                    
--            gSLV_ADDR_03328,        x"90",    x"00",            --        NVMUNLK    R144                    
--            gSLV_ADDR_03328,        x"91",    x"00",            --        REGCOMMIT_PAGE    R145            
            gSLV_ADDR_03328,        x"0C",    x"9F",            --        DEV_CTL     R12     20201116 CHENWEI ADD FOR "Clear R12.6, R56.1, R71.1"                     
            gSLV_ADDR_03328,        x"38",    x"10",            --        PLL1_CTRL0    R56                 
            gSLV_ADDR_03328,        x"47",    x"14",            --        PLL2_CTRL0    R71                 
            gSLV_ADDR_03328,        x"0C",    x"DF",            --        DEV_CTL     R12     20201116 CHENWEI ADD FOR "Clear R12.6, R56.1, R71.1"                     
            gSLV_ADDR_03328,        x"38",    x"10",            --        PLL1_CTRL0    R56                 
            gSLV_ADDR_03328,        x"47",    x"14",            --        PLL2_CTRL0    R71                 
            gSLV_ADDR_03328,        x"0C",    x"9F",            --        DEV_CTL     R12     20201116 CHENWEI ADD FOR "Clear R12.6, R56.1, R71.1"                     
            gSLV_ADDR_03328,        x"0C",    x"DF",            --        DEV_CTL     R12     20201116 CHENWEI ADD FOR "Clear R12.6, R56.1, R71.1"                     
  
                       
            
            -- si5338 init(the num is 247+2delay)
            -- generate     150,150,125,156.25MHZ
            gSLV_ADDR_9548,    x"00",    x"20",         -- start channel 6
            x"00",             x"00",    x"0C",         -- SI5338    DELAY  12ms
                                                         -- delay added to wait for si5338 to be ready to communicate after turning on            
            gSLV_ADDR_5338,    x"FF",    x"10",         -- config 255 page1
            gSLV_ADDR_5338,    x"E6",    x"10",         -- step 1
            gSLV_ADDR_5338,    x"F1",    x"E5",         -- step 2
            gSLV_ADDR_5338,    x"06",    x"04",         -- step 3 page1
            gSLV_ADDR_5338,    x"1B",    x"F0",         
            gSLV_ADDR_5338,    x"1C",    x"03",
            gSLV_ADDR_5338,    x"1D",    x"62",
            gSLV_ADDR_5338,    x"1E",    x"A2",
            gSLV_ADDR_5338,    x"1F",    x"C0",
            gSLV_ADDR_5338,    x"20",    x"C0",
            gSLV_ADDR_5338,    x"21",    x"C0",
            gSLV_ADDR_5338,    x"22",    x"C0",
            gSLV_ADDR_5338,    x"23",    x"AA",
            gSLV_ADDR_5338,    x"24",    x"06",
            gSLV_ADDR_5338,    x"25",    x"06",
            gSLV_ADDR_5338,    x"26",    x"06",
            gSLV_ADDR_5338,    x"27",    x"06",
            gSLV_ADDR_5338,    x"28",    x"84",
            gSLV_ADDR_5338,    x"29",    x"10",
            gSLV_ADDR_5338,    x"2A",    x"24",
            gSLV_ADDR_5338,    x"2D",    x"00",
            gSLV_ADDR_5338,    x"2E",    x"00",
            gSLV_ADDR_5338,    x"2F",    x"14",
            gSLV_ADDR_5338,    x"30",    x"36",
            gSLV_ADDR_5338,    x"31",    x"10",
            gSLV_ADDR_5338,    x"32",    x"C6",
            gSLV_ADDR_5338,    x"33",    x"07",
            gSLV_ADDR_5338,    x"34",    x"10",
            gSLV_ADDR_5338,    x"35",    x"80",
            gSLV_ADDR_5338,    x"36",    x"05",
            gSLV_ADDR_5338,    x"37",    x"00",
            gSLV_ADDR_5338,    x"38",    x"00",
            gSLV_ADDR_5338,    x"39",    x"00",
            gSLV_ADDR_5338,    x"3A",    x"00",
            gSLV_ADDR_5338,    x"3B",    x"01",
            gSLV_ADDR_5338,    x"3C",    x"00",
            gSLV_ADDR_5338,    x"3D",    x"00",
            gSLV_ADDR_5338,    x"3E",    x"00",
            gSLV_ADDR_5338,    x"3F",    x"10",
            gSLV_ADDR_5338,    x"40",    x"80",
            gSLV_ADDR_5338,    x"41",    x"05",
            gSLV_ADDR_5338,    x"42",    x"00",
            gSLV_ADDR_5338,    x"43",    x"00",
            gSLV_ADDR_5338,    x"44",    x"00",
            gSLV_ADDR_5338,    x"45",    x"00",
            gSLV_ADDR_5338,    x"46",    x"01",
            gSLV_ADDR_5338,    x"47",    x"00",
            gSLV_ADDR_5338,    x"48",    x"00",
            gSLV_ADDR_5338,    x"49",    x"00",
            gSLV_ADDR_5338,    x"4A",    x"10",
            gSLV_ADDR_5338,    x"4B",    x"00",
            gSLV_ADDR_5338,    x"4C",    x"07",
            gSLV_ADDR_5338,    x"4D",    x"00",
            gSLV_ADDR_5338,    x"4E",    x"00",
            gSLV_ADDR_5338,    x"4F",    x"00",
            gSLV_ADDR_5338,    x"50",    x"00",
            gSLV_ADDR_5338,    x"51",    x"01",
            gSLV_ADDR_5338,    x"52",    x"00",
            gSLV_ADDR_5338,    x"53",    x"00",
            gSLV_ADDR_5338,    x"54",    x"00",
            gSLV_ADDR_5338,    x"55",    x"10",
            gSLV_ADDR_5338,    x"56",    x"33",
            gSLV_ADDR_5338,    x"57",    x"05",
            gSLV_ADDR_5338,    x"58",    x"04",
            gSLV_ADDR_5338,    x"59",    x"00",
            gSLV_ADDR_5338,    x"5A",    x"00",
            gSLV_ADDR_5338,    x"5B",    x"00",
            gSLV_ADDR_5338,    x"5C",    x"05",
            gSLV_ADDR_5338,    x"5D",    x"00",
            gSLV_ADDR_5338,    x"5E",    x"00",
            gSLV_ADDR_5338,    x"5F",    x"00",
            gSLV_ADDR_5338,    x"61",    x"00",
            gSLV_ADDR_5338,    x"62",    x"2B",
            gSLV_ADDR_5338,    x"63",    x"00",
            gSLV_ADDR_5338,    x"64",    x"00",
            gSLV_ADDR_5338,    x"65",    x"00",
            gSLV_ADDR_5338,    x"66",    x"00",
            gSLV_ADDR_5338,    x"67",    x"01",
            gSLV_ADDR_5338,    x"68",    x"00",
            gSLV_ADDR_5338,    x"69",    x"00",
            gSLV_ADDR_5338,    x"6A",    x"80",
            gSLV_ADDR_5338,    x"6B",    x"00",
            gSLV_ADDR_5338,    x"6C",    x"00",
            gSLV_ADDR_5338,    x"6D",    x"00",
            gSLV_ADDR_5338,    x"6E",    x"C0",
            gSLV_ADDR_5338,    x"6F",    x"00",
            gSLV_ADDR_5338,    x"70",    x"00",
            gSLV_ADDR_5338,    x"71",    x"00",
            gSLV_ADDR_5338,    x"72",    x"C0",
            gSLV_ADDR_5338,    x"73",    x"00",
            gSLV_ADDR_5338,    x"74",    x"80",
            gSLV_ADDR_5338,    x"75",    x"00",
            gSLV_ADDR_5338,    x"76",    x"C0",
            gSLV_ADDR_5338,    x"77",    x"00",
            gSLV_ADDR_5338,    x"78",    x"00",
            gSLV_ADDR_5338,    x"79",    x"00",
            gSLV_ADDR_5338,    x"7A",    x"C0",
            gSLV_ADDR_5338,    x"7B",    x"00",
            gSLV_ADDR_5338,    x"7C",    x"00",
            gSLV_ADDR_5338,    x"7D",    x"00",
            gSLV_ADDR_5338,    x"7E",    x"00",
            gSLV_ADDR_5338,    x"7F",    x"00",
            gSLV_ADDR_5338,    x"80",    x"00",
            gSLV_ADDR_5338,    x"81",    x"00",
            gSLV_ADDR_5338,    x"82",    x"00",
            gSLV_ADDR_5338,    x"83",    x"00",
            gSLV_ADDR_5338,    x"84",    x"00",
            gSLV_ADDR_5338,    x"85",    x"00",
            gSLV_ADDR_5338,    x"86",    x"00",
            gSLV_ADDR_5338,    x"87",    x"00",
            gSLV_ADDR_5338,    x"88",    x"00",
            gSLV_ADDR_5338,    x"89",    x"00",
            gSLV_ADDR_5338,    x"8A",    x"00",
            gSLV_ADDR_5338,    x"8B",    x"00",
            gSLV_ADDR_5338,    x"8C",    x"00",
            gSLV_ADDR_5338,    x"8D",    x"00",
            gSLV_ADDR_5338,    x"8E",    x"00",
            gSLV_ADDR_5338,    x"8F",    x"00",
            gSLV_ADDR_5338,    x"90",    x"00",
            gSLV_ADDR_5338,    x"98",    x"00",
            gSLV_ADDR_5338,    x"99",    x"00",
            gSLV_ADDR_5338,    x"9A",    x"00",
            gSLV_ADDR_5338,    x"9B",    x"00",
            gSLV_ADDR_5338,    x"9C",    x"00",
            gSLV_ADDR_5338,    x"9D",    x"00",
            gSLV_ADDR_5338,    x"9E",    x"00",
            gSLV_ADDR_5338,    x"9F",    x"00",
            gSLV_ADDR_5338,    x"A0",    x"00",
            gSLV_ADDR_5338,    x"A1",    x"00",
            gSLV_ADDR_5338,    x"A2",    x"00",
            gSLV_ADDR_5338,    x"A3",    x"00",
            gSLV_ADDR_5338,    x"A4",    x"00",
            gSLV_ADDR_5338,    x"A5",    x"00",
            gSLV_ADDR_5338,    x"A6",    x"00",
            gSLV_ADDR_5338,    x"A7",    x"00",
            gSLV_ADDR_5338,    x"A8",    x"00",
            gSLV_ADDR_5338,    x"A9",    x"00",
            gSLV_ADDR_5338,    x"AA",    x"00",
            gSLV_ADDR_5338,    x"AB",    x"00",
            gSLV_ADDR_5338,    x"AC",    x"00",
            gSLV_ADDR_5338,    x"AD",    x"00",
            gSLV_ADDR_5338,    x"AE",    x"00",
            gSLV_ADDR_5338,    x"AF",    x"00",
            gSLV_ADDR_5338,    x"B0",    x"00",
            gSLV_ADDR_5338,    x"B1",    x"00",
            gSLV_ADDR_5338,    x"B2",    x"00",
            gSLV_ADDR_5338,    x"B3",    x"00",
            gSLV_ADDR_5338,    x"B4",    x"00",
            gSLV_ADDR_5338,    x"B5",    x"00",
            gSLV_ADDR_5338,    x"B6",    x"00",
            gSLV_ADDR_5338,    x"B7",    x"00",
            gSLV_ADDR_5338,    x"B8",    x"00",
            gSLV_ADDR_5338,    x"B9",    x"00",
            gSLV_ADDR_5338,    x"BA",    x"00",
            gSLV_ADDR_5338,    x"BB",    x"00",
            gSLV_ADDR_5338,    x"BC",    x"00",
            gSLV_ADDR_5338,    x"BD",    x"00",
            gSLV_ADDR_5338,    x"BE",    x"00",
            gSLV_ADDR_5338,    x"BF",    x"00",
            gSLV_ADDR_5338,    x"C0",    x"00",
            gSLV_ADDR_5338,    x"C1",    x"00",
            gSLV_ADDR_5338,    x"C2",    x"00",
            gSLV_ADDR_5338,    x"C3",    x"00",
            gSLV_ADDR_5338,    x"C4",    x"00",
            gSLV_ADDR_5338,    x"C5",    x"00",
            gSLV_ADDR_5338,    x"C6",    x"00",
            gSLV_ADDR_5338,    x"C7",    x"00",
            gSLV_ADDR_5338,    x"C8",    x"00",
            gSLV_ADDR_5338,    x"C9",    x"00",
            gSLV_ADDR_5338,    x"CA",    x"00",
            gSLV_ADDR_5338,    x"CB",    x"00",
            gSLV_ADDR_5338,    x"CC",    x"00",
            gSLV_ADDR_5338,    x"CD",    x"00",
            gSLV_ADDR_5338,    x"CE",    x"00",
            gSLV_ADDR_5338,    x"CF",    x"00",
            gSLV_ADDR_5338,    x"D0",    x"00",
            gSLV_ADDR_5338,    x"D1",    x"00",
            gSLV_ADDR_5338,    x"D2",    x"00",
            gSLV_ADDR_5338,    x"D3",    x"00",
            gSLV_ADDR_5338,    x"D4",    x"00",
            gSLV_ADDR_5338,    x"D5",    x"00",
            gSLV_ADDR_5338,    x"D6",    x"00",
            gSLV_ADDR_5338,    x"D7",    x"00",
            gSLV_ADDR_5338,    x"D8",    x"00",
            gSLV_ADDR_5338,    x"D9",    x"00",
            gSLV_ADDR_5338,    x"F2",    x"02",
            gSLV_ADDR_5338,    x"FF",    x"01",         -- step 3 config 255 page2
            gSLV_ADDR_5338,    x"1F",    x"00",         -- step 3 page 2
            gSLV_ADDR_5338,    x"20",    x"00",
            gSLV_ADDR_5338,    x"21",    x"01",
            gSLV_ADDR_5338,    x"22",    x"00",
            gSLV_ADDR_5338,    x"23",    x"00",
            gSLV_ADDR_5338,    x"24",    x"F0",
            gSLV_ADDR_5338,    x"25",    x"13",
            gSLV_ADDR_5338,    x"26",    x"00",
            gSLV_ADDR_5338,    x"27",    x"00",
            gSLV_ADDR_5338,    x"28",    x"01",
            gSLV_ADDR_5338,    x"29",    x"00",
            gSLV_ADDR_5338,    x"2A",    x"00",
            gSLV_ADDR_5338,    x"2B",    x"00",
            gSLV_ADDR_5338,    x"2F",    x"00",
            gSLV_ADDR_5338,    x"30",    x"00",
            gSLV_ADDR_5338,    x"31",    x"01",
            gSLV_ADDR_5338,    x"32",    x"00",
            gSLV_ADDR_5338,    x"33",    x"00",
            gSLV_ADDR_5338,    x"34",    x"F0",
            gSLV_ADDR_5338,    x"35",    x"13",
            gSLV_ADDR_5338,    x"36",    x"00",
            gSLV_ADDR_5338,    x"37",    x"00",
            gSLV_ADDR_5338,    x"38",    x"01",
            gSLV_ADDR_5338,    x"39",    x"00",
            gSLV_ADDR_5338,    x"3A",    x"00",
            gSLV_ADDR_5338,    x"3B",    x"00",
            gSLV_ADDR_5338,    x"3F",    x"00",
            gSLV_ADDR_5338,    x"40",    x"00",
            gSLV_ADDR_5338,    x"41",    x"01",
            gSLV_ADDR_5338,    x"42",    x"00",
            gSLV_ADDR_5338,    x"43",    x"00",
            gSLV_ADDR_5338,    x"44",    x"F0",
            gSLV_ADDR_5338,    x"45",    x"13",
            gSLV_ADDR_5338,    x"46",    x"00",
            gSLV_ADDR_5338,    x"47",    x"00",
            gSLV_ADDR_5338,    x"48",    x"01",
            gSLV_ADDR_5338,    x"49",    x"00",
            gSLV_ADDR_5338,    x"4A",    x"00",
            gSLV_ADDR_5338,    x"4B",    x"00",
            gSLV_ADDR_5338,    x"4F",    x"00",
            gSLV_ADDR_5338,    x"50",    x"00",
            gSLV_ADDR_5338,    x"51",    x"01",
            gSLV_ADDR_5338,    x"52",    x"00",
            gSLV_ADDR_5338,    x"53",    x"00",
            gSLV_ADDR_5338,    x"54",    x"F0",
            gSLV_ADDR_5338,    x"55",    x"13",
            gSLV_ADDR_5338,    x"56",    x"00",
            gSLV_ADDR_5338,    x"57",    x"00",
            gSLV_ADDR_5338,    x"58",    x"01",
            gSLV_ADDR_5338,    x"59",    x"00",
            gSLV_ADDR_5338,    x"5A",    x"00",
            gSLV_ADDR_5338,    x"5B",    x"00",
            gSLV_ADDR_5338,    x"FF",    x"10",         -- config 255 page1
            gSLV_ADDR_5338,    x"F6",    x"02",         -- step 6
            gSLV_ADDR_5338,    x"F1",    x"65",         -- step 7
            x"00",             x"00",    x"18",         -- SI5338    DELAY  24ms
                                                         -- wait for si5338 to be ready after calibration(ie, soft reset)            
            gSLV_ADDR_5338,    x"2D",    x"D6",         -- step 9
            gSLV_ADDR_5338,    x"2E",    x"0F",         -- step 10
            gSLV_ADDR_5338,    x"31",    x"90",         -- step 13         
            gSLV_ADDR_5338,    x"E6",    x"00",         -- step 14                       
            
            --lmh0318 init
            gSLV_ADDR_9548,     x"00",      x"01",
            
            gSLV_ADDR_0318,     x"FF",      x"04",
            gSLV_ADDR_0318,     x"16",      x"25",
            gSLV_ADDR_0318,     x"3E",      x"00",
            gSLV_ADDR_0318,     x"55",      x"02",
            gSLV_ADDR_0318,     x"6A",      x"00",
            gSLV_ADDR_0318,     x"03",      x"00",          
            gSLV_ADDR_0318,     x"0A",      x"0C",
            gSLV_ADDR_0318,     x"0A",      x"00", 
            gSLV_ADDR_0318,     x"01",      x"01",
            gSLV_ADDR_0318,     x"31",      x"01",
            gSLV_ADDR_0318,     x"2F",      x"00",
            gSLV_ADDR_0318,     x"0A",      x"0C",
            gSLV_ADDR_0318,     x"0A",      x"00",
            gSLV_ADDR_0318,     x"02",      x"18",            
            gSLV_ADDR_0318,     x"0C",      x"30",
            gSLV_ADDR_0318,     x"02",      x"38",            
            gSLV_ADDR_0318,     x"0C",      x"00",
                      
            --lmh0324 init            
            gSLV_ADDR_9548,     x"00",      x"01",
            
            gSLV_ADDR_0324,     x"FF",      x"05",
            gSLV_ADDR_0324,     x"02",      x"40",
            gSLV_ADDR_0324,     x"31",      x"00"                             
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
--  -- Rom
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_rom_data    <= cCMD_INIT_ROM(conv_integer(cmd_rom_addr));
        end if;
    end process;
    
end RTL;