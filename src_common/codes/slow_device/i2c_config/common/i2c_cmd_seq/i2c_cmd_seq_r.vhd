-----------------------------------------------------------------------------------------
-- Description
--     i2c_cmd_seq_r
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/19  Initial Draft
-- 1.2  WYK     2017/12/20  modify the signal cmd_cnt 
--                          adjust the timing value_reg_flag_dn
--                          add the signal value_reg_flag about the tCMD_ROM'final line
--  1.3 WYK     2019/01/15  Add the port iSYS_RESET (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_cmd_seq_r is
port (
    iSYS_RESET          : in    std_logic;
    iCLK50M             : in    std_logic;     
    iCMD_START          : in    std_logic;                      -- one clock high to start the command sequence
    iCMD_BYTES          : in    std_logic_vector(9 downto 0);   -- byte number of commands, minus 1
    oCMD_ROM_ADDR       : out   std_logic_vector(9 downto 0); 
    oCMD_ROM_ADDR_Q     : out   std_logic_vector(9 downto 0);
    iCMD_ROM_DATA       : in    std_logic_vector(7 downto 0);
    
    oVALUE_REG_FLAG_DN  : out   std_logic;    --active negedge
    oVALUE_REG_FLAG     : out   std_logic;    -- negedge to indicate oRDATA is already finished
    oCMD_FLAG           : out   std_logic;    -- high to indicate the command is executing
    oCMD_TRIG           : out   std_logic; 
    oSLV_ADDR           : out   std_logic_vector(7 downto 0);
    oREG_ADDR           : out   std_logic_vector(7 downto 0);
    oW0R1               : out   std_logic;
    
--    oWDATA              : out   std_logic_vector(7 downto 0);
    iBUS_BUSY           : in    std_logic                       -- bus busy flag
);
end i2c_cmd_seq_r;

architecture RTL of i2c_cmd_seq_r is 

    signal value_reg_flag       : std_logic;
    signal value_reg_flag_d1    : std_logic;
    signal value_reg_flag_dn    : std_logic;        --active negedge
    
    signal cmd_flag             : std_logic;
    signal cmd_cnt              : std_logic_vector(9 downto 0);
    signal cmd_bytes_top        : std_logic_vector(9 downto 0);
    type tCMD_SEQ_STATE is (IDLE,WAIT_BUS,GET_SLV_ADDR,GET_REG_ADDR,WAIT_NOP);
    signal cmd_seq_state        : tCMD_SEQ_STATE;
    signal cmd_trig             : std_logic;
    signal slv_addr             : std_logic_vector(7 downto 0);
    signal reg_addr             : std_logic_vector(7 downto 0);
--  signal wdata                : std_logic_vector(7 downto 0);
    signal wait_cnt             : std_logic_vector(2 downto 0);
    signal rtrn2idle            : std_logic;
    signal cmd_cnt_q            : std_logic_vector(9 downto 0);

    
    -- Debug only
    attribute keep          : string;
    attribute keep of cmd_seq_state : signal is "true";
        
begin
    
    oCMD_FLAG       <= cmd_flag;
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (iCMD_START='1') then
                cmd_flag    <= '1';
            elsif (cmd_seq_state=IDLE) then
                cmd_flag    <= '0';
            end if;
        end if;
    end process;   
    
    oVALUE_REG_FLAG <= value_reg_flag;
    oCMD_ROM_ADDR_Q <= cmd_cnt_q;
    oCMD_ROM_ADDR   <= cmd_cnt;
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (iSYS_RESET='1') then
                cmd_seq_state   <= IDLE;    -- must force to idle after power up
            elsif (iCMD_START='1') then
                cmd_trig        <= '0';
                cmd_cnt         <= (others=>'0');
                cmd_bytes_top   <= iCMD_BYTES - '1';
                cmd_seq_state   <= WAIT_BUS;
                rtrn2idle       <= '0';
            else
                case cmd_seq_state is
                when IDLE           =>  cmd_trig        <= '0';
                                        cmd_cnt         <= (others=>'0');
                when WAIT_BUS       =>  if (iBUS_BUSY='0') then
                                            value_reg_flag  <= '0';
                                            cmd_seq_state   <= GET_SLV_ADDR;
                                            cmd_cnt         <= cmd_cnt + '1';
                                            cmd_trig        <= '0';
                                        end if;
                when GET_SLV_ADDR   =>  cmd_seq_state   <= GET_REG_ADDR;
                                        slv_addr        <= iCMD_ROM_DATA;
                                        cmd_cnt         <= cmd_cnt + '1';
                                        cmd_cnt_q       <= cmd_cnt;       --to get negedge of ibus_busy in every read operation
                                        value_reg_flag  <= '1';  
                                        
                when GET_REG_ADDR   =>  cmd_seq_state   <= WAIT_NOP;--GET_WDATA
                                        reg_addr        <= iCMD_ROM_DATA;
                                        cmd_trig        <= '1';
                                        wait_cnt        <= "111";
                                        if (cmd_cnt_q=cmd_bytes_top) then       --cmd_bytes_top is odd in read operation 
                                           rtrn2idle   <= '1';
                                        end if;  
--                when GET_WDATA      =>  cmd_seq_state   <= WAIT_NOP;
--                                        wdata           <= iCMD_ROM_DATA;
--                                        cmd_trig        <= '1';             -- assert command trig flag
--                                        cmd_cnt         <= cmd_cnt + '1';   -- prepare for the next command set 
--                                        wait_cnt        <= "111";
--                                        if (cmd_cnt=cmd_bytes_top) then
--                                            rtrn2idle   <= '1';
--                                        end if;
                when WAIT_NOP       =>  -- nop 8 clocks, wait for the iBUS_BUSY is correctly asserted
                                        if (wait_cnt="000") then
                                            if (rtrn2idle='1') then
                                                if (iBUS_BUSY='0') then -- wait until the last command is completed
                                                    cmd_seq_state   <= IDLE;
                                                    value_reg_flag  <= '0';
                                                end if;
                                            else
                                                cmd_seq_state   <= WAIT_BUS;
                                            end if;
                                        else
                                            wait_cnt    <= wait_cnt - '1';
                                        end if;
                when others         =>
                end case;
            end if;
        end if;
    end process;
    
    value_reg_flag_dn   <= (not value_reg_flag) and value_reg_flag_d1;
    oVALUE_REG_FLAG_DN  <= value_reg_flag_dn;    
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            value_reg_flag_d1 <= value_reg_flag;
        end if;
    end process;    
    
    oCMD_TRIG   <= cmd_trig;
    oSLV_ADDR   <= slv_addr;
    oREG_ADDR   <= reg_addr;
    oW0R1       <= '1';

--    oWDATA      <= wdata;
    
end RTL;
