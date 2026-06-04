
--*******************************************************************************************************************
--  Description:
--
--      Convert AXI Memory Map Interface to DDR control bus
--
--      Refer to ARM "IHI0022E_amba_axi_and_ace_protocol_spec" -> "A3.2 Basic read and write transactions"
--
--  Limitation:
--      
--      Currently, only support cDDR_BURST_RATIO=2 (eg. APP Data Width=512, AXI Data Width=256, 4 DDR for PCIe Gen 3 x8)
--                              cDDR_BURST_RATIO=4 (eg. APP Data Width=256, AXI Data Width=64,  2 DDR for PCIe Gen 2 x4)
--
--      The DDR engine works in burst mode (burst length=8), therefore the AXI4 MM should read at least one DDR burst at a time,
--          therefore the host should read with an integer times of 8x2x2=32 bytes for 2 DDR chipset, 8x2x4=64 bytes for 4 DDR chipset.
--      Plus, to meet the mechanism of DDR aribiter, the comand request would be triggered until there are more than 4 DDR burst commands.
--          Considering the latency, this module would append extra 6 DDR burst read commands. But if there is next command available,
--          then it will not append, or only append extra 1 DDR burst read command.
--          This will reduce the DMA efficiency and consum more DDR bandwidth. Practically, when capturing data by the RB8 client, in most cases,
--          AXI burst length in sequency is 0x7d,0x1,0x7d,0x1 ..., which euqals to DDR busrt number 0x3f, 0x1, 0x3f, 0x1...
--              When the number is 0x1, the next command is always available and it is only necessary to append one dummy command;. 
--              When the number is 0x3f, the next command is always not available and it is necessary to append six dummy commands.
--          Therefore, the DDR burst number in sequency is 0x3f,(0x6),0x1,(0x1),0x3f,(0x6),0x1,(0x1)... and the dummy commands increase
--          bandwidth about (6+1)/(63+1)= 10.9375%
--. 
--      If iAPP_CLK is slower than iAXI_CLK, it will reduce the efficience of DMA bandwidth because some states are altered based on iAXI_CLK
--
--      The Burst Type (iM_AXI_ARBURST/iM_AXI_AWBURST) only supports 00b(FIX) and 01b(INCR)

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/09/20  ZK          First draft
--  1.2     2017/10/31  ZK          Fix bugs based on KCU105 Kit Board
--  1.3     2017/11/20  ZK          Add cmd_start_rd to start data_rd_state to avoid the glitch of data_fifo_empty after resetting by data_rd_done
--  1.4     2017/12/19  ZK          Enlarege appd_cmd_cnt to "101" otherwise it may fail to push out all the necessary data
--  1.5     2018/01/16  ZK          Add some debug codes
--  1.6     2018/01/31  ZK          Increase gALMOST_EMPTY_OFFSET of ddr_cmd_fifo_inst to 5 to avoid underflow issue after improving DDR bandwidth
--  1.7     2018/12/15  ZK          Add one stage axi_command_fifo to accelerate AXI command transferring
--  1.8     2018/12/19  ZK          Optimize the mechanism to improve efficiency
--  1.9     2019/01/19  ZK          Assign the error signals
--  1.10    2019/03/28  ZK          Use combinational logic for asserting app_rd_req to improve efficiency
--  1.11    2019/04/08  ZK          Revert to use timing logic for asserting app_rd_req because it fails when the FPGA is full
--*******************************************************************************************************************

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
library work;
use work.ddr_intf_pkg.all;

entity axi_mm_rd_from_ddr is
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
    -- Read Address Interface Signals
    iM_AXI_ARADDR       : in    std_logic_vector(63 downto 0);  -- This signal is the address for a memory mapped read to the user logic from the DMA
    iM_AXI_ARID         : in    std_logic_vector(3 downto 0);   -- Standard AXI4 description. Read address ID. This signal is the identification tag for the read address group of signals
    iM_AXI_ARLEN        : in    std_logic_vector(7 downto 0);   -- Master read burst length. This signal indicates the exact number of transfers in a burst
    iM_AXI_ARSIZE       : in    std_logic_vector(2 downto 0);   -- Master read burst size. This signal indicates the size of each transfer in the burst
    iM_AXI_ARPROT       : in    std_logic_vector(2 downto 0);   -- Master protection type. Always 000b. 
    iM_AXI_ARVALID      : in    std_logic;                       -- The assertion of this signal means there is a valid read request to the address on m_axi_araddr.
    oM_AXI_ARREADY      : out   std_logic;                       -- Read address ready. This signal indicates that the slave is ready to accept an address and associated control signals
    iM_AXI_ARLOCK       : in    std_logic;                       -- Lock type, AXI3 only. Always 0b.
    iM_AXI_ARCACHE      : in    std_logic_vector(3 downto 0);   -- Memory type. Always 0000b.
    iM_AXI_ARBURST      : in    std_logic_vector(1 downto 0);   -- Master read burst type. The burst type and the size information determine how the address for each transfer within the burst is calculated
    -- Read Interface Signals
    oM_AXI_RDATA        : out   std_logic_vector(gAXI_DW_IN_BYTE*8-1 downto 0);  -- Master read data
    oM_AXI_RID          : out   std_logic_vector(3 downto 0);   -- Master read ID.
    oM_AXI_RRESP        : out   std_logic_vector(1 downto 0);   -- Master read response.This signal indicates the status of the read transfer
    oM_AXI_RLAST        : out   std_logic;                       -- Master read last. This signal indicates the last transfer in a read burst
    oM_AXI_RVALID       : out   std_logic;                       -- Master read valid. This signal indicates that the channel is signaling the required read data
    iM_AXI_RREADY       : in    std_logic;                       -- Master read ready
    --------------------------------------------------------------
    -- DDR Side
    --------------------------------------------------------------
    iAPP_CLK            : in    std_logic;
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    iAPP_RD_DVALID      : in    std_logic;
    iAPP_RD_DATA        : in    std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);        

    --------------------------------------------------------------
    -- Debug
    --------------------------------------------------------------
    oDDR_ADDR_LAST      : out   std_logic_vector(31 downto 0);
    oDDR_DATA_LAST      : out   std_logic_vector(63 downto 0);
    oDEBUG              : out   std_logic_vector(31 downto 0)        
);
end axi_mm_rd_from_ddr;

