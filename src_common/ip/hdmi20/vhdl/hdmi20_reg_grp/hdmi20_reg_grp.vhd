------------------------------------------------------------------------------------
-- Description:
-- iHDMI_RX_CTRL£º
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- 1.0  ligx            2017/09/15      Initial draft
-- 1.1  ligx            2018/02/06      add iic control signal
-- 1.2  ligx			2018/06/05		Add watchdog control reg
-- 1.3  ligx            2018/07/12      Add iLM0397_MODE port
-------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;

entity hdmi20_reg_grp is
    generic (
        gREG_WIDTH          : integer   := 64
        );
    port (
    -- Reset and Clock
        iAXI_RESETn         : in    std_logic;
        iAXI_CLK            : in    std_logic;                  --axi-lite clock
        -- AXI4 Lite Write Master Interface Signals
        iM_AWADDR           : in    std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the host
        iM_AWVALID          : in    std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        oM_AWREADY          : out   std_logic;                       -- Master write address ready
        iM_WDATA            : in    std_logic_vector(31 downto 0);  -- Master write data
        iM_WSTRB            : in    std_logic_vector(3 downto 0);   -- Master write strobe
        iM_WVALID           : in    std_logic;                       -- Master write valid
        oM_WREADY           : out   std_logic;                       -- Master write ready
        oM_BVALID           : out   std_logic;                       -- Master write response valid
        oM_BRESP            : out   std_logic_vector(1 downto 0);   -- Master write responese
        iM_BREADY           : in    std_logic;                       -- Master response ready
        -- AXI4 Lite Read Master Interface Signals
        iM_ARADDR           : in    std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the host
        iM_ARVALID          : in    std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        oM_ARREADY          : out   std_logic;                       -- Master read address ready
        oM_RDATA            : out   std_logic_vector(31 downto 0);  -- Master read data
        oM_RRESP            : out   std_logic_vector(1 downto 0);   -- Master read response
        oM_RVALID           : out   std_logic;                       -- Master read valid
        iM_RREADY           : in    std_logic;                       -- Master read ready
        
         -----------  connect with register bus ---------------  
        iIIC_CTRL           : in    std_logic_vector(31 downto 0); 
        oIIC_BUS_BUSY       : out   std_logic;
        oIIC_BUS_RDATA      : out   std_logic_vector(7 downto 0); 
        
        iHDMI_CTRL          : in    std_logic_vector(31 downto 0);
        iLM0397_MODE        : in    std_logic_vector(7 downto 0);   --1:cd  0:eq
        oMB_VERSION         : out   std_logic_vector(31 downto 0);
        oWATCHDOG_EN        : out   std_logic;
        oCLR_WATCHDOG       : out   std_logic;
        oSI5324_RST_N       : out   std_logic;
        oTX_SS_RST          : out   std_logic;
        oRX_SS_RST          : out   std_logic;
        oHDMI_RX_STATE      : out   std_logic_vector(gREG_WIDTH-1 downto 0);
        oHDMI_TX_STATE      : out   std_logic_vector(gREG_WIDTH-1 downto 0) 
    );
end hdmi20_reg_grp;

architecture RTL of hdmi20_reg_grp is
    component axi_lite_to_reg is
    port (
        -- Reset and Clock
        iAXI_RESETn         : in    std_logic;
        iAXI_CLK            : in    std_logic;
        -- AXI4 Lite Write Master Interface Signals
        iM_AWADDR           : in    std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the host
        iM_AWVALID          : in    std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        oM_AWREADY          : out   std_logic;                       -- Master write address ready
        iM_WDATA            : in    std_logic_vector(31 downto 0);  -- Master write data
        iM_WSTRB            : in    std_logic_vector(3 downto 0);   -- Master write strobe
        iM_WVALID           : in    std_logic;                       -- Master write valid
        oM_WREADY           : out   std_logic;                       -- Master write ready
        oM_BVALID           : out   std_logic;                       -- Master write response valid
        oM_BRESP            : out   std_logic_vector(1 downto 0);   -- Master write responese
        iM_BREADY           : in    std_logic;                       -- Master response ready
        -- AXI4 Lite Read Master Interface Signals
        iM_ARADDR           : in    std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the host
        iM_ARVALID          : in    std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        oM_ARREADY          : out   std_logic;                       -- Master read address ready
        oM_RDATA            : out   std_logic_vector(31 downto 0);  -- Master read data
        oM_RRESP            : out   std_logic_vector(1 downto 0);   -- Master read response
        oM_RVALID           : out   std_logic;                       -- Master read valid
        iM_RREADY           : in    std_logic;                       -- Master read ready
        -- Register Bus 
        oREG_WADDR          : out   std_logic_vector(31 downto 0);
        oREG_WEN            : out   std_logic;                       -- active high to indicate write operation      
        oREG_WEN_BE         : out   std_logic_vector(3 downto 0);   -- byte enable
        oREG_WDATA          : out   std_logic_vector(31 downto 0);
        oREG_REN            : out   std_logic;                       -- active high to indicate read operation
        oREG_RADDR          : out   std_logic_vector(31 downto 0);
        iREG_RDATA          : in    std_logic_vector(31 downto 0)
    );
    end component;    
    
    signal  axi_m_araddr    : std_logic_vector(31 downto 0);
    signal  axi_m_arready   : std_logic;
    signal  axi_m_arvalid   : std_logic;
    signal  axi_m_awready   : std_logic;
    signal  axi_m_awvalid   : std_logic;
    signal  axi_m_bready    : std_logic;
    signal  axi_m_bvalid    : std_logic;
    signal  axi_m_rready    : std_logic;
    signal  axi_m_rvalid    : std_logic;
    signal  axi_m_wready    : std_logic;
    signal  axi_m_wvalid    : std_logic;
    signal  axi_m_awaddr    : std_logic_vector(31 downto 0);
    signal  axi_m_rdata     : std_logic_vector(31 downto 0);
    signal  axi_m_wdata     : std_logic_vector(31 downto 0);
    signal  axi_m_bresp     : std_logic_vector(1 downto 0);
    signal  axi_m_rresp     : std_logic_vector(1 downto 0);
    signal  axi_m_wstrb     : std_logic_vector(3 downto 0);    
    
    ----------------master side regigster bus(connect with microblaze axi-lite bus)----------------
    signal m_reg_waddr      : std_logic_vector(31 downto 0);
    signal m_reg_wen        : std_logic;                      -- one reg clock pulse
    signal m_reg_wen_be     : std_logic_vector(3 downto 0);   -- for write data selection
    signal m_reg_wdata      : std_logic_vector(31 downto 0);
    signal m_reg_raddr      : std_logic_vector(31 downto 0);
    signal m_reg_ren        : std_logic;
    signal m_reg_rdata      : std_logic_vector(31 downto 0);  
    
    signal debug_reg        : std_logic_vector(31 downto 0);
              
