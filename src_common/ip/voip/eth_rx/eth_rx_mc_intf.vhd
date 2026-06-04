
--*******************************************************************************************************************
--  Description:
--      eth interface for micro-controller
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_mc_intf is
port (
    iSYS_RESET      : in    std_logic;                      
    -- ETH Packets
    iAXIS_CLK       : in    std_logic;
    iETH_PKT_VALID  : in    std_logic;
    iETH_PKT_DATA   : in    std_logic_vector(63 downto 0);
    iETH_PKT_LENGTH : in    std_logic_vector(10 downto 0);  -- entire eth packet length counted in bytes
    iETH_PKT_FLAG   : in    std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    -- MC Interface
    iMC_RST         : in    std_logic;                      -- this reset should be controlled by MC as well, to clear the FIFO once oMC_PKT_ERROR are asserted
    iMC_CLK         : in    std_logic;
    oMC_PKT_READY   : out   std_logic;
    oMC_PKT_LENGTH  : out   std_logic_vector(10 downto 0);  -- entire eth packet length counted in bytes
    iMC_PKT_ACK     : in    std_logic;                       -- one-clock high to indicates reading is completed
    iMC_PKT_REN     : in    std_logic;                       -- one-clock high
    oMC_PKT_RDATA   : out   std_logic_vector(31 downto 0);  -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
    oMC_PKT_ERROR   : out   std_logic_vector(3 downto 0)    -- b0: packet start flag error; b1: buffer full error
);
end eth_rx_mc_intf;

architecture RTL of eth_rx_mc_intf is
    
    signal sys_reset_in         : std_logic;
    signal mc_reset_in          : std_logic;
    signal reset                : std_logic;
    
    signal eth_pkt_valid_d1     : std_logic;
    signal eth_pkt_valid_up     : std_logic;
    signal pktinfo_buff_wen     : std_logic;
    signal pktinfo_buff_wdata   : std_logic_vector(10 downto 0);
    signal pktinfo_buff_ren     : std_logic;
    signal pktinfo_buff_rdata   : std_logic_vector(10 downto 0);
    signal pktinfo_buff_full    : std_logic;
    signal pktinfo_buff_empty   : std_logic;
    type tREADY_STATE is (IDLE,WAIT_INFO,ASST_READY,WAIT_ACK);
    signal ready_state          : tREADY_STATE;
    signal pkt_ready            : std_logic;
    signal pkt_length           : std_logic_vector(10 downto 0);

    signal pkt_buff_wen         : std_logic;
    signal pkt_buff_wdata       : std_logic_vector(65 downto 0);
    signal pkt_buff_ren         : std_logic;
    signal pkt_buff_rdata       : std_logic_vector(65 downto 0);
    signal pkt_buff_full        : std_logic;
    signal pkt_buff_empty       : std_logic;
    type tREAD_STATE is (IDLE,WAIT_DATA,LATCH_DATA,WAIT_SEC_RD);
    signal read_state           : tREAD_STATE;
    signal read_pol             : std_logic;
    signal wait_first           : std_logic;
    signal pkt_error            : std_logic;
    signal pkt_rdata            : std_logic_vector(31 downto 0);
    
    signal buff_full_err        : std_logic;

--    attribute mark_debug    : string;
--    attribute mark_debug of iETH_PKT_VALID      : signal is "true";
--    attribute mark_debug of iETH_PKT_DATA       : signal is "true";
--    attribute mark_debug of iETH_PKT_LENGTH     : signal is "true";
--    attribute mark_debug of iETH_PKT_FLAG       : signal is "true";
    
--    attribute mark_debug of pktinfo_buff_wen    : signal is "true";    
--    attribute mark_debug of pktinfo_buff_wdata  : signal is "true";
--    attribute mark_debug of pktinfo_buff_ren    : signal is "true";
--    attribute mark_debug of pktinfo_buff_rdata  : signal is "true";
--    attribute mark_debug of pktinfo_buff_full   : signal is "true";
--    attribute mark_debug of pktinfo_buff_empty  : signal is "true";
    
--    attribute mark_debug of pkt_buff_ren        : signal is "true";
--    attribute mark_debug of pkt_buff_rdata      : signal is "true";
--    attribute mark_debug of pkt_buff_full       : signal is "true";
--    attribute mark_debug of pkt_buff_empty      : signal is "true";
                
--    attribute mark_debug of read_state          : signal is "true";
--    attribute mark_debug of read_pol            : signal is "true";
--    attribute mark_debug of wait_first          : signal is "true";
        
