-----------------------------------------------------------------------------------------
-- Description
--      I2C Center for NIO platform
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  ZK      2017/12/13  Add gSDI_SUB_EN
-- 1.3  ZK      2018/04/19  Support intialization for TLV320AIC32 and ADV7619, control for SIL9136
--                          Extend tally ports to 16 bits
-- 1.4  ZK      2018/04/25  Add port iSDI1_SD1_HD0 to following PCB Rev 2
-- 1.5  ligx    2018/08/01  Add port oSCL_I2C_VAOP and ioSDA_I2C_VAOP for i2c_vaop_top
-- 1.6  ZK      2018/08/15  Add parameter, ports and module i2c_sdi_sub_top for RB8S
-- 1.7  ligx    2018/08/20  Remove i2c_vaop_top module,VAOP I2C pins
--							Add AD1937 initial command into i2c_exp_top/i2c_exp_init2
--                          Add generic, ports and signals for ADV7391 and ADV7281 Configration
-- 1.8  WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization，delete clock_timer and sys_reset under the i2c module)
-- 1.9  WYK     2019/11/23  Add the signal iSDI_BYPASS for SDI6 and SDI7
-----------------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity i2c_config_top is
generic(    
    gSDI_SUB_EN             : std_logic:='1';
    gSIL9136_INCLUDE        : std_logic:='1';
	gADV7391_INCLUDE        : std_logic:='1';   --composite video in
    gADV7281_INCLUDE        : std_logic:='1';   --composite video out
	gRB8S_BASE_BRD          : std_logic:='0'
    );
