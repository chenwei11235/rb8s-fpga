-----------------------------------------------------------------------------------------
-- Description
--     lmh_0397_config, the num is 8 
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK     2018/1/3    Add iSYS_RESET to init I2C operation
-- 1.3  WYK     2018/1/4    Config lmh0397,Init lmh0397 
-- 1.4  WYK     2018/1/24   Add config reg FF
-- 1.5  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity lmh_0397_config is
generic(   
    gSLV_ADDR1      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR2      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR3      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR4      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR5      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR6      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR7      : std_logic_vector(7 downto 0):=x"00";
    gSLV_ADDR8      : std_logic_vector(7 downto 0):=x"00"
);
port (  
    iSYS_RESET      : in    std_logic;
    iCLK50M         : in    std_logic;   
    iTIMER_1MS      : in    std_logic;
    iEQ0_CD1        : in    std_logic_vector(7 downto 0);  -- slew control of the driver SD1_HD0
    
    oCMD_FLAG       : out   std_logic;      -- high to indicate command is still executing
    oCMD_TRIG       : out   std_logic; 
    oSLV_ADDR       : out   std_logic_vector(7 downto 0);
    oREG_ADDR       : out   std_logic_vector(7 downto 0);
    oW0R1           : out   std_logic;
    oWDATA          : out   std_logic_vector(7 downto 0);
    iBUS_BUSY       : in    std_logic       -- bus busy flag
);
end lmh_0397_config;

architecture RTL of lmh_0397_config is

    signal gslv_addr        : std_logic_vector(7 downto 0);
    signal slv_id_int       : std_logic_vector(2 downto 0);     
    signal mode_sel         : std_logic;    
    signal c_cmd_bytes      : std_logic_vector(9 downto 0);
    
    signal eq0_cd1          : std_logic_vector(7 downto 0);
    signal eq0_cd1_d1       : std_logic_vector(7 downto 0);
    signal eq0_cd1_d2       : std_logic_vector(7 downto 0);
    signal eq0_cd1_d1_reg   : std_logic_vector(7 downto 0);
    signal eq0_cd1_d2_reg   : std_logic_vector(7 downto 0);
    signal sys_reset_d0     : std_logic;
    signal sys_reset_d1     : std_logic;
    signal sys_reset_d2     : std_logic;
    signal sys_reset_dn     : std_logic;
    
    type tSLEW_CTRL_STATE is (IDLE,ASSIGN_NUM,AST_START,CLR_START,WAIT_SHIFT,SHIFT);
    signal ctrl_state       :tSLEW_CTRL_STATE;
    signal wait_cnt         : std_logic_vector(3 downto 0);
    
    signal cmd_start        : std_logic;
    signal cmd_flag         : std_logic;
    signal cmd_ram_raddr    : std_logic_vector(9 downto 0);
    signal cmd_ram_rdata    : std_logic_vector(7 downto 0);
    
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

    constant cCMD_BYTES_EQ : integer:= 7 * 3;    -- each command is composed of three bytes
    type tCMD_ROM_EQ is array (0 to cCMD_BYTES_EQ-1) of std_logic_vector(7 downto 0);   
    signal sCMD_INIT_ROM_EQ : tCMD_ROM_EQ;
    
    constant cCMD_BYTES_CD : integer:= 8 * 3;    -- each command is composed of three bytes
    type tCMD_ROM_CD is array (0 to cCMD_BYTES_CD-1) of std_logic_vector(7 downto 0);
    signal sCMD_INIT_ROM_CD : tCMD_ROM_CD;
    
    constant cNUM_SLV_ADDR : integer:= 8;
    type tNUM_ROM is array (0 to cNUM_SLV_ADDR-1) of std_logic_vector(7 downto 0);
    signal sSLV_ADDR_ROM : tNUM_ROM :=(
        --0397 addr(the number is 8) 
        gSLV_ADDR1,gSLV_ADDR2,gSLV_ADDR3,gSLV_ADDR4,gSLV_ADDR5,gSLV_ADDR6,gSLV_ADDR7,gSLV_ADDR8
    );
    
