
--*******************************************************************************************************************
--  Description:
--
--      Convert AXI Memory Map Interface to DDR control bus
--
--      Refer to ARM "IHI0022E_amba_axi_and_ace_protocol_spec" -> "A3.2 Basic read and write transactions"
--
--  Limitation:
--      每次DMA操作的起始地址要基于DDR位宽对齐。如果是2片DDR，则应为4字节的倍数；如果是4片DDR，则应为8字节的倍数。
--      每次DMA操作的长度至少为一个DDR burst。如果是2片DDR，则至少为32个字节；如果是4片DDR，则至少是64个字节。
--      由于DMA buffer需要积攒到一定量的数据后才会向DDR请求操作，因此会出现写滞后的现象。比如，软件基于视频帧中断
--          来写入数据，那么当前帧末尾的一部分数据要等到下一帧新数据足够多、累计超过了buffer的写请求门限后才会
--          写入DDR。这样有可能出现数据错帧现象。要避免该现象，需要软件端在每帧结束后，额外填充一些无效数据或者
--          是与之前一样的数据，以确保所有数据在当前帧之内写入DDR。需要额外填充的数据量，取决于DMA buffer的请求门限。
--          例如，请求门限是8，那么需要额外填充的数据量是 8 x 8 (burst length) x 8 (4 DDR width, in byte)= 512 bytes
--
--      The Burst Type (iM_AXI_ARBURST/iM_AXI_AWBURST) only supports 00b(FIX) and 01b(INCR)
--      The Write Strobe (iM_AXI_WSTRB) should be all ones or all zeroes. No support for dedicated byte write operation.
--      No care about Client ID (iM_AXI_AWID) for write operation, only based on address.
--      No care about the burst length (iM_AXI_AWLEN) and burst size (iM_AXI_AWSIZE).
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/20  ZK          First draft
--  1.2     2018/01/16  ZK          Enlarge cCMD_BUFF_DEPTH to 9 (won't consume more block rams)
--  1.3     2018/12/13  ZK          Enlarge gALMOST_FULL_OFFSET to (2**cCMD_BUFF_DEPTH-28)
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;

library work;
use work.ddr_intf_pkg.all;

entity axi_mm_wr_to_ddr is
generic(
    gAXI_DW_IN_BYTE     : integer:=8    -- AXI data width in byte
    );
port (
    iRESET              : in    std_logic;                      -- active high, must assert once after power up
    --------------------------------------------------------------
    -- AXI4 Memory Mapped Interface
    --------------------------------------------------------------
    -- Clock
    iAXI_CLK            : in    std_logic;
    -- Write Address Interface Signals
    iM_AXI_AWADDR       : in    std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped write to the user logic from the DMA
    iM_AXI_AWID         : in    std_logic_vector(3 downto 0);   -- Master write address ID 
    iM_AXI_AWLEN        : in    std_logic_vector(7 downto 0);   -- Master write burst length
    iM_AXI_AWSIZE       : in    std_logic_vector(2 downto 0);   -- Master write burst size.
    iM_AXI_AWBURST      : in    std_logic_vector(1 downto 0);   -- Master write burst type.
    iM_AXI_AWPROT       : in    std_logic_vector(2 downto 0);   -- Protection type. Always 000b.
    iM_AXI_AWVALID      : in    std_logic;                       -- The assertion of this signal means there is a valid write request to the address on m_axi_araddr
    oM_AXI_AWREADY      : out   std_logic;                       -- Write address ready. This signal indicates that the slave is ready to accept an address and associated control signals
    iM_AXI_AWLOCK       : in    std_logic;                       -- Lock type, AXI3 only. Always 0b.
    iM_AXI_AWCACHE      : in    std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
    -- Write Interface Signals
    iM_AXI_WDATA        : in    std_logic_vector(gAXI_DW_IN_BYTE*8-1 downto 0);  -- Master write data.
    iM_AXI_WLAST        : in    std_logic;                       -- Master write last
    iM_AXI_WSTRB        : in    std_logic_vector(gAXI_DW_IN_BYTE-1 downto 0);   -- Master write strobe.
    iM_AXI_WVALID       : in    std_logic;                       -- Master write valid
    oM_AXI_WREADY       : out   std_logic;                       -- Master write ready
    -- Write Response Interface Signals
    oM_AXI_BVALID       : out   std_logic;                       -- Master write response valid
    oM_AXI_BRESP        : out   std_logic_vector(1 downto 0);   -- Master write response
    oM_AXI_BID          : out   std_logic_vector(3 downto 0);   -- Master response ID
    iM_AXI_BREADY       : in    std_logic;                       -- Master response ready
    
    --------------------------------------------------------------
    -- DDR Side
    --------------------------------------------------------------
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   std_logic;
    iAPP_WR_ACK         : in    std_logic;
    oAPP_WR_ADDR        : out   std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    oAPP_WR_DATA        : out   std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);

    --------------------------------------------------------------
    -- Debug
    --------------------------------------------------------------
    oDDR_ADDR_LAST      : out   std_logic_vector(31 downto 0);
    oDDR_DATA_LAST      : out   std_logic_vector(63 downto 0);
    oDEBUG              : out   std_logic_vector(31 downto 0)        
);
end axi_mm_wr_to_ddr;

