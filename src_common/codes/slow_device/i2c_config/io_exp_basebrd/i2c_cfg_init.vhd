-----------------------------------------------------------------------------------------
-- Description
--      i2c_cfg_init  io_exp init
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK		2017/12/20	Hdmi2_0 reg 06 modify to 63
-- 1.3  ZK      2018/04/25  Change base board TCA6416 P15 to be output following Rev 2 PCB
-- 1.4  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-- 1.5  WYK     2019/11/26  Add the bypass function,modify the direction of PCA9555 SUB SDI
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_cfg_init is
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
end i2c_cfg_init;

architecture RTL of i2c_cfg_init is
    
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

    constant cCMD_BYTES : integer:= 10 * 3;    -- each command is composed of three bytes
    type tCMD_ROM is array (0 to cCMD_BYTES-1) of std_logic_vector(7 downto 0);
    constant cCMD_INIT_ROM : tCMD_ROM :=(
            -- Slave    Register    Register
            -- Address  Address     Value
            -- write init   
            -- BASE SFP TCA6416 
            x"40",      x"06",      x"BB",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            x"40",      x"07",      x"D3",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output

            -- BASE TALLY TCA6416    (default value)
            x"42",      x"06",      x"00",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            x"42",      x"07",      x"00",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output 

            -- PCA9555 SUB HDMI 1.3
            x"4A",      x"06",      x"00",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            x"4A",      x"07",      x"F8",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
                      
            -- PCA9555 SUB SDI
            x"4C",      x"06",      x"7F",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            x"4C",      x"07",      x"FF",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            
            -- PCA9555 SUB HDMI 2.0
            x"4E",      x"06",      x"63",      -- Port P0.0-7 Direction: '1'-Input; '0'-Output
            x"4E",      x"07",      x"FF"       -- Port P0.0-7 Direction: '1'-Input; '0'-Output
    ); 
begin

--  -------------------------------------------------
--  -- Command Trigger
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            init_req_d1 <= iINIT_REQ;
            init_req_d2 <= init_req_d1;
            init_start  <= iSYS_RESET or (init_req_d1 and (not init_req_d2));
        end if;
    end process;

--  -------------------------------------------------
--  -- Command Sequence Control
--  -------------------------------------------------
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