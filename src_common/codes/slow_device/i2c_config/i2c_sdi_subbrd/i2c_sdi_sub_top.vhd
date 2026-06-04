-----------------------------------------------------------------------------------------
-- Description
--     i2c_sdi_sub_top  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  ZK      2017/12/26  Change the I2C rate to 100KHz
-- 1.3  WYK     2018/1/3    Add iSYS_RESET to init I2C operation
-- 1.4  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_sdi_sub_top is
port(
    iSYS_RESET          : in    std_logic;
    iCLK50M             : in    std_logic;  
    iTIMER_1MS          : in    std_logic;  
    iEQ0_CD1            : in    std_logic_vector(7 downto 0);
        
    -- Manual Control
    iMAN_CMD_FLAG       : in    std_logic;                      -- manual control has the highest priority        
    iMAN_INIT_REQ       : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
    iMAN_CMD_TRIG       : in    std_logic;                      -- low-to-high to trigger an I2C command
    iMAN_SLV_ADDR       : in    std_logic_vector(7 downto 0);
    iMAN_REG_ADDR       : in    std_logic_vector(7 downto 0);
    iMAN_W0R1           : in    std_logic;
    iMAN_WDATA          : in    std_logic_vector(7 downto 0);
    oMAN_RDATA          : out   std_logic_vector(7 downto 0);
    oBUS_BUSY           : out   std_logic;
    
    -- I2C Ports
    oSCL                : out       std_logic;
    ioSDA               : inout     std_logic    
);
end i2c_sdi_sub_top;

architecture RTL of i2c_sdi_sub_top is
    component lmh_0397_config
    generic(
        gSLV_ADDR1   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR2   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR3   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR4   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR5   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR6   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR7   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR8   : std_logic_vector(7 downto 0):=x"00"
    );
    port (
        iSYS_RESET      : in    std_logic;    
        iCLK50M         : in    std_logic;  
        iTIMER_1MS      : in    std_logic; 
        iEQ0_CD1        : in    std_logic_vector(7 downto 0); 
        
        oCMD_FLAG       : out   std_logic;      -- high to indicate command is still executing
        oCMD_TRIG       : out   std_logic; 
        oSLV_ADDR       : out   std_logic_vector(7 downto 0);
        oREG_ADDR       : out   std_logic_vector(7 downto 0);
        oW0R1           : out   std_logic;
        oWDATA          : out   std_logic_vector(7 downto 0);
        iBUS_BUSY       : in    std_logic       -- bus busy flag
    );
    end component;
    signal bus_busy_0397_config        : std_logic;
    signal cmd_flag_0397_config        : std_logic;
    signal cmd_trig_0397_config        : std_logic;
    signal w0r1_0397_config            : std_logic;
    signal slv_addr_0397_config        : std_logic_vector(7 downto 0);
    signal reg_addr_0397_config        : std_logic_vector(7 downto 0);
    signal data_0397_config            : std_logic_vector(7 downto 0);


    component sfp_iic
    generic(
        gIIC_RATE   : integer:=1                            -- 1:100K; 0:400K
    );
    port (
        -- I2C Port
        oSCL        : out   std_logic;
        ioSDA       : inout std_logic;
        -- Control
        iSYS_RST    : in    std_logic;
        iCLK50M     : in    std_logic;
        iCMD_TRG    : in    std_logic;                      -- low-to-high to trigger one command
        oBUSY       : out   std_logic;                      -- '1' to indicate bus is busy
        -- CPU Bus Interface
        iSLV_ADDR   : in    std_logic_vector(7 downto 0);   -- for SFP, it should be 0xA0/A2/B2
        iREG_ADDR   : in    std_logic_vector(7 downto 0);
        iW0R1       : in    std_logic;                      -- w/r control
        iWDATA      : in    std_logic_vector(7 downto 0);
        oRDATA      : out   std_logic_vector(7 downto 0)
    );
    end component;
    signal i2c_cmd_trig         : std_logic;
    signal i2c_bus_busy         : std_logic;
    signal i2c_slv_addr         : std_logic_vector(7 downto 0);
    signal i2c_reg_addr         : std_logic_vector(7 downto 0);
    signal i2c_w0r1             : std_logic;
    signal i2c_wdata            : std_logic_vector(7 downto 0);
    signal i2c_rdata            : std_logic_vector(7 downto 0);
    
    attribute keep                      : string;
    attribute keep of i2c_cmd_trig      : signal is "true";
    attribute keep of i2c_bus_busy      : signal is "true";
    attribute keep of i2c_slv_addr      : signal is "true";
    attribute keep of i2c_reg_addr      : signal is "true";
    attribute keep of i2c_w0r1          : signal is "true";
    attribute keep of i2c_wdata         : signal is "true";
    attribute keep of i2c_rdata         : signal is "true";