begin

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            sys_reset_in    <= iSYS_RESET;
            mc_reset_in     <= iMC_RST;
            if (sys_reset_in='1' or mc_reset_in='1') then
                reset   <= '1';
            elsif (iETH_PKT_VALID='0') then
                reset   <= '0';
            end if;
        end if;
    end process;
    
    --------------------------------------------------------------
    -- Request Control
    --------------------------------------------------------------    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            eth_pkt_valid_d1    <= iETH_PKT_VALID;
            eth_pkt_valid_up    <= iETH_PKT_VALID and (not eth_pkt_valid_d1);
        end if;
    end process;
   
    pktinfo_buff_wen    <= eth_pkt_valid_up;
    pktinfo_buff_wdata  <= iETH_PKT_LENGTH;
    pkt_info_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 4,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 11,     
        ALMOST_FULL_OFFSET  => 2,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 2        -- offset to empty status
        )
    port map(
        iRST            => reset,       -- reset, active high
       
        iWR_CLK         => iAXIS_CLK,       
        iWR_EN          => pktinfo_buff_wen,       
        iWR_DIN         => pktinfo_buff_wdata,
       
        iRD_CLK         => iMC_CLK,
        iRD_EN          => pktinfo_buff_ren,
        oRD_DOUT        => pktinfo_buff_rdata,
       
        oFULL           => pktinfo_buff_full,
        oALMOST_FULL    => open,
        oEMPTY          => pktinfo_buff_empty,
        oALMOST_EMPTY   => open,
       
        oOVERFLOW       => open
    );
   
    process(reset,iMC_CLK)
    begin
        if (reset='1') then
            ready_state <= IDLE;
            pkt_ready   <= '0';
        elsif (iMC_CLK'event and iMC_CLK='1') then
            case ready_state is
            when IDLE       =>  
                            if (pktinfo_buff_empty='0') then
                                pktinfo_buff_ren<= '1';
                                ready_state     <= WAIT_INFO;
                            end if;
                            pkt_ready   <= '0';
            when WAIT_INFO  =>
                            pktinfo_buff_ren<= '0';
                            ready_state     <= ASST_READY;
            when ASST_READY =>
                            pkt_ready   <= '1';
                            pkt_length  <= pktinfo_buff_rdata;
                            ready_state <= WAIT_ACK;
            when WAIT_ACK   =>
                            if (iMC_PKT_ACK='1') then
                                pkt_ready   <= '0';
                                ready_state <= IDLE;
                            end if;
            when others     =>
            end case;
        end if;
    end process;
    oMC_PKT_READY   <= pkt_ready;
    oMC_PKT_LENGTH  <= pkt_length;
       
    --------------------------------------------------------------
    -- Data Buffer
    --------------------------------------------------------------     
    pkt_buff_wen    <= iETH_PKT_VALID;       
    pkt_buff_wdata  <= iETH_PKT_FLAG & iETH_PKT_DATA;
    
    pkt_data_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 66,     
        ALMOST_FULL_OFFSET  => 4,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 6        -- offset to empty status
    )
    port map(
        iRST            => reset,       -- reset, active high
        
        iWR_CLK         => iAXIS_CLK,       
        iWR_EN          => pkt_buff_wen,       
        iWR_DIN         => pkt_buff_wdata,
        
        iRD_CLK         => iMC_CLK,
        iRD_EN          => pkt_buff_ren,   
        oRD_DOUT        => pkt_buff_rdata,
        
        oFULL           => pkt_buff_full,
        oALMOST_FULL    => open,
        oEMPTY          => pkt_buff_empty,
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
    
    pkt_buff_ren    <= iMC_PKT_REN and (not read_pol);
    process(reset,iMC_CLK)
    begin
        if (reset='1') then
            read_state  <= IDLE;
            read_pol    <= '0';
            wait_first  <= '1';
            pkt_error   <= '0';
        elsif (iMC_CLK'event and iMC_CLK='1') then
            if (iMC_PKT_ACK='1') then
                read_state  <= IDLE;
                read_pol    <= '0';
                wait_first  <= '1';
            else
                case read_state is
                when IDLE       =>
                                if (iMC_PKT_REN='1') then
                                    read_state  <= WAIT_DATA;
                                    read_pol    <= '1';
                                end if;
                when WAIT_DATA  =>
                                read_state  <= LATCH_DATA;
                when LATCH_DATA =>
                                pkt_rdata   <= pkt_buff_rdata(31 downto 0);
                                read_state  <= WAIT_SEC_RD;
                                if (wait_first='1') then
                                    wait_first  <= '0';
                                    pkt_error   <= not pkt_buff_rdata(64);
                                end if;
                when WAIT_SEC_RD=>
                                if (iMC_PKT_REN='1') then
                                    pkt_rdata   <= pkt_buff_rdata(63 downto 32);
                                    read_pol    <= '0';
                                    read_state  <= IDLE;
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    oMC_PKT_RDATA       <= pkt_rdata;
    oMC_PKT_ERROR(0)    <= pkt_error;

    --------------------------------------------------------------
    -- Buffer Error
    --------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (reset='1') then
                buff_full_err   <= '0';
            elsif (pktinfo_buff_full='1' or pkt_buff_full='1') then
                buff_full_err   <= '1';
            end if;
        end if;
    end process;
    oMC_PKT_ERROR(1)    <= buff_full_err;
    
    oMC_PKT_ERROR(2)    <= '0';
    oMC_PKT_ERROR(3)    <= '0';
    
end RTL;





