-----------------------------------------------------------------------------------------
-- Description
--     i2c_exp_top
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  WYK     2017/12/08  Initial Draft
-- 1.2  ZK      2017/12/26  Change the I2C rate to 100KHz
-- 1.3  ZK      2018/04/19  Add module i2c_exp_init2 and i2c_sil9136_ctrl
-- 1.4  ligx    2018/04/19  Add si9136 slave address generic for i2c_exp_init2
-- 1.5	ligx	2018/08/20	Add ADV7391 and ADV7281 for Analog video in/out
--							Add ad1937 slave address generic for i2c_exp_init2
-- 1.6  ligx    2018/08/31  Connect iSYS_RESET with adv7391_ctrl and adv7281_ctrl module
-- 1.7  ligx    2018/09/05  Connect iINIT_REQ port of i2c_adv7391_ctrl_inst and i2c_adv7281_ctrl_inst
-- 1.8  ligx    2018/09/10  Modified bus_busy_exp_7391 and bus_busy_exp_7281 generation logic
-- 1.9  ligx    2018/11/28  update i2c_exp_init2 for support Analog audio card
-- 1.10 WYK     2019/01/15  Add the port iTIMER_1MS (I2C resource optimization£¬delete clock_timer and sys_reset under the i2c module)
-- 1.11 ligx    2019/06/25  Add 5s delay after system reset for initialization of ADV7391 and ADV7281 
-- 1.12 ligx    2020/12/08  Updated module i2c_exp_init modified chewei  
-----------------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.i2c_sil9136_ctrl_pkg.all;

entity i2c_exp_top is
generic(
    gSIL9136_INCLUDE    : std_logic:='1';
    gADV7391_INCLUDE    : std_logic:='1';   --composite video in
    gADV7281_INCLUDE    : std_logic:='1'    --composite video out
    );
port (
    iSYS_RESET          : in    std_logic;              -- low-to-high to request an initialization
    iCLK50M             : in    std_logic;  
    iTIMER_1MS          : in    std_logic;
    
    -- Video Standard for SIL9136
    iHDMI_TX_STD        : in    std_logic_vector(8 downto 0);
    -- Video Standard for ADV7391
    iCMPST_TX_STD       : in    std_logic_vector(8 downto 0);
    -- TX Analog video type 
    iCMPST_TX_TYPE      : in    std_logic_vector(1 downto 0);   --00:CVBS_YC;  01:YUV
    -- Video Standard for ADV7281
    iCMPST_RX_STD       : in    std_logic_vector(8 downto 0);
    -- RX Analog video type
    iCMPST_RX_TYPE      : in    std_logic_vector(1 downto 0);   --00:CVBS;  01:YC Component;  10:YUV Component
        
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
    oINIT_DONE          : out   std_logic;
    
    -- I2C Ports
    oSCL                : out   std_logic;
    ioSDA               : inout std_logic
);
end i2c_exp_top;

