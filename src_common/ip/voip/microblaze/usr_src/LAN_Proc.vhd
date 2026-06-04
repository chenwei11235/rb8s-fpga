--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/05/23  ligx        First Draft
--  1.2     2018/07/02  ligx        Add generic gSFP_ENABLE;
--                                  change lan data ports to x2
--  1.3     2018/07/10  ligx        Add 1 BRAM for improve transport speed between FPGA and MICROBLAZE 
--                                  Add data_in_if module
--  1.4     2018/07/27  ligx        detect iLAN_PARA_IN change,generate interrupt

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.lan_proc_pkg.all;
use work.array_data_pkg.all;

entity LAN_Proc is
    generic(
        gSFP_ENABLE     :   std_logic_vector(1 downto 0) := "11"
    );
    port(  
        iSYS_CLK        : in    std_logic;      --microblaze clock,only 100m
        iRESET          : in    std_logic;      --active high       
        
        -------------lan configration parameter-----------
        oMB_VERSION     : out   std_logic_vector(31 downto 0);
        iLAN_PARA_IN    : in    tLAN_PARA_IN_x2;
        oLAN_PARA_OUT   : out   tLAN_PARA_OUT_x2;
        
        -------------lan data interface-----------
        iRD_REQ         : in    tD1_x2;       
        iRD_ERR_STAT    : in    tD4_x2;
        oRD_RST         : out   tD1_x2;   
        oRD_ACK         : out   tD1_x2;  --active one clock
        oRD_EN          : out   tD1_x2;  --active one clock
        iRD_DATA        : in    tD32_x2;
        iRD_LENGTH      : in    tD11_x2;
        
        oWR_REQ         : out   tD1_x2;          
        iWR_ERR_STAT    : in    tD4_x2;                           
        oWR_RST         : out   tD1_x2;
        oWR_EN          : out   tD1_x2;   --active one clock
        oWR_DATA        : out   tD32_x2;
        oWR_LENGTH      : out   tD11_x2;
        
        ------------uart----------------
        iUART_RX        : in    std_logic;
        oUART_TX        : out   std_logic        
    );    
end LAN_Proc;