port(
    iSYS_RESET              : in    std_logic;
    iSYS_CLK50M             : in    std_logic;
    iTIMER_1MS              : in    std_logic;
    oINIT_DONE              : out   std_logic;                      -- I2C Expander initial done
    
    -------------------------------------------------
    -- I2C Manual Interface
    -------------------------------------------------
    -- Shared Interface
    iMAN_INIT_REQ           : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
    iMAN_CMD_TRIG           : in    std_logic;                      -- low-to-high to trigger an I2C command
    iMAN_SLV_ADDR           : in    std_logic_vector(7 downto 0);
    iMAN_REG_ADDR           : in    std_logic_vector(7 downto 0);
    iMAN_W0R1               : in    std_logic;
    iMAN_WDATA              : in    std_logic_vector(7 downto 0);
    oMAN_RDATA              : out   std_logic_vector(7 downto 0);
    oMAN_I2C_BUSY           : out   std_logic;
    iMAN_CMD_FLAG_I2C_EXP   : in    std_logic;                      -- I2C Expander on based board
    iMAN_CMD_FLAG_IO_EXP    : in    std_logic;                      -- IO Expander on base board
    iMAN_CMD_FLAG_SDI_SUB   : in    std_logic;                      -- I2C Bus for SDI sub board
 
    -------------------------------------------------
    -- IO Expander (Virtual IOs)
    ------------------------------------------------- 
    -- Base Board - TCA6416 SFP
    oSFP1_LOS               : out   std_logic;      -- SFP1_LOS             Loss of Signal：Low indicates normal operation.When high, this output indicates the received optical power is below the worst-case receiver sensitivity
    oSFP1_MOD_ABS           : out   std_logic;      -- SFP1_MOD_ABS         Mod-Def 0 is grounded by the module to indicate that the module is present
    oSFP1_TX_FAULT          : out   std_logic;      -- SFP1_TX_FAULT        When high,output indicates a laser fault of some kind. Low indicates normal operation.
    oSFP2_LOS               : out   std_logic;      -- SFP2_LOS             
    oSFP2_MOD_ABS           : out   std_logic;      -- SFP2_MOD_ABS
    oSFP2_TX_FAULT          : out   std_logic;      -- SFP2_TX_FAULT
    oNO_LOCK                : out   std_logic;      -- Loss of lock status flag for PLLs 1-4 (active high)
    oNO_REF                 : out   std_logic;      -- Loss of reference status flag (active high)  
    oLOS_INT_N              : out   std_logic;      -- unused in Rev 2
    oCDR_LOCK_B             : out   std_logic;      -- changed to output port for iSDI1_SD1_HD0 in Rev 2
    oCD1                    : out   std_logic;      -- Loss of signal.active high  H = No input signal detected.L = Input signal detected.
    oCD2                    : out   std_logic;      --

    iSFP1_TX_DISABLE        : in    std_logic;      -- SFP1_TX_DISABLE      Module disables on high or open. TX disable is an input that is used to shut down the transmitter optical output.
    iSFP2_TX_DISABLE        : in    std_logic;      -- SFP2_TX_DISABLE      
    iRST_1983               : in    std_logic;
    iSDI1_SD1_HD0           : in    std_logic;      -- new added in Rev 2
    iSDI2_SD1_HD0           : in    std_logic;      -- SD_HD#_2 Output slew rate control. Output rise/fall time complies with SMPTE 424M / 292M when low and SMPTE 259M when high.

    -- Base Board - TCA6416 TALLY
    iTALLY_DIR_IN1_OUT0     : in    std_logic_vector(15 downto 0);   -- select the direction of the IOs
    oTALLY_INPUT_LEVEL      : out   std_logic_vector(15 downto 0);
    iTALLY_OUTPUT_LEVEL     : in    std_logic_vector(15 downto 0);

    -- HDMI 1.3 Sub Board - PCA9555
    oHDMI1_3_PCB_VERSION    : out   std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oHDMI1_3_SUB_TYPE       : out   std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"002" indicate "HDMI1.3_SUB" card    

    -- HDMI 2.0 Sub Board - PCA9555
    oINT_C1B                : out   std_logic;              -- This pin functions as a device interrupt output or an alarm output for CKIN1.          
    oLOL                    : out   std_logic;              -- PLL Loss of Lock Indicator
    oHPD_SRC                : out   std_logic;              -- Hot plug detect output
    oSOURCE_DET_N           : out   std_logic;              -- HDMI SORCE +5V detect output.L:+5V detected; H:+5V not detected
    oHDMI2_0_PCB_VERSION    : out   std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oHDMI2_0_SUB_TYPE       : out   std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"000" indicate "HDMI2.0_SUB" card
    
    iRST_5324               : in    std_logic;              -- RST_5324
    iRX_I2C_EN              : in    std_logic;              -- Active-high repeater enable input
    iTX_HDMI_EN             : in    std_logic;              -- Operation enable/reset pin   OE = L: Power-down mode OE = H: Normal operation
                                                             -- Internal weak pullup: Resets device when transitions from H to L
    -- SDI Sub Board - PCA9555
    oLOCK_N                 : out   std_logic_vector(7 downto 0);-- match to iLOCK_N10 to iLOCK_N3
    oSDI_PCB_VERSION        : out   std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
    oSDI_SUB_TYPE           : out   std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"001" indicate "SDI5X_SUB" card
    iSDI_BYPASS             : in    std_logic;
    
    -------------------------------------------------
    -- I2C Bus for SDI Sub-board
    -------------------------------------------------
    -- LMH0397     
    iEQ0_CD1                : in    std_logic_vector(7 downto 0);

    -------------------------------------------------
    -- I2C Bus for HDMI 1.3 Sub-board
    -------------------------------------------------
    -- Video Standard for SIL9136
    iHDMI_TX_STD            : in    std_logic_vector(8 downto 0);
    
    -------------------------------------------------
    -- I2C Bus for VAOP board
    -------------------------------------------------   
    -- Video Standard for ADV7391
    iCMPST_TX_STD           : in    std_logic_vector(8 downto 0);   
    -- TX Analog video type 
    iCMPST_TX_TYPE          : in    std_logic_vector(1 downto 0);   --00:CVBS_YC;  01:YUV Component; 
    -- Video Standard for ADV7281
    iCMPST_RX_STD       : in    std_logic_vector(8 downto 0);
    -- RX Analog video type
    iCMPST_RX_TYPE          : in    std_logic_vector(1 downto 0);   --00:CVBS;  01:YC Component;  10:YUV Component
    
    ---------------------------------------------------------------
    --  I2C IO
    ---------------------------------------------------------------
    oSCL_I2C_EXP            : out   std_logic;
    ioSDA_I2C_EXP           : inout std_logic; 
    
    oSCL_IO_EXP             : out   std_logic;
    ioSDA_IO_EXP            : inout std_logic;         
    
    oSCL_SDI_SUB            : out   std_logic;
    ioSDA_SDI_SUB           : inout std_logic;

    ---------------------------------------------------------------
    -- RB8S Base Board
    ---------------------------------------------------------------
    iEQ0_CD1_RB8S           : in    std_logic_vector(3 downto 0); -- b0 for SDI 1; b1 for SDI 2; b2 for SDI 11; b3 for SDI 12
    oSCL_RB8S_SDI           : out   std_logic;
    ioSDA_RB8S_SDI          : inout std_logic
);           
end i2c_config_top;