begin
    axi_lite_to_reg_inst :  axi_lite_to_reg
    port map (
        -- Reset and Clock
        iAXI_RESETn         =>  iAXI_RESETn,
        iAXI_CLK            =>  iAXI_CLK,
        -- AXI4 Lite Write Master Interface Signals
        iM_AWADDR           =>  iM_AWADDR,  -- This signal is the address for a memory mapped write to the user logic from the host
        iM_AWVALID          =>  iM_AWVALID,                       -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        oM_AWREADY          =>  oM_AWREADY,                       -- Master write address ready
        iM_WDATA            =>  iM_WDATA,  -- Master write data
        iM_WSTRB            =>  iM_WSTRB,   -- Master write strobe
        iM_WVALID           =>  iM_WVALID,                       -- Master write valid
        oM_WREADY           =>  oM_WREADY,                       -- Master write ready
        oM_BVALID           =>  oM_BVALID,                       -- Master write response valid
        oM_BRESP            =>  oM_BRESP,   -- Master write responese
        iM_BREADY           =>  iM_BREADY,                       -- Master response ready
        -- AXI4 Lite Read Master Interface Signals
        iM_ARADDR           =>  iM_ARADDR,  -- This signal is the address for a memory mapped read to the user logic from the host
        iM_ARVALID          =>  iM_ARVALID,                       -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        oM_ARREADY          =>  oM_ARREADY,                       -- Master read address ready
        oM_RDATA            =>  oM_RDATA,  -- Master read data
        oM_RRESP            =>  oM_RRESP,   -- Master read response
        oM_RVALID           =>  oM_RVALID,                       -- Master read valid
        iM_RREADY           =>  iM_RREADY,                       -- Master read ready
        -- Register Bus 
        oREG_WADDR          =>  m_reg_waddr,
        oREG_WEN            =>  m_reg_wen,
        oREG_WEN_BE         =>  m_reg_wen_be,   -- byte enable
        oREG_WDATA          =>  m_reg_wdata,
        oREG_REN            =>  m_reg_ren,                       -- active high to indicate read operation
        oREG_RADDR          =>  m_reg_raddr,
        iREG_RDATA          =>  m_reg_rdata
    );
    
    --  -------------------------------------------------
    --  -- Components
    --  -------------------------------------------------
    hdmi20_config_reg_inst:entity work.hdmi20_config_reg
    generic map(
        gREG_WIDTH      => gREG_WIDTH
        )
    port map(
        iSYS_RESET      => '0',                 -- active high
        iREG_CLK        => iAXI_CLK,
        iREG_WADDR      => m_reg_waddr,
        iREG_WEN        => m_reg_wen,             -- one reg clock pulse
        iREG_WEN_BE     => m_reg_wen_be,         -- for write data selection
        iREG_WDATA      => m_reg_wdata,
        iREG_RADDR      => m_reg_raddr,
        iREG_REN        => m_reg_ren,
        oREG_RDATA      => m_reg_rdata,
        -- register in/out
        
         -----------  connect with register bus ---------------           
        iIIC_CTRL       => iIIC_CTRL, 
        oIIC_BUS_BUSY   => oIIC_BUS_BUSY,
        oIIC_BUS_RDATA  => oIIC_BUS_RDATA,
        
        iHDMI_CTRL      => iHDMI_CTRL,
        iLM0397_MODE    => iLM0397_MODE,
        oMB_VERSION     => oMB_VERSION,
        oWATCHDOG_EN    => oWATCHDOG_EN,
        oCLR_WATCHDOG   => oCLR_WATCHDOG,
        oSI5324_RST_N   => oSI5324_RST_N,
        oTX_SS_RST      => oTX_SS_RST,
        oRX_SS_RST      => oRX_SS_RST,
        oHDMI_RX_STATE  => oHDMI_RX_STATE,
        oHDMI_TX_STATE  => oHDMI_TX_STATE
    );   
        
end RTL;