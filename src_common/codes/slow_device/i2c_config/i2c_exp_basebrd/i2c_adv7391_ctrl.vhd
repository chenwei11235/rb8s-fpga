-----------------------------------------------------------------------------------------
-- Description
--      Analog video out
--      ADV7391 control by tx type changed
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ligx      2018/08/15  Initial Draft
-- 1.2  ligx      2018/08/31  Add iSYS_RESET port
-- 1.3  ligx      2018/08/05  Add iINIT_REQ port
-- 1.4  ligx      2018/09/10  Add init_start
-- 1.5  WYK       2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.smpte_4k_pkg.all;
use work.i2c_adv7391_ctrl_pkg.all;

entity i2c_adv7391_ctrl is
    Port (
    iCLK50M         : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    iSYS_RESET      : in    std_logic;
    iINIT_REQ       : in    std_logic;      -- low-to-high to request an initialization 
    
    iCMPST_TX_TYPE  : in    std_logic_vector(1 downto 0);      --00:CVBS; 01:YC; 10:YUV
    iCMPST_TX_STD   : in    std_logic_vector(8 downto 0);      --
    
    oCMD_FLAG       : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG       : out   std_logic; 
    oSLV_ADDR       : out   std_logic_vector(7 downto 0);
    oREG_ADDR       : out   std_logic_vector(7 downto 0);
    oW0R1           : out   std_logic;
    oWDATA          : out   std_logic_vector(7 downto 0);
    iBUS_BUSY       : in    std_logic       -- bus busy flag
     );
end i2c_adv7391_ctrl;

architecture Behavioral of i2c_adv7391_ctrl is
    signal init_req_d1  : std_logic;
    signal init_req_d2  : std_logic;
    signal init_start   : std_logic;    
    
    signal vid_std_p1n0     : std_logic;
    signal cmpst_tx_type_d1 : std_logic_vector(2 downto 0);
    signal cmpst_tx_type_d2 : std_logic_vector(2 downto 0);
    signal fmt_changed      : std_logic;
               
    signal cmd_start        : std_logic;
    signal cmd_flag         : std_logic; 
    signal cmd_rom_addr     : std_logic_vector(9 downto 0);
    signal cmd_rom_data     : std_logic_vector(7 downto 0);
    signal cmd_rom_addr_st  : std_logic_vector(10 downto 0);
    signal cmd_rom_addr_full: std_logic_vector(10 downto 0);
    
    signal cmd_bytes        : std_logic_vector(9 downto 0);
    
    attribute mark_debug                    : string;
--    attribute mark_debug of cmd_start       : signal is "true";
--    attribute mark_debug of iCMPST_TX_TYPE  : signal is "true";
--    attribute mark_debug of iCMPST_TX_STD  : signal is "true";
--    attribute mark_debug of vid_std_p1n0  : signal is "true";
--    attribute mark_debug of cmd_rom_addr_st  : signal is "true";
--    attribute mark_debug of cmd_rom_addr_full  : signal is "true";
--    attribute mark_debug of cmd_rom_data  : signal is "true";
    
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
begin
    vid_std_p1n0    <= '1' when iCMPST_TX_STD = vidStd_SD_625 else '0';
    -------------------------------------------------
    -- Command Trigger
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (cmd_flag='0') then  -- if the engine is busy, don't load the new value
                cmpst_tx_type_d1  <= vid_std_p1n0 & iCMPST_TX_TYPE;
                cmpst_tx_type_d2  <= cmpst_tx_type_d1;
            end if;
            if (cmpst_tx_type_d1/=cmpst_tx_type_d2) then
                fmt_changed   <= '1';
            else
                fmt_changed   <= '0';
            end if;
        end if;
    end process;
    
    -------------------------------------------------
    -- Command Trigger
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            init_req_d1 <= iINIT_REQ;
            init_req_d2 <= init_req_d1;
            init_start  <= init_req_d1 and (not init_req_d2);
        end if;
    end process;
    cmd_start   <= iSYS_RESET or init_start or fmt_changed;
    
    -------------------------------------------------
    -- Command Sequence Control
    -------------------------------------------------
    cmd_seq_inst: i2c_cmd_seq_w
    port map (
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M, 
        iTIMER_1MS      => iTIMER_1MS,      
        iCMD_START      => cmd_start,           -- one clock high to start the command sequence
        iCMD_BYTES      => cmd_bytes,           -- byte number of commands, minus 1
        oCMD_ROM_ADDR   => cmd_rom_addr,
        iCMD_ROM_DATA   => cmd_rom_data,
        
        oCMD_FLAG       => cmd_flag,            -- high to indicate the command is executing
        oCMD_TRIG       => oCMD_TRIG, 
        oSLV_ADDR       => oSLV_ADDR,
        oREG_ADDR       => oREG_ADDR,
        oW0R1           => oW0R1,
        oWDATA          => oWDATA,
        iBUS_BUSY       => iBUS_BUSY           -- bus busy flag
    );
    oCMD_FLAG   <= cmd_flag;
    
--  -------------------------------------------------
--  -- Rom
--  -------------------------------------------------
    cmd_rom_addr_st     <= conv_std_logic_vector(cPAL_CVBS_YC_ROM_ADDR,11)  when vid_std_p1n0='1' and iCMPST_TX_TYPE="00" else
                           conv_std_logic_vector(cPAL_YUV_ROM_ADDR,11)      when vid_std_p1n0='1' and iCMPST_TX_TYPE="01" else
                           conv_std_logic_vector(cNTSC_CVBS_YC_ROM_ADDR,11) when vid_std_p1n0='0' and iCMPST_TX_TYPE="00" else
                           conv_std_logic_vector(cNTSC_YUV_ROM_ADDR,11)     when vid_std_p1n0='0' and iCMPST_TX_TYPE="01" else
                           (others=>'0');
                           
    cmd_bytes           <= conv_std_logic_vector(cPAL_CVBS_YC_REG_SIZE,10)  when vid_std_p1n0='1' and iCMPST_TX_TYPE="00" else
                           conv_std_logic_vector(cPAL_YUV_REG_SIZE,10)      when vid_std_p1n0='1' and iCMPST_TX_TYPE="01" else
                           conv_std_logic_vector(cNTSC_CVBS_YC_REG_SIZE,10) when vid_std_p1n0='0' and iCMPST_TX_TYPE="00" else
                           conv_std_logic_vector(cNTSC_YUV_REG_SIZE,10)     when vid_std_p1n0='0' and iCMPST_TX_TYPE="01" else
                           (others=>'0');
                           
    cmd_rom_addr_full   <= cmd_rom_addr_st + ('0' & cmd_rom_addr);
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_rom_data    <= cCMD_ROM(conv_integer(cmd_rom_addr_full));
        end if;
    end process;

end Behavioral;
