--------------------------------------------------------------------------------
-- UART debugger
--------------------------------------------------------------------------------
-- Monitor the host's commands
-- Control the registers via UART.
--  see the descriptions in uart_processor_mon and uart_processor_ctrl.
--
--  default baud rate is 115200.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_misc.all;

entity uart_ctrl_mon is
generic
(
    gCTRL_ENABLE    : std_logic:='1';
    gMON_ENABLE     : std_logic:='1';
    gMON_BUFF_DEPTH : integer:=8
    );
port 
(    
    iRST            : in    std_logic;                      -- System reset
    iCLK50M         : in    std_logic;                      -- reference clock for serial baud rate, like 50M
    iHOST_CLK       : in    std_logic;                      -- host clock for register or fabric

    -- Serial port input 
    iSER_RX         : in    std_logic;                      -- serial data input
    oSER_TX         : out   std_logic;                      -- serial data output
    
    -- UART Monitor
    iHOST_ADDR      : in    std_logic_vector(15 downto 0);
    iHOST_WEN       : in    std_logic;                      -- one iHOST_CLK high
    iHOST_WDATA     : in    std_logic_vector(31 downto 0);
    iHOST_REN       : in    std_logic;                      -- one iHOST_CLK high
    iHOST_RDATA     : in    std_logic_vector(31 downto 0);

    iGL_TS_MS       : in    std_logic_vector(15 downto 0);  -- timestamp in ms, should be counted by iHOST_CLK
    iGL_TS_S        : in    std_logic_vector(15 downto 0);  -- timestamp in s, should be counted by iHOST_CLK

    oBUFF_OVER      : out   std_logic;                      -- high to indicate the monitor's buffer overflow
    oMON_STOP       : out   std_logic;                      -- high to indicate the monitor stops send out data on UART
    
    -- UART Control
    oUART_CTRL_FLAG : out   std_logic;                      -- high to indicate the serial control command
    oUART_CTRL_ADDR : out   std_logic_vector(31 downto 0);
    oUART_CTRL_WEN  : out   std_logic;
    oUART_CTRL_WDATA: out   std_logic_vector(31 downto 0);
    
    -- oDEBUG
    oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
    );
end uart_ctrl_mon;

