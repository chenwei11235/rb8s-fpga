-----------------------------------------------------------------------------------------
-- Description
--  
-----------------------------------------------------------------------------------------
-- Rev  Author  Date        Changes
-----------------------------------------------------------------------------------------
-- 1.1  ZK      2017/09/15  Initial Draft
-- 1.2  ZK      2017/11/20  Add port oREG_REN_32b for read enable pulse
--                          Add pcie_dma_debug module
-- 1.3  ZK      2017/12/09  Modify IP core pcie_gen3_8x_uscl for reporting PCIe link status
-- 1.4  ZK      2017/12/12  Change gPCIe_GEN to gLINK_SPEED
-- 1.5  ZK      2017/12/15  Add port iPCIE_IRQ_REQ
-- 1.6  ZK      2017/12/19  Update pcie_gen3_8x_uscl to support tandem bootup mode
-- 1.7  ZK      2018/03/01  Add STARTUP ports for accessing SPI flash via FPGA logic
-- 1.8  ZK      2018/03/15  Disable Tandem bootup function because it fails due to external control of STARTUP primitive 
-- 1.9  ZK      2018/04/27  Comment "Startup Primitive Ports"
-- 1.10 ZK      2018/12/13  Remove the module pcie_dma_debug
-- 1.11 ZK      2018/12/15  Support two user interrupt (iPCIE_IRQ_REQ)
-- 1.12 ZK      2019/01/19  Assign H2C and C2H debug signals
-----------------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library UNISIM;
use UNISIM.VComponents.all;

library work;
use work.ddr_intf_pkg.all;

entity pcie_dma_top is
generic(
    -- PCIe Configuration
    gDEVICE             : string:="US7";       -- device type, "US7" for ultrascale 7, "A7" for airtex 7
    gLINK_SPEED         : integer:=2;           -- PCIe Link Speed, 2 for 5 GT/s, 3 for 8 GT/s
    gLANE_NUM           : integer:=4;           -- Lane Number, 4 or 8
    gAXI_DW_IN_BYTE     : integer:=8;           -- AXI Data width. 8 for Gen 2 4x, 32 for Gen 3 8x
    -- Function Enable
    gDBG_FIFO_EN        : std_logic:='1'        -- Enable DMA debug fifo
    );
port (
    ------------------------------------------------------------
    -- System Level Controls
    ------------------------------------------------------------
    iSYS_RST            : in    std_logic;                      -- system asychronized reset, still reset PCIe core 16ms after it is de-asserted
    iSYS_CLK            : in    std_logic;
    iTIMER_1MS          : in    std_logic;                      -- 1ms pluse, running under iSYS_CLK

--    ------------------------------------------------------------
--    -- Startup Primitive Ports
--    ------------------------------------------------------------
--    iSTARTUP_USRCCLKO   : in    std_logic;                      -- User CCLK input, flash CLK port
--    iSTARTUP_FCSBO      : in    std_logic;                      -- FPGA logic signal to external FCS_B configuration pin, flash CS_B port
--    iSTARTUP_DTS        : in    std_logic_vector(3 downto 0);   -- Three-state control of external D[03:00] output pins   
--    iSTARTUP_DO         : in    std_logic_vector(3 downto 0);   -- External D[03:00] configuration pin inputs that can be routed from STARTUPE3 to FPGA logic
--    oSTARTUP_DI         : out   std_logic_vector(3 downto 0);   -- FPGA logic signals that can be routed to STARTUPE3 to connect to the external D[03:00] configuration pins
                    
    ------------------------------------------------------------
    -- PCIe Physical Links
    ------------------------------------------------------------
    iPCIe_RSTn          : in    std_logic;
    iPCIe_REFCLK_p      : in    std_logic;
    iPCIe_REFCLK_n      : in    std_logic;
    oPCIe_TX_p          : out   std_logic_vector(gLANE_NUM-1 downto 0);
    oPCIe_TX_n          : out   std_logic_vector(gLANE_NUM-1 downto 0);
    iPCIe_RX_p          : in    std_logic_vector(gLANE_NUM-1 downto 0);
    iPCIe_RX_n          : in    std_logic_vector(gLANE_NUM-1 downto 0);
    
    ------------------------------------------------------------
    -- PCIe Core Signals
    ------------------------------------------------------------
    oAXI_ACLK           : out   std_logic;                      -- AXI Clock, all the registger buses running under this clock
    oAXI_ARESETn        : out   std_logic;
    oPCIe_LINK_UP       : out   std_logic;                      -- active high to indicate the PCIe is ready
    oPCIe_NEGO_WIDTH    : out   std_logic_vector(3 downto 0);   -- negotiated PCIe width: 0100b = x4; 1000b = x8
    oPCIe_CURR_SPEED    : out   std_logic_vector(2 downto 0);   -- final PCIe link speed: 001b=2.5GT/s; 010b=5GT/s; 100b=8GT/s
    iPCIE_IRQ_REQ       : in    std_logic_vector(1 downto 0);   -- PCIe user interrupt
              
    ------------------------------------------------------------
    -- Register Interface
    ------------------------------------------------------------
    oREG_WADDR          : out   std_logic_vector(31 downto 0);
    oREG_WEN            : out   std_logic;                       -- active high to indicate write operation      
    oREG_WEN_BE         : out   std_logic_vector(3 downto 0);   -- byte enable
    oREG_WDATA          : out   std_logic_vector(31 downto 0);
    oREG_REN            : out   std_logic;                       -- active high to indicate read operation (asserted once for each byte)
    oREG_REN_32b        : out   std_logic;                       -- active high to indiate a 32b read operation (mask the latter three oREG_REN)
    oREG_RADDR          : out   std_logic_vector(31 downto 0);
    iREG_RDATA          : in    std_logic_vector(31 downto 0);  -- RDATA should be ready within 4 clocks after RADDR are proper
    
    ------------------------------------------------------------
    -- DMA between DDR Interface
    ------------------------------------------------------------
    -- Reset
    iH2C_BRDG_RST       : in    std_logic;
    iC2H_BRDG_RST       : in    std_logic;
    -- APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   std_logic;
    iAPP_WR_ACK         : in    std_logic;
    oAPP_WR_ADDR        : out   std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    oAPP_WR_DATA        : out   std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    iAPP_RD_DVALID      : in    std_logic;
    iAPP_RD_DATA        : in    std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);  

    ------------------------------------------------------------
    -- Others
    ------------------------------------------------------------
    -- H2C
    iH2C_FIFO_RST       : in    std_logic;
    oH2C_FIFO_DCNT      : out   std_logic_vector(15 downto 0);
    oH2C_FIFO_STATUS    : out   std_logic_vector(1 downto 0);
    iH2C_FIFO_REN       : in    std_logic;
    oH2C_FIFO_RDATA     : out   std_logic_vector(31 downto 0);
    oH2C_DEBUG_OUT      : out   std_logic_vector(31 downto 0);
    -- C2H
    iC2H_FIFO_RST       : in    std_logic;
    oC2H_FIFO_DCNT      : out   std_logic_vector(15 downto 0);
    oC2H_FIFO_STATUS    : out   std_logic_vector(1 downto 0);
    iC2H_FIFO_REN       : in    std_logic;
    oC2H_FIFO_RDATA     : out   std_logic_vector(31 downto 0);
    oC2H_DEBUG_OUT      : out   std_logic_vector(31 downto 0)
);
end pcie_dma_top;

