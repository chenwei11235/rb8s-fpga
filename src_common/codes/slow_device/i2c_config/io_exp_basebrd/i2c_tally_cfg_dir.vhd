-----------------------------------------------------------------------------------------
-- Description
--     i2c_tally_cfg_dir  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK     2018/1/3    Add iSYS_RESET to init I2C operation
-- 1.3  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_tally_cfg_dir is
port (
    iSYS_RESET              : in    std_logic;
    iCLK50M                 : in    std_logic;
    iTIMER_1MS              : in    std_logic;
    iTALLY_DIR_IN1_OUT0     : in    std_logic_vector(15 downto 0);  -- slew control of the driver SD1_HD0
    
    oCMD_FLAG               : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG               : out   std_logic; 
    oSLV_ADDR               : out   std_logic_vector(7 downto 0);
    oREG_ADDR               : out   std_logic_vector(7 downto 0);
    oW0R1                   : out   std_logic;
    oWDATA                  : out   std_logic_vector(7 downto 0);
    iBUS_BUSY               : in    std_logic       -- bus busy flag
);
end i2c_tally_cfg_dir;

architecture RTL of i2c_tally_cfg_dir is
  
    signal itally_dir_in1out0           : std_logic_vector(15 downto 0);
    signal itally_dir_in1out0_d1        : std_logic_vector(15 downto 0);
    signal itally_dir_in1out0_d2        : std_logic_vector(15 downto 0);    
    signal sys_reset_d0                 : std_logic;
    signal sys_reset_d1                 : std_logic;
    signal sys_reset_d2                 : std_logic;
    signal sys_reset_dn                 : std_logic;
    
    type tSLEW_CTRL_STATE is (IDLE,WR_RAM1,WR_RAM2,AST_START,CLR_START,WAIT_IDLE);
    signal ctrl_state                   :tSLEW_CTRL_STATE;
    signal wait_cnt                     : std_logic_vector(3 downto 0);
    
    signal cmd_start                    : std_logic;
    signal cmd_flag                     : std_logic;
    signal cmd_ram_wen                  : std_logic;
    signal cmd_ram_waddr                : std_logic_vector(9 downto 0);
    signal cmd_ram_wdata                : std_logic_vector(7 downto 0);  
    signal cmd_ram_raddr                : std_logic_vector(9 downto 0);
    signal cmd_ram_rdata                : std_logic_vector(7 downto 0);
        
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

    constant cCMD_BYTES : integer:=2 * 3;    -- each command is composed of three bytes
    type tCMD_ROM is array (0 to cCMD_BYTES-1) of std_logic_vector(7 downto 0);
    signal cCMD_ROM : tCMD_ROM :=(
            -- Slave    Register    Register
            -- Address  Address     Value
            
            x"42",      x"06",      x"FF",   
            x"42",      x"07",      x"FF"    
    ); 
    
begin
    sys_reset_d0 <= iSYS_RESET;
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            sys_reset_d1 <= sys_reset_d0;
            sys_reset_d2 <= sys_reset_d1;
            sys_reset_dn <= sys_reset_d2 and (not sys_reset_d1);
        end if;
    end process;

    
--  -------------------------------------------------
--  -- Command Trigger
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            itally_dir_in1out0    <= iTALLY_DIR_IN1_OUT0;
            itally_dir_in1out0_d1 <= itally_dir_in1out0;
            if (sys_reset_d0='1') then
                ctrl_state  <= IDLE;
            else
                case ctrl_state is
                when IDLE       =>  itally_dir_in1out0_d2 <= itally_dir_in1out0_d1; -- only latch the value in idle state
                                    if ((itally_dir_in1out0_d1/=itally_dir_in1out0_d2) or sys_reset_dn='1') then
                                        ctrl_state  <= WR_RAM1;
                                    end if;
                                    cmd_ram_wen     <= '0';
                                    cmd_start       <= '0';
                when WR_RAM1    =>  cmd_ram_wen     <= '1';
                                    cmd_ram_waddr   <= "0000000010";
                                    cmd_ram_wdata   <= itally_dir_in1out0_d2(7 downto 0);
                                    ctrl_state      <= WR_RAM2;
                when WR_RAM2    =>  cmd_ram_wen     <= '1';
                                    cmd_ram_waddr   <= "0000000101";
                                    cmd_ram_wdata   <= itally_dir_in1out0_d2(15 downto 8);
                                    ctrl_state      <= AST_START;
                when AST_START  =>  cmd_ram_wen     <= '0';
                                    cmd_start       <= '1';
                                    ctrl_state      <= CLR_START;
                                    wait_cnt        <= "1111";
                when CLR_START  =>  cmd_start       <= '0';
                                    if (wait_cnt(3)='1') then   -- wait several clocks
                                        wait_cnt    <= wait_cnt - '1';
                                    else
                                        ctrl_state  <= WAIT_IDLE;
                                    end if;
                when WAIT_IDLE  =>  if (cmd_flag='0') then      -- return to idle until the command is completed
                                        ctrl_state  <= IDLE;
                                    end if;
                when others     =>  ctrl_state  <= IDLE;
                end case;
            end if;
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
        iCMD_START      => cmd_start,                           -- one clock high to start the command sequence
        iCMD_BYTES      => conv_std_logic_vector(cCMD_BYTES,10), -- byte number of commands, minus 1
        oCMD_ROM_ADDR   => cmd_ram_raddr,
        iCMD_ROM_DATA   => cmd_ram_rdata,
        
        oCMD_FLAG       => cmd_flag,                            -- high to indicate the command is executing
        oCMD_TRIG       => oCMD_TRIG, 
        oSLV_ADDR       => oSLV_ADDR,
        oREG_ADDR       => oREG_ADDR,
        oW0R1           => oW0R1,
        oWDATA          => oWDATA,
        iBUS_BUSY       => iBUS_BUSY                            -- bus busy flag
    );
    oCMD_FLAG   <= cmd_flag;
    
--  -------------------------------------------------
--  -- RAM
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (cmd_ram_wen='1') then
                cCMD_ROM(conv_integer(cmd_ram_waddr))   <= cmd_ram_wdata;
            end if;
            cmd_ram_rdata   <= cCMD_ROM(conv_integer(cmd_ram_raddr));
        end if;
    end process;
    
end RTL;