architecture rtl of uart_ctrl_mon is

    component serial_rx_any_rate
    generic
    (
        B_FACTOR    : integer := 15
        );
    port 
    (    
        iRST            : in    std_logic;                      -- System reset
        iCLK_REF        : in    std_logic;                      -- reference clock, like 50M
        iM_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);
        iP_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);
    
        -- Serial Port Input 
        iSER_RX         : in    std_logic;                      -- serial data input
    
        -- Parallel Output 
        iSER_CLK        : in    std_logic;                      -- serial clock, at least 1/4 iCLK_REF
        oSER_DOUT       : out   std_logic_vector(7 downto 0);   -- serial data output
        oSER_DVALID     : out   std_logic;                      -- serial data valid
        oSER_ERR        : out   std_logic;                      -- serial data valid
        oDEBUG          : out   std_logic_vector(3 downto 0)
        );
    end component;

    component serial_tx_any_rate
    generic
    (
        B_FACTOR    : integer := 15
        );
    port 
    (    
        iRST            : in    std_logic;                      -- System reset
        iCLK_REF        : in    std_logic;                      -- reference clock, like 50M
        iM_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);
        iP_FACTOR       : in    std_logic_vector(B_FACTOR downto 0);
    
        -- Parallel Input 
        iSER_CLK        : in    std_logic;                      -- serial clock
        iSER_DIN        : in    std_logic_vector(7 downto 0);   -- serial data input
        iSER_DVALID     : in    std_logic;                      -- serial data valid
    
        -- Serial Port Output
        oSER_TX         : out   std_logic;                      -- serial data output
        oSER_BUSY       : out   std_logic                       -- serial line busy
        );
    end component;

    component uart_processor_mon
    generic
    (
        gBUFF_DEPTH     : integer:=8
    );
    port 
    (    
        iRST            : in    std_logic;                      -- System reset
        iCLK            : in    std_logic;                      -- reference clock, like 50M
    
        -- Serial Parallel Input 
        iSER_RX_VAL     : in    std_logic;
        iSER_RX_DATA    : in    std_logic_vector(7 downto 0);
        
        -- Serial Parallel Output
        iSER_TX_BUSY    : in    std_logic;
        oSER_TX_VAL     : out   std_logic;
        oSER_TX_DATA    : out   std_logic_vector(7 downto 0);
        
        -- Reg Bus
        iHOST_ADDR      : in    std_logic_vector(15 downto 0);
        iHOST_WEN       : in    std_logic;
        iHOST_WDATA     : in    std_logic_vector(31 downto 0);
        iHOST_REN       : in    std_logic;
        iHOST_RDATA     : in    std_logic_vector(31 downto 0);
            
        -- Timestamps
        iGL_TS_MS       : in    std_logic_vector(15 downto 0);  -- timestamp in ms, should be counted under iCLK
        iGL_TS_S        : in    std_logic_vector(15 downto 0);  -- timestamp in s, should be counted under iCLK
        
        -- Status
        oBUFF_OVER      : out   std_logic;                      -- high to indicate buffer overflow
        oMON_STOP       : out   std_logic;                      -- high to indicate the monitor is stopped
        
        -- Debug
        oDEBUG_OUT      : out   std_logic_vector(31 downto 0)
        );
    end component;

    component uart_processor_ctrl
    port 
    (    
        iRST            : in    std_logic;                      -- System reset
        iCLK            : in    std_logic;                      -- reference clock, like 50M
    
        -- Serial Parallel Input 
        iSER_RX_VAL     : in    std_logic;
        iSER_RX_DATA    : in    std_logic_vector(7 downto 0);
        
        -- Serial Parallel Output
        iSER_TX_BUSY    : in    std_logic;
        oSER_TX_VAL     : out   std_logic;
        oSER_TX_DATA    : out   std_logic_vector(7 downto 0);
        
        -- Serial Control Flag
        oCMD_FLAG       : out   std_logic;
    
        -- Reg Bus
        oADDR           : out   std_logic_vector(31 downto 0);
        oWEN            : out   std_logic;
        oWDATA          : out   std_logic_vector(31 downto 0);
        iRDATA          : in    std_logic_vector(31 downto 0)
        );
    end component;
    
    -- baud rate = 115200
    constant cUART_M        : std_logic_vector(15 downto 0):=conv_std_logic_vector(72,16);
    constant cUART_P        : std_logic_vector(15 downto 0):=conv_std_logic_vector(1590,16);
    
    signal sys_rst          : std_logic;
    signal sys_rst_cnt      : std_logic_vector(6 downto 0);
    
    signal ser_rx_val       : std_logic;
    signal ser_rx_data      : std_logic_vector(7 downto 0);
    signal ser_tx_busy      : std_logic;
    signal ser_tx_val       : std_logic;
    signal ser_tx_data      : std_logic_vector(7 downto 0);
    signal ser_tx_val_mon   : std_logic;
    signal ser_tx_data_mon  : std_logic_vector(7 downto 0);
    signal ser_tx_val_ctrl  : std_logic;
    signal ser_tx_data_ctrl : std_logic_vector(7 downto 0);
    signal mon_stop_i       : std_logic;
    signal mon_stop         : std_logic;
   