architecture RTL of axi_mm_wr_to_ddr is
    
    constant cDDR_BURST_RATIO   : std_logic_vector(3 downto 0):=conv_std_logic_vector(cAPP_DATA_WIDTH/(gAXI_DW_IN_BYTE*8),4);
    constant cVECTOR1_AXI_DW    : std_logic_vector(gAXI_DW_IN_BYTE-1 downto 0):=(others=>'1');
    constant cCMD_BUFF_DEPTH    : integer:=9;
    
    signal reset_axiclk         : std_logic;
    signal reset_appclk         : std_logic;
    
    signal axi_data_cnt         : std_logic_vector(3 downto 0);
    signal ddr_burst_inc        : std_logic;
    signal ddr_wr_data          : std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    signal ddr_wr_addr          : std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    signal m_axi_awburst        : std_logic_vector(1 downto 0);
    signal m_axi_awready        : std_logic;
    signal m_axi_wready         : std_logic;
    signal m_axi_awid           : std_logic_vector(3 downto 0);
    signal m_axi_bvalid         : std_logic;
    
    signal fifo_wr_en           : std_logic;       
    signal fifo_wr_data         : std_logic_vector(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto 0);
    signal fifo_full            : std_logic;
    signal fifo_alfull          : std_logic;
    signal fifo_alfull_d1       : std_logic;
    signal fifo_rd_en           : std_logic;   
    signal fifo_rd_data         : std_logic_vector(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto 0);
    signal fifo_empty           : std_logic;
    signal fifo_alempty         : std_logic;
    
    signal fifo_alfull_rclk     : std_logic;
    signal app_wr_req           : std_logic;
    signal app_wr_ack           : std_logic;
    
    signal axi_wr_flag          : std_logic;
    signal err_awvalid_sngl     : std_logic;
    signal err_awaddr_ddr       : std_logic;
    signal err_wstrobe          : std_logic;
    signal err_burst_align      : std_logic;
    signal err_fifo_read        : std_logic;
    signal err_sts_clk          : std_logic_vector(7 downto 0);
    signal err_status           : std_logic_vector(7 downto 0);
    signal err_status_q         : std_logic_vector(7 downto 0);
    
--    attribute mark_debug        : string;
--    -- AXI Side
--    attribute mark_debug of axi_data_cnt        : signal is "true";
--    attribute mark_debug of ddr_burst_inc       : signal is "true";
--    attribute mark_debug of m_axi_awburst       : signal is "true";
--    attribute mark_debug of m_axi_awready       : signal is "true";
----    attribute mark_debug of m_axi_wready       : signal is "true";
--    attribute mark_debug of m_axi_awid          : signal is "true";
--    attribute mark_debug of m_axi_bvalid        : signal is "true";
        