architecture RTL of i2c_config_top is 
       
    component i2c_exp_top
    generic(
        gSIL9136_INCLUDE    : std_logic:='1';
        gADV7391_INCLUDE    : std_logic:='1';   --composite video in
        gADV7281_INCLUDE    : std_logic:='1'    --composite video out
        );
    port (
        iSYS_RESET              : in    std_logic;
        iCLK50M                 : in    std_logic;   
        iTIMER_1MS              : in    std_logic;  
        
        -- Video Standard for SIL9136
        iHDMI_TX_STD            : in    std_logic_vector(8 downto 0);
        -- Video Standard for ADV7391
        iCMPST_TX_STD           : in    std_logic_vector(8 downto 0);
        -- TX Analog video type 
        iCMPST_TX_TYPE          : in    std_logic_vector(1 downto 0);   --00:CVBS_YC;  01:YUV Component
        -- Video Standard for ADV7281
        iCMPST_RX_STD           : in    std_logic_vector(8 downto 0);
        -- RX Analog video type
        iCMPST_RX_TYPE          : in    std_logic_vector(1 downto 0);   --00:CVBS;  01:YC Component;  10:YUV Component
        
        -- Manual Control
        iMAN_CMD_FLAG           : in    std_logic;                      -- new signal,manual control has the highest priority          
        iMAN_INIT_REQ           : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
        iMAN_CMD_TRIG           : in    std_logic;                      -- low-to-high to trigger an I2C command
        iMAN_SLV_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_REG_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_W0R1               : in    std_logic;
        iMAN_WDATA              : in    std_logic_vector(7 downto 0);
        oMAN_RDATA              : out   std_logic_vector(7 downto 0);  
        oBUS_BUSY               : out   std_logic;
        oINIT_DONE              : out   std_logic;
        
        -- I2C Ports
        oSCL                    : out   std_logic;
        ioSDA                   : inout std_logic
    );
    end component;

    component io_exp_top
    generic(
        gRB8S_BASE_BRD      : std_logic:='0'
        );
    port (
        iSYS_RESET              : in    std_logic;
        iCLK50M                 : in    std_logic;  
        iTIMER_1MS              : in    std_logic;  
        
        -- TCA6416 SFP
        -- Input Status
        oSFP1_LOS               : out   std_logic; --相当于tca6416来说是输入,fpga read
        oSFP1_MOD_ABS           : out   std_logic;
        oSFP1_TX_FAULT          : out   std_logic;
        oSFP2_LOS               : out   std_logic;
        oSFP2_MOD_ABS           : out   std_logic;
        oSFP2_TX_FAULT          : out   std_logic;
    
        oNO_LOCK                : out   std_logic;
        oNO_REF                 : out   std_logic;    
        oLOS_INT_N              : out   std_logic;
        oCDR_LOCK_B             : out   std_logic;
        oCD2                    : out   std_logic;
        oCD1                    : out   std_logic;    
        -- Output Controls
        iSFP1_TX_DISABLE        : in    std_logic;
        iSFP2_TX_DISABLE        : in    std_logic;
    
        iRST_1983               : in    std_logic;
        iSDI1_SD1_HD0           : in    std_logic;
        iSDI2_SD1_HD0           : in    std_logic;
    
        -- TCA6416 TALLY
        iTALLY_DIR_IN1_OUT0     : in    std_logic_vector(15 downto 0);   -- fpga输入的方向控制信号
        -- Input Status
        oTALLY_INPUT_LEVEL      : out   std_logic_vector(15 downto 0);
        -- Output Controls
        iTALLY_OUTPUT_LEVEL     : in    std_logic_vector(15 downto 0);
       
        -- HDMI 2.0 SUB PCA9555
        -- Input Status
        oHDMI1_3_PCB_VERSION    : out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
        oHDMI1_3_SUB_TYPE       : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"002" indicate "HDMI1.3_SUB" card        
    
        -- HDMI 2.0 SUB PCA9555
        -- Input Status
        oINT_C1B                : out       std_logic;
        oLOL                    : out       std_logic;
        oHPD_SRC                : out       std_logic;
        oSOURCE_DET_N           : out       std_logic;
    
        oHDMI2_0_PCB_VERSION    : out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
        oHDMI2_0_SUB_TYPE       : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"000" indicate "HDMI2.0_SUB" card
        -- Output Controls
        iRST_5324               : in        std_logic;
        iRX_I2C_EN              : in        std_logic;
        iTX_HDMI_EN             : in        std_logic;
    
        -- SDI5X_SUB PCA9555
        -- Input Status
        oLOCK_N                 : out       std_logic_vector(7 downto 0);-- match to iLOCK_N10 to iLOCK_N3
        oSDI_PCB_VERSION        : out       std_logic_vector(1 downto 0);--P14:P13 for PCB version，"00" indicate "Version 1.0"
        oSDI_SUB_TYPE           : out       std_logic_vector(2 downto 0);--P17:P15 for sub-board type,"001" indicate "SDI5X_SUB" card
        iSDI_BYPASS             : in        std_logic;
        -- Output Controls              
        -- none
            
        -- Manual Control
        iMAN_CMD_FLAG           : in    std_logic;                      -- new signal,manual control has the highest priority       
        iMAN_INIT_REQ           : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
        iMAN_CMD_TRIG           : in    std_logic;                      -- low-to-high to trigger an I2C command
        iMAN_SLV_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_REG_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_W0R1               : in    std_logic;
        iMAN_WDATA              : in    std_logic_vector(7 downto 0);
        oMAN_RDATA              : out   std_logic_vector(7 downto 0);
        oBUS_BUSY               : out   std_logic;
           
        -- I2C Ports
        oSCL                    : out       std_logic;
        ioSDA                   : inout     std_logic
    );
    end component;

    component i2c_sdi_sub_top
    port (
        iSYS_RESET              : in    std_logic;
        iCLK50M                 : in    std_logic;
        iTIMER_1MS              : in    std_logic;            
        iEQ0_CD1                : in    std_logic_vector(7 downto 0); 
        
        -- Manual Control
        iMAN_CMD_FLAG           : in    std_logic;                      -- manual control has the highest priority
        iMAN_INIT_REQ           : in    std_logic;                      -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
        iMAN_CMD_TRIG           : in    std_logic;                      -- low-to-high to trigger an I2C command
        iMAN_SLV_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_REG_ADDR           : in    std_logic_vector(7 downto 0);
        iMAN_W0R1               : in    std_logic;
        iMAN_WDATA              : in    std_logic_vector(7 downto 0);
        oMAN_RDATA              : out   std_logic_vector(7 downto 0);   
        oBUS_BUSY               : out   std_logic;
        
        -- I2C Ports
        oSCL                    : out       std_logic;
        ioSDA                   : inout     std_logic
    );
    end component;  
    
    signal sMAN_RDATA_I2C_EXP   : std_logic_vector(7 downto 0);
    signal sMAN_RDATA_IO_EXP    : std_logic_vector(7 downto 0);
    signal sMAN_RDATA_SDI_SUB   : std_logic_vector(7 downto 0);
    signal sMAN_RDATA_VAOP_BRD  : std_logic_vector(7 downto 0);
    signal sBUS_BUSY_I2C_EXP    : std_logic;
    signal sBUS_BUSY_IO_EXP     : std_logic;
    signal sBUS_BUSY_SDI_SUB    : std_logic;
                               