begin
    
    -- self reset after power up
    process(iCLK50M)
    begin
        if (iCLK50M'event and iCLK50M='1') then
            if (iRST='1') then
                sys_rst_cnt <= (others=>'0');
            elsif (sys_rst='1') then
                sys_rst_cnt <= sys_rst_cnt + '1';
            end if;
        end if;
    end process;
    sys_rst <= not sys_rst_cnt(sys_rst_cnt'high);
    
    ---------------------------------------------------------------
    -- Physical Links
    ---------------------------------------------------------------
    uart_phy_rx: serial_rx_any_rate
    generic map
    (
        B_FACTOR        => 15
    )
    port map 
    (    
        iRST            => sys_rst,
        iCLK_REF        => iCLK50M,
        iM_FACTOR       => cUART_M,
        iP_FACTOR       => cUART_P,
    
        -- Serial port input 
        iSER_RX         => iSER_RX,     -- serial data input
    
        -- Output
        iSER_CLK        => iHOST_CLK,   -- serial clock, at least 1/4 iCLK_REF
        oSER_DOUT       => ser_rx_data, -- serial data output
        oSER_DVALID     => ser_rx_val,  -- serial data valid
        oSER_ERR        => open,        -- serial data valid
        oDEBUG          => open
    );

    uart_phy_tx: serial_tx_any_rate
    generic map
    (
        B_FACTOR        => 15
    )
    port map 
    (    
        iRST            => sys_rst,
        iCLK_REF        => iCLK50M,
        iM_FACTOR       => cUART_M,
        iP_FACTOR       => cUART_P,
    
        -- Serial port input
        iSER_CLK        => iHOST_CLK,   -- serial clock
        iSER_DIN        => ser_tx_data, -- serial data input
        iSER_DVALID     => ser_tx_val,  -- serial data valid
    
        -- Output
        oSER_TX         => oSER_TX,     -- serial data output
        oSER_BUSY       => ser_tx_busy  -- serial line busy
    );
    ser_tx_val  <= ser_tx_val_mon  when mon_stop='0' else ser_tx_val_ctrl;
    ser_tx_data <= ser_tx_data_mon when mon_stop='0' else ser_tx_data_ctrl;
        
    ---------------------------------------------------------------
    -- UART Monitor
    ---------------------------------------------------------------
    uart_mon_enable: if gMON_ENABLE='1' generate
    
        uart_proc_mon_inst: uart_processor_mon
        generic map
        (
            gBUFF_DEPTH     => gMON_BUFF_DEPTH
        )
        port map
        (    
            iRST            => sys_rst,
            iCLK            => iHOST_CLK,
        
            -- Serial Parallel Input 
            iSER_RX_VAL     => ser_rx_val,
            iSER_RX_DATA    => ser_rx_data,
            
            -- Serial Parallel Output
            iSER_TX_BUSY    => ser_tx_busy,
            oSER_TX_VAL     => ser_tx_val_mon,
            oSER_TX_DATA    => ser_tx_data_mon,
            
            -- Reg Bus
            iHOST_ADDR      => iHOST_ADDR,
            iHOST_WEN       => iHOST_WEN,
            iHOST_WDATA     => iHOST_WDATA,
            iHOST_REN       => iHOST_REN,
            iHOST_RDATA     => iHOST_RDATA,
            
            -- Timestamps
            iGL_TS_MS       => iGL_TS_MS,       -- timestamp in ms
            iGL_TS_S        => iGL_TS_S,        -- timestamp in s
            
            -- Status
            oBUFF_OVER      => oBUFF_OVER,      -- high to indicate buffer overflow
            oMON_STOP       => mon_stop_i,      -- high to indicate the monitor is stopped
            
            -- Debug
            oDEBUG_OUT      => oDEBUG_OUT
        );
        
    end generate uart_mon_enable;
    
    mon_stop    <= '1' when gMON_ENABLE='0' else mon_stop_i;
    oMON_STOP   <= mon_stop;
    
    ---------------------------------------------------------------
    -- UART Controller
    ---------------------------------------------------------------
    uart_ctrl_enable: if gCTRL_ENABLE='1' generate
    
        uart_proc_ctrl_inst: uart_processor_ctrl
        port map
        (    
            iRST            => sys_rst,
            iCLK            => iHOST_CLK,
        
            -- Serial Parallel Input 
            iSER_RX_VAL     => ser_rx_val,
            iSER_RX_DATA    => ser_rx_data,
            
            -- Serial Parallel Output
            iSER_TX_BUSY    => ser_tx_busy,
            oSER_TX_VAL     => ser_tx_val_ctrl,
            oSER_TX_DATA    => ser_tx_data_ctrl,
            
            -- Serial Control Flag
            oCMD_FLAG       => oUART_CTRL_FLAG,
        
            -- Reg Bus
            oADDR           => oUART_CTRL_ADDR,
            oWEN            => oUART_CTRL_WEN,
            oWDATA          => oUART_CTRL_WDATA,
            iRDATA          => iHOST_RDATA
        );
        
    end generate uart_ctrl_enable;
    
end rtl;