architecture RTL of pcie_dma_top is
    
    signal pcie_sys_clk         : std_logic;
    signal pcie_sys_clk_odiv2   : std_logic;
    signal pcie_rst_cnt         : std_logic_vector(4 downto 0);
    signal pcie_sys_rst_n       : std_logic;
    signal axi_aclk             : std_logic;
    signal axi_aresetn          : std_logic;
    signal pcie_link_up         : std_logic;

    ----------------------------------------------------------------------------------
    -- PCIe Cores
    ----------------------------------------------------------------------------------
    component pcie_gen3_8x_uscl
    port(
        -- Top-Level Interface Signals
        sys_rst_n                       : in    std_logic;  -- Reset from the PCIe edge connector reset signal   
        sys_clk                         : in    std_logic;  -- PCIe reference clock. For UltraScale: DRP clock and internal system clock (Half the frequency of sys_clk_gt). Should be driven by the ODIV2 port of reference clock IBUFDS_GTE3
        sys_clk_gt                      : in    std_logic;  -- UltraScale only: PCIe reference clock. Should be driven from the O port of reference clock IBUFDS_GTE3. See
        axi_aclk                        : out   std_logic;  -- PCIe derived clock output for M_AXI and S_AXI interfaces
        axi_aresetn                     : out   std_logic;  -- AXI reset signal synchronous with the clock provided on the axi_aclk output. This reset should drive all corresponding AXI Interconnect aresetn signals.
        user_lnk_up                     : out   std_logic;  -- Output Active-High Identifies that the PCI Express core is linked up with a host device
        -- PCIe Interface Signals
        pci_exp_txp                     : out   std_logic_vector(7 downto 0);
        pci_exp_txn                     : out   std_logic_vector(7 downto 0);
        pci_exp_rxp                     : in    std_logic_vector(7 downto 0);
        pci_exp_rxn                     : in    std_logic_vector(7 downto 0);
        -- Interrupt Interface
        usr_irq_req                     : in    std_logic_vector(1 downto 0);
        usr_irq_ack                     : out   std_logic_vector(1 downto 0);
        -- AXI4 Memory Mapped Interface (DMA, Bar 1)
                -- Read Address Interface Signals
        m_axi_araddr                    : out   std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the DMA
        m_axi_arid                      : out   std_logic_vector(3 downto 0);   -- Standard AXI4 description. Read address ID. This signal is the identification tag for the read address group of signals
        m_axi_arlen                     : out   std_logic_vector(7 downto 0);   -- Master read burst length. This signal indicates the exact number of transfers in a burst
        m_axi_arsize                    : out   std_logic_vector(2 downto 0);   -- Master read burst size. This signal indicates the size of each transfer in the burst
        m_axi_arprot                    : out   std_logic_vector(2 downto 0);   -- Master protection type. Always 000b. 
        m_axi_arvalid                   : out   std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axi_araddr.
        m_axi_arready                   : in    std_logic;                       -- Read address ready. This signal indicates that the slave is ready to accept an address and associated control signals
        m_axi_arlock                    : out   std_logic;                       -- Lock type, AXI3 only. Always 0b.
        m_axi_arcache                   : out   std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
        m_axi_arburst                   : out   std_logic_vector(1 downto 0);   -- Master read burst type. The burst type and the size information determine how the address for each transfer within the burst is calculated
                -- Read Interface Signals
        m_axi_rdata                     : in    std_logic_vector(255 downto 0);  -- Master read data
        m_axi_rid                       : in    std_logic_vector(3 downto 0);   -- Master read ID.
        m_axi_rresp                     : in    std_logic_vector(1 downto 0);   -- Master read response.This signal indicates the status of the read transfer
        m_axi_rlast                     : in    std_logic;                       -- Master read last. This signal indicates the last transfer in a read burst
        m_axi_rvalid                    : in    std_logic;                       -- Master read valid. This signal indicates that the channel is signaling the required read data
        m_axi_rready                    : out   std_logic;                       -- Master read ready. This signal indicates that the master can accept the read data and response information        
                -- Write Address Interface Signals
        m_axi_awaddr                    : out   std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the DMA
        m_axi_awid                      : out   std_logic_vector(3 downto 0);   -- Master write address ID
        m_axi_awlen                     : out   std_logic_vector(7 downto 0);   -- Master write address length
        m_axi_awsize                    : out   std_logic_vector(2 downto 0);   -- Master write address size.
        m_axi_awburst                   : out   std_logic_vector(1 downto 0);   -- Master write address burst type.
        m_axi_awprot                    : out   std_logic_vector(2 downto 0);   -- Protection type. Always 000b.
        m_axi_awvalid                   : out   std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axi_araddr
        m_axi_awready                   : in    std_logic;                       -- Master write address ready.
        m_axi_awlock                    : out   std_logic;                       -- Lock type, AXI3 only. Always 0b.
        m_axi_awcache                   : out   std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
                -- Write Interface Signals
        m_axi_wdata                     : out   std_logic_vector(255 downto 0);  -- Master write data.
        m_axi_wlast                     : out   std_logic;                       -- Master write last
        m_axi_wstrb                     : out   std_logic_vector(31 downto 0);   -- Master write strobe.
        m_axi_wvalid                    : out   std_logic;                       -- Master write valid
        m_axi_wready                    : in    std_logic;                       -- Master write ready
                -- Write Response Interface Signals
        m_axi_bvalid                    : in    std_logic;                       -- Master write response valid
        m_axi_bresp                     : in    std_logic_vector(1 downto 0);   -- Master write response
        m_axi_bid                       : in    std_logic_vector(3 downto 0);   -- Master response ID
        m_axi_bready                    : out   std_logic;                       -- Master response ready
        -- AXI4-Lite Memory Mapped Interface (Register Control and Status, Bar 0)
                -- Write Master Interface Signals
        m_axil_awaddr                   : out   std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the host
        m_axil_awprot                   : out   std_logic_vector(2 downto 0);   -- Protection Type. Always 000b.
        m_axil_awvalid                  : out   std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        m_axil_awready                  : in    std_logic;                       -- Master write address ready
        m_axil_wdata                    : out   std_logic_vector(31 downto 0);  -- Master write data
        m_axil_wstrb                    : out   std_logic_vector(3 downto 0);   -- Master write strobe
        m_axil_wvalid                   : out   std_logic;                       -- Master write valid
        m_axil_wready                   : in    std_logic;                       -- Master write ready
        m_axil_bvalid                   : in    std_logic;                       -- Master write response valid
        m_axil_bresp                    : in    std_logic_vector(1 downto 0);   -- Master write responese (not indicated in the PG195)
        m_axil_bready                   : out   std_logic;                       -- Master response ready
                -- Read Master Interface Signals
        m_axil_araddr                   : out   std_logic_vector(31 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the host
        m_axil_arprot                   : out   std_logic_vector(2 downto 0);   -- Protection Type. Always 000b.
        m_axil_arvalid                  : out   std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        m_axil_arready                  : in    std_logic;                       -- Master read address ready
        m_axil_rdata                    : in    std_logic_vector(31 downto 0);  -- Master read data
        m_axil_rresp                    : in    std_logic_vector(1 downto 0);   -- Master read response
        m_axil_rvalid                   : in    std_logic;                       -- Master read valid
        m_axil_rready                   : out   std_logic;                       -- Master read ready
        -- PCIe Management Interface (pcie_7x_gen2_dma_cfg_sideband.sv, unused???)
        cfg_mgmt_addr                   : in    std_logic_vector(18 downto 0);
        cfg_mgmt_write                  : in    std_logic;
        cfg_mgmt_write_data             : in    std_logic_vector(31 downto 0);
        cfg_mgmt_byte_enable            : in    std_logic_vector(3 downto 0);
        cfg_mgmt_read                   : in    std_logic;
        cfg_mgmt_read_data              : out   std_logic_vector(31 downto 0);
        cfg_mgmt_read_write_done        : out   std_logic;
        cfg_mgmt_type1_cfg_reg_access   : in    std_logic;
        -- Channel 0-3 Status Ports (refer to PG195)
        c2h_sts_0                       : out   std_logic_vector(7 downto 0);
        h2c_sts_0                       : out   std_logic_vector(7 downto 0);
        c2h_sts_1                       : out   std_logic_vector(7 downto 0);
        h2c_sts_1                       : out   std_logic_vector(7 downto 0);
        c2h_sts_2                       : out   std_logic_vector(7 downto 0);
        h2c_sts_2                       : out   std_logic_vector(7 downto 0);
        c2h_sts_3                       : out   std_logic_vector(7 downto 0);
        h2c_sts_3                       : out   std_logic_vector(7 downto 0);
        -- others
        int_qpll1lock_out               : out   std_logic_vector(1 downto 0);
        int_qpll1outrefclk_out          : out   std_logic_vector(1 downto 0);
        int_qpll1outclk_out             : out   std_logic_vector(1 downto 0)
--        -- Tandem
--        mcap_design_switch              : out   std_logic;
--        startup_cfgclk                  : out   std_logic;
--        startup_cfgmclk                 : out   std_logic;
--        startup_di                      : out   std_logic_vector(3 downto 0);
--        startup_eos                     : out   std_logic;
--        startup_preq                    : out   std_logic;
--        startup_do                      : in    std_logic_vector(3 downto 0);
--        startup_dts                     : in    std_logic_vector(3 downto 0);
--        startup_fcsbo                   : in    std_logic;
--        startup_fcsbts                  : in    std_logic;
--        startup_gsr                     : in    std_logic;
--        startup_gts                     : in    std_logic;
--        startup_keyclearb               : in    std_logic;
--        startup_pack                    : in    std_logic;
--        startup_usrcclko                : in    std_logic;
--        startup_usrcclkts               : in    std_logic;
--        startup_usrdoneo                : in    std_logic;
--        startup_usrdonets               : in    std_logic;
--        cap_req                         : out   std_logic;
--        cap_gnt                         : in    std_logic;
--        cap_rel                         : in    std_logic
    );
    end component;
    
    component blk_mem_gen_0 IS
      PORT (
        s_aclk : IN STD_LOGIC;
        s_aresetn : IN STD_LOGIC;
        s_axi_awid : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        s_axi_awaddr : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
        s_axi_awlen : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        s_axi_awsize : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
        s_axi_awburst : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_awvalid : IN STD_LOGIC;
        s_axi_awready : OUT STD_LOGIC;
        s_axi_wdata : IN STD_LOGIC_VECTOR(255 DOWNTO 0);
        s_axi_wstrb : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
        s_axi_wlast : IN STD_LOGIC;
        s_axi_wvalid : IN STD_LOGIC;
        s_axi_wready : OUT STD_LOGIC;
        s_axi_bid : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
        s_axi_bresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_bvalid : OUT STD_LOGIC;
        s_axi_bready : IN STD_LOGIC;
        s_axi_arid : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        s_axi_araddr : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
        s_axi_arlen : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        s_axi_arsize : IN STD_LOGIC_VECTOR(2 DOWNTO 0);
        s_axi_arburst : IN STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_arvalid : IN STD_LOGIC;
        s_axi_arready : OUT STD_LOGIC;
        s_axi_rid : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
        s_axi_rdata : OUT STD_LOGIC_VECTOR(255 DOWNTO 0);
        s_axi_rresp : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        s_axi_rlast : OUT STD_LOGIC;
        s_axi_rvalid : OUT STD_LOGIC;
        s_axi_rready : IN STD_LOGIC
      );
    END component;
    
    signal pcie_irq_req                 : std_logic_vector(1 downto 0);
    -- AXI4 Memory Mapped Interface (DMA, Bar 1)
    -- Read Address Interface Signals
    signal m_axi_araddr                 : std_logic_vector(63 downto 0);
    signal m_axi_arid                   : std_logic_vector(3 downto 0);
    signal m_axi_arlen                  : std_logic_vector(7 downto 0);
    signal m_axi_arsize                 : std_logic_vector(2 downto 0);
    signal m_axi_arprot                 : std_logic_vector(2 downto 0);
    signal m_axi_arvalid                : std_logic;
    signal m_axi_arready                : std_logic;
    signal m_axi_arlock                 : std_logic;
    signal m_axi_arcache                : std_logic_vector(3 downto 0);
    signal m_axi_arburst                : std_logic_vector(1 downto 0);
    -- Read Interface Signals
    signal m_axi_rdata                  : std_logic_vector(255 downto 0);
    signal m_axi_rid                    : std_logic_vector(3 downto 0);
    signal m_axi_rresp                  : std_logic_vector(1 downto 0);
    signal m_axi_rlast                  : std_logic;
    signal m_axi_rvalid                 : std_logic;
    signal m_axi_rready                 : std_logic;
    -- Write Address Interface Signals
    signal m_axi_awaddr                 : std_logic_vector(63 downto 0);
    signal m_axi_awid                   : std_logic_vector(3 downto 0);
    signal m_axi_awlen                  : std_logic_vector(7 downto 0);
    signal m_axi_awsize                 : std_logic_vector(2 downto 0);
    signal m_axi_awburst                : std_logic_vector(1 downto 0);
    signal m_axi_awprot                 : std_logic_vector(2 downto 0);
    signal m_axi_awvalid                : std_logic;
    signal m_axi_awready                : std_logic;
    signal m_axi_awlock                 : std_logic;
    signal m_axi_awcache                : std_logic_vector(3 downto 0); 
    -- Write Interface Signals
    signal m_axi_wdata                  : std_logic_vector(255 downto 0);
    signal m_axi_wlast                  : std_logic;
    signal m_axi_wstrb                  : std_logic_vector(31 downto 0);
    signal m_axi_wvalid                 : std_logic;
    signal m_axi_wready                 : std_logic; 
    -- Write Response Interface Signals
    signal m_axi_bvalid                 : std_logic;
    signal m_axi_bresp                  : std_logic_vector(1 downto 0);
    signal m_axi_bid                    : std_logic_vector(3 downto 0);
    signal m_axi_bready                 : std_logic;
           
    -- AXI4-Lite Memory Mapped Interface (Register Control and Status, Bar 0)
    signal m_axil_awaddr                : std_logic_vector(31 downto 0);
    signal m_axil_awprot                : std_logic_vector(2 downto 0);
    signal m_axil_awvalid               : std_logic;
    signal m_axil_awready               : std_logic;
    signal m_axil_wdata                 : std_logic_vector(31 downto 0);
    signal m_axil_wstrb                 : std_logic_vector(3 downto 0);
    signal m_axil_wvalid                : std_logic;
    signal m_axil_wready                : std_logic;
    signal m_axil_bvalid                : std_logic;
    signal m_axil_bresp                 : std_logic_vector(1 downto 0);
    signal m_axil_bready                : std_logic;
     
    signal m_axil_araddr                : std_logic_vector(31 downto 0);
    signal m_axil_arprot                : std_logic_vector(2 downto 0);
    signal m_axil_arvalid               : std_logic; 
    signal m_axil_arready               : std_logic;
    signal m_axil_rdata                 : std_logic_vector(31 downto 0);
    signal m_axil_rresp                 : std_logic_vector(1 downto 0);
    signal m_axil_rvalid                : std_logic;
    signal m_axil_rready                : std_logic;
    
    signal cfg_mgmt_read_data           : std_logic_vector(31 downto 0);
    signal cfg_mgmt_addr                : std_logic_vector(18 downto 0);
    signal cfg_mgmt_read                : std_logic;
    signal cfg_mgmt_read_write_done     : std_logic;
    signal pcie_nego_width_latched      : std_logic_vector(3 downto 0);
    signal pcie_curr_speed_latched      : std_logic_vector(2 downto 0);
    signal h2c_sts_0                    : std_logic_vector(7 downto 0);
    signal h2c_sts_1                    : std_logic_vector(7 downto 0);
    signal h2c_sts_2                    : std_logic_vector(7 downto 0);
    signal h2c_sts_3                    : std_logic_vector(7 downto 0);
    signal h2c_sts_0_chg                : std_logic;    
    signal h2c_run_valid                : std_logic; 
    signal c2h_sts_0                    : std_logic_vector(7 downto 0);
    signal c2h_sts_1                    : std_logic_vector(7 downto 0);
    signal c2h_sts_2                    : std_logic_vector(7 downto 0);
    signal c2h_sts_3                    : std_logic_vector(7 downto 0);
    signal c2h_sts_0_chg                : std_logic;
    signal c2h_timeout                  : std_logic;
    signal c2h_run_valid                : std_logic; 
       
    ----------------------------------------------------------------------------------
    -- AXI Lite to Registers
    ----------------------------------------------------------------------------------
    signal reg_waddr                    : std_logic_vector(31 downto 0);
    signal reg_wen                      : std_logic;
    signal reg_wen_be                   : std_logic_vector(3 downto 0);
    signal reg_wdata                    : std_logic_vector(31 downto 0);
    signal reg_ren                      : std_logic;
    signal reg_ren_32b                  : std_logic;
    signal reg_raddr                    : std_logic_vector(31 downto 0);
    signal reg_rdata                    : std_logic_vector(31 downto 0);

    ----------------------------------------------------------------------------------
    -- DMA between DDR Interface 
    ----------------------------------------------------------------------------------
    signal h2c_brdg_rst                 : std_logic;
    signal h2c_brdg_debug               : std_logic_vector(31 downto 0);
    signal c2h_brdg_rst                 : std_logic;
    signal c2h_brdg_debug               : std_logic_vector(31 downto 0);
          
    ----------------------------------------------------------------------------------
    -- Debug
    ----------------------------------------------------------------------------------    
    attribute mark_debug                : string;
    
--    -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
--    -- AXI Lite Inteface
--    -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
--    attribute mark_debug of axi_aresetn         : signal is "true";
--    -- AXI4 Lite Write Master Interface Signals
--    attribute mark_debug of m_axil_awaddr       : signal is "true";
--    attribute mark_debug of m_axil_awvalid      : signal is "true";
--    attribute mark_debug of m_axil_awready      : signal is "true";
--    attribute mark_debug of m_axil_wdata        : signal is "true";
--    attribute mark_debug of m_axil_wstrb        : signal is "true";
--    attribute mark_debug of m_axil_wvalid       : signal is "true";
--    attribute mark_debug of m_axil_wready       : signal is "true";
--    attribute mark_debug of m_axil_bready       : signal is "true";
--    -- AXI4 Lite Read Master Interface Signals
--    attribute mark_debug of m_axil_araddr       : signal is "true";
--    attribute mark_debug of m_axil_arvalid      : signal is "true";
--    attribute mark_debug of m_axil_arready      : signal is "true";
--    attribute mark_debug of m_axil_rdata        : signal is "true";
--    attribute mark_debug of m_axil_rvalid       : signal is "true";
--    attribute mark_debug of m_axil_rready       : signal is "true";
    
--    attribute mark_debug of reg_waddr           : signal is "true";
--    attribute mark_debug of reg_wen             : signal is "true";
--    attribute mark_debug of reg_wen_be          : signal is "true";
--    attribute mark_debug of reg_wdata           : signal is "true";
--    attribute mark_debug of reg_ren             : signal is "true";
--    attribute mark_debug of reg_raddr           : signal is "true";
--    attribute mark_debug of reg_rdata           : signal is "true";

    -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
    -- DMA H2C
    -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
--    -- Write Address Interface Signals
--    attribute mark_debug of m_axi_awaddr        : signal is "true";
--    attribute mark_debug of m_axi_awid          : signal is "true";
--    attribute mark_debug of m_axi_awlen         : signal is "true";
--    attribute mark_debug of m_axi_awsize        : signal is "true";
--    attribute mark_debug of m_axi_awburst       : signal is "true";
--    attribute mark_debug of m_axi_awvalid       : signal is "true";
--    attribute mark_debug of m_axi_awready       : signal is "true";
--    -- Write Interface Signals
----    attribute mark_debug of m_axi_wdata         : signal is "true";
--    attribute mark_debug of m_axi_wlast         : signal is "true";
----    attribute mark_debug of m_axi_wstrb         : signal is "true";
--    attribute mark_debug of m_axi_wvalid        : signal is "true";
--    attribute mark_debug of m_axi_wready        : signal is "true";
--    -- Write Response Interface Signals
--    attribute mark_debug of m_axi_bvalid        : signal is "true";
--    attribute mark_debug of m_axi_bid           : signal is "true";
--    attribute mark_debug of m_axi_bready        : signal is "true";

--    attribute mark_debug of h2c_sts_0           : signal is "true";
--    attribute mark_debug of h2c_sts_0_chg       : signal is "true";
        
--     -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
--    -- DMA C2H
--    -->>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
--    -- Read Address Interface Signals
----    attribute mark_debug of m_axi_araddr        : signal is "true";
----    attribute mark_debug of m_axi_arid          : signal is "true";
--    attribute mark_debug of m_axi_arlen         : signal is "true";
--    attribute mark_debug of m_axi_arsize        : signal is "true";
--    attribute mark_debug of m_axi_arvalid       : signal is "true";
--    attribute mark_debug of m_axi_arready       : signal is "true";
----    attribute mark_debug of m_axi_arburst       : signal is "true";
--    -- Read Interface Signals
----    attribute mark_debug of m_axi_rdata         : signal is "true";
----    attribute mark_debug of m_axi_rid           : signal is "true";
--    attribute mark_debug of m_axi_rlast         : signal is "true";
--    attribute mark_debug of m_axi_rvalid        : signal is "true";
--    attribute mark_debug of m_axi_rready        : signal is "true";
    
--    attribute mark_debug of c2h_sts_0           : signal is "true";
--    attribute mark_debug of c2h_sts_0_chg       : signal is "true";
--    attribute mark_debug of c2h_timeout         : signal is "true";
                
begin

    ----------------------------------------------------------------------------------
    -- System Control
    ----------------------------------------------------------------------------------
    process(iSYS_RST,iSYS_CLK)
    begin
        if (iSYS_RST='1') then
            pcie_rst_cnt    <= (others=>'0');
        elsif (iSYS_CLK'event and iSYS_CLK='1') then
            if (iTIMER_1MS='1') then
                if (pcie_rst_cnt(pcie_rst_cnt'high)='0') then
                    pcie_rst_cnt    <= pcie_rst_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------------------------------
    -- PCIe Cores
    ----------------------------------------------------------------------------------       
    oAXI_ACLK       <= axi_aclk;
    oAXI_ARESETn    <= axi_aresetn;
    oPCIe_LINK_UP   <= pcie_link_up;
    oPCIe_NEGO_WIDTH<= pcie_nego_width_latched;
    oPCIe_CURR_SPEED<= pcie_curr_speed_latched;
    pcie_irq_req    <= iPCIE_IRQ_REQ;

    -------------------------------------------------------------------------
    -- Poll PCIe link status via cfg_mgmt (Link Status @ config DWORD 0x21).
    -- Converts numeric width/speed to board one-hot encoding for reg 0x038.
    -------------------------------------------------------------------------
    process(iSYS_RST, iSYS_CLK)
        type t_cfg_state is (CFG_IDLE, CFG_ASSERT, CFG_WAIT);
        variable cfg_state : t_cfg_state := CFG_IDLE;
        variable link_status : std_logic_vector(15 downto 0);
        variable width_num : std_logic_vector(5 downto 0);
        variable speed_num : std_logic_vector(3 downto 0);
    begin
        if (iSYS_RST='1') then
            cfg_state               := CFG_IDLE;
            cfg_mgmt_addr           <= (others=>'0');
            cfg_mgmt_read           <= '0';
            pcie_nego_width_latched <= (others=>'0');
            pcie_curr_speed_latched <= (others=>'0');
        elsif (iSYS_CLK'event and iSYS_CLK='1') then
            cfg_mgmt_read <= '0';

            case cfg_state is
            when CFG_IDLE =>
                if (iTIMER_1MS='1' and pcie_link_up='1') then
                    cfg_mgmt_addr <= conv_std_logic_vector(16#00021#, 19);
                    cfg_mgmt_read <= '1';
                    cfg_state     := CFG_ASSERT;
                end if;

            when CFG_ASSERT =>
                cfg_state <= CFG_WAIT;

            when CFG_WAIT =>
                if (cfg_mgmt_read_write_done='1') then
                    link_status := cfg_mgmt_read_data(31 downto 16);
                    speed_num   := link_status(3 downto 0);
                    width_num   := link_status(9 downto 4);

                    case width_num is
                        when "000001" => pcie_nego_width_latched <= "0001";
                        when "000010" => pcie_nego_width_latched <= "0010";
                        when "000100" => pcie_nego_width_latched <= "0100";
                        when "001000" => pcie_nego_width_latched <= "1000";
                        when others   => pcie_nego_width_latched <= "0000";
                    end case;

                    case speed_num is
                        when x"1" => pcie_curr_speed_latched <= "001";
                        when x"2" => pcie_curr_speed_latched <= "010";
                        when x"3" => pcie_curr_speed_latched <= "100";
                        when x"4" => pcie_curr_speed_latched <= "100";
                        when others => pcie_curr_speed_latched <= "000";
                    end case;

                    cfg_state <= CFG_IDLE;
                end if;
            end case;
        end if;
    end process;

    pcie_refclk_us7:if gDEVICE="US7" generate
        pcie_refclk_ibuf : IBUFDS_GTE3 
        port map(
            O       => pcie_sys_clk,
            ODIV2   => pcie_sys_clk_odiv2,
            I       => iPCIe_REFCLK_p,
            IB      => iPCIe_REFCLK_n,
            CEB     => '0'
        );
        pcie_sys_rst_n  <= iPCIe_RSTn;  -- for ultrascale, the sys_rst_n must be from IBUF directly
    end generate pcie_refclk_us7;
    
    pcie_refclk_a7:if gDEVICE="A7" generate    
        pcie_refclk_ibuf : IBUFDS_GTE2 
        port map(
            O       => pcie_sys_clk,
            ODIV2   => open,
            I       => iPCIe_REFCLK_p,
            IB      => iPCIe_REFCLK_n,
            CEB     => '0'
        );
        pcie_sys_rst_n  <= iPCIe_RSTn and pcie_rst_cnt(pcie_rst_cnt'high);
    end generate pcie_refclk_a7;
      
    pcie_gen3_8x: if (gLINK_SPEED=3 and gLANE_NUM=8) generate
    
        pcie_gen3_8x_uscl_inst: pcie_gen3_8x_uscl
        port map(
            -- Top-Level Interface Signals
            sys_rst_n                       => pcie_sys_rst_n,   -- Reset from the PCIe edge connector reset signal (this reset must be from IBUF for ultrascale FPGA)
            sys_clk                         => pcie_sys_clk_odiv2,    -- PCIe reference clock. For UltraScale: DRP clock and internal system clock (Half the frequency of sys_clk_gt). Should be driven by the ODIV2 port of reference clock IBUFDS_GTE3
            sys_clk_gt                      => pcie_sys_clk,  -- UltraScale only: PCIe reference clock. Should be driven from the O port of reference clock IBUFDS_GTE3. See
            axi_aclk                        => axi_aclk,        -- PCIe derived clock output for M_AXI and S_AXI interfaces
            axi_aresetn                     => axi_aresetn,     -- AXI reset signal synchronous with the clock provided on the axi_aclk output. This reset should drive all corresponding AXI Interconnect aresetn signals.
            user_lnk_up                     => pcie_link_up,    -- Output Active-High Identifies that the PCI Express core is linked up with a host device
            -- PCIe Interface Signals
            pci_exp_txp                     => oPCIe_TX_p,
            pci_exp_txn                     => oPCIe_TX_n,
            pci_exp_rxp                     => iPCIe_RX_p,
            pci_exp_rxn                     => iPCIe_RX_n,
            -- Interrupt Interface
            usr_irq_req                     => pcie_irq_req,    --: in    std_logic_vector(0 downto 0);
            usr_irq_ack                     => open,            --: out   std_logic_vector(0 downto 0);
            -- AXI4 Memory Mapped Interface (DMA, Bar 1)
                   -- Read Address Interface Signals
            m_axi_araddr                    => m_axi_araddr,    --: out   std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the DMA
            m_axi_arid                      => m_axi_arid,    --: out   std_logic_vector(3 downto 0);   -- Standard AXI4 description. Read address ID. This signal is the identification tag for the read address group of signals
            m_axi_arlen                     => m_axi_arlen,    --: out   std_logic_vector(7 downto 0);   -- Master read burst length. This signal indicates the exact number of transfers in a burst
            m_axi_arsize                    => m_axi_arsize,    --: out   std_logic_vector(2 downto 0);   -- Master read burst size. This signal indicates the size of each transfer in the burst
            m_axi_arprot                    => m_axi_arprot,    --: out   std_logic_vector(2 downto 0);   -- Master protection type. Always 000b. 
            m_axi_arvalid                   => m_axi_arvalid,    --: out   std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axi_araddr.
            m_axi_arready                   => m_axi_arready,  --: in    std_logic;                       -- Read address ready. This signal indicates that the slave is ready to accept an address and associated control signals
            m_axi_arlock                    => m_axi_arlock,    --: out   std_logic;                       -- Lock type, AXI3 only. Always 0b.
            m_axi_arcache                   => m_axi_arcache,    --: out   std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
            m_axi_arburst                   => m_axi_arburst,    --: out   std_logic_vector(1 downto 0);   -- Master read burst type. The burst type and the size information determine how the address for each transfer within the burst is calculated
                   -- Read Interface Signals
            m_axi_rdata                     => m_axi_rdata,   --: in    std_logic_vector(63 downto 0);  -- Master read data
            m_axi_rid                       => m_axi_rid,   --: in    std_logic_vector(3 downto 0);   -- Master read ID.
            m_axi_rresp                     => m_axi_rresp,   --: in    std_logic_vector(1 downto 0);   -- Master read response.This signal indicates the status of the read transfer
            m_axi_rlast                     => m_axi_rlast,  --: in    std_logic;                       -- Master read last. This signal indicates the last transfer in a read burst
            m_axi_rvalid                    => m_axi_rvalid,  --: in    std_logic;                       -- Master read valid. This signal indicates that the channel is signaling the required read data
            m_axi_rready                    => m_axi_rready,    --: out   std_logic;                       -- Master read ready. This signal indicates that the master can accept the read data and response information        
                   -- Write Address Interface Signals
            m_axi_awaddr                    => m_axi_awaddr,    --: out   std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the DMA
            m_axi_awid                      => m_axi_awid,    --: out   std_logic_vector(3 downto 0);   -- Master write address ID
            m_axi_awlen                     => m_axi_awlen,    --: out   std_logic_vector(7 downto 0);   -- Master write burst length
            m_axi_awsize                    => m_axi_awsize,    --: out   std_logic_vector(2 downto 0);   -- Master write burst size.
            m_axi_awburst                   => m_axi_awburst,    --: out   std_logic_vector(1 downto 0);   -- Master write burst type.
            m_axi_awprot                    => m_axi_awprot,    --: out   std_logic_vector(2 downto 0);   -- Protection type. Always 000b.
            m_axi_awvalid                   => m_axi_awvalid,    --: out   std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axi_araddr
            m_axi_awready                   => m_axi_awready,  --: in    std_logic;                       -- Master write address ready.
            m_axi_awlock                    => m_axi_awlock,    --: out   std_logic;                       -- Lock type, AXI3 only. Always 0b.
            m_axi_awcache                   => m_axi_awcache,    --: out   std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
                   -- Write Interface Signals
            m_axi_wdata                     => m_axi_wdata,    --: out   std_logic_vector(63 downto 0);  -- Master write data.
            m_axi_wlast                     => m_axi_wlast,    --: out   std_logic;                       -- Master write last
            m_axi_wstrb                     => m_axi_wstrb,    --: out   std_logic_vector(7 downto 0);   -- Master write strobe.
            m_axi_wvalid                    => m_axi_wvalid,    --: out   std_logic;                       -- Master write valid
            m_axi_wready                    => m_axi_wready,  --: in    std_logic;                       -- Master write ready
                   -- Write Response Interface Signals
            m_axi_bvalid                    => m_axi_bvalid,  --: in    std_logic;                       -- Master write response valid
            m_axi_bresp                     => m_axi_bresp,   --: in    std_logic_vector(1 downto 0);   -- Master write response
            m_axi_bid                       => m_axi_bid,   --: in    std_logic_vector(3 downto 0);   -- Master response ID
            m_axi_bready                    => m_axi_bready,    --: out   std_logic;                       -- Master response ready
            -- AXI4-Lite Memory Mapped Interface (Register Control and Status, Bar 0)
                   -- Write Master Interface Signals
            m_axil_awaddr                   => m_axil_awaddr,       -- This signal is the address for a memory mapped write to the user logic from the host
            m_axil_awprot                   => m_axil_awprot,       -- Protection Type. Always 000b.
            m_axil_awvalid                  => m_axil_awvalid,      -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
            m_axil_awready                  => m_axil_awready,      -- Master write address ready
            m_axil_wdata                    => m_axil_wdata,        -- Master write data
            m_axil_wstrb                    => m_axil_wstrb,        -- Master write strobe
            m_axil_wvalid                   => m_axil_wvalid,       -- Master write valid
            m_axil_wready                   => m_axil_wready,       -- Master write ready
            m_axil_bvalid                   => m_axil_bvalid,       -- Master write response valid
            m_axil_bresp                    => m_axil_bresp,        -- Master write responese (not indicated in the PG195)
            m_axil_bready                   => m_axil_bready,       -- Master response ready
                   -- Read Master Interface Signals
            m_axil_araddr                   => m_axil_araddr,       -- This signal is the address for a memory mapped read to the user logic from the host
            m_axil_arprot                   => m_axil_arprot,       -- Protection Type. Always 000b.
            m_axil_arvalid                  => m_axil_arvalid,      -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
            m_axil_arready                  => m_axil_arready,      -- Master read address ready
            m_axil_rdata                    => m_axil_rdata,        -- Master read data
            m_axil_rresp                    => m_axil_rresp,        -- Master read response
            m_axil_rvalid                   => m_axil_rvalid,       -- Master read valid
            m_axil_rready                   => m_axil_rready,       -- Master read ready
            -- PCIe Management Interface (pcie_7x_gen2_dma_cfg_sideband.sv, unused???)
            cfg_mgmt_addr                   => cfg_mgmt_addr,
            cfg_mgmt_write                  => '0',
            cfg_mgmt_write_data             => (others=>'0'),
            cfg_mgmt_byte_enable            => (others=>'0'),
            cfg_mgmt_read                   => cfg_mgmt_read,
            cfg_mgmt_read_data              => cfg_mgmt_read_data,
            cfg_mgmt_read_write_done        => cfg_mgmt_read_write_done,
            cfg_mgmt_type1_cfg_reg_access   => '0',
            -- Channel 0-3 Status Ports (refer to PG195)
            c2h_sts_0                       => c2h_sts_0,           --: out   std_logic_vector(7 downto 0);
            h2c_sts_0                       => h2c_sts_0,           --: out   std_logic_vector(7 downto 0)
            c2h_sts_1                       => c2h_sts_1,           --: out   std_logic_vector(7 downto 0);
            h2c_sts_1                       => h2c_sts_1,           --: out   std_logic_vector(7 downto 0)
            c2h_sts_2                       => c2h_sts_2,           --: out   std_logic_vector(7 downto 0);
            h2c_sts_2                       => h2c_sts_2,           --: out   std_logic_vector(7 downto 0)
            c2h_sts_3                       => c2h_sts_3,           --: out   std_logic_vector(7 downto 0);
            h2c_sts_3                       => h2c_sts_3,           --: out   std_logic_vector(7 downto 0)
            -- others
            int_qpll1lock_out               => open,
            int_qpll1outrefclk_out          => open,
            int_qpll1outclk_out             => open
--            -- Tandem
--            mcap_design_switch              => open,
--            startup_cfgclk                  => open,
--            startup_cfgmclk                 => open,
--            startup_di                      => oSTARTUP_DI,
--            startup_eos                     => open,
--            startup_preq                    => open,
--            startup_do                      => iSTARTUP_DO,
--            startup_dts                     => iSTARTUP_DTS,
--            startup_fcsbo                   => iSTARTUP_FCSBO,
--            startup_fcsbts                  => '0',
--            startup_gsr                     => '0',
--            startup_gts                     => '0',
--            startup_keyclearb               => '1',
--            startup_pack                    => '0',
--            startup_usrcclko                => iSTARTUP_USRCCLKO,
--            startup_usrcclkts               => '0',
--            startup_usrdoneo                => '0',
--            startup_usrdonets               => '0',
--            cap_req                         => open,
--            cap_gnt                         => '1',
--            cap_rel                         => '0'
        );
                    
    end generate pcie_gen3_8x;
                
    ----------------------------------------------------------------------------------
    -- AXI Lite to Registers
    ----------------------------------------------------------------------------------       
    axi_lite_to_reg_inst: entity work.axi_lite_to_reg
    port map(
            ------------------------------------------------------------
            -- AXI Lite Interface
            ------------------------------------------------------------
             -- Reset and Clock
            iAXI_RESETn         => axi_aresetn,
            iAXI_CLK            => axi_aclk,
            -- AXI4 Lite Write Master Interface Signals
            iM_AWADDR           => m_axil_awaddr,               -- This signal is the address for a memory mapped write to the user logic from the host
            iM_AWVALID          => m_axil_awvalid,              -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
            oM_AWREADY          => m_axil_awready,              -- Master write address ready
            iM_WDATA            => m_axil_wdata,                -- Master write data
            iM_WSTRB            => m_axil_wstrb,                -- Master write strobe
            iM_WVALID           => m_axil_wvalid,               -- Master write valid
            oM_WREADY           => m_axil_wready,               -- Master write ready
            oM_BVALID           => m_axil_bvalid,               -- Master write response valid
            oM_BRESP            => m_axil_bresp,                -- Master write responese
            iM_BREADY           => m_axil_bready,               -- Master response ready
            -- AXI4 Lite Read Master Interface Signals
            iM_ARADDR           => m_axil_araddr,               -- This signal is the address for a memory mapped read to the user logic from the host
            iM_ARVALID          => m_axil_arvalid,              -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
            oM_ARREADY          => m_axil_arready,              -- Master read address ready
            oM_RDATA            => m_axil_rdata,                -- Master read data
            oM_RRESP            => m_axil_rresp,                -- Master read response
            oM_RVALID           => m_axil_rvalid,               -- Master read valid
            iM_RREADY           => m_axil_rready,               -- Master read ready
            ------------------------------------------------------------
            -- Register Bus
            ------------------------------------------------------------  
            oREG_WADDR          => reg_waddr,
            oREG_WEN            => reg_wen,                     -- active high to indicate write operation 
            oREG_WEN_BE         => reg_wen_be,                  -- byte enable
            oREG_WDATA          => reg_wdata,
            oREG_REN            => reg_ren,                     -- active high to indicate read operation (asserted once for each byte)
            oREG_REN_32b        => reg_ren_32b,                 -- active high to indiate a 32b read operation (mask the latter three oREG_REN)
            oREG_RADDR          => reg_raddr,
            iREG_RDATA          => reg_rdata
    );
    reg_rdata   <= iREG_RDATA;
    oREG_WADDR  <= reg_waddr;
    oREG_WEN    <= reg_wen;    
    oREG_WEN_BE <= reg_wen_be;
    oREG_WDATA  <= reg_wdata;
    oREG_REN    <= reg_ren;
    oREG_REN_32b<= reg_ren_32b;
    oREG_RADDR  <= reg_raddr;
    
    ----------------------------------------------------------------------------------
    -- DMA between DDR Interface 
    ----------------------------------------------------------------------------------
    h2c_brdg_rst    <= (not axi_aresetn) or iH2C_BRDG_RST;
    h2c_bridge: entity work.axi_mm_wr_to_ddr
    generic map(
        gAXI_DW_IN_BYTE     => gAXI_DW_IN_BYTE    -- AXI data width in byte
        )
    port map(
        iRESET              => h2c_brdg_rst,                      -- active high, must assert once after power up
        --------------------------------------------------------------
        -- AXI4 Memory Mapped Interface
        --------------------------------------------------------------
        -- Clock
        iAXI_CLK            => axi_aclk,
        -- Write Address Interface Signals
        iM_AXI_AWADDR       => m_axi_awaddr,
        iM_AXI_AWID         => m_axi_awid,
        iM_AXI_AWLEN        => m_axi_awlen, 
        iM_AXI_AWSIZE       => m_axi_awsize,
        iM_AXI_AWBURST      => m_axi_awburst,
        iM_AXI_AWPROT       => m_axi_awprot,
        iM_AXI_AWVALID      => m_axi_awvalid,
        oM_AXI_AWREADY      => m_axi_awready,
        iM_AXI_AWLOCK       => m_axi_awlock,
        iM_AXI_AWCACHE      => m_axi_awcache,
        -- Write Interface Signals
        iM_AXI_WDATA        => m_axi_wdata(gAXI_DW_IN_BYTE*8-1 downto 0),
        iM_AXI_WLAST        => m_axi_wlast,
        iM_AXI_WSTRB        => m_axi_wstrb(gAXI_DW_IN_BYTE-1 downto 0),
        iM_AXI_WVALID       => m_axi_wvalid,
        oM_AXI_WREADY       => m_axi_wready,
        -- Write Response Interface Signals
        oM_AXI_BVALID       => m_axi_bvalid,
        oM_AXI_BRESP        => m_axi_bresp,
        oM_AXI_BID          => m_axi_bid,
        iM_AXI_BREADY       => m_axi_bready,
        
        --------------------------------------------------------------
        -- DDR Side
        --------------------------------------------------------------
        iAPP_CLK            => iAPP_CLK,
        oAPP_WR_REQ         => oAPP_WR_REQ,
        iAPP_WR_ACK         => iAPP_WR_ACK,
        oAPP_WR_ADDR        => oAPP_WR_ADDR,
        oAPP_WR_DATA        => oAPP_WR_DATA,
    
        --------------------------------------------------------------
        -- Debug
        --------------------------------------------------------------
        oDDR_ADDR_LAST      => open,
        oDDR_DATA_LAST      => open,
        oDEBUG              => h2c_brdg_debug
    );
    
    c2h_brdg_rst    <= (not axi_aresetn) or iC2H_BRDG_RST;
    c2h_bridge: entity work.axi_mm_rd_from_ddr
    generic map(
        gAXI_DW_IN_BYTE     => gAXI_DW_IN_BYTE    -- AXI data width in byte
        )
    port map(
        iRESET              => c2h_brdg_rst,                      -- active high, must assert once after power up
        --------------------------------------------------------------
        -- AXI4 Memory Mapped Interface
        --------------------------------------------------------------
        -- Clock
        iAXI_CLK            => axi_aclk,
        -- Read Address Interface Signals
        iM_AXI_ARADDR       => m_axi_araddr,
        iM_AXI_ARID         => m_axi_arid,
        iM_AXI_ARLEN        => m_axi_arlen,
        iM_AXI_ARSIZE       => m_axi_arsize,
        iM_AXI_ARPROT       => m_axi_arprot,
        iM_AXI_ARVALID      => m_axi_arvalid,
        oM_AXI_ARREADY      => m_axi_arready,
        iM_AXI_ARLOCK       => m_axi_arlock,
        iM_AXI_ARCACHE      => m_axi_arcache,
        iM_AXI_ARBURST      => m_axi_arburst,
        -- Read Interface Signals
        oM_AXI_RDATA        => m_axi_rdata(gAXI_DW_IN_BYTE*8-1 downto 0),
        oM_AXI_RID          => m_axi_rid,
        oM_AXI_RRESP        => m_axi_rresp,
        oM_AXI_RLAST        => m_axi_rlast,
        oM_AXI_RVALID       => m_axi_rvalid,
        iM_AXI_RREADY       => m_axi_rready,
                   
        --------------------------------------------------------------
        -- DDR Side
        --------------------------------------------------------------
        iAPP_CLK            => iAPP_CLK,
        oAPP_RD_REQ         => oAPP_RD_REQ,
        iAPP_RD_ACK         => iAPP_RD_ACK,
        oAPP_RD_ADDR        => oAPP_RD_ADDR,
        iAPP_RD_DVALID      => iAPP_RD_DVALID,
        iAPP_RD_DATA        => iAPP_RD_DATA,     
    
        --------------------------------------------------------------
        -- Debug
        --------------------------------------------------------------
        oDDR_ADDR_LAST      => open,
        oDDR_DATA_LAST      => open,
        oDEBUG              => c2h_brdg_debug   
    );

--    ----------------------------------------------------------------------------------
--    -- DMA Debug
--    ----------------------------------------------------------------------------------
--    h2c_run_valid   <= m_axi_wvalid and m_axi_wready;
--    h2c_debug:entity work.pcie_dma_debug
--    generic map(
--        gDBG_FIFO_EN    => gDBG_FIFO_EN
--        )
--    port map(
--        iAXI_CLK        => axi_aclk,
--        iCLIENT_STATUS  => h2c_sts_0,
--        iRUN_VALID      => h2c_run_valid,       -- active valid
--        oSTATUS_CHANGE  => h2c_sts_0_chg,       -- one clock high
--        oTIMEOUT        => open,
--        iDBG_FIFO_RST   => iH2C_FIFO_RST,       -- active high to reset the fifo
--        oDBG_FIFO_DCNT  => oH2C_FIFO_DCNT,      -- the number of fifo data written after iDBG_FIFO_RST
--        iDBG_FIFO_REN   => iH2C_FIFO_REN,
--        oDBG_FIFO_RDATA => oH2C_FIFO_RDATA,
--        oDBG_FIFO_STATUS=> oH2C_FIFO_STATUS
--    );
    oH2C_DEBUG_OUT(7 downto 0)  <= h2c_sts_0;
    oH2C_DEBUG_OUT(15 downto 8) <= h2c_brdg_debug(7 downto 0);
    oH2C_DEBUG_OUT(31 downto 16)<= (others=>'0');
    
--    c2h_run_valid   <= m_axi_rvalid and m_axi_rready;
--    c2h_debug:entity work.pcie_dma_debug
--    generic map(
--        gDBG_FIFO_EN    => gDBG_FIFO_EN
--        )
--    port map(
--        iAXI_CLK        => axi_aclk,
--        iCLIENT_STATUS  => c2h_sts_0,
--        iRUN_VALID      => c2h_run_valid,       -- active valid
--        oSTATUS_CHANGE  => c2h_sts_0_chg,       -- one clock high
--        oTIMEOUT        => c2h_timeout,
--        iDBG_FIFO_RST   => iC2H_FIFO_RST,       -- active high to reset the fifo
--        oDBG_FIFO_DCNT  => oC2H_FIFO_DCNT,      -- the number of fifo data written after iDBG_FIFO_RST
--        iDBG_FIFO_REN   => iC2H_FIFO_REN,
--        oDBG_FIFO_RDATA => oC2H_FIFO_RDATA,
--        oDBG_FIFO_STATUS=> oC2H_FIFO_STATUS
--    );
    oC2H_DEBUG_OUT(7 downto 0)  <= c2h_sts_0;
    oC2H_DEBUG_OUT(15 downto 8) <= c2h_brdg_debug(7 downto 0);
    oC2H_DEBUG_OUT(31 downto 16)<= (others=>'0');
    
end RTL;