begin
    sCMD_INIT_ROM_CD(0) <= gslv_addr;
    sCMD_INIT_ROM_CD(1) <= x"FF";
    sCMD_INIT_ROM_CD(2) <= x"00";

    sCMD_INIT_ROM_CD(3) <= gslv_addr;
    sCMD_INIT_ROM_CD(4) <= x"FE";
    sCMD_INIT_ROM_CD(5) <= x"02";
    
    sCMD_INIT_ROM_CD(6) <= gslv_addr;
    sCMD_INIT_ROM_CD(7) <= x"FE";
    sCMD_INIT_ROM_CD(8) <= x"03";
    
    sCMD_INIT_ROM_CD(9) <= gslv_addr;
    sCMD_INIT_ROM_CD(10) <= x"FE";
    sCMD_INIT_ROM_CD(11) <= x"23";
    
    sCMD_INIT_ROM_CD(12) <= gslv_addr;
    sCMD_INIT_ROM_CD(13) <= x"FE";
    sCMD_INIT_ROM_CD(14) <= x"2B";
    
    sCMD_INIT_ROM_CD(15) <= gslv_addr;
    sCMD_INIT_ROM_CD(16) <= x"FF";
    sCMD_INIT_ROM_CD(17) <= x"04";
    
    sCMD_INIT_ROM_CD(18) <= gslv_addr;
    sCMD_INIT_ROM_CD(19) <= x"3F";
    sCMD_INIT_ROM_CD(20) <= x"08";
    
    sCMD_INIT_ROM_CD(21) <= gslv_addr;
    sCMD_INIT_ROM_CD(22) <= x"1C";
    sCMD_INIT_ROM_CD(23) <= x"08";    
    
    sCMD_INIT_ROM_EQ(0) <= gslv_addr;
    sCMD_INIT_ROM_EQ(1) <= x"FF";
    sCMD_INIT_ROM_EQ(2) <= x"00"; 
        
    sCMD_INIT_ROM_EQ(3) <= gslv_addr;
    sCMD_INIT_ROM_EQ(4) <= x"FE";
    sCMD_INIT_ROM_EQ(5) <= x"02";    
    
    sCMD_INIT_ROM_EQ(6) <= gslv_addr;
    sCMD_INIT_ROM_EQ(7) <= x"FE";
    sCMD_INIT_ROM_EQ(8) <= x"22";    
    
    sCMD_INIT_ROM_EQ(9) <= gslv_addr;
    sCMD_INIT_ROM_EQ(10) <= x"FF";
    sCMD_INIT_ROM_EQ(11) <= x"05";    
    
    sCMD_INIT_ROM_EQ(12) <= gslv_addr;
    sCMD_INIT_ROM_EQ(13) <= x"31";
    sCMD_INIT_ROM_EQ(14) <= x"41";    
    
    sCMD_INIT_ROM_EQ(15) <= gslv_addr;
    sCMD_INIT_ROM_EQ(16) <= x"FF";
    sCMD_INIT_ROM_EQ(17) <= x"04";    

    sCMD_INIT_ROM_EQ(18) <= gslv_addr;
    sCMD_INIT_ROM_EQ(19) <= x"3F";
    sCMD_INIT_ROM_EQ(20) <= x"09"; 
     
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
            eq0_cd1    <= iEQ0_CD1;
            eq0_cd1_d1 <= eq0_cd1;
            if (sys_reset_d0='1') then
                ctrl_state  <= IDLE;
            else
                case ctrl_state is
                when IDLE   =>  eq0_cd1_d2 <= eq0_cd1_d1; -- only latch the value in idle state
                                    if ((eq0_cd1_d1/=eq0_cd1_d2) or sys_reset_dn='1') then
                                        eq0_cd1_d1_reg  <= eq0_cd1_d1;
                                        slv_id_int      <= (others => '0');
                                        ctrl_state      <= ASSIGN_NUM;                                 
                                    end if;
                                    cmd_start <= '0';
                                    
                when ASSIGN_NUM =>  gslv_addr   <= sSLV_ADDR_ROM(conv_integer(slv_id_int));
                                    mode_sel    <= eq0_cd1_d1_reg(conv_integer(slv_id_int));                                      
                                    ctrl_state <= AST_START;
                                    
                when AST_START  =>  cmd_start       <= '1';
                                    ctrl_state      <= CLR_START;
                                    wait_cnt        <= "1111";
                                    
                when CLR_START  =>  cmd_start       <= '0';
                                    if (wait_cnt(3)='1') then   -- wait several clocks
                                        wait_cnt    <= wait_cnt - '1';
                                    else
                                        ctrl_state  <= WAIT_SHIFT;
                                    end if;
                                    
                when WAIT_SHIFT =>  if (cmd_flag='0') then      -- return to idle until the command is completed
                                        if(slv_id_int="111")then
                                            ctrl_state  <= IDLE;
                                        else
                                            ctrl_state  <= SHIFT;
                                        end if;    
                                    end if;
                                    
                when SHIFT      =>  slv_id_int  <= slv_id_int + 1;                                                      
                                    ctrl_state  <= ASSIGN_NUM;
                                    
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
        iCMD_BYTES      => c_cmd_bytes, -- byte number of commands, minus 1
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
--  -- Ram
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if(mode_sel='1')then        
                cmd_ram_rdata    <= sCMD_INIT_ROM_CD(conv_integer(cmd_ram_raddr));
                c_cmd_bytes <= conv_std_logic_vector(cCMD_BYTES_CD,10);
            else
                cmd_ram_rdata    <= sCMD_INIT_ROM_EQ(conv_integer(cmd_ram_raddr));   
                c_cmd_bytes <= conv_std_logic_vector(cCMD_BYTES_EQ,10);               
            end if;    
        end if;
    end process;
    
end RTL;    