-----------------------------------------------------------------------------------------
-- Description
--     io_exp_top  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  WYK     2018/1/3    Add iSYS_RESET to init I2C operation
-- 1.3  WYK     2018/2/5    Modify a error about hdmi1.3
-- 1.4  ZK      2018/04/19  Extend tally ports to 16 bits
-- 1.5  ZK      2018/04/25  Add port iSDI1_SD1_HD0 to following PCB Rev 2
-- 1.6  ZK      2018/08/15  Add parameter gRB8S_BASE_BRD for RB8S
-- 1.7  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization，delete clock_timer and sys_reset under the i2c module)
-- 1.8  WYK     2019/11/23  Add the signal iSDI_BYPASS for SDI6 and SDI7
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity io_exp_top is
generic(
    gRB8S_BASE_BRD      : std_logic:='0'
    );
port (
    iSYS_RESET          : in    std_logic;
    iCLK50M             : in    std_logic;   
    iTIMER_1MS          : in    std_logic;     
     
    -- Manual Control
    iMAN_CMD_FLAG       : in    std_logic;                      -- new signal,manual control has the highest priority 
    iMAN_INIT_REQ       : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
    iMAN_CMD_TRIG       : in    std_logic;                      -- low-to-high to trigger an I2C command
    iMAN_SLV_ADDR       : in    std_logic_vector(7 downto 0);
    iMAN_REG_ADDR       : in    std_logic_vector(7 downto 0);
    iMAN_W0R1           : in    std_logic;
    iMAN_WDATA          : in    std_logic_vector(7 downto 0);
    oMAN_RDATA          : out   std_logic_vector(7 downto 0);
    oBUS_BUSY           : out   std_logic;
    
    -- TCA6416 SFP
    -- Input Status
    oSFP1_LOS           : out   std_logic; --相当于tca6416来说是输入,fpga read
    oSFP1_MOD_ABS       : out   std_logic;
    oSFP1_TX_FAULT      : out   std_logic;
    oSFP2_LOS           : out   std_logic;
    oSFP2_MOD_ABS       : out   std_logic;
    oSFP2_TX_FAULT      : out   std_logic;

    oNO_LOCK            : out   std_logic;
    oNO_REF             : out   std_logic; 
    oLOS_INT_N          : out   std_logic;  -- unused in Rev 2
    oCDR_LOCK_B         : out   std_logic;  -- changed to output port for iSDI1_SD1_HD0 in Rev 2
    oCD2                : out   std_logic;
    oCD1                : out   std_logic;    
    -- Output Controls
    iSFP1_TX_DISABLE    : in    std_logic;
    iSFP2_TX_DISABLE    : in    std_logic;

    iRST_1983           : in    std_logic;
    iSDI1_SD1_HD0       : in    std_logic;
    iSDI2_SD1_HD0       : in    std_logic;
    
    -- TCA6416 TALLY
    iTALLY_DIR_IN1_OUT0 : in    std_logic_vector(15 downto 0);-- fpga输入的方向控制信号
    -- Input Status
    oTALLY_INPUT_LEVEL  : out   std_logic_vector(15 downto 0);
    -- Output Controls
    iTALLY_OUTPUT_LEVEL : in    std_logic_vector(15 downto 0);

    -- HDMI 2.0 SUB PCA9555
    -- Input Status
    oHDMI1_3_PCB_VERSION: out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oHDMI1_3_SUB_TYPE   : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"002" indicate "HDMI1.3_SUB" card    

    -- HDMI 2.0 SUB PCA9555
    -- Input Status
    oINT_C1B            : out       std_logic;
    oLOL                : out       std_logic;
    oHPD_SRC            : out       std_logic;
    oSOURCE_DET_N       : out       std_logic;

    oHDMI2_0_PCB_VERSION: out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oHDMI2_0_SUB_TYPE   : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"000" indicate "HDMI2.0_SUB" card
    -- Output Controls
    iRST_5324           : in        std_logic;
    iRX_I2C_EN          : in        std_logic;
    iTX_HDMI_EN         : in        std_logic;

    -- SDI5X_SUB PCA9555
    -- Input Status
    oLOCK_N             : out       std_logic_vector(7 downto 0);-- match to iLOCK_N10 to iLOCK_N3
    oSDI_PCB_VERSION    : out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oSDI_SUB_TYPE       : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"001" indicate "SDI5X_SUB" card
    iSDI_BYPASS         : in        std_logic;
    -- Output Controls       
    --none
    
    -- I2C Ports
    oSCL                : out       std_logic;
    ioSDA               : inout     std_logic
);
end io_exp_top;