architecture RTL of axi_mm_rd_from_ddr is
    
    constant cDDR_BURST_RATIO    : std_logic_vector(3 downto 0):=conv_std_logic_vector((cAPP_DATA_WIDTH/8)/gAXI_DW_IN_BYTE,4);
            -- on RB8, cAPP_DATA_WIDTH=512, gAXI_DW_IN_BYTE=32, and cDDR_BURST_RATIO=2
    --------------------------------------------------------------
    -- Reset
    -------------------------------------------------------------- 
    signal reset_axiclk         : std_logic;
    signal reset_appclk         : std_logic;

    --------------------------------------------------------------
    -- AXI "AR" Interface
    --------------------------------------------------------------
    signal sM_AXI_ARADDR        : std_logic_vector(31 downto 0);
    signal sM_AXI_ARID          : std_logic_vector(3 downto 0);
    signal sM_AXI_ARLEN         : std_logic_vector(7 downto 0);
    signal sM_AXI_ARSIZE        : std_logic_vector(2 downto 0);
    signal sM_AXI_ARBURST       : std_logic_vector(1 downto 0);                              
    signal axi_cmd_fifo_wen     : std_logic;          
    signal axi_cmd_fifo_din     : std_logic_vector(48 downto 0);
    signal axi_cmd_fifo_ren     : std_logic;
    signal axi_cmd_fifo_dout    : std_logic_vector(48 downto 0);
    signal axi_cmd_fifo_alfull  : std_logic;
    signal axi_cmd_fifo_empty   : std_logic;
    signal axi_new_cmd          : std_logic;
    type tAXI_CMD_STATE is (IDLE,NEW_CMD,WAIT_DONE);
    signal axi_cmd_state        : tAXI_CMD_STATE;       
    
    signal m_axi_arready        : std_logic;
    signal m_axi_arid           : std_logic_vector(3 downto 0);
    signal m_axi_arid_os        : std_logic_vector(3 downto 0);
    signal m_axi_arlen          : std_logic_vector(7 downto 0);
    signal m_axi_arsize         : std_logic_vector(2 downto 0);
    signal m_axi_arburst        : std_logic_vector(1 downto 0);
    signal m_axi_rvalid         : std_logic;
    signal m_axi_rlast          : std_logic;
    
    type tCMD_CONV_STATE is (IDLE,CAL_NUM,FIRST_CMD,CAL_NEXT_CMD,APPD_CMD);
    signal cmd_conv_state       : tCMD_CONV_STATE;
    signal cmd_fifo_ready       : std_logic;                                     
    signal cmd_start            : std_logic;
    signal cmd_burst_length     : std_logic_vector(8 downto 0);
    signal cmd_burst_indata     : std_logic_vector(10 downto 0);
    signal ddr_rd_addr          : std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    signal ddr_cmd_total        : std_logic_vector(8 downto 0);
    signal ddr_cmd_cnt          : std_logic_vector(8 downto 0);
    signal appd_cmd_cnt         : std_logic_vector(2 downto 0);
    signal appd_cmd_num         : std_logic_vector(1 downto 0);
    
    -------------------------------------------------------------- 
    -- DDR APP Read Command Control
    -------------------------------------------------------------- 
    constant cCMD_FIFO_DEPTH_LOG2       : integer:=8;
    constant cCMD_FIFO_ALEMPTY_TH       : integer:=5;   -- Must use timing logic, at least be 5. 
    signal cmd_fifo_wen         : std_logic;         
    signal cmd_fifo_wdata       : std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    signal cmd_fifo_ren         : std_logic;  
    signal cmd_fifo_rdata       : std_logic_vector(cAPP_ADDR_WIDTH-1 downto 0);
    signal cmd_fifo_alfull      : std_logic;
    signal cmd_fifo_alempty     : std_logic;
    signal app_rd_req           : std_logic;
    
    -------------------------------------------------------------- 
    -- DDR APP Read Data
    -------------------------------------------------------------- 
    signal cmd_validity         : std_logic;
    signal cmd_validity_vin     : std_logic_vector(0 downto 0);
    signal cmd_validity_vout    : std_logic_vector(0 downto 0);
    signal cmd_val_fifo_alfull  : std_logic;
    signal cmd_val_fifo_empty   : std_logic;
    signal app_rd_dvalid_i      : std_logic;
    signal app_rd_data_i        : std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    signal app_rd_even_num      : std_logic;
    signal app_rd_dvalid        : std_logic;
    signal app_rd_data          : std_logic_vector(cAPP_DATA_WIDTH-1 downto 0);
    
    signal app_rd_dvalid_cnt    : std_logic_vector(1 downto 0);
    signal data_fifo_rst        : std_logic;
    signal data_fifo_wen        : std_logic;  
    signal data_fifo_wdata      : std_logic_vector(gAXI_DW_IN_BYTE*8*4-1 downto 0);
    signal data_fifo_ren        : std_logic;  
    signal data_fifo_rdata      : std_logic_vector(gAXI_DW_IN_BYTE*8*4-1 downto 0);
    signal data_fifo_alfull     : std_logic;
    signal data_fifo_empty      : std_logic;
    
    --------------------------------------------------------------
    -- AXI "R" Interface
    --------------------------------------------------------------
    signal cmd_burst_length_o   : std_logic_vector(10 downto 0);
    signal burst_fifo_ren       : std_logic;  
    signal burst_fifo_full      : std_logic; 
    signal burst_fifo_empty     : std_logic; 
    constant cAXI_DW_VECTOR0    : std_logic_vector(gAXI_DW_IN_BYTE*8-1 downto 0):=(others=>'0');
    type tDATA_RD_STATE is (IDLE,BURST_LEN,READ_DATA,WAIT_DATA,LATCH_DATA,CONV_AXI_DATA,WAIT_FIFO_VALID);
    signal data_rd_state        : tDATA_RD_STATE;
    signal axi_rdata_cnt        : std_logic_vector(8 downto 0); 
    signal axi_4x1_cnt          : std_logic_vector(1 downto 0);
    signal data_fifo_ready      : std_logic;
    signal m_axi_rdata_4x       : std_logic_vector(gAXI_DW_IN_BYTE*8*4-1 downto 0);
    
    --------------------------------------------------------------
    -- Error Detection (for debug)
    --------------------------------------------------------------
    signal err_detection        : std_logic;
    signal err_axi_st_addr      : std_logic;
    signal err_axi_arsize       : std_logic;
    signal err_axi_burst_length : std_logic;
    signal err_sts_clk          : std_logic_vector(7 downto 0);
    signal err_status           : std_logic_vector(7 downto 0);
    signal err_status_q         : std_logic_vector(7 downto 0);
        