architecture RTL of i2c_exp_top is

    signal init_req_d1  : std_logic;
    signal init_req_d2  : std_logic;
    signal init_start   : std_logic;
    signal init_start_dly: std_logic;
    signal init_dly_cnt : std_logic_vector(15 downto 0);
  
    component i2c_exp_init
    generic(
        gSLV_ADDR_9548  : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_1983  : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_03328 : std_logic_vector(7 downto 0):=x"00";     -- 2020.10.14 CHENWEI ADD CHIP LMK03328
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
    end component;
    signal bus_busy_exp_init        : std_logic;
    signal cmd_flag_exp_init        : std_logic;
    signal cmd_trig_exp_init        : std_logic;
    signal w0r1_exp_init            : std_logic;
    signal slv_addr_exp_init        : std_logic_vector(7 downto 0);
    signal reg_addr_exp_init        : std_logic_vector(7 downto 0);
    signal data_exp_init            : std_logic_vector(7 downto 0);
    
    component i2c_exp_init2
    generic(
        gSLV_ADDR_9548      : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_TLV320A   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_SIL9136   : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_AD1937    : std_logic_vector(7 downto 0):=x"00";
        gSLV_ADDR_CS5368    : std_logic_vector(7 downto 0):=x"00"; --Analog Audio A/D 
        gSLV_ADDR_CS4385    : std_logic_vector(7 downto 0):=x"00"  --VAOP Audio D/A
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
    end component;
    signal bus_busy_exp_init2       : std_logic;
    signal cmd_flag_exp_init2       : std_logic;
    signal cmd_trig_exp_init2       : std_logic;
    signal w0r1_exp_init2           : std_logic;
    signal slv_addr_exp_init2       : std_logic_vector(7 downto 0);
    signal reg_addr_exp_init2       : std_logic_vector(7 downto 0);
    signal data_exp_init2           : std_logic_vector(7 downto 0);
    
    component i2c_sil9136_ctrl
    port (
        iSYS_RESET  : in    std_logic;
        iCLK50M     : in    std_logic;
        iTIMER_1MS  : in    std_logic;
        iVID_STD    : in    std_logic_vector(8 downto 0);
        
        oCMD_FLAG   : out   std_logic;      -- high to indicate command is still executing
        oCMD_TRIG   : out   std_logic; 
        oSLV_ADDR   : out   std_logic_vector(7 downto 0);
        oREG_ADDR   : out   std_logic_vector(7 downto 0);
        oW0R1       : out   std_logic;
        oWDATA      : out   std_logic_vector(7 downto 0);
        iBUS_BUSY   : in    std_logic       -- bus busy flag
    );
    end component;
    signal bus_busy_exp_sil         : std_logic;
    signal cmd_flag_exp_sil         : std_logic;
    signal cmd_trig_exp_sil         : std_logic;
    signal w0r1_exp_sil             : std_logic;
    signal slv_addr_exp_sil         : std_logic_vector(7 downto 0);
    signal reg_addr_exp_sil         : std_logic_vector(7 downto 0);
    signal data_exp_sil             : std_logic_vector(7 downto 0);    
    
    signal bus_busy_exp_7391        : std_logic;
    signal cmd_flag_exp_7391        : std_logic;
    signal cmd_trig_exp_7391        : std_logic;
    signal w0r1_exp_7391            : std_logic;
    signal slv_addr_exp_7391        : std_logic_vector(7 downto 0);
    signal reg_addr_exp_7391        : std_logic_vector(7 downto 0);
    signal data_exp_7391            : std_logic_vector(7 downto 0);
    
    signal bus_busy_exp_7281        : std_logic;
    signal cmd_flag_exp_7281        : std_logic;
    signal cmd_trig_exp_7281        : std_logic;
    signal w0r1_exp_7281            : std_logic;
    signal slv_addr_exp_7281        : std_logic_vector(7 downto 0);
    signal reg_addr_exp_7281        : std_logic_vector(7 downto 0);
    signal data_exp_7281            : std_logic_vector(7 downto 0);
    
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
    
--    attribute keep                      : string;
--    attribute keep of i2c_cmd_trig      : signal is "true";
--    attribute keep of i2c_bus_busy      : signal is "true";
--    attribute keep of i2c_slv_addr      : signal is "true";
--    attribute keep of i2c_reg_addr      : signal is "true";
--    attribute keep of i2c_w0r1          : signal is "true";
--    attribute keep of i2c_wdata         : signal is "true";
--    attribute keep of i2c_rdata         : signal is "true";
    
--    attribute mark_debug                : string;
--    attribute mark_debug of i2c_cmd_trig    : signal is "true";
--    attribute mark_debug of i2c_bus_busy    : signal is "true";
--    attribute mark_debug of i2c_slv_addr    : signal is "true";
--    attribute mark_debug of i2c_reg_addr    : signal is "true";
--    attribute mark_debug of i2c_w0r1        : signal is "true";
--    attribute mark_debug of i2c_wdata       : signal is "true";
    
--    attribute mark_debug of bus_busy_exp_7391    : signal is "true";    
--    attribute mark_debug of cmd_trig_exp_7391    : signal is "true";
--    attribute mark_debug of w0r1_exp_7391    : signal is "true";
--    attribute mark_debug of slv_addr_exp_7391        : signal is "true";
--    attribute mark_debug of reg_addr_exp_7391       : signal is "true";
--    attribute mark_debug of data_exp_7391       : signal is "true";
    
--    attribute mark_debug of iMAN_INIT_REQ    : signal is "true";
--    attribute mark_debug of cmd_flag_exp_init    : signal is "true";
--    attribute mark_debug of cmd_flag_exp_init2    : signal is "true";
--    attribute mark_debug of cmd_flag_exp_sil    : signal is "true";
--    attribute mark_debug of cmd_flag_exp_7391    : signal is "true";
--    attribute mark_debug of cmd_flag_exp_7281        : signal is "true";
    
begin
    -------------------------------------------------
    -- Command Trigger
    -------------------------------------------------
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            init_req_d1 <= iMAN_INIT_REQ;
            init_req_d2 <= init_req_d1;
            init_start  <= iSYS_RESET or (init_req_d1 and (not init_req_d2));
        end if;
    end process;

    -------------------------------------------------
    -- Initialization
    -------------------------------------------------
    i2c_exp_init_inst: i2c_exp_init
    generic map(
        gSLV_ADDR_9548  => x"E8",
        gSLV_ADDR_1983  => x"CA",
        gSLV_ADDR_03328  => x"A8",      -- 2020.10.14 CHENWEI ADD CHIP LMK03328
        gSLV_ADDR_5338  => x"E0",
        gSLV_ADDR_0318  => x"2E",
        gSLV_ADDR_0324  => x"4E"
    )  
    port map(
        iCLK50M     => iCLK50M,
        iTIMER_1MS  => iTIMER_1MS,
        iSYS_RESET  => iSYS_RESET,
        iINIT_REQ   => init_start,
        
        oCMD_FLAG   => cmd_flag_exp_init,       -- high to indicate command is still executing
        oCMD_TRIG   => cmd_trig_exp_init,
        oSLV_ADDR   => slv_addr_exp_init,
        oREG_ADDR   => reg_addr_exp_init,
        oW0R1       => w0r1_exp_init,
        oWDATA      => data_exp_init,
        iBUS_BUSY   => bus_busy_exp_init        -- bus busy flag
    );
    bus_busy_exp_init   <= i2c_bus_busy;
    
    i2c_exp_init2_inst: i2c_exp_init2
    generic map(
        gSLV_ADDR_9548      => x"E8",
        gSLV_ADDR_TLV320A   => x"30",
        gSLV_ADDR_SIL9136   => gSLV_ADDR_SIL9136,
        gSLV_ADDR_AD1937    => x"08",
        gSLV_ADDR_CS5368    => x"98",     --Analog Audio A/D 
        gSLV_ADDR_CS4385    => x"30"      --Analog Audio D/A
    )
    port map(
        iCLK50M     => iCLK50M,
        iTIMER_1MS  => iTIMER_1MS,
        iSYS_RESET  => iSYS_RESET,
        iINIT_REQ   => init_start,
        
        oCMD_FLAG   => cmd_flag_exp_init2,      -- high to indicate command is still executing
        oCMD_TRIG   => cmd_trig_exp_init2,
        oSLV_ADDR   => slv_addr_exp_init2,
        oREG_ADDR   => reg_addr_exp_init2,
        oW0R1       => w0r1_exp_init2,
        oWDATA      => data_exp_init2,
        iBUS_BUSY   => bus_busy_exp_init2       -- bus busy flag
    );
    bus_busy_exp_init2  <= bus_busy_exp_init or cmd_flag_exp_init;

    -------------------------------------------------
    -- HDMI Tx SIL9136 Configuration
    -------------------------------------------------
    sil9136_ctrl_gen: if (gSIL9136_INCLUDE='1') generate
        -- the slave address is defined in i2c_sil9136_ctrl_pkg
        i2c_sil9136_ctrl_inst: i2c_sil9136_ctrl
        port map(
            iSYS_RESET  => iSYS_RESET,
            iCLK50M     => iCLK50M,
            iTIMER_1MS  => iTIMER_1MS,
            iVID_STD    => iHDMI_TX_STD,
            
            oCMD_FLAG   => cmd_flag_exp_sil,      -- high to indicate command is still executing
            oCMD_TRIG   => cmd_trig_exp_sil,
            oSLV_ADDR   => slv_addr_exp_sil,
            oREG_ADDR   => reg_addr_exp_sil,
            oW0R1       => w0r1_exp_sil,
            oWDATA      => data_exp_sil,
            iBUS_BUSY   => bus_busy_exp_sil     -- bus busy flag
        );
        bus_busy_exp_sil    <= bus_busy_exp_init2 or cmd_flag_exp_init2;
    end generate sil9136_ctrl_gen;  
    
    process(iCLK50M)
    begin
        if(iCLK50M'event and iCLK50M='1') then
            if(iSYS_RESET='1') then
                init_dly_cnt    <= (others=>'0');
                init_start_dly  <= '0';
            elsif(iTIMER_1MS='1') then
                if(init_dly_cnt /= x"1388") then --5s
                    init_dly_cnt    <= init_dly_cnt + '1';
                end if;
                if(init_dly_cnt = x"1387") then
                    init_start_dly  <= '1';
                end if;
            else
                init_start_dly  <= '0';
            end if;
        end if;
    end process;
    
    --Analog video out
    adv_7391_ctrl_gen: if (gADV7391_INCLUDE='1') generate
    i2c_adv7391_ctrl_inst : entity work.i2c_adv7391_ctrl
    Port map(
        iCLK50M         => iCLK50M,
        iTIMER_1MS      => iTIMER_1MS,
        iSYS_RESET      => iSYS_RESET,
        iINIT_REQ       => init_start_dly or init_start,
        
        iCMPST_TX_TYPE  => iCMPST_TX_TYPE,     --00:CVBS_YC; 01:YUV;
        iCMPST_TX_STD   => iCMPST_TX_STD,                        
        
        oCMD_FLAG       => cmd_flag_exp_7391,      -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_exp_7391,
        oSLV_ADDR       => slv_addr_exp_7391,
        oREG_ADDR       => reg_addr_exp_7391,
        oW0R1           => w0r1_exp_7391,
        oWDATA          => data_exp_7391,
        iBUS_BUSY       => bus_busy_exp_7391     -- bus busy flag
    );
    bus_busy_exp_7391   <= bus_busy_exp_sil or cmd_flag_exp_sil when gSIL9136_INCLUDE='1' else bus_busy_exp_init2 or cmd_flag_exp_init2;
    end generate adv_7391_ctrl_gen;
    
    adv7281_ctrl_gen:if gADV7281_INCLUDE='1' generate
    --Analog video in   
    i2c_adv7281_ctrl_inst : entity work.i2c_adv7281_ctrl
    Port map (
        iCLK50M         => iCLK50M,
        iTIMER_1MS      => iTIMER_1MS,
        iSYS_RESET      => iSYS_RESET,        
        iINIT_REQ       => init_start_dly or init_start,
        
        iCMPST_RX_TYPE  => iCMPST_RX_TYPE,     --00:CVBS_YC; 01:YUV;
        iCMPST_RX_STD   => iCMPST_RX_STD,                        
        
        oCMD_FLAG       => cmd_flag_exp_7281,      -- high to indicate command is still executing
        oCMD_TRIG       => cmd_trig_exp_7281,
        oSLV_ADDR       => slv_addr_exp_7281,
        oREG_ADDR       => reg_addr_exp_7281,
        oW0R1           => w0r1_exp_7281,
        oWDATA          => data_exp_7281,
        iBUS_BUSY       => bus_busy_exp_7281     -- bus busy flag
    );
    bus_busy_exp_7281   <= bus_busy_exp_7391 or cmd_flag_exp_7391 when gADV7391_INCLUDE='1'else
                           bus_busy_exp_sil or cmd_flag_exp_sil   when gADV7391_INCLUDE='0' and gSIL9136_INCLUDE='1' else
                           bus_busy_exp_init2 or cmd_flag_exp_init2;
                             
    end generate adv7281_ctrl_gen;
          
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
                   
            elsif (cmd_flag_exp_init='1') then      
                i2c_cmd_trig    <= cmd_trig_exp_init;
                i2c_slv_addr    <= slv_addr_exp_init;
                i2c_reg_addr    <= reg_addr_exp_init;
                i2c_w0r1        <= w0r1_exp_init;
                i2c_wdata       <= data_exp_init;    

            elsif (cmd_flag_exp_init2='1') then      
                i2c_cmd_trig    <= cmd_trig_exp_init2;
                i2c_slv_addr    <= slv_addr_exp_init2;
                i2c_reg_addr    <= reg_addr_exp_init2;
                i2c_w0r1        <= w0r1_exp_init2;
                i2c_wdata       <= data_exp_init2; 

            elsif (cmd_flag_exp_sil='1' and gSIL9136_INCLUDE='1') then      
                i2c_cmd_trig    <= cmd_trig_exp_sil;
                i2c_slv_addr    <= slv_addr_exp_sil;
                i2c_reg_addr    <= reg_addr_exp_sil;
                i2c_w0r1        <= w0r1_exp_sil;
                i2c_wdata       <= data_exp_sil;
                
            elsif (cmd_flag_exp_7391='1' and gADV7391_INCLUDE='1') then      
                i2c_cmd_trig    <= cmd_trig_exp_7391;
                i2c_slv_addr    <= slv_addr_exp_7391;
                i2c_reg_addr    <= reg_addr_exp_7391;
                i2c_w0r1        <= w0r1_exp_7391;
                i2c_wdata       <= data_exp_7391;
                
            elsif (cmd_flag_exp_7281='1' and gADV7281_INCLUDE='1') then      
                i2c_cmd_trig    <= cmd_trig_exp_7281;
                i2c_slv_addr    <= slv_addr_exp_7281;
                i2c_reg_addr    <= reg_addr_exp_7281;
                i2c_w0r1        <= w0r1_exp_7281;
                i2c_wdata       <= data_exp_7281;
                                                            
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
    oBUS_BUSY   <= i2c_bus_busy;
    oINIT_DONE  <= not (cmd_flag_exp_init or cmd_flag_exp_init2);
     
end RTL;