begin
    
    oMAN_RDATA          <= sMAN_RDATA_I2C_EXP   when iMAN_CMD_FLAG_I2C_EXP='1' else
                           sMAN_RDATA_IO_EXP    when iMAN_CMD_FLAG_IO_EXP='1' else
                           sMAN_RDATA_SDI_SUB   when iMAN_CMD_FLAG_SDI_SUB='1' else
                           (others=>'1');
    oMAN_I2C_BUSY       <= sBUS_BUSY_I2C_EXP    when iMAN_CMD_FLAG_I2C_EXP='1' else
                           sBUS_BUSY_IO_EXP     when iMAN_CMD_FLAG_IO_EXP='1' else
                           sBUS_BUSY_SDI_SUB    when iMAN_CMD_FLAG_SDI_SUB='1' else
                           '1';

    --------------------------------------------------------------
    --  I2C Expandder on Base Board
    --------------------------------------------------------------
     i2c_exp_top_inst:i2c_exp_top
     generic map(
        gSIL9136_INCLUDE        => gSIL9136_INCLUDE,
        gADV7391_INCLUDE        => gADV7391_INCLUDE,  	--composite video in
        gADV7281_INCLUDE        => gADV7281_INCLUDE		--composite video out
     )
     port map(
         iSYS_RESET             => iSYS_RESET,
         iCLK50M                => iSYS_CLK50M,
         iTIMER_1MS             => iTIMER_1MS,
         
        -- Video Standard for SIL9136
         iHDMI_TX_STD           => iHDMI_TX_STD,
         
         -- Video Standard for ADV7391
         iCMPST_TX_STD          => iCMPST_TX_STD,
         -- TX Analog video type 
         iCMPST_TX_TYPE         => iCMPST_TX_TYPE,   --00:CVBS_YC;  01:YUV
         -- Video Standard for ADV7281
         iCMPST_RX_STD          => iCMPST_RX_STD,
         -- RX Analog video type
         iCMPST_RX_TYPE         => iCMPST_RX_TYPE,  --00:CVBS;  01:YC Component;  10:YUV Component
         
         -- Manual Control         
         iMAN_CMD_FLAG          => iMAN_CMD_FLAG_I2C_EXP,               -- new signal,manual control has the highest priority         
         iMAN_INIT_REQ          => iMAN_INIT_REQ,                       -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
         iMAN_CMD_TRIG          => iMAN_CMD_TRIG,                       -- low-to-high to trigger an I2C command
         iMAN_SLV_ADDR          => iMAN_SLV_ADDR,
         iMAN_REG_ADDR          => iMAN_REG_ADDR,
         iMAN_W0R1              => iMAN_W0R1,
         iMAN_WDATA             => iMAN_WDATA,
         oMAN_RDATA             => sMAN_RDATA_I2C_EXP,
         oBUS_BUSY              => sBUS_BUSY_I2C_EXP,                   -- high to indicate i2c_exp is busy
         oINIT_DONE             => oINIT_DONE,
         
         -- I2C Ports
         oSCL                   => oSCL_I2C_EXP,
         ioSDA                  => ioSDA_I2C_EXP
     );

    --------------------------------------------------------------
    --  IO Expander on Base Board
    --------------------------------------------------------------
    io_exp_top_inst:io_exp_top
    generic map(
        gRB8S_BASE_BRD          => gRB8S_BASE_BRD
        )
    port map(
        iSYS_RESET              => iSYS_RESET,
        iCLK50M                 => iSYS_CLK50M,
        iTIMER_1MS              => iTIMER_1MS,
        
         --IO   expander        
        -- TCA6416 SFP
        -- Input Status
        oSFP1_LOS               => oSFP1_LOS,
        oSFP1_MOD_ABS           => oSFP1_MOD_ABS,
        oSFP1_TX_FAULT          => oSFP1_TX_FAULT,
        oSFP2_LOS               => oSFP2_LOS,
        oSFP2_MOD_ABS           => oSFP2_MOD_ABS,
        oSFP2_TX_FAULT          => oSFP2_TX_FAULT,
        
        oNO_LOCK                => oNO_LOCK,
        oNO_REF                 => oNO_REF,
        oLOS_INT_N              => oLOS_INT_N,
        oCDR_LOCK_B             => oCDR_LOCK_B,
        oCD1                    => oCD1,
        oCD2                    => oCD2,    
           
        -- Output Controls
        iSFP1_TX_DISABLE        => iSFP1_TX_DISABLE,
        iSFP2_TX_DISABLE        => iSFP2_TX_DISABLE,   
        iRST_1983               => iRST_1983,
        iSDI1_SD1_HD0           => iSDI1_SD1_HD0,
        iSDI2_SD1_HD0           => iSDI2_SD1_HD0,
        
        -- TCA6416 TALLY
        iTALLY_DIR_IN1_OUT0     => iTALLY_DIR_IN1_OUT0,       
        -- Input Status
        oTALLY_INPUT_LEVEL      => oTALLY_INPUT_LEVEL,
        -- Output Controls
        iTALLY_OUTPUT_LEVEL     => iTALLY_OUTPUT_LEVEL,
        
        -- HDMI 1.3 SUB PCA9555
        -- Input Status
        oHDMI1_3_PCB_VERSION    => oHDMI1_3_PCB_VERSION,    --P14:P13 for PCB version，"00" indicate "Version 1.0"
        oHDMI1_3_SUB_TYPE       => oHDMI1_3_SUB_TYPE,       --P17:P15 for sub-board type,"002" indicate "HDMI1.3_SUB" card        
        
        -- HDMI 2.0 SUB PCA9555
        -- Input Status
        oINT_C1B                => oINT_C1B,
        oLOL                    => oLOL,
        oHPD_SRC                => oHPD_SRC,
        oSOURCE_DET_N           => oSOURCE_DET_N,   
        oHDMI2_0_PCB_VERSION    => oHDMI2_0_PCB_VERSION,    --P14:P13 for PCB version，"00" indicate "Version 1.0"
        oHDMI2_0_SUB_TYPE       => oHDMI2_0_SUB_TYPE,       --P17:P15 for sub-board type,"000" indicate "HDMI2.0_SUB" card
       -- Output Controls
        iRST_5324               => iRST_5324,
        iRX_I2C_EN              => iRX_I2C_EN,
        iTX_HDMI_EN             => iTX_HDMI_EN,
       
        -- SDI5X_SUB PCA9555
        -- Input Status
        oLOCK_N                 => oLOCK_N,                 -- match to iLOCK_N10 to iLOCK_N3
        oSDI_PCB_VERSION        => oSDI_PCB_VERSION,        --P14:P13 for PCB version，"00" indicate "Version 1.0"
        oSDI_SUB_TYPE           => oSDI_SUB_TYPE,           --P17:P15 for sub-board type,"001" indicate "SDI5X_SUB" card
        iSDI_BYPASS             => iSDI_BYPASS,
              
        -- Manual Control
        iMAN_CMD_FLAG           => iMAN_CMD_FLAG_IO_EXP,    -- manual control has the highest priority        
        iMAN_INIT_REQ           => iMAN_INIT_REQ,           -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
        iMAN_CMD_TRIG           => iMAN_CMD_TRIG,           -- low-to-high to trigger an I2C command
        iMAN_SLV_ADDR           => iMAN_SLV_ADDR,
        iMAN_REG_ADDR           => iMAN_REG_ADDR,
        iMAN_W0R1               => iMAN_W0R1,
        iMAN_WDATA              => iMAN_WDATA,
        oMAN_RDATA              => sMAN_RDATA_IO_EXP,
        oBUS_BUSY               => sBUS_BUSY_IO_EXP,                   -- high to indicate i2c_exp is busy
        
        -- I2C Ports
        oSCL                    => oSCL_IO_EXP,
        ioSDA                   => ioSDA_IO_EXP
    );
    
    ----------------------------------------------------------
    --  SDI Sub Board
    ----------------------------------------------------------
    i2c_ctrl_sdi_sub: if gSDI_SUB_EN='1' generate
    
    i2c_sdi_sub_top_inst:i2c_sdi_sub_top
    port map(
        iSYS_RESET          => iSYS_RESET,
        iCLK50M             => iSYS_CLK50M,   
        iTIMER_1MS          => iTIMER_1MS,     
        iEQ0_CD1            => iEQ0_CD1, 
        
        -- Manual Control         
        iMAN_CMD_FLAG       => iMAN_CMD_FLAG_SDI_SUB,                   -- new signal,manual control has the highest priority         
        iMAN_INIT_REQ       => iMAN_INIT_REQ,                       -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
        iMAN_CMD_TRIG       => iMAN_CMD_TRIG,                       -- low-to-high to trigger an I2C command
        iMAN_SLV_ADDR       => iMAN_SLV_ADDR,
        iMAN_REG_ADDR       => iMAN_REG_ADDR,
        iMAN_W0R1           => iMAN_W0R1,
        iMAN_WDATA          => iMAN_WDATA,
        oMAN_RDATA          => sMAN_RDATA_SDI_SUB,
        oBUS_BUSY           => sBUS_BUSY_SDI_SUB,                       -- high to indicate i2c_exp is busy
         
        -- I2C Ports
        oSCL                => oSCL_SDI_SUB,
        ioSDA               => ioSDA_SDI_SUB
    );
    
    end generate i2c_ctrl_sdi_sub;
    

    ----------------------------------------------------------
    --  RB8S Board
    ----------------------------------------------------------
    i2c_ctrl_rb8s_sdi: if gRB8S_BASE_BRD='1' generate
    
        i2c_sdi_sub_top_rb8s:i2c_sdi_sub_top
        port map(
            iSYS_RESET          => iSYS_RESET,
            iCLK50M             => iSYS_CLK50M,      
            iTIMER_1MS          => iTIMER_1MS,  
            iEQ0_CD1            => ("0000" & iEQ0_CD1_RB8S), 
            
            -- Manual Control         
            iMAN_CMD_FLAG       => '0',                   -- new signal,manual control has the highest priority         
            iMAN_INIT_REQ       => '0',                       -- low-to-high to request an initialization, iMAN_CMD_TRIG is not required
            iMAN_CMD_TRIG       => '0',                       -- low-to-high to trigger an I2C command
            iMAN_SLV_ADDR       => (others=>'0'),
            iMAN_REG_ADDR       => (others=>'0'),
            iMAN_W0R1           => '0',
            iMAN_WDATA          => (others=>'0'),
            oMAN_RDATA          => open,
            oBUS_BUSY           => open,                       -- high to indicate i2c_exp is busy
             
            -- I2C Ports
            oSCL                => oSCL_RB8S_SDI,
            ioSDA               => ioSDA_RB8S_SDI
        );
    
    end generate i2c_ctrl_rb8s_sdi;
        
end RTL;