--    attribute mark_debug of fifo_wr_en          : signal is "true";
--    attribute mark_debug of ddr_wr_addr         : signal is "true";
--    attribute mark_debug of ddr_wr_data         : signal is "true";
--    attribute mark_debug of fifo_wr_data        : signal is "true";
--    attribute mark_debug of fifo_full           : signal is "true";
--    attribute mark_debug of fifo_alfull         : signal is "true";
    
--    attribute mark_debug of axi_wr_flag         : signal is "true";
--    attribute mark_debug of err_awvalid_sngl    : signal is "true";
--    attribute mark_debug of err_awaddr_ddr      : signal is "true";
--    attribute mark_debug of err_wstrobe         : signal is "true";
--    attribute mark_debug of err_burst_align     : signal is "true";
    
--    -- DDR Side
--    attribute mark_debug of fifo_rd_en          : signal is "true";   
--    attribute mark_debug of fifo_rd_data        : signal is "true";
--    attribute mark_debug of fifo_empty          : signal is "true";
--    attribute mark_debug of fifo_alempty        : signal is "true";
        
--    attribute mark_debug of fifo_alfull_rclk    : signal is "true";
--    attribute mark_debug of app_wr_req          : signal is "true";
--    attribute mark_debug of app_wr_ack          : signal is "true";
    
--    attribute mark_debug of err_fifo_read       : signal is "true";
     