begin
--  -------------------------------------------------
--  -- configuration  0397
--  -------------------------------------------------
    lmh_0397_config_inst: lmh_0397_config
    generic map(
        gSLV_ADDR1   => x"5A",
        gSLV_ADDR2   => x"5C",
        gSLV_ADDR3   => x"5E",
        gSLV_ADDR4   => x"60",
        gSLV_ADDR5   => x"6A",
        gSLV_ADDR6   => x"6C",
        gSLV_ADDR7   => x"6E",
        gSLV_ADDR8   => x"70"
    )    
    port map(
        iSYS_RESET      => iSYS_RESET,    
        iCLK50M         => iCLK50M,  
        iTIMER_1MS      => iTIMER_1MS,     
        iEQ0_CD1        => iEQ0_CD1,
        
        oCMD_FLAG       => cmd_flag_0397_config,       -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_0397_config,
        oSLV_ADDR       => slv_addr_0397_config,
        oREG_ADDR       => reg_addr_0397_config,
        oW0R1           => w0r1_0397_config,
        oWDATA          => data_0397_config,
        iBUS_BUSY       => bus_busy_0397_config        -- bus busy flag
    );
    bus_busy_0397_config   <= i2c_bus_busy;


--  -------------------------------------------------
--  -- Command Arbiter
--  -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if(iMAN_CMD_FLAG ='1')then          -- manually control
                i2c_cmd_trig    <= iMAN_CMD_TRIG;
                i2c_slv_addr    <= iMAN_SLV_ADDR;
                i2c_reg_addr    <= iMAN_REG_ADDR;
                i2c_w0r1        <= iMAN_W0R1;
                i2c_wdata       <= iMAN_WDATA;    

            elsif (cmd_flag_0397_config='1') then      
                i2c_cmd_trig    <= cmd_trig_0397_config;
                i2c_slv_addr    <= slv_addr_0397_config;
                i2c_reg_addr    <= reg_addr_0397_config;
                i2c_w0r1        <= w0r1_0397_config;
                i2c_wdata       <= data_0397_config; 

            end if;
        end if;
    end process;


--  -------------------------------------------------
--  -- I2C Interface
--  -------------------------------------------------
    i2c_phy: sfp_iic
    generic map(
        gIIC_RATE   => 1                    -- 1:100K; 0:400K
    )
    port map(
        -- I2C Port
        oSCL        => oSCL,
        ioSDA       => ioSDA,
        -- Control
        iSYS_RST    => iSYS_RESET,
        iCLK50M     => iCLK50M,
        iCMD_TRG    => i2c_cmd_trig,        -- low-to-high to trigger one command
        oBUSY       => i2c_bus_busy,        -- '1' to indicate bus is busy
        -- CPU Bus Interface
        iSLV_ADDR   => i2c_slv_addr,
        iREG_ADDR   => i2c_reg_addr,
        iW0R1       => i2c_w0r1,            -- w/r control
        iWDATA      => i2c_wdata,
        oRDATA      => i2c_rdata
    );
    oMAN_RDATA  <= i2c_rdata;
    oBUS_BUSY <= i2c_bus_busy;

end RTL;