architecture Behavioral of LAN_Proc is    
    component Microblaze_ss_wrapper
    port (
    BRAM_PORT_USER_addr : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_clk  : in STD_LOGIC;
    BRAM_PORT_USER_din  : in STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_dout : out STD_LOGIC_VECTOR ( 31 downto 0 );
    BRAM_PORT_USER_en   : in STD_LOGIC;
    BRAM_PORT_USER_rst  : in STD_LOGIC;
    BRAM_PORT_USER_we   : in STD_LOGIC_VECTOR ( 3 downto 0 );
    UART_rxd            : in STD_LOGIC;
    UART_txd            : out STD_LOGIC;
    USER_AXI_araddr     : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_arprot     : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_arready    : in STD_LOGIC;
    USER_AXI_arvalid    : out STD_LOGIC;
    USER_AXI_awaddr     : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_awprot     : out STD_LOGIC_VECTOR ( 2 downto 0 );
    USER_AXI_awready    : in STD_LOGIC;
    USER_AXI_awvalid    : out STD_LOGIC;
    USER_AXI_bready     : out STD_LOGIC;
    USER_AXI_bresp      : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_bvalid     : in STD_LOGIC;
    USER_AXI_rdata      : in STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_rready     : out STD_LOGIC;
    USER_AXI_rresp      : in STD_LOGIC_VECTOR ( 1 downto 0 );
    USER_AXI_rvalid     : in STD_LOGIC;
    USER_AXI_wdata      : out STD_LOGIC_VECTOR ( 31 downto 0 );
    USER_AXI_wready     : in STD_LOGIC;
    USER_AXI_wstrb      : out STD_LOGIC_VECTOR ( 3 downto 0 );
    USER_AXI_wvalid     : out STD_LOGIC;
    iCLK_100M           : in STD_LOGIC;
    iDCM_LOCKED         : in STD_LOGIC;
    iIRQ                : in STD_LOGIC;
    iRESET_N            : in STD_LOGIC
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
    
    signal  mb_irq          : std_logic;
    signal  mb_reset_n      : std_logic;
    signal  mb_dcm_locked   : std_logic;
    signal  mb_intr_src     : std_logic_vector(7 downto 0);
    signal  mb_status_reg   : std_logic_vector(31 downto 0);
    
    signal  intr_rd_err     : tD1_x2;
    signal  intr_wr_err     : tD1_x2;
    signal  rd_err          : tD1_x2;
    signal  wr_err          : tD1_x2;    
    signal  rd_err_d1       : tD1_x2;
    signal  wr_err_d1       : tD1_x2;
    
    signal  reg_updated     : std_logic;
    signal  reg_updated_ack : std_logic;
    
    signal  rd_ack          : tD1_x2;
    signal  rd_ack_d1       : tD1_x2;
    signal  rd_ack_out      : tD1_x2;
    
    signal mb_rd_req        : tD1_x2;
    signal mb_rd_ack        : tD1_x2;
    signal mb_bram_addr     : std_logic_vector(31 downto 0);
    signal mb_bram_wrdata   : std_logic_vector(31 downto 0);
    signal mb_bram_rddata   : std_logic_vector(31 downto 0);
    signal mb_bram_en       : std_logic;
    signal mb_bram_we       : std_logic_vector(3 downto 0);
    
    signal lan_para_in_x2   :tLAN_PARA_IN_x2;
    signal lan_para_in_x2_d :tLAN_PARA_IN_x2;
    
--    signal rd_req           : std_logic;       
--    signal rd_err_state     : std_logic; 
--    signal rd_rst_out       : std_logic;
--    signal rd_ack_1         : std_logic;
--    signal rd_en            : std_logic;
--    signal rd_data_out      : std_logic_vector(31 downto 0);
--    signal rd_length_1      £ºstd_logic_vector(10 downto 0);  
    
--    signal wr_req           : std_logic;
--    signal wr_err_state     : std_logic_vector(3 downto 0);
--    signal wr_rst_out       : std_logic;
--    signal wr_en            : std_logic;
--    signal wr_data          : std_logic_vector(31 downto 0);
--    signal wr_lenth         : std_logic_vector(10 downto 0);    
    
    attribute mark_debug        : string;
--    attribute mark_debug of mb_irq          : signal is "true";
--    attribute mark_debug of reg_updated          : signal is "true";
--    attribute mark_debug of reg_updated_ack          : signal is "true";
--    attribute mark_debug of iRD_REQ         : signal is "true";
--    attribute mark_debug of oRD_RST         : signal is "true";
--    attribute mark_debug of iRD_ERR_STAT         : signal is "true";
--    attribute mark_debug of oRD_ACK         : signal is "true";
--    attribute mark_debug of oRD_EN         : signal is "true";
--    attribute mark_debug of iRD_DATA         : signal is "true";
--    attribute mark_debug of iRD_LENGTH         : signal is "true";
--    attribute mark_debug of oWR_REQ         : signal is "true";
--    attribute mark_debug of iWR_ERR_STAT         : signal is "true";
--    attribute mark_debug of oWR_RST         : signal is "true";
--    attribute mark_debug of oWR_EN         : signal is "true";
--    attribute mark_debug of oWR_DATA         : signal is "true";
--    attribute mark_debug of oWR_LENGTH         : signal is "true";
--    attribute mark_debug of mb_bram_rddata    : signal is "true";
--    attribute mark_debug of axi_m_rdata          : signal is "true";
--    attribute mark_debug of axi_m_arready         : signal is "true";
--    attribute mark_debug of axi_m_arvalid          : signal is "true";
--    attribute mark_debug of axi_m_rready         : signal is "true";
--    attribute mark_debug of axi_m_rvalid          : signal is "true";
    
--     attribute mark_debug of axi_m_wdata          : signal is "true";
--       attribute mark_debug of axi_m_awready         : signal is "true";
--       attribute mark_debug of axi_m_awvalid          : signal is "true";
--       attribute mark_debug of axi_m_wready         : signal is "true";
--       attribute mark_debug of axi_m_wvalid          : signal is "true";
begin    
    mb_reset_n      <= not iRESET;
    mb_dcm_locked   <= mb_reset_n;
    
    intr_gen: for i in 0 to 1 generate
    --generate error interrupt
    rd_err(i)  <= '1' when (iRD_ERR_STAT(i) /= "0000") else '0';
    wr_err(i)  <= '1' when (iWR_ERR_STAT(i) /= "0000") else '0';
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK = '1') then
            rd_err_d1(i)   <= rd_err(i);
            wr_err_d1(i)   <= wr_err(i);
            intr_rd_err(i) <= not rd_err_d1(i) and rd_err(i);
            intr_wr_err(i) <= not wr_err_d1(i) and wr_err(i); 
        end if;
    end process; 
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK = '1') then
            lan_para_in_x2(i)   <= iLAN_PARA_IN(i);    
            lan_para_in_x2_d(i) <= lan_para_in_x2(i);             
        end if;
    end process;  
     
    end generate intr_gen;  
    
    process(iSYS_CLK)
    begin
        if(iSYS_CLK'event and iSYS_CLK = '1') then
            if(mb_reset_n = '0') then
                reg_updated <= '0';
            elsif(lan_para_in_x2(0) /= lan_para_in_x2_d(0) or lan_para_in_x2(1) /= lan_para_in_x2_d(1)) then
                reg_updated <= '1';
            elsif(reg_updated_ack = '1') then
                reg_updated <= '0';                    
            end if;        
        end if;
    end process;  
    
    mb_irq                      <= (reg_updated or mb_rd_req(0) or wr_err(0) or rd_err(0) or mb_rd_req(1) or wr_err(1) or rd_err(1));-- and mb_intr_mask;    
    mb_status_reg(7 downto 0)   <= reg_updated & wr_err_d1(1) & rd_err_d1(1) & mb_rd_req(1) & '0' & wr_err_d1(0) & rd_err_d1(0) & mb_rd_req(0);
    mb_status_reg(23 downto 8)  <= iWR_ERR_STAT(1) & iRD_ERR_STAT(1) & iWR_ERR_STAT(0) & iRD_ERR_STAT(0);
    
    Microblaze_ss_wrapper_inst : Microblaze_ss_wrapper
    port map (
        iCLK_100M               => iSYS_CLK,
        iRESET_N                => mb_reset_n,
        iDCM_LOCKED             => mb_dcm_locked,
        iIRQ                    => mb_irq,
        
        BRAM_PORT_USER_addr     => mb_bram_addr,
        BRAM_PORT_USER_clk      => iSYS_CLK,
        BRAM_PORT_USER_din      => mb_bram_wrdata,
        BRAM_PORT_USER_dout     => open,
        BRAM_PORT_USER_en       => mb_bram_en,
        BRAM_PORT_USER_we       => mb_bram_we,
        BRAM_PORT_USER_rst      => iRESET,
        
        UART_rxd                => iUART_RX,
        UART_txd                => oUART_TX,
        
        USER_AXI_araddr         => axi_m_araddr,
        USER_AXI_arprot         => open,
        USER_AXI_arready        => axi_m_arready,
        USER_AXI_arvalid        => axi_m_arvalid,
        USER_AXI_awaddr         => axi_m_awaddr,
        USER_AXI_awprot         => open,
        USER_AXI_awready        => axi_m_awready,
        USER_AXI_awvalid        => axi_m_awvalid,
        USER_AXI_bready         => axi_m_bready,
        USER_AXI_bresp          => axi_m_bresp,
        USER_AXI_bvalid         => axi_m_bvalid,
        USER_AXI_rdata          => axi_m_rdata,
        USER_AXI_rready         => axi_m_rready,
        USER_AXI_rresp          => axi_m_rresp,
        USER_AXI_rvalid         => axi_m_rvalid,
        USER_AXI_wdata          => axi_m_wdata,
        USER_AXI_wready         => axi_m_wready,
        USER_AXI_wstrb          => axi_m_wstrb,
        USER_AXI_wvalid         => axi_m_wvalid       
    );    
    
    data_in_if_inst : entity work.data_in_if
    port map(        
        iCLK            => iSYS_CLK,
        iRST            => iRESET, 
        
        iRD_REQ         => iRD_REQ,
        oRD_REQ         => mb_rd_req,
        iRD_ERR         => rd_err,
        iRD_LENGTH      => iRD_LENGTH, 
        iRD_ACK         => mb_rd_ack,
        oRD_ACK         => oRD_ACK,
        oRD_EN          => oRD_EN,
        iRD_DATA        => iRD_DATA,
          
        obram_addr      => mb_bram_addr,
        obram_dout      => mb_bram_wrdata,
        obram_en        => mb_bram_en,
        obram_we        => mb_bram_we
    );    
    
    eth_reg_grp_inst: entity work.eth_reg_grp 
    generic map(
        gSFP_ENABLE         => gSFP_ENABLE
    )     
    port map(
      -- Reset and Clock
        iAXI_RESETn         =>  mb_reset_n,
        iAXI_CLK            =>  iSYS_CLK,  --100M
        -- AXI4 Lite Write Master Interface Signals
        iM_AWADDR           =>  axi_m_awaddr,-- This signal is the address for a memory mapped write to the user logic from the host
        iM_AWVALID          =>  axi_m_awvalid,                     -- The assertion of this signal means there is a valid write request to the address on m_axil_awaddr
        oM_AWREADY          =>  axi_m_awready,       -- Master write address ready
        iM_WDATA            =>  axi_m_wdata,-- Master write data
        iM_WSTRB            =>  axi_m_wstrb,-- Master write strobe
        iM_WVALID           =>  axi_m_wvalid,                     -- Master write valid
        oM_WREADY           =>  axi_m_wready,                     -- Master write ready
        oM_BVALID           =>  axi_m_bvalid,                     -- Master write response valid
        oM_BRESP            =>  axi_m_bresp, -- Master write responese
        iM_BREADY           =>  axi_m_bready,                     -- Master response ready
        -- AXI4 Lite Read Master Interface Signals
        iM_ARADDR           =>  axi_m_araddr,-- This signal is the address for a memory mapped read to the user logic from the host
        iM_ARVALID          =>  axi_m_arvalid,                     -- The assertion of this signal means there is a valid read request to the address on m_axil_araddr
        oM_ARREADY          =>  axi_m_arready,                     -- Master read address ready
        oM_RDATA            =>  axi_m_rdata,-- Master read data
        oM_RRESP            =>  axi_m_rresp, -- Master read response
        oM_RVALID           =>  axi_m_rvalid,                     -- Master read valid
        iM_RREADY           =>  axi_m_rready,                     -- Master read ready
        
        --user signal 
        iMB_STATUS_REG      => mb_status_reg,
        oMB_VERSION         => oMB_VERSION,
        oMB_REG_RD_ACK      => reg_updated_ack,
        
        -------------eth fifo Interface-----------        
        iFIFO_RD_LENGTH     => iRD_LENGTH,  --indicate length received package(32bit) 
        iFIFO_RD_ERR_STAT   => iRD_ERR_STAT,
        oFIFO_RD_RST        => oRD_RST,
        oFIFO_RD_ACK        => mb_rd_ack,--oRD_ACK,
        oFIFO_RD_EN         => open,--oRD_EN,
        iFIFO_RD_DATA       => iRD_DATA,
        
        oFIFO_WR_LENGTH     => oWR_LENGTH,
        iFIFO_WR_ERR_STAT   => iWR_ERR_STAT,
        oFIFO_WR_RST        => oWR_RST,
        oFIFO_WR_REQ        => oWR_REQ,                       
        oFIFO_WR_EN         => oWR_EN,
        oFIFO_WR_DATA       => oWR_DATA,
        
        ------------lan config parameter---------
        iLAN_PARA_IN        => lan_para_in_x2,     
        oLAN_PARA_OUT       => oLAN_PARA_OUT   
    );    
    
end Behavioral;