architecture RTL of io_exp_top is
    signal  io_sfp_input        :std_logic_vector(15 downto 0);
    signal  io_sfp_output       :std_logic_vector(15 downto 0);
    
    signal  io_tally_input      :std_logic_vector(15 downto 0);
    signal  io_tally_output     :std_logic_vector(15 downto 0);    
    
    signal  io_sdi_input        :std_logic_vector(15 downto 0);
    signal  io_sdi_output       :std_logic_vector(15 downto 0);
    
    signal  io_hdmi_2_0_input   :std_logic_vector(15 downto 0);
    signal  io_hdmi_2_0_output  :std_logic_vector(15 downto 0);    

    signal  io_hdmi_1_3_input   :std_logic_vector(15 downto 0);
    signal  io_hdmi_1_3_output  :std_logic_vector(15 downto 0); 
    
    component i2c_cfg_init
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
    end component;
    signal bus_busy_init        : std_logic;
    signal cmd_flag_init        : std_logic;
    signal cmd_trig_init        : std_logic;
    signal w0r1_init            : std_logic;
    signal slv_addr_init        : std_logic_vector(7 downto 0);
    signal reg_addr_init        : std_logic_vector(7 downto 0);
    signal data_init            : std_logic_vector(7 downto 0);
       
    component i2c_tally_cfg_dir
    port (
        iSYS_RESET          : in    std_logic;
        iCLK50M             : in    std_logic;
        iTIMER_1MS          : in    std_logic;
        iTALLY_DIR_IN1_OUT0 : in    std_logic_vector(15 downto 0);   
         
        oCMD_FLAG           : out   std_logic;      -- high to indicate command is still executing
        oCMD_TRIG           : out   std_logic; 
        oSLV_ADDR           : out   std_logic_vector(7 downto 0);
        oREG_ADDR           : out   std_logic_vector(7 downto 0);
        oW0R1               : out   std_logic;
        oWDATA              : out   std_logic_vector(7 downto 0);
        iBUS_BUSY           : in    std_logic       -- bus busy flag
    );
    end component; 
    signal bus_busy_tally_dir        : std_logic;
    signal cmd_flag_tally_dir        : std_logic;
    signal cmd_trig_tally_dir        : std_logic;
    signal slv_addr_tally_dir        : std_logic_vector(7 downto 0);
    signal reg_addr_tally_dir        : std_logic_vector(7 downto 0);
    signal w0r1_tally_dir            : std_logic;
    signal data_tally_dir            : std_logic_vector(7 downto 0);    
        
    component i2c_cfg_slew
    generic(
        gSLV_ADDR   : std_logic_vector(7 downto 0):=x"00"
        );
    port(
        iSYS_RESET      : in    std_logic;    
        iCLK50M         : in    std_logic; 
        iTIMER_1MS      : in    std_logic;      
        iSLEW           : in    std_logic_vector(15 downto 0);  
        
        oCMD_FLAG       : out   std_logic;      -- high to indicate command is still executing
        oCMD_TRIG       : out   std_logic; 
        oSLV_ADDR       : out   std_logic_vector(7 downto 0);
        oREG_ADDR       : out   std_logic_vector(7 downto 0);
        oW0R1           : out   std_logic;
        oWDATA          : out   std_logic_vector(7 downto 0);
        iBUS_BUSY       : in    std_logic       -- bus busy flag
    );
    end component;
    signal bus_busy_base_sfp        : std_logic;
    signal cmd_flag_base_sfp        : std_logic;
    signal cmd_trig_base_sfp        : std_logic;
    signal slv_addr_base_sfp        : std_logic_vector(7 downto 0);
    signal reg_addr_base_sfp        : std_logic_vector(7 downto 0);
    signal w0r1_base_sfp            : std_logic;
    signal data_base_sfp            : std_logic_vector(7 downto 0);    
       
    signal bus_busy_base_tally      : std_logic;
    signal cmd_flag_base_tally      : std_logic;
    signal cmd_trig_base_tally      : std_logic;
    signal slv_addr_base_tally      : std_logic_vector(7 downto 0);
    signal reg_addr_base_tally      : std_logic_vector(7 downto 0);
    signal w0r1_base_tally          : std_logic;
    signal data_base_tally          : std_logic_vector(7 downto 0);    
    
    signal bus_busy_sub_hdmi_2_0    : std_logic;
    signal cmd_flag_sub_hdmi_2_0    : std_logic;
    signal cmd_trig_sub_hdmi_2_0    : std_logic;
    signal slv_addr_sub_hdmi_2_0    : std_logic_vector(7 downto 0);
    signal reg_addr_sub_hdmi_2_0    : std_logic_vector(7 downto 0);
    signal w0r1_sub_hdmi_2_0        : std_logic;
    signal data_sub_hdmi_2_0        : std_logic_vector(7 downto 0);    
    
    signal bus_busy_sub_hdmi_1_3    : std_logic;
    signal cmd_flag_sub_hdmi_1_3    : std_logic;
    signal cmd_trig_sub_hdmi_1_3    : std_logic;
    signal slv_addr_sub_hdmi_1_3    : std_logic_vector(7 downto 0);
    signal reg_addr_sub_hdmi_1_3    : std_logic_vector(7 downto 0);
    signal w0r1_sub_hdmi_1_3        : std_logic;
    signal data_sub_hdmi_1_3        : std_logic_vector(7 downto 0);

    signal bus_busy_sub_sdi         : std_logic;
    signal cmd_flag_sub_sdi         : std_logic;
    signal cmd_trig_sub_sdi         : std_logic;
    signal slv_addr_sub_sdi         : std_logic_vector(7 downto 0);
    signal reg_addr_sub_sdi         : std_logic_vector(7 downto 0);
    signal w0r1_sub_sdi             : std_logic;
    signal data_sub_sdi             : std_logic_vector(7 downto 0);
    
    component i2c_status_read_all
    port(
        iSYS_RESET      : in    std_logic;  
        iCLK50M         : in    std_logic;
        iTIMER_1MS      : in    std_logic;
        
        oBASE_SFP       : out   std_logic_vector(15 downto 0);  
        oBASE_TALLY     : out   std_logic_vector(15 downto 0);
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
    end component;
    signal bus_busy_read        : std_logic;
    signal cmd_flag_read        : std_logic;
    signal cmd_trig_read        : std_logic;
    signal slv_addr_read        : std_logic_vector(7 downto 0);
    signal reg_addr_read        : std_logic_vector(7 downto 0);
    signal w0r1_read            : std_logic;
    signal data_read            : std_logic_vector(7 downto 0);        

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
    ---------------------------------------------------
    -- Initialization
    ---------------------------------------------------
    cfg_init: i2c_cfg_init
    port map(
        iSYS_RESET  => iSYS_RESET,
        iCLK50M     => iCLK50M, 
        iTIMER_1MS  => iTIMER_1MS,     
        iINIT_REQ   => iMAN_INIT_REQ,       -- low-to-high to request an initialization
        
        oCMD_FLAG   => cmd_flag_init,       -- high to indicate command is still executing
        oCMD_TRIG   => cmd_trig_init,
        oSLV_ADDR   => slv_addr_init,
        oREG_ADDR   => reg_addr_init,
        oW0R1       => w0r1_init,
        oWDATA      => data_init,
        iBUS_BUSY   => bus_busy_init        -- bus busy flag
    );
    bus_busy_init   <= i2c_bus_busy or iMAN_CMD_FLAG;

    ----------------------------------------------------
    --direction of tally,cfg reg 6 and 7
    ----------------------------------------------------
    tally_cfg_dir:i2c_tally_cfg_dir
    port map(
        iSYS_RESET          => iSYS_RESET,
        iCLK50M             => iCLK50M,
        iTIMER_1MS          => iTIMER_1MS,  
        iTALLY_DIR_IN1_OUT0 => iTALLY_DIR_IN1_OUT0,
         
        oCMD_FLAG           => cmd_flag_tally_dir,      -- high to indicate command is still executing
        oCMD_TRIG           => cmd_trig_tally_dir, 
        oSLV_ADDR           => slv_addr_tally_dir,
        oREG_ADDR           => reg_addr_tally_dir,
        oW0R1               => w0r1_tally_dir,
        oWDATA              => data_tally_dir,
        iBUS_BUSY           => bus_busy_tally_dir      -- bus busy flag
    );
    bus_busy_tally_dir <= bus_busy_init or cmd_flag_init;

    --BASE SFP
    oSFP1_LOS           <= io_sfp_input(0);--read out data
    oSFP1_MOD_ABS       <= io_sfp_input(1);
    oSFP1_TX_FAULT      <= io_sfp_input(3);
    oSFP2_LOS           <= io_sfp_input(4);
    oSFP2_MOD_ABS       <= io_sfp_input(5);
    oSFP2_TX_FAULT      <= io_sfp_input(7);

    oNO_LOCK            <= io_sfp_input(8);
    oNO_REF             <= io_sfp_input(9);
    oLOS_INT_N          <= io_sfp_input(12);
    oCDR_LOCK_B         <= io_sfp_input(13);
    oCD2                <= io_sfp_input(14);
    oCD1                <= io_sfp_input(15);

    io_sfp_output(2)    <= iSFP1_TX_DISABLE;
    io_sfp_output(6)    <= iSFP2_TX_DISABLE;        
    io_sfp_output(10)   <= iRST_1983;
    io_sfp_output(11)   <= iSDI2_SD1_HD0;
    io_sfp_output(13)   <= iSDI1_SD1_HD0;
    
    io_exp_base_brd: if gRB8S_BASE_BRD='0' generate     -- no this IO exp on RB8S board        
        i2c_cfg_base_sfp:i2c_cfg_slew
        generic map(
            gSLV_ADDR   => x"40"
            )
        port map(
            iSYS_RESET      => iSYS_RESET,    
            iCLK50M         => iCLK50M,
            iTIMER_1MS      => iTIMER_1MS,              
            iSLEW           => io_sfp_output,
                
            oCMD_FLAG       => cmd_flag_base_sfp,       -- high to indicate command is still executing
            oCMD_TRIG       => cmd_trig_base_sfp, 
            oSLV_ADDR       => slv_addr_base_sfp,
            oREG_ADDR       => reg_addr_base_sfp,
            oW0R1           => w0r1_base_sfp,
            oWDATA          => data_base_sfp,
            iBUS_BUSY       => bus_busy_base_sfp     -- bus busy flag
        );
    end generate io_exp_base_brd;
    bus_busy_base_sfp   <= (bus_busy_tally_dir or cmd_flag_tally_dir);
    
    --BASE TALLY   
    oTALLY_INPUT_LEVEL  <= io_tally_input;      --read out
    io_tally_output     <= iTALLY_OUTPUT_LEVEL; --write in  
    
    i2c_cfg_base_tally:i2c_cfg_slew
    generic map(
        gSLV_ADDR   => x"42"
        )
    port map(
        iSYS_RESET      => iSYS_RESET,    
        iCLK50M         => iCLK50M,  
        iTIMER_1MS      => iTIMER_1MS,           
        iSLEW           => io_tally_output,
            
        oCMD_FLAG       => cmd_flag_base_tally,       -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_base_tally, 
        oSLV_ADDR       => slv_addr_base_tally,
        oREG_ADDR       => reg_addr_base_tally,
        oW0R1           => w0r1_base_tally,
        oWDATA          => data_base_tally,
        iBUS_BUSY       => bus_busy_base_tally     -- bus busy flag
    );
    bus_busy_base_tally   <= bus_busy_base_sfp or cmd_flag_base_sfp;

    --SUB HDMI2.0
    oINT_C1B                <= io_hdmi_2_0_input(0);
    oLOL                    <= io_hdmi_2_0_input(1);
    oHPD_SRC                <= io_hdmi_2_0_input(5);
    oSOURCE_DET_N           <= io_hdmi_2_0_input(6);
    oHDMI2_0_PCB_VERSION    <= io_hdmi_2_0_input(12 downto 11);
    oHDMI2_0_SUB_TYPE       <= io_hdmi_2_0_input(15 downto 13);
    
    io_hdmi_2_0_output(2)       <= iRST_5324;
    io_hdmi_2_0_output(3)       <= iRX_I2C_EN;
    io_hdmi_2_0_output(4)       <= iTX_HDMI_EN;
    
    i2c_cfg_sub_hdmi_2_0:i2c_cfg_slew
    generic map(
        gSLV_ADDR   => x"4E"
        )
    port map(
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M,   
        iTIMER_1MS      => iTIMER_1MS,         
        iSLEW           => io_hdmi_2_0_output,
            
        oCMD_FLAG       => cmd_flag_sub_hdmi_2_0,       -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_sub_hdmi_2_0, 
        oSLV_ADDR       => slv_addr_sub_hdmi_2_0,
        oREG_ADDR       => reg_addr_sub_hdmi_2_0,
        oW0R1           => w0r1_sub_hdmi_2_0,
        oWDATA          => data_sub_hdmi_2_0,
        iBUS_BUSY       => bus_busy_sub_hdmi_2_0     -- bus busy flag
    );
    bus_busy_sub_hdmi_2_0   <= bus_busy_base_tally or cmd_flag_base_tally;

    --SUB HDMI1.3
    oHDMI1_3_PCB_VERSION    <= io_hdmi_1_3_input(12 downto 11);
    oHDMI1_3_SUB_TYPE       <= io_hdmi_1_3_input(15 downto 13);
   
    i2c_cfg_sub_hdmi_1_3:i2c_cfg_slew
    generic map(
        gSLV_ADDR   => x"4A"
        )
    port map(
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M,  
        iTIMER_1MS      => iTIMER_1MS,          
        iSLEW           => io_hdmi_1_3_output,
            
        oCMD_FLAG       => cmd_flag_sub_hdmi_1_3,       -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_sub_hdmi_1_3, 
        oSLV_ADDR       => slv_addr_sub_hdmi_1_3,
        oREG_ADDR       => reg_addr_sub_hdmi_1_3,
        oW0R1           => w0r1_sub_hdmi_1_3,
        oWDATA          => data_sub_hdmi_1_3,
        iBUS_BUSY       => bus_busy_sub_hdmi_1_3     -- bus busy flag
    );
    bus_busy_sub_hdmi_1_3   <= bus_busy_sub_hdmi_2_0 or cmd_flag_sub_hdmi_2_0;

    -- SUB SDI
    oLOCK_N                 <= io_sdi_input(7 downto 0);
    oSDI_PCB_VERSION        <= io_sdi_input(12 downto 11);
    oSDI_SUB_TYPE           <= io_sdi_input(15 downto 13);
    io_sdi_output(7)        <= iSDI_BYPASS;
    
    i2c_cfg_sub_sdi:i2c_cfg_slew
    generic map(
        gSLV_ADDR   => x"4C"
        )
    port map(
        iSYS_RESET      => iSYS_RESET,    
        iCLK50M         => iCLK50M, 
        iTIMER_1MS      => iTIMER_1MS,       
        iSLEW           => io_sdi_output,            -- P00~P07 LOCK_N3~10
     
        oCMD_FLAG       => cmd_flag_sub_sdi,       -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_sub_sdi, 
        oSLV_ADDR       => slv_addr_sub_sdi,
        oREG_ADDR       => reg_addr_sub_sdi,
        oW0R1           => w0r1_sub_sdi,
        oWDATA          => data_sub_sdi,
        iBUS_BUSY       => bus_busy_sub_sdi     -- bus busy flag
    );
    bus_busy_sub_sdi   <= bus_busy_sub_hdmi_1_3 or cmd_flag_sub_hdmi_1_3;
    
    --i2c read cfg
    i2c_status_read_all_inst:i2c_status_read_all 
    port map( 
        iSYS_RESET      => iSYS_RESET,
        iCLK50M         => iCLK50M,
        iTIMER_1MS      => iTIMER_1MS,
        oBASE_TALLY     => io_tally_input,
        oBASE_SFP       => io_sfp_input,
        oSUB_HDMI_2_0   => io_hdmi_2_0_input,
        oSUB_HDMI_1_3   => io_hdmi_1_3_input,
        oSUB_SDI        => io_sdi_input,
        
        oCMD_FLAG       => cmd_flag_read,     -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_read,
        oSLV_ADDR       => slv_addr_read,
        oREG_ADDR       => reg_addr_read,
        oW0R1           => w0r1_read,
        iRDATA          => i2c_rdata,        
        iBUS_BUSY       => bus_busy_read      -- bus busy flag
    );
    bus_busy_read <= bus_busy_sub_sdi or cmd_flag_sub_sdi;
           
    -------------------------------------------------
    -- Command Arbiter
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if(iMAN_CMD_FLAG='1')then                                   -- manually control
                i2c_cmd_trig    <= iMAN_CMD_TRIG;
                i2c_slv_addr    <= iMAN_SLV_ADDR;
                i2c_reg_addr    <= iMAN_REG_ADDR;
                i2c_w0r1        <= iMAN_W0R1;
                i2c_wdata       <= iMAN_WDATA;
            
            elsif (cmd_flag_init='1') then         -- initilization
                i2c_cmd_trig    <= cmd_trig_init;
                i2c_slv_addr    <= slv_addr_init;
                i2c_reg_addr    <= reg_addr_init;
                i2c_w0r1        <= w0r1_init;
                i2c_wdata       <= data_init;
                
            elsif (cmd_flag_tally_dir='1') then
                i2c_cmd_trig    <= cmd_trig_tally_dir;
                i2c_slv_addr    <= slv_addr_tally_dir;
                i2c_reg_addr    <= reg_addr_tally_dir;
                i2c_w0r1        <= w0r1_tally_dir;
                i2c_wdata       <= data_tally_dir;
                
             elsif (cmd_flag_base_sfp='1') then   -- BASE SFP
                i2c_cmd_trig    <= cmd_trig_base_sfp;
                i2c_slv_addr    <= slv_addr_base_sfp;
                i2c_reg_addr    <= reg_addr_base_sfp;
                i2c_w0r1        <= w0r1_base_sfp;
                i2c_wdata       <= data_base_sfp;  
                
            elsif (cmd_flag_base_tally='1') then-- BASE TALLY
                i2c_cmd_trig    <= cmd_trig_base_tally;
                i2c_slv_addr    <= slv_addr_base_tally;
                i2c_reg_addr    <= reg_addr_base_tally;
                i2c_w0r1        <= w0r1_base_tally;
                i2c_wdata       <= data_base_tally;
                
            elsif (cmd_flag_sub_hdmi_2_0='1') then   -- SUB HDMI2.0
                i2c_cmd_trig    <= cmd_trig_sub_hdmi_2_0;
                i2c_slv_addr    <= slv_addr_sub_hdmi_2_0;
                i2c_reg_addr    <= reg_addr_sub_hdmi_2_0;
                i2c_w0r1        <= w0r1_sub_hdmi_2_0;
                i2c_wdata       <= data_sub_hdmi_2_0; 

            elsif (cmd_flag_sub_hdmi_1_3='1') then   -- SUB HDMI2.0
                i2c_cmd_trig    <= cmd_trig_sub_hdmi_1_3;
                i2c_slv_addr    <= slv_addr_sub_hdmi_1_3;
                i2c_reg_addr    <= reg_addr_sub_hdmi_1_3;
                i2c_w0r1        <= w0r1_sub_hdmi_1_3;
                i2c_wdata       <= data_sub_hdmi_1_3;
                                       
             elsif (cmd_flag_sub_sdi='1') then      -- SUB SDI
                i2c_cmd_trig    <= cmd_trig_sub_sdi;
                i2c_slv_addr    <= slv_addr_sub_sdi;
                i2c_reg_addr    <= reg_addr_sub_sdi;
                i2c_w0r1        <= w0r1_sub_sdi;
                i2c_wdata       <= data_sub_sdi;
                
            elsif (cmd_flag_read='1') then    
                i2c_cmd_trig    <= cmd_trig_read;
                i2c_slv_addr    <= slv_addr_read;
                i2c_reg_addr    <= reg_addr_read;
                i2c_w0r1        <= w0r1_read;
                i2c_wdata       <= data_read;
                                              
            end if;
        end if;
    end process;

--  -------------------------------------------------
--  -- I2C Interface
--  -------------------------------------------------
    i2c_phy: sfp_iic
    generic map(
        gIIC_RATE   => 0                    -- 1:100K; 0:400K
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
    oBUS_BUSY   <= i2c_bus_busy;
end RTL;
