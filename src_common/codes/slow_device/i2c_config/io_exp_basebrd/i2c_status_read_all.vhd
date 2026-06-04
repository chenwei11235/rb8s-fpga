-----------------------------------------------------------------------------------------
-- Description
--     i2c_status_read_all
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK     2017/12/20  solve grammar err
-- 1.3  WYK     2017/1/9    modify the error about read reg
-- 1.4  WYK     2019/01/15  Add the port iSYS_RESET and iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_status_read_all is
port (
    iSYS_RESET      : in    std_logic;
    iCLK50M         : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    oBASE_TALLY     : out   std_logic_vector(15 downto 0);
    oBASE_SFP       : out   std_logic_vector(15 downto 0);
    oSUB_HDMI_2_0   : out   std_logic_vector(15 downto 0);
    oSUB_HDMI_1_3   : out   std_logic_vector(15 downto 0);
    oSUB_SDI        : out   std_logic_vector(15 downto 0);    
    
    oCMD_FLAG       : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG       : out   std_logic; 
    oSLV_ADDR       : out   std_logic_vector(7 downto 0);
    oREG_ADDR       : out   std_logic_vector(7 downto 0);
    oW0R1           : out   std_logic;
    iRDATA          : in    std_logic_vector(7 downto 0);    
    iBUS_BUSY       : in    std_logic       -- bus busy flag
);
end i2c_status_read_all;

architecture RTL of i2c_status_read_all is   
    signal timer_1ms            : std_logic;
    signal timer_100ms          : std_logic;
    signal cnt_ms_100           : std_logic_vector(7 downto 0);
    signal cmd_start            : std_logic;
    signal cmd_flag             : std_logic;
    signal value_reg_flag       : std_logic;
    signal value_reg_flag_d1    : std_logic;
    signal value_reg_flag_dn    : std_logic;        --active negedge
    signal cmd_ram_raddr        : std_logic_vector(9 downto 0);
    signal cmd_ram_raddr_q      : std_logic_vector(9 downto 0);
    signal cmd_ram_rdata        : std_logic_vector(7 downto 0);
    
    component i2c_cmd_seq_r
    port (
        iSYS_RESET          : in    std_logic;
        iCLK50M             : in    std_logic;      
        iCMD_START          : in    std_logic;                      -- one clock high to start the command sequence
        iCMD_BYTES          : in    std_logic_vector(9 downto 0);   -- byte number of commands, minus 1
        oCMD_ROM_ADDR       : out   std_logic_vector(9 downto 0);
        oCMD_ROM_ADDR_Q     : out   std_logic_vector(9 downto 0);
        iCMD_ROM_DATA       : in    std_logic_vector(7 downto 0);
        
        oVALUE_REG_FLAG_DN  : out   std_logic;
        oVALUE_REG_FLAG     : out   std_logic;
        oCMD_FLAG           : out   std_logic;                      -- high to indicate the command is executing
        oCMD_TRIG           : out   std_logic; 
        oSLV_ADDR           : out   std_logic_vector(7 downto 0);
        oREG_ADDR           : out   std_logic_vector(7 downto 0);
        oW0R1               : out   std_logic;
--        oWDATA              : out   std_logic_vector(7 downto 0);
        iBUS_BUSY           : in    std_logic                       -- bus busy flag
    );
    end component;

    constant rCMD_BYTES : integer := 10*2;
    type tCMD_ROM is array (0 to rCMD_BYTES-1) of std_logic_vector(7 downto 0);
    signal rCMD_ROM : tCMD_ROM :=(
        -- Slave    Register
        -- Address  Address
            x"41",  x"00",  
            x"41",  x"01",
          
            x"43",  x"00",
            x"43",  x"01",
                          
            x"4B",  x"00",      
            x"4B",  x"01",
            
            x"4D",  x"00",
            x"4D",  x"01",
            
            x"4F",  x"00",
            x"4F",  x"01"
    );

begin
    process(iCLK50M)
    begin
        if(iCLK50M' event and iCLK50M='1') then
            if(value_reg_flag_dn='1') then
                if(cmd_ram_raddr_q = "0000000001") then
                    oBASE_SFP(7 downto 0) <= iRDATA;
                elsif(cmd_ram_raddr_q = "0000000011") then
                    oBASE_SFP(15 downto 8) <= iRDATA;
                elsif(cmd_ram_raddr_q = "0000000101") then
                    oBASE_TALLY(7 downto 0) <= iRDATA;        
                elsif(cmd_ram_raddr_q = "0000000111") then
                    oBASE_TALLY(15 downto 8) <= iRDATA;
                elsif(cmd_ram_raddr_q = "0000001001") then
                    oSUB_HDMI_1_3(7 downto 0) <= iRDATA;        
                elsif(cmd_ram_raddr_q = "0000001011") then
                    oSUB_HDMI_1_3(15 downto 8) <= iRDATA;        
                elsif(cmd_ram_raddr_q = "0000001101") then
                    oSUB_SDI(7 downto 0) <= iRDATA;        
                elsif(cmd_ram_raddr_q = "0000001111") then
                    oSUB_SDI(15 downto 8) <= iRDATA; 
                elsif(cmd_ram_raddr_q = "0000010001") then
                    oSUB_HDMI_2_0(7 downto 0) <= iRDATA;                    
                elsif(cmd_ram_raddr_q = "0000010011") then
                    oSUB_HDMI_2_0(15 downto 8) <= iRDATA;
                end if;
            end if;
        end if;   
    end process;
    
    process(iCLK50M)
    begin
        if(iCLK50M' event and iCLK50M='1') then
            if(iTIMER_1MS = '1')then
                if(cnt_ms_100 = conv_std_logic_vector(99,8)) then    
                    cnt_ms_100  <= x"00";
                    timer_100ms <= '1';
                else
                    cnt_ms_100  <= cnt_ms_100 + '1';
                    timer_100ms <= '0';
                end if;
            else
                cnt_ms_100  <= cnt_ms_100;
                timer_100ms <= '0';
            end if;    
        end if;
    end process;        
    
    --start once every 100ms
    i2c_cmd_seq_r_inst: i2c_cmd_seq_r
    port map (
        iSYS_RESET          => iSYS_RESET,
        iCLK50M             => iCLK50M,          
        iCMD_START          => timer_100ms,      --cmd_start    one clock high to start the command sequence
        iCMD_BYTES          => conv_std_logic_vector(rCMD_BYTES,10), -- byte number of commands, minus 1
        oCMD_ROM_ADDR       => cmd_ram_raddr,
        oCMD_ROM_ADDR_Q     => cmd_ram_raddr_q,
        iCMD_ROM_DATA       => cmd_ram_rdata,
        
        oVALUE_REG_FLAG_DN  => value_reg_flag_dn,
        oVALUE_REG_FLAG     => value_reg_flag,
        oCMD_FLAG           => cmd_flag,                            -- high to indicate the command is executing
        oCMD_TRIG           => oCMD_TRIG, 
        oSLV_ADDR           => oSLV_ADDR,
        oREG_ADDR           => oREG_ADDR,
        oW0R1               => oW0R1,
--      oWDATA              => oWDATA,
        iBUS_BUSY           => iBUS_BUSY                            -- bus busy flag
    );
    oCMD_FLAG   <= cmd_flag;
      
--  -------------------------------------------------
--  -- RAM
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            cmd_ram_rdata <= rCMD_ROM(conv_integer(cmd_ram_raddr));
        end if;
    end process;
end RTL;