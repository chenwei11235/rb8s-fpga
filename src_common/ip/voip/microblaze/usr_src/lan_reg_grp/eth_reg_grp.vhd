------------------------------------------------------------------------------------
-- Description:
--  register group definition between FPGA and microblaze
--  0x0000-0x00ff:  base control and status register
--  0x0100-0x01ff:  eth0 register group
--  0x0200-0x02ff:  eth1 register group
-- ---- -------------- ---------- ---------------------------------------------------
-- Rev  Author          Date            Changes
-- 1.0  ligx            2018/06/22      Initial draft
-- 1.1  ligx            2018/06/29      Add iLAN_PARA_IN and oLAN_PARA_OUT port 
-- 1.2	ligx			2018/07/02		Add eth1_config_reg_inst
-- 1.3	ligx			2018/07/27		Add oMB_REG_RD_ACK
-------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.lan_proc_pkg.all;
use work.array_data_pkg.all;

entity eth_reg_grp is
    generic(
        gSFP_ENABLE     :   std_logic_vector(1 downto 0) := "11"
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
        iMB_STATUS_REG      : in    std_logic_vector(31 downto 0);  
        oMB_VERSION         : out   std_logic_vector(31 downto 0);       
        oMB_REG_RD_ACK      : out   std_logic;
        
        iFIFO_RD_LENGTH     : in    tD11_x2;  --indicate length received package(32bit) 
        iFIFO_RD_ERR_STAT   : in    tD4_x2;
        oFIFO_RD_RST        : out   tD1_x2;
        oFIFO_RD_ACK        : out   tD1_x2;
        oFIFO_RD_EN         : out   tD1_x2;
        iFIFO_RD_DATA       : in    tD32_x2;
        
        oFIFO_WR_LENGTH     : out   tD11_x2;
        iFIFO_WR_ERR_STAT   : in    tD4_x2;
        oFIFO_WR_RST        : out   tD1_x2;
        oFIFO_WR_REQ        : out   tD1_x2; 
        oFIFO_WR_EN         : out   tD1_x2;
        oFIFO_WR_DATA       : out   tD32_x2;
        
        iLAN_PARA_IN        : in    tLAN_PARA_IN_x2;
        oLAN_PARA_OUT       : out   tLAN_PARA_OUT_x2         
    );
end eth_reg_grp;

architecture RTL of eth_reg_grp is
   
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
    signal m_reg_rdata_base : std_logic_vector(31 downto 0);
    signal m_reg_rdata_cfg0 : std_logic_vector(31 downto 0);  
    signal m_reg_rdata_cfg1 : std_logic_vector(31 downto 0);  
    
    signal debug_reg        : std_logic_vector(31 downto 0);
    attribute mark_debug        : string;
    
--    attribute mark_debug of m_reg_waddr          : signal is "true";
--    attribute mark_debug of m_reg_wen         : signal is "true";
--    attribute mark_debug of m_reg_wen_be          : signal is "true";
--    attribute mark_debug of m_reg_wdata         : signal is "true";
--    attribute mark_debug of m_reg_raddr          : signal is "true";
--    attribute mark_debug of m_reg_ren         : signal is "true";
--    attribute mark_debug of m_reg_rdata          : signal is "true";
    
--    attribute mark_debug of iMB_STATUS_REG         : signal is "true";
    
--    attribute mark_debug of oFIFO_WR_REQ         : signal is "true";
--    attribute mark_debug of oFIFO_WR_LENGTH          : signal is "true";
--    attribute mark_debug of oFIFO_WR_EN         : signal is "true";
--    attribute mark_debug of oFIFO_WR_DATA          : signal is "true";
    
--    attribute mark_debug of iFIFO_RD_LENGTH         : signal is "true";
--    attribute mark_debug of oFIFO_RD_RST          : signal is "true";
--    attribute mark_debug of oFIFO_RD_EN         : signal is "true";
--    attribute mark_debug of iFIFO_RD_DATA          : signal is "true";
              
begin
    axi_lite_to_reg_inst : entity work.axi_lite_to_reg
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
    
    m_reg_rdata <= m_reg_rdata_base or m_reg_rdata_cfg0 or m_reg_rdata_cfg1;
    
    --  -------------------------------------------------
    --  -- Components
    --  -------------------------------------------------
    eth_base_reg_inst : entity work.eth_base_reg
    generic map(
        gBASE_ADDR      => X"0000"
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
        oREG_RDATA      => m_reg_rdata_base,
        oMB_REG_RD_ACK  => oMB_REG_RD_ACK,
        oMB_VERSION     => oMB_VERSION,
        iINTR_SRC       => iMB_STATUS_REG        
    );   
    
    SFP1_GEN: if gSFP_ENABLE(0) = '1' generate
    eth0_config_reg_inst: entity work.eth_config_reg
    generic map(
        gBASE_ADDR      => X"1000"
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
        oREG_RDATA      => m_reg_rdata_cfg0,
        
        iFIFO_RD_LENGTH     => iFIFO_RD_LENGTH(0),  --indicate length received package(32bit) 
        iFIFO_RD_ERR_STAT   => iFIFO_RD_ERR_STAT(0),
        oFIFO_RD_RST        => oFIFO_RD_RST(0),
        oFIFO_RD_ACK        => oFIFO_RD_ACK(0),
        oFIFO_RD_EN         => oFIFO_RD_EN(0),
        iFIFO_RD_DATA       => iFIFO_RD_DATA(0),
        
        oFIFO_WR_LENGTH     => oFIFO_WR_LENGTH(0),
        iFIFO_WR_ERR_STAT   => iFIFO_WR_ERR_STAT(0),
        oFIFO_WR_REQ        => oFIFO_WR_REQ(0),                     
        oFIFO_WR_RST        => oFIFO_WR_RST(0),                
        oFIFO_WR_EN         => oFIFO_WR_EN(0),
        oFIFO_WR_DATA       => oFIFO_WR_DATA(0),
        
        iLAN_PARA_IN        => iLAN_PARA_IN(0),   
        oLAN_PARA_OUT       => oLAN_PARA_OUT(0)   
    );      
    
    end generate SFP1_GEN;    
    
    SFP2_GEN: if gSFP_ENABLE(1) = '1' generate
    eth1_config_reg_inst: entity work.eth_config_reg
    generic map(
        gBASE_ADDR      => X"2000"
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
        oREG_RDATA      => m_reg_rdata_cfg1,
        
        iFIFO_RD_LENGTH     => iFIFO_RD_LENGTH(1),  --indicate length received package(32bit) 
        iFIFO_RD_ERR_STAT   => iFIFO_RD_ERR_STAT(1),
        oFIFO_RD_RST        => oFIFO_RD_RST(1),
        oFIFO_RD_ACK        => oFIFO_RD_ACK(1),
        oFIFO_RD_EN         => oFIFO_RD_EN(1),
        iFIFO_RD_DATA       => iFIFO_RD_DATA(1),
        
        oFIFO_WR_LENGTH     => oFIFO_WR_LENGTH(1),
        iFIFO_WR_ERR_STAT   => iFIFO_WR_ERR_STAT(1),
        oFIFO_WR_REQ        => oFIFO_WR_REQ(1),                     
        oFIFO_WR_RST        => oFIFO_WR_RST(1),                
        oFIFO_WR_EN         => oFIFO_WR_EN(1),
        oFIFO_WR_DATA       => oFIFO_WR_DATA(1),
        
        iLAN_PARA_IN        => iLAN_PARA_IN(1),   
        oLAN_PARA_OUT       => oLAN_PARA_OUT(1) 
    );  
    end generate SFP2_GEN;
        
end RTL;