--    attribute mark_debug        : string;
 
--    attribute mark_debug of axi_cmd_fifo_wen    : signal is "true";
--    attribute mark_debug of axi_cmd_fifo_alfull : signal is "true";
--    attribute mark_debug of axi_cmd_fifo_ren    : signal is "true";
--    attribute mark_debug of axi_cmd_fifo_empty  : signal is "true";
--    attribute mark_debug of axi_new_cmd         : signal is "true";
--    attribute mark_debug of axi_cmd_state       : signal is "true";
    
--    attribute mark_debug of cmd_conv_state      : signal is "true";
--    attribute mark_debug of cmd_start           : signal is "true";
--    attribute mark_debug of m_axi_arid          : signal is "true";
--    attribute mark_debug of m_axi_arlen         : signal is "true";
--    attribute mark_debug of m_axi_arsize        : signal is "true";
--    attribute mark_debug of m_axi_arburst       : signal is "true";
--    attribute mark_debug of ddr_cmd_total       : signal is "true";
--    attribute mark_debug of ddr_cmd_cnt         : signal is "true";
--    attribute mark_debug of cmd_burst_length    : signal is "true";
--    attribute mark_debug of appd_cmd_cnt        : signal is "true";
--    attribute mark_debug of appd_cmd_num        : signal is "true";
--    attribute mark_debug of cmd_validity        : signal is "true";
--    attribute mark_debug of cmd_fifo_wen        : signal is "true";       
--    attribute mark_debug of cmd_fifo_ren        : signal is "true";     -- app clk
--    attribute mark_debug of cmd_fifo_rdata      : signal is "true";     -- app clk
--    attribute mark_debug of cmd_fifo_alfull     : signal is "true";
--    attribute mark_debug of cmd_fifo_alempty    : signal is "true";     -- app clk
--    attribute mark_debug of app_rd_req          : signal is "true";     -- app clk
    
--    attribute mark_debug of cmd_validity_vin    : signal is "true";
--    attribute mark_debug of cmd_validity_vout   : signal is "true";     -- app clk
--    attribute mark_debug of cmd_val_fifo_alfull : signal is "true";
--    attribute mark_debug of cmd_val_fifo_empty  : signal is "true";     -- app clk
--    attribute mark_debug of app_rd_dvalid_i     : signal is "true";     -- app clk
--    attribute mark_debug of app_rd_dvalid       : signal is "true";     -- app clk
--    attribute mark_debug of app_rd_even_num     : signal is "true";     -- app clk
--    attribute mark_debug of app_rd_dvalid_cnt   : signal is "true";     -- app clk
--    attribute mark_debug of data_fifo_wen       : signal is "true";     -- app clk
--    attribute mark_debug of data_fifo_ren       : signal is "true";
--    attribute mark_debug of data_fifo_alfull    : signal is "true";     -- app clk
--    attribute mark_debug of data_fifo_empty     : signal is "true"; 
    
--    attribute mark_debug of burst_fifo_ren      : signal is "true";    
--    attribute mark_debug of cmd_burst_length_o  : signal is "true";
--    attribute mark_debug of burst_fifo_full     : signal is "true";
--    attribute mark_debug of burst_fifo_empty    : signal is "true";
--    attribute mark_debug of data_rd_state       : signal is "true";
--    attribute mark_debug of axi_rdata_cnt       : signal is "true";
--    attribute mark_debug of axi_4x1_cnt         : signal is "true";
--    attribute mark_debug of data_fifo_ready     : signal is "true"; 
         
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

    ----------------------------------------------------------------------------------------------------------------------------
    -- AXI "AR" Interface
    ----------------------------------------------------------------------------------------------------------------------------
    -- AXI Command FIFO
    axi_cmd_fifo_din(31 downto 0)   <= iM_AXI_ARADDR(31 downto 0);      -- DDR Address Bit = 28b (4Gb per chip), and total 4 chips should have 30b address. therefore 32b iM_AXI_ARADDR is enough. 
    axi_cmd_fifo_din(35 downto 32)  <= iM_AXI_ARID;
    axi_cmd_fifo_din(43 downto 36)  <= iM_AXI_ARLEN;
    axi_cmd_fifo_din(46 downto 44)  <= iM_AXI_ARSIZE;
    axi_cmd_fifo_din(48 downto 47)  <= iM_AXI_ARBURST;
    axi_cmd_fifo_wen                <= iM_AXI_ARVALID and m_axi_arready;
    m_axi_arready                   <= not (axi_cmd_fifo_alfull or reset_axiclk);
    oM_AXI_ARREADY                  <= m_axi_arready;
         
    axi_command_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 49,     
        ALMOST_FULL_OFFSET  => 4,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
    )
    port map(
        iRST            => reset_axiclk,
        iCLK            => iAXI_CLK,
               
        iWR_EN          => axi_cmd_fifo_wen,          
        iWR_DIN         => axi_cmd_fifo_din,
 
        iRD_EN          => axi_cmd_fifo_ren,    
        oRD_DOUT        => axi_cmd_fifo_dout,
        
        oFULL           => open,
        oALMOST_FULL    => axi_cmd_fifo_alfull,
        oEMPTY          => axi_cmd_fifo_empty,
        oALMOST_EMPTY   => open
    );
    sM_AXI_ARADDR   <= axi_cmd_fifo_dout(31 downto 0);
    sM_AXI_ARID     <= axi_cmd_fifo_dout(35 downto 32);
    sM_AXI_ARLEN    <= axi_cmd_fifo_dout(43 downto 36);
    sM_AXI_ARSIZE   <= axi_cmd_fifo_dout(46 downto 44);
    sM_AXI_ARBURST  <= axi_cmd_fifo_dout(48 downto 47);
    
    -- command fetch out
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then
                axi_cmd_fifo_ren<= '0';
                axi_new_cmd     <= '0';
                axi_cmd_state   <= IDLE;
            else
                case axi_cmd_state is
                when IDLE       =>
                                if (axi_cmd_fifo_empty='0') then
                                    axi_cmd_fifo_ren<= '1';
                                    axi_cmd_state   <= NEW_CMD;
                                end if;
                when NEW_CMD    =>
                                axi_cmd_fifo_ren<= '0';
                                axi_new_cmd     <= '1';
                                axi_cmd_state   <= WAIT_DONE;
                when WAIT_DONE  =>
                                if (cmd_start='1') then
                                    axi_cmd_state   <= IDLE;
                                    axi_new_cmd     <= '0';
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
            
    -- AXI Flow Control Mechanism
    -- AXI busrt size : The maximum number of bytes to transfer in each data transfer in a burst.
    --                  The number of bytes in a transfer must be equal to the data bus width.
    --    0b000 1       (not support)
    --    0b001 2       (not support)
    --    0b010 4       (not support)
    --    0b011 8       (for AXI bus is 64b width)
    --    0b100 16
    --    0b101 32      (for AXI bus is 256b width)
    --    0b110 64
    --    0b111 128
    cmd_burst_length<= ('0' & m_axi_arlen) + '1';
    
    -- AXI command conversion: generate DDR read command and address
    cmd_fifo_ready  <= not (cmd_fifo_alfull or cmd_val_fifo_alfull);
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then
                err_detection   <= '0';
                cmd_fifo_wen    <= '0'; 
                cmd_conv_state  <= IDLE;
            else 
                case cmd_conv_state is
                when IDLE       =>  
                                if (axi_new_cmd='1' and burst_fifo_full='0') then
                                    cmd_start       <= '1';
                                    cmd_conv_state  <= CAL_NUM;
                                    if (cDDR_CHIP_NUM=2) then       -- 4 bytes
                                        ddr_rd_addr <= sM_AXI_ARADDR(cAPP_ADDR_WIDTH-1+2 downto 2);
                                    elsif (cDDR_CHIP_NUM=4) then    -- 8 bytes
                                        ddr_rd_addr <= sM_AXI_ARADDR(cAPP_ADDR_WIDTH-1+3 downto 3);
                                    end if;
                                    m_axi_arid      <= sM_AXI_ARID;
                                    m_axi_arlen     <= sM_AXI_ARLEN;
                                    m_axi_arsize    <= sM_AXI_ARSIZE;
                                    m_axi_arburst   <= sM_AXI_ARBURST;
                                end if;
                                cmd_fifo_wen    <= '0';
                when CAL_NUM    =>
                                case conv_integer(cDDR_BURST_RATIO) is
                                when 2  => ddr_cmd_total   <= '0' & cmd_burst_length(8 downto 1);
                                when 4  => ddr_cmd_total   <= "00" & cmd_burst_length(8 downto 2);
                                when 8  => ddr_cmd_total   <= "000" & cmd_burst_length(8 downto 3);
                                when others => ddr_cmd_total<= (others=>'0');
                                end case;
                                cmd_start       <= '0';
                                cmd_conv_state  <= FIRST_CMD;
                when FIRST_CMD  =>
                                err_detection   <= '1';
                                ddr_cmd_cnt     <= ddr_cmd_total;
                                if (cmd_fifo_ready='1') then
                                    cmd_fifo_wen    <= '1';
                                    cmd_validity    <= '1';
                                    cmd_fifo_wdata  <= ddr_rd_addr;
                                    cmd_conv_state  <= CAL_NEXT_CMD;
                                end if;
                when CAL_NEXT_CMD=>
                                if (ddr_cmd_cnt="000000001") then   -- all commands are converted or illegal
                                    cmd_fifo_wen    <= '0';
                                    if (axi_new_cmd='1' or axi_cmd_fifo_ren='1') then   -- next command is available
                                        if (cDDR_BURST_RATIO=2 and ddr_cmd_total(0)='1') then   -- odd commands, append one dummy command for merging into data_fifo_wdata 
                                            appd_cmd_cnt    <= "000";
                                            appd_cmd_num    <= "10";
                                            cmd_conv_state  <= APPD_CMD;
                                        else        -- even commands, no need to append dummy command
                                            appd_cmd_num    <= "00";
                                            cmd_conv_state  <= IDLE;
                                        end if;
                                    else
                                        appd_cmd_cnt    <= conv_std_logic_vector(cCMD_FIFO_ALEMPTY_TH+1,3);   -- should be more than the almost empty threshold of ddr_cmd_fifo_inst
                                        appd_cmd_num    <= "11";
                                        cmd_conv_state  <= APPD_CMD;
                                    end if;
                                elsif (cmd_fifo_ready='1') then
                                    ddr_cmd_cnt     <= ddr_cmd_cnt - '1';
                                    cmd_fifo_wen    <= '1';
                                    cmd_validity    <= '1';
                                    if (m_axi_arburst="00") then    -- fix
                                        cmd_fifo_wdata  <= cmd_fifo_wdata;
                                    else                            -- increase or others
                                        cmd_fifo_wdata  <= cmd_fifo_wdata + "1000"; -- DDR burst length=8, increase the address every time
                                    end if;
                                else
                                    cmd_fifo_wen    <= '0';
                                end if;
                when APPD_CMD   =>  -- appdend extra commands to make sure all the necessary commands could be pushed out
                                -- the number of then appended commands is determinted by the threshold of gALMOST_EMPTY_OFFSET
                                -- if cDDR_BURST_RATIO=2, the number should be at least gALMOST_EMPTY_OFFSET+2
                                -- if cDDR_BURST_RATIO=4, the number should be at least gALMOST_EMPTY_OFFSET+1
                                if (cmd_fifo_ready='1') then
                                    appd_cmd_cnt    <= appd_cmd_cnt - '1';
                                    cmd_fifo_wen    <= '1';
                                    cmd_validity    <= '0';
                                    if (appd_cmd_cnt="000") then
                                        cmd_conv_state  <= IDLE;
                                    end if;
                                else
                                    cmd_fifo_wen    <= '0';
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------------------------------------------------------------------
    -- DDR APP Read Command Control
    ----------------------------------------------------------------------------------------------------------------------------    
    -- DDR Command Buffer
    ddr_cmd_fifo_inst: entity work.async_fifo_firstfall
    generic map(
        gRAM_TYPE               => "block",
        gFIFO_DEPTH_LOG2        => cCMD_FIFO_DEPTH_LOG2,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        gFIFO_WIDTH             => cAPP_ADDR_WIDTH,      
        gALMOST_FULL_OFFSET     => 4,                           -- offset to full status
        gALMOST_EMPTY_OFFSET    => cCMD_FIFO_ALEMPTY_TH         -- offset to empty status
    )
    port map(
        iRST            => reset_axiclk,    -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iAXI_CLK,         
        iWR_EN          => cmd_fifo_wen,          
        iWR_DIN         => cmd_fifo_wdata,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => cmd_fifo_ren,    
        oRD_DOUT        => cmd_fifo_rdata,
        
        oFULL           => open,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => cmd_fifo_alfull,
        oEMPTY          => open,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => cmd_fifo_alempty
    );
    cmd_fifo_ren    <= iAPP_RD_ACK;
    oAPP_RD_ADDR    <= cmd_fifo_rdata;

    -- DDR App Request
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (data_fifo_alfull='1') then  -- the data fifo is almost full, stop request immediately
                app_rd_req  <= '0';
            else
                app_rd_req  <= not cmd_fifo_alempty;
            end if;
        end if;
    end process;
    oAPP_RD_REQ     <= app_rd_req;
    
    ----------------------------------------------------------------------------------------------------------------------------
    -- DDR APP Read Data
    ----------------------------------------------------------------------------------------------------------------------------
    -- filter out the unused appended data
    cmd_validity_vin(0)   <= cmd_validity;
    cmd_validity_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => "distributed",
        FIFO_DEPTH_LOG2         => cCMD_FIFO_DEPTH_LOG2,    -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => 1,      
        ALMOST_FULL_OFFSET      => 4,          -- offset to full status
        ALMOST_EMPTY_OFFSET     => 4           -- offset to empty status
    )
    port map(
        iRST            => reset_axiclk,              -- reset, active high
        
        iWR_CLK         => iAXI_CLK,          
        iWR_EN          => cmd_fifo_wen,           
        iWR_DIN         => cmd_validity_vin,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => iAPP_RD_DVALID,    
        oRD_DOUT        => cmd_validity_vout,
        
        oFULL           => open,                -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => cmd_val_fifo_alfull,
        oEMPTY          => cmd_val_fifo_empty,  -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            app_rd_dvalid_i <= iAPP_RD_DVALID;
            app_rd_data_i   <= iAPP_RD_DATA;
            if (reset_appclk='1') then
                app_rd_dvalid   <= '0';
                app_rd_even_num <= '0';
            elsif (app_rd_dvalid_i='1') then
                if (cmd_validity_vout(0)='1') then
                    app_rd_even_num <= not app_rd_even_num;
                    app_rd_dvalid   <= '1';
                    app_rd_data     <= app_rd_data_i;
                elsif (app_rd_even_num='1' and cDDR_BURST_RATIO=2) then    -- the current command only contains odd ddr burst
                    app_rd_even_num <= '0';
                    app_rd_dvalid   <= '1';         -- append one extra data to push into data fifo
                else
                    app_rd_dvalid   <= '0';
                end if;
            else
                app_rd_dvalid   <= '0';
            end if;
        end if;
    end process;
              
    -- DDR data fifo
    -- !!! the FIFO data width must be 4X of AXI data width
    -- data_fifo should be deep enough to accommodate full cmd_fifo in case rd app_rd_req could not be de-asserted in time.
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (reset_appclk='1') then
                app_rd_dvalid_cnt  <= (others=>'0');
            elsif (app_rd_dvalid='1') then
                app_rd_dvalid_cnt  <= app_rd_dvalid_cnt + '1';
            end if;
        end if;
    end process;
    data_fifo_rst   <= reset_axiclk;
    
    -- data fifo for ratio 2
    ddr_data_fifo_ratio2: if conv_integer(cDDR_BURST_RATIO)=2 generate
    
        process(iAPP_CLK)
        begin
            if (iAPP_CLK'event and iAPP_CLK='1') then
                if (app_rd_dvalid='1') then
                    data_fifo_wen   <= app_rd_dvalid_cnt(0);
                    data_fifo_wdata <= app_rd_data & data_fifo_wdata(gAXI_DW_IN_BYTE*8*4-1 downto gAXI_DW_IN_BYTE*8*2);
                else
                    data_fifo_wen   <= '0';
                end if;
            end if;
        end process;
        
        ddr_data_fifo_inst: entity work.async_fifo_top
        generic map(
            USE_GB_TABLE            => FALSE,                           -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
            RAM_TYPE                => "block",
            FIFO_DEPTH_LOG2         => cCMD_FIFO_DEPTH_LOG2,            -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH              => (gAXI_DW_IN_BYTE*8*4),      
            ALMOST_FULL_OFFSET      => (2**(cCMD_FIFO_DEPTH_LOG2-1)),   -- offset to full status
            ALMOST_EMPTY_OFFSET     => 2                                -- offset to empty status
        )
        port map(
            iRST            => data_fifo_rst,      -- reset, active high
           
            iWR_CLK         => iAPP_CLK,         
            iWR_EN          => data_fifo_wen,          
            iWR_DIN         => data_fifo_wdata,
    
            iRD_CLK         => iAXI_CLK,    
            iRD_EN          => data_fifo_ren,    
            oRD_DOUT        => data_fifo_rdata,
           
            oFULL           => open,
            oALMOST_FULL    => data_fifo_alfull,
            oEMPTY          => data_fifo_empty,
            oALMOST_EMPTY   => open,
           
            oOVERFLOW       => open
        );
    end generate ddr_data_fifo_ratio2;
    
    -- data fifo for ratio 4
    ddr_data_fifo_ratio4: if conv_integer(cDDR_BURST_RATIO)=4 generate
    
        data_fifo_wen   <= app_rd_dvalid;
        data_fifo_wdata <= app_rd_data;
        
        ddr_data_fifo_inst: entity work.async_fifo_top
        generic map(
            USE_GB_TABLE            => FALSE,                       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
            RAM_TYPE                => "block",
            FIFO_DEPTH_LOG2         => (cCMD_FIFO_DEPTH_LOG2+1),    -- fifo_depth = (2**FIFO_DEPTH_LOG2)
            FIFO_WIDTH              => (gAXI_DW_IN_BYTE*8*4),      
            ALMOST_FULL_OFFSET      => (2**cCMD_FIFO_DEPTH_LOG2),   -- offset to full status
            ALMOST_EMPTY_OFFSET     => 2                            -- offset to empty status
        )
        port map(
            iRST            => data_fifo_rst,      -- reset, active high
           
            iWR_CLK         => iAPP_CLK,         
            iWR_EN          => data_fifo_wen,          
            iWR_DIN         => data_fifo_wdata,
    
            iRD_CLK         => iAXI_CLK,    
            iRD_EN          => data_fifo_ren,    
            oRD_DOUT        => data_fifo_rdata,
           
            oFULL           => open,
            oALMOST_FULL    => data_fifo_alfull,
            oEMPTY          => data_fifo_empty,
            oALMOST_EMPTY   => open,
           
            oOVERFLOW       => open
        );
    end generate ddr_data_fifo_ratio4;
    
    ----------------------------------------------------------------------------------------------------------------------------
    -- AXI "R" Interface
    ----------------------------------------------------------------------------------------------------------------------------
    -- buffer for burst length, the signal m_axi_rlast is counted based on cmd_burst_length
    cmd_burst_indata <= m_axi_arid(1 downto 0) & cmd_burst_length;
    axi_burst_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 11,     
        ALMOST_FULL_OFFSET  => 4,           -- offset to full status
        ALMOST_EMPTY_OFFSET => 4            -- offset to empty status
    )
    port map(
        iRST            => reset_axiclk,
        iCLK            => iAXI_CLK,
               
        iWR_EN          => cmd_start,          
        iWR_DIN         => cmd_burst_indata,--cmd_burst_length,
 
        iRD_EN          => burst_fifo_ren,    
        oRD_DOUT        => cmd_burst_length_o,
        
        oFULL           => burst_fifo_full,
        oALMOST_FULL    => open,
        oEMPTY          => burst_fifo_empty,
        oALMOST_EMPTY   => open
    );
    
    -- AXI read data conversion: read data from FIFO and convert to AXI data, meanwhile assert the proper m_axi_rlast signal
    -- !!! the FIFO data width must be 4X of AXI data width
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (reset_axiclk='1') then
                burst_fifo_ren  <= '0';
                data_fifo_ren   <= '0';
                data_rd_state   <= IDLE;
            else
                case data_rd_state is
                when IDLE       =>  
                                if (burst_fifo_empty='0') then  -- axi command was received
                                    burst_fifo_ren  <= '1';
                                    data_rd_state   <= BURST_LEN;
                                end if;
                when BURST_LEN  =>
                                burst_fifo_ren  <= '0';
                                if (data_fifo_empty='0') then   -- new data is ready and converted from DDR
                                    data_rd_state   <= READ_DATA;
                                end if;
                when READ_DATA  =>  
                                m_axi_arid_os <= "00" & cmd_burst_length_o(10 downto 9);
                                axi_rdata_cnt   <= cmd_burst_length_o(8 downto 0);    -- when the data is ready, definitely the cmd_burst_length has been latched.
                                -- if cDDR_BURST_RATIO=2, then there is a case that only reads half DDR burst length (cmd_burst_length=2),
                                -- therefore axi_4x1_cnt should be reset to 1 in this case.
                                if (cmd_burst_length_o(8 downto 0)=conv_std_logic_vector(2,9)) then
                                    axi_4x1_cnt <= "01";
                                else
                                    axi_4x1_cnt <= "11";
                                end if;
                                data_fifo_ren   <= '1';
                                data_rd_state   <= WAIT_DATA;
                when WAIT_DATA  =>
                                data_fifo_ren   <= '0';
                                data_rd_state   <= LATCH_DATA;
                when LATCH_DATA =>
                                m_axi_rvalid    <= '1';
                                m_axi_rdata_4x  <= data_fifo_rdata;
                                data_rd_state   <= CONV_AXI_DATA;
                when CONV_AXI_DATA  =>
                                if (iM_AXI_RREADY='1') then
                                    -- assert m_axi_rlast flag
                                    axi_rdata_cnt   <= axi_rdata_cnt - '1';
                                    if (axi_rdata_cnt=conv_std_logic_vector(2,9)) then  -- meanwhile axi_4x1_cnt should be "01"
                                        m_axi_rlast <= '1';
                                    else
                                        m_axi_rlast <= '0';
                                    end if;
                                    -- 4:1 output counter
                                    axi_4x1_cnt   <= axi_4x1_cnt - '1';
                                    -- read next data
                                    if (axi_4x1_cnt="10" and axi_rdata_cnt(8 downto 2)/="0000000") then
                                        data_fifo_ren   <= not data_fifo_empty;
                                        data_fifo_ready <= not data_fifo_empty;
                                    else
                                        data_fifo_ren   <= '0';
                                    end if;
                                    -- continue the next DDR data
                                    -- if cDDR_BURST_RATIO=4, m_axi_rlast is definitely asserted when axi_4x1_cnt="00"
                                    -- if cDDR_BURST_RATIO=2, m_axi_rlast may be asserted when axi_4x1_cnt="00" or "10"
                                    if (m_axi_rlast='1') then   -- completed
                                        m_axi_rvalid    <= '0';
                                        data_rd_state   <= IDLE;
                                    elsif (axi_4x1_cnt="00") then
                                        if (data_fifo_ready='0') then    -- the data isn't read out in the previous stage
                                            m_axi_rvalid    <= '0';
                                            data_rd_state   <= WAIT_FIFO_VALID;
                                        else
                                            m_axi_rvalid    <= '1';
                                            m_axi_rdata_4x  <= data_fifo_rdata;
                                        end if;
                                    else
                                        m_axi_rvalid    <= '1';
                                        m_axi_rdata_4x  <= cAXI_DW_VECTOR0 & m_axi_rdata_4x(gAXI_DW_IN_BYTE*8*4-1 downto gAXI_DW_IN_BYTE*8);
                                    end if;
                                else
                                    data_fifo_ren   <= '0';
                                end if;
                    when WAIT_FIFO_VALID =>
                                if (data_fifo_empty='0') then   
                                    data_fifo_ren   <= '1';
                                    data_rd_state   <= WAIT_DATA;
                                end if;
                    when others =>
                    end case;
            end if;
        end if;
    end process;
    oM_AXI_RVALID   <= m_axi_rvalid;
    oM_AXI_RLAST    <= m_axi_rlast;
    oM_AXI_RDATA    <= m_axi_rdata_4x(gAXI_DW_IN_BYTE*8-1 downto 0);
    oM_AXI_RID      <= m_axi_arid_os;--m_axi_arid;
    oM_AXI_RRESP    <= "00";
    
    ----------------------------------------------------------------------------------------------------------------------------
    -- Error Detection (for debug)
    ----------------------------------------------------------------------------------------------------------------------------    
    assert (cDDR_CHIP_NUM = 2 or cDDR_CHIP_NUM=4)
    report "DDR Chipsets only supports 2 or 4!"
    severity ERROR;
        
    assert (conv_integer(cDDR_BURST_RATIO) = 2 or conv_integer(cDDR_BURST_RATIO) = 4 or conv_integer(cDDR_BURST_RATIO) = 8)
    report "DDR Data Width and AXI Bus Width doesn't match!"
    severity ERROR;
            
    -- axi address error: the start address should be aligned to DDR data width
    process(iAXI_CLK)
    begin
        if (iAXI_CLK'event and iAXI_CLK='1') then
            if (axi_new_cmd='1') then
                if (cDDR_CHIP_NUM=2 and sM_AXI_ARADDR(1 downto 0)/="00") then       -- should be aligned with 4 bytes
                    err_axi_st_addr <= '1';
                elsif (cDDR_CHIP_NUM=4 and sM_AXI_ARADDR(2 downto 0)/="000") then   -- should be aligned with 8 bytes
                    err_axi_st_addr <= '1';
                else
                    err_axi_st_addr <= '0';
                end if;
            else
                err_axi_st_addr <= '0';
            end if;
        end if;
    end process;
                                        
    -- burst size: should be euqal to AXI data bus width
    err_axi_arsize      <= '0' when err_detection='0' else
                           '1' when (gAXI_DW_IN_BYTE=8 and m_axi_arsize/="011") else
                           '1' when (gAXI_DW_IN_BYTE=16 and m_axi_arsize/="100") else
                           '1' when (gAXI_DW_IN_BYTE=32 and m_axi_arsize/="101") else
                           '1' when (gAXI_DW_IN_BYTE=64 and m_axi_arsize/="110") else
                           '1' when (gAXI_DW_IN_BYTE=128 and m_axi_arsize/="111") else
                           '0';

    -- axi burst length: should be integer times of one DDR burst
    err_axi_burst_length<= '0' when err_detection='0' else
                           '1' when (conv_integer(cDDR_BURST_RATIO) = 2 and cmd_burst_length(0)/='0') else
                           '1' when (conv_integer(cDDR_BURST_RATIO) = 4 and cmd_burst_length(1 downto 0)/="00" ) else 
                           '1' when (conv_integer(cDDR_BURST_RATIO) = 8 and cmd_burst_length(2 downto 0)/="000") else 
                           '0';

    -- Error Latch and output
    err_sts_clk(0)  <= iAXI_CLK;
    err_status(0)   <= err_axi_st_addr;
    err_sts_clk(1)  <= iAXI_CLK;
    err_status(1)   <= err_axi_arsize;
    err_sts_clk(2)  <= iAXI_CLK;
    err_status(2)   <= err_axi_burst_length;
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
