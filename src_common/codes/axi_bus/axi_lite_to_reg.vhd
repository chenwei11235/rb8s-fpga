
--*******************************************************************************************************************
--  Description:
--
--      Convert AXI Lite Master Interface to common register control bus
--      Note: The iREG_RDATA should be available within 4 clocks (decided by axi_rd_wait_cnt) after oREG_REN/oREG_RADDR is ready.
--
--      Refer to ARM "IHI0022E_amba_axi_and_ace_protocol_spec" -> "A3.2 Basic read and write transactions"
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/08/22  ZK          First draft
--  1.2     2017/11/14  ZK          Add port oREG_REN_32b
--  1.3     2018/01/23  ZK          Assign oREG_REN_32b same as oREG_REN due to the update in SDK driver 
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

entity axi_lite_to_reg is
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
        oREG_REN            : out   std_logic;                       -- active high to indicate read operation (asserted once for each byte)
        oREG_REN_32b        : out   std_logic;                       -- active high to indiate a 32b read operation (mask the latter three oREG_REN)
        oREG_RADDR          : out   std_logic_vector(31 downto 0);
        iREG_RDATA          : in    std_logic_vector(31 downto 0)
);
end axi_lite_to_reg;

architecture RTL of axi_lite_to_reg is
    
    signal axi_awbuf_wen        : std_logic;
    signal axi_awbuf_ren        : std_logic;   
    signal axi_awbuf_rdata      : std_logic_vector(31 downto 0);
    signal axi_awbuf_full       : std_logic;
    signal axi_awbuf_empty      : std_logic;
    
    signal axi_wbuf_wen         : std_logic;
    signal axi_wbuf_ren         : std_logic;   
    signal axi_wbuf_rdata       : std_logic_vector(35 downto 0);
    signal axi_wbuf_full        : std_logic;
    signal axi_wbuf_empty       : std_logic;
    
    signal wbuffer_ren          : std_logic;
    signal wbuffer_ren_d1       : std_logic;
        
    ---------------------------------------------
    -- Master Read Side
    ---------------------------------------------
    signal axi_arbuf_wen        : std_logic;
    signal axi_arbuf_ren        : std_logic;   
    signal axi_arbuf_rdata      : std_logic_vector(31 downto 0);
    signal axi_arbuf_full       : std_logic;
    signal axi_arbuf_empty      : std_logic;
    type tAXI_RD_STATE is (IDLE,WAIT_FIFO_DATA,LATCH_DATA,WAIT_REG_RDATA,CHECK_ARREADY);
    signal axi_rd_state         : tAXI_RD_STATE;
    signal axi_rd_wait_cnt      : std_logic_vector(2 downto 0);
    signal reg_ren              : std_logic;
    signal reg_ren_32b          : std_logic;
    signal ren_mask_cnt         : std_logic_vector(1 downto 0);
    
begin

    ---------------------------------------------
    -- Master Write Side
    ---------------------------------------------
    -- write address channel
    oM_AWREADY      <= not axi_awbuf_full;
    axi_awbuf_wen   <= iM_AWVALID and (not axi_awbuf_full);
    axi_awbuf_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 2,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 32,      
        ALMOST_FULL_OFFSET  => 2,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 2        -- offset to empty status
    )
    port map(
        iRST            => (not iAXI_RESETn),   -- reset, active high
        iCLK            => iAXI_CLK,
               
        iWR_EN          => axi_awbuf_wen,    
        iWR_DIN         => iM_AWADDR,
 
        iRD_EN          => axi_awbuf_ren,   
        oRD_DOUT        => axi_awbuf_rdata,
        
        oFULL           => axi_awbuf_full,
        oALMOST_FULL    => open,
        oEMPTY          => axi_awbuf_empty,
        oALMOST_EMPTY   => open
    );
    
    -- write address channel
    oM_WREADY       <= not axi_wbuf_full;
    axi_wbuf_wen    <= iM_WVALID and (not axi_wbuf_full);
    axi_wbuf_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 2,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 36,      
        ALMOST_FULL_OFFSET  => 2,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 2        -- offset to empty status
    )
    port map(
        iRST            => (not iAXI_RESETn),   -- reset, active high
        iCLK            => iAXI_CLK,
               
        iWR_EN          => axi_wbuf_wen,
        iWR_DIN         => (iM_WSTRB & iM_WDATA),
 
        iRD_EN          => axi_wbuf_ren,   
        oRD_DOUT        => axi_wbuf_rdata,
        
        oFULL           => axi_wbuf_full,
        oALMOST_FULL    => open,
        oEMPTY          => axi_wbuf_empty,
        oALMOST_EMPTY   => open
    );
    
    -- write response (always OK)
    oM_BVALID   <= '1';      -- Master write response valid
    oM_BRESP    <= "00";    -- Master write responese (OKAY)
    
    -- to register bus
    wbuffer_ren     <= (not axi_awbuf_empty) and (not axi_wbuf_empty);
    axi_awbuf_ren   <= wbuffer_ren;
    axi_wbuf_ren    <= wbuffer_ren;
    
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            wbuffer_ren_d1  <= wbuffer_ren;
            if (iAXI_RESETn='0') then
                oREG_WADDR  <= (others=>'0');
                oREG_WEN    <= '0';
                oREG_WEN_BE <= (others=>'0');
                oREG_WDATA  <= (others=>'0');
            elsif (wbuffer_ren_d1='1') then
                oREG_WADDR  <= axi_awbuf_rdata;
                oREG_WEN    <= axi_wbuf_rdata(35) or axi_wbuf_rdata(34) or axi_wbuf_rdata(33) or axi_wbuf_rdata(32);    -- asserted only when oREG_WEN_BE is not zero 
                oREG_WEN_BE <= axi_wbuf_rdata(35 downto 32);
                oREG_WDATA  <= axi_wbuf_rdata(31 downto 0);
            else
                oREG_WEN    <= '0';
            end if;
        end if;
    end process;
        
    ---------------------------------------------
    -- Master Read Side
    ---------------------------------------------
    oM_RRESP        <= "00";   -- Master read response (OK)
    
    oM_ARREADY      <= (not axi_arbuf_full);
    axi_arbuf_wen   <= iM_ARVALID and (not axi_arbuf_full);
    
    axi_arbuf_inst: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 2,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 32,      
        ALMOST_FULL_OFFSET  => 2,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 2        -- offset to empty status
    )
    port map(
        iRST            => (not iAXI_RESETn),   -- reset, active high
        iCLK            => iAXI_CLK,
               
        iWR_EN          => axi_arbuf_wen,    
        iWR_DIN         => iM_ARADDR,
 
        iRD_EN          => axi_arbuf_ren,   
        oRD_DOUT        => axi_arbuf_rdata,
        
        oFULL           => axi_arbuf_full,
        oALMOST_FULL    => open,
        oEMPTY          => axi_arbuf_empty,
        oALMOST_EMPTY   => open
    );
    
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (iAXI_RESETn='0') then
                axi_rd_state    <= IDLE;
                axi_arbuf_ren   <= '0';
                oM_RVALID       <= '0';
            else
                case axi_rd_state is
                when IDLE           =>  if (axi_arbuf_empty='0') then
                                            axi_arbuf_ren   <= '1';
                                            axi_rd_state    <= WAIT_FIFO_DATA;
                                        else
                                            axi_arbuf_ren   <= '0';
                                            axi_rd_state    <= IDLE;
                                        end if;
                when WAIT_FIFO_DATA =>  axi_arbuf_ren   <= '0';
                                        axi_rd_state    <= LATCH_DATA;
                when LATCH_DATA     =>  reg_ren         <= '1';
                                        oREG_RADDR      <= axi_arbuf_rdata;
                                        axi_rd_wait_cnt <= (others=>'0');
                                        axi_rd_state    <= WAIT_REG_RDATA;
                when WAIT_REG_RDATA =>  -- wait several clocks until the slave's rdata is definitely ready
                                        reg_ren         <= '0';
                                        axi_rd_wait_cnt <= axi_rd_wait_cnt + '1';
                                        if (axi_rd_wait_cnt(axi_rd_wait_cnt'high)='1') then
                                            oM_RDATA    <= iREG_RDATA;
                                            oM_RVALID   <= '1';
                                            axi_rd_state<= CHECK_ARREADY;
                                        end if;
                when CHECK_ARREADY  =>  if (iM_RREADY='1') then
                                            oM_RVALID   <= '0';
                                            axi_rd_state<= IDLE;
                                        end if;
                when others         =>
                end case;
            end if;
        end if;
    end process; 
    oREG_REN    <= reg_ren;
    
    -- NOTE: when using Xilinx PCIe core and driver, it takes 4x read operation for a single 32b read operation,
    -- therefore we need to mask the latter three.
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (iAXI_RESETn='0' or wbuffer_ren_d1='1') then -- any write operation will reset the counter
                ren_mask_cnt    <= "00";
            elsif (reg_ren='1') then
                ren_mask_cnt    <= ren_mask_cnt + '1';
            end if;
            if (reg_ren='1' and ren_mask_cnt="00") then
                reg_ren_32b <= '1';
            else
                reg_ren_32b <= '0';
            end if;
        end if;
    end process;
    oREG_REN_32b    <= reg_ren;
--    oREG_REN_32b    <= reg_ren_32b;
            
end RTL;