begin
    
    --------------------------------------------------------------
    -- Reset
    -------------------------------------------------------------- 
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            reset_axiclk    <= iRESET;
        end if;
    end process;
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            reset_appclk    <= iRESET;
        end if;
    end process;
    
    --------------------------------------------------------------
    -- AXI Side
    -------------------------------------------------------------- 
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then    
                m_axi_awready   <= '1';
            elsif (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                m_axi_awready   <= '0';
            elsif (m_axi_wready='1' and iM_AXI_WVALID='1' and iM_AXI_WLAST='1') then
                m_axi_awready   <= '1';
            end if;
        end if;
    end process;
    oM_AXI_AWREADY  <= m_axi_awready;
    
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then
                axi_data_cnt    <= (others=>'0');
                fifo_wr_en      <= '0';
            elsif (m_axi_wready='1' and iM_AXI_WVALID='1') then
                ddr_wr_data     <= iM_AXI_WDATA & ddr_wr_data(cAPP_DATA_WIDTH-1 downto gAXI_DW_IN_BYTE*8) ;
                if (ddr_burst_inc='1') then
                    axi_data_cnt<= (others=>'0');
                    fifo_wr_en  <= '1';
                else
                    axi_data_cnt<= axi_data_cnt + '1';
                    fifo_wr_en  <= '0';
                end if;
            else
                fifo_wr_en  <= '0';
            end if;
        end if;
    end process;
    ddr_burst_inc   <= '1' when axi_data_cnt=(cDDR_BURST_RATIO-'1') else '0';
    m_axi_wready    <= not fifo_full;
    oM_AXI_WREADY   <= m_axi_wready;
        
    -- caculate the address
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                if (cDDR_CHIP_NUM=2) then       -- 4 bytes
                    ddr_wr_addr <= iM_AXI_AWADDR(cAPP_ADDR_WIDTH-1+2 downto 2);
                elsif (cDDR_CHIP_NUM=4) then    -- 8 bytes
                    ddr_wr_addr <= iM_AXI_AWADDR(cAPP_ADDR_WIDTH-1+3 downto 3);
                end if;
                m_axi_awburst   <= iM_AXI_AWBURST;
            elsif (fifo_wr_en='1') then     -- increase the address after the previous data has been writen into the FIFO
                if (m_axi_awburst="00") then    -- fixed mode
                    ddr_wr_addr<= ddr_wr_addr;
                else                            -- increase mode (or others)
                    ddr_wr_addr<= ddr_wr_addr + "1000";    -- DDR Burst = 8
                end if;
            end if;
        end if;
    end process;
    fifo_wr_data    <= ddr_wr_addr & ddr_wr_data;
    
    -- for debug only
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (fifo_wr_en='1') then
                oDDR_ADDR_LAST(cAPP_ADDR_WIDTH-1 downto 0)  <= ddr_wr_addr;
                oDDR_DATA_LAST  <= ddr_wr_data(cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH-64);
            end if;
        end if;
    end process;
    oDDR_ADDR_LAST(31 downto cAPP_ADDR_WIDTH)   <= (others=>'0');
    
    -- Write Response Interface Signals
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                m_axi_awid  <= iM_AXI_AWID;
            end if;
            
            if (m_axi_wready='1' and iM_AXI_WVALID='1' and iM_AXI_WLAST='1') then
                m_axi_bvalid<= '1';
            elsif (m_axi_bvalid='1' and iM_AXI_BREADY='1') then
                m_axi_bvalid<= '0';
            end if;
        end if;
    end process;
    oM_AXI_BVALID   <= m_axi_bvalid;
    oM_AXI_BRESP    <= "00";    -- OK
    oM_AXI_BID      <= m_axi_awid;
    
    --------------------------------------------------------------
    -- DDR Side
    --------------------------------------------------------------
    -- the ALMOST_FULL_OFFSET is used to trigger a request to DDR MIG. If it equals to the 
    --      full threshold minus 28, it will trigger a request when there is more than 28 data in the fifo.
    --      因此，每次DMA结束后，软件端需要额外写入32个（至少28）DDR Data = 32 x 512b/8= 2048 Bytes。
    -- 需要用fifo_alempty来清除app_wr_req，因此ALMOST_EMPTY_OFFSET的取值是基于MIG arbiter的锁存时间的而计算出来的：
    --      如果小于3，则当FIFO为空时会有2或3个fifo_rd_en。但async_fifo_firstfall存在保护机制，因此不会破坏FIFO。其结果只是会重复最后一次写操作，降低效率。
    --      如果大于4，则FIFO始终不会读空，因此first fall through机制只会在上电后有效一次。此时，FIFO会一直残留一些命令无法被MIG Arbiter所接收。需要时，必须
    --                  向FIFO中填充一些无效命令（超过app_wr_req的请求门限），以将最后残留的命令挤出。
    app_wr_ack  <= iAPP_WR_ACK;
    fifo_rd_en  <= app_wr_ack;
    dma_buffer: entity work.async_fifo_firstfall
    generic map(
        gRAM_TYPE               => "block",
        gFIFO_DEPTH_LOG2        => cCMD_BUFF_DEPTH,             -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        gFIFO_WIDTH             => (cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH),      
        gALMOST_FULL_OFFSET     => (2**cCMD_BUFF_DEPTH-32),     -- offset to full status
        gALMOST_EMPTY_OFFSET    => 5                            -- offset to empty status
    )
    port map(
        iRST            => iRESET,             -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iAXI_CLK,         
        iWR_EN          => fifo_wr_en,          
        iWR_DIN         => fifo_wr_data,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => fifo_rd_en,    
        oRD_DOUT        => fifo_rd_data,
        
        oFULL           => fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => fifo_alfull,
        oEMPTY          => fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => fifo_alempty
    );
              
    -- request
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            fifo_alfull_d1  <= fifo_alfull; -- latch the alfull flag under write clock to eliminate the glitch from combinational logic
        end if;
    end process;
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            fifo_alfull_rclk<= fifo_alfull_d1;
            if (fifo_alempty='1') then
                app_wr_req  <= '0';
            elsif (fifo_alfull_rclk='1') then
                app_wr_req  <= '1';
            end if;
        end if;
    end process;
    oAPP_WR_REQ     <= app_wr_req;
    oAPP_WR_ADDR    <= fifo_rd_data(cAPP_ADDR_WIDTH+cAPP_DATA_WIDTH-1 downto cAPP_DATA_WIDTH);
    oAPP_WR_DATA    <= fifo_rd_data(cAPP_DATA_WIDTH-1 downto 0);
    
    --------------------------------------------------------------
    -- Error Detection (for debug)
    --------------------------------------------------------------
    assert (cDDR_CHIP_NUM = 2 or cDDR_CHIP_NUM=4)
    report "DDR Chipsets only supports 2 or 4!"
    severity ERROR;
        
    assert (cDDR_BURST_RATIO = 2 or cDDR_BURST_RATIO = 4 or cDDR_BURST_RATIO = 8)
    report "DDR Data Width and AXI Bus Width doesn't match!"
    severity ERROR;
    
    assert (2**cCMD_BUFF_DEPTH-8)>4
    report "The flow threshold of the DMA buffer isn't correct!"
    severity ERROR;
    
    -- awvalid error. It is expected that there is only one iM_AXI_AWVALID for one AXI transcation.
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then
                axi_wr_flag     <= '0';
            elsif (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                axi_wr_flag     <= '1';
            elsif (m_axi_wready='1' and iM_AXI_WVALID='1' and iM_AXI_WLAST='1') then
                axi_wr_flag     <= '0';
            end if;
            
            if (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                err_awvalid_sngl<= axi_wr_flag;
            else
                err_awvalid_sngl<= '0';
            end if;
        end if;
    end process;
    
    -- awaddr error. It is expected that the address should be aligned with DDR data width
    -- however, it seems the MIG APP core has some bugs and the address must be aligned with the DDR burst, therefore
    -- we should check wider address here (MIG APP core is fine to align to DDR data width at read side).
    process(iAXI_CLK)                           
    begin                                       
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (m_axi_awready='1' and iM_AXI_AWVALID='1') then
                if (cDDR_CHIP_NUM=2 and iM_AXI_AWADDR(4 downto 0)="00000") then
                    err_awaddr_ddr  <= '0';
                elsif (cDDR_CHIP_NUM=4 and iM_AXI_AWADDR(5 downto 0)="000000") then
                    err_awaddr_ddr  <= '0';
                else
                    err_awaddr_ddr  <= '1';
                end if;
            else
                err_awaddr_ddr  <= '0';
            end if;
        end if;
    end process;
    
    -- write strobe error. It is expected that the write strobe should be all '1'
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (m_axi_wready='1' and iM_AXI_WVALID='1') then
                if (iM_AXI_WSTRB=cVECTOR1_AXI_DW) then
                    err_wstrobe <= '0';
                else
                    err_wstrobe <= '1';
                end if;
            else
                err_wstrobe <= '0';
            end if;
        end if;
    end process;

    -- DDR burst align error. Every AXI transcation should be aligned with an integer times of DDR burst length
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (m_axi_wready='1' and iM_AXI_WVALID='1' and iM_AXI_WLAST='1') then
                err_burst_align <= not ddr_burst_inc;
            end if;
        end if;
    end process;
        
    -- fifo read error. When FIFO is empty, there should be no any read request
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            err_fifo_read   <= fifo_empty and fifo_rd_en;
        end if;
    end process;
    
    -- Error Latch and output
    err_sts_clk(0)  <= iAXI_CLK;
    err_status(0)   <= err_awvalid_sngl;
    err_sts_clk(1)  <= iAXI_CLK;
    err_status(1)   <= err_wstrobe;
    err_sts_clk(2)  <= iAXI_CLK;
    err_status(2)   <= err_awaddr_ddr;
    err_sts_clk(3)  <= iAXI_CLK;
    err_status(3)   <= err_burst_align;
    err_sts_clk(4)  <= iAPP_CLK;
    err_status(4)   <= err_fifo_read;
    err_latch: for i in 0 to 7 generate
        process(iRESET,err_sts_clk(i))
        begin
            if (iRESET='1') then
                err_status_q(i) <= '0';
            elsif (err_sts_clk(i)'event and err_sts_clk(i)='1') then
                if (err_status(i)='1') then
                    err_status_q(i) <= '1';
                end if;
            end if;
        end process;
    end generate err_latch;
    oDEBUG(7 downto 0)  <= err_status_q;
                                      
end RTL;
