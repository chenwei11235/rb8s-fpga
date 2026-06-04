
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_tx_protocol_packer is
generic(
    gPKT_ETH_ORDER      : std_logic:='1'    -- configure whether PKT data is ETH order, if not, the bus will be re-ordered inner this module
    );
port (
    iSYS_RESET          : in    std_logic;
    iCLIENT_RESET       : in    std_logic;                      -- client request from eth_tx_arbiter
    -- Protocol Interface
    iPKT_CLK            : in    std_logic;
    iPKT_REQ            : in    std_logic;                      -- low-to-high for a request
    iPKT_LENGTH         : in    std_logic_vector(10 downto 0);  -- counted in byte, should be ready before iPKT_REQ is high
    iPKT_WEN            : in    std_logic;
    iPKT_WDATA          : in    std_logic_vector(31 downto 0);
    -- ETH AXIS arbiter interface
    iAXIS_CLK           : in    std_logic;
    iAXIS_FIFO_REN      : in    std_logic;
    oAXIS_FIFO_RDATA    : out   std_logic_vector(69 downto 0);
    oAXIS_REQ           : out   std_logic;
    -- debugs
    oERRORS             : out   std_logic_vector(3 downto 0)
);
end eth_tx_protocol_packer;

architecture RTL of eth_tx_protocol_packer is

    signal reset            : std_logic;
    
    signal pkt_req_d1       : std_logic;
    signal pkt_req_d2       : std_logic;
    signal pkt_req_up       : std_logic;
    signal pkt_length       : std_logic_vector(10 downto 0);
    signal pkt_wdata_num    : std_logic_vector(8 downto 0);
    signal pkt_wdata_cnt    : std_logic_vector(8 downto 0);
    
    signal pkt_wdata        : std_logic_vector(31 downto 0);
    signal pkt_buff_wen     : std_logic;
    signal pkt_buff_wdata   : std_logic_vector(69 downto 0); 
    signal pkt_buff_full    : std_logic;
 
    signal pkt_info_wen     : std_logic;
    signal pkt_info_wdata   : std_logic_vector(0 downto 0);
    signal pkt_info_ren     : std_logic;
    signal pkt_info_full    : std_logic;
    signal pkt_info_empty   : std_logic;
    signal axis_req         : std_logic;
    type tREQ_STATE is (IDLE, WAIT_ACK);
    signal req_state        : tREQ_STATE;
    
    signal client_rst       : std_logic;
    signal errors           : std_logic_vector(3 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of pkt_req_up      : signal is "true";
--    attribute mark_debug of pkt_length      : signal is "true";
--    attribute mark_debug of pkt_wdata_cnt   : signal is "true";
    
--    attribute mark_debug of iPKT_WEN        : signal is "true";
--    attribute mark_debug of iPKT_WDATA      : signal is "true";
--    attribute mark_debug of pkt_buff_wen    : signal is "true";
--    attribute mark_debug of pkt_buff_wdata  : signal is "true";
--    attribute mark_debug of pkt_buff_full   : signal is "true";
     
--    attribute mark_debug of pkt_info_wen    : signal is "true";
--    attribute mark_debug of pkt_info_ren    : signal is "true";
--    attribute mark_debug of pkt_info_full   : signal is "true";
--    attribute mark_debug of pkt_info_empty  : signal is "true";
--    attribute mark_debug of axis_req        : signal is "true";
--    attribute mark_debug of req_state       : signal is "true";
--    attribute mark_debug of iAXIS_FIFO_REN  : signal is "true";
--    attribute mark_debug of oAXIS_FIFO_RDATA: signal is "true";
    
--    attribute mark_debug of client_rst      : signal is "true";
--    attribute mark_debug of status_irq      : signal is "true";

begin
    
    reset   <= iSYS_RESET or iCLIENT_RESET;
    
    --------------------------------------------------------------
    -- Write Side
    --------------------------------------------------------------
    process(iPKT_CLK)
    begin
        if (iPKT_CLK'event and iPKT_CLK='1') then
            pkt_req_d1  <= iPKT_REQ;
            pkt_req_d2  <= pkt_req_d1;
            pkt_req_up  <= pkt_req_d1 and (not pkt_req_d2);
            if (pkt_req_up='1') then
                pkt_length  <= iPKT_LENGTH;
            end if;
        end if;
    end process;
    pkt_wdata_num   <= pkt_length(10 downto 2) when pkt_length(1 downto 0)="00" else (pkt_length(10 downto 2) + '1');

    process(iPKT_CLK)
    begin
        if (iPKT_CLK'event and iPKT_CLK='1') then
            if (pkt_req_up='1') then
                pkt_wdata_cnt   <= conv_std_logic_vector(1,9);
            elsif (iPKT_WEN='1') then
                pkt_wdata_cnt   <= pkt_wdata_cnt + '1';
            end if;
        end if;
    end process;
    
    pkt_wdata   <= (iPKT_WDATA(7 downto 0) & iPKT_WDATA(15 downto 8) & iPKT_WDATA(23 downto 16) & iPKT_WDATA(31 downto 24))  when gPKT_ETH_ORDER='0' else iPKT_WDATA; 
    process(iPKT_CLK)
    begin
        if (iPKT_CLK'event and iPKT_CLK='1') then
            if (pkt_req_up='1') then    -- header for eth_tx_arbiter
                pkt_buff_wen    <= '1';
                pkt_buff_wdata(69 downto 68)<= "01";
                pkt_buff_wdata(67 downto 8) <= (others=>'0'); 
                if (iPKT_LENGTH(2 downto 0)="000") then
                    pkt_buff_wdata(7 downto 0)  <= iPKT_LENGTH(10 downto 3);
                else
                    pkt_buff_wdata(7 downto 0)  <= iPKT_LENGTH(10 downto 3) + '1';
                end if;
            elsif (iPKT_WEN='1') then
                if (pkt_wdata_cnt=pkt_wdata_num) then   -- the last data
                    pkt_buff_wen    <= '1';
                    pkt_buff_wdata(69 downto 68)<= "11";
                    pkt_buff_wdata(67)          <= '1';     -- tlast
                    pkt_buff_wdata(66 downto 64)<= (pkt_length(2 downto 0) - '1');  -- tkeep
                    if (pkt_wdata_cnt(0)='1') then
                        pkt_buff_wdata(31 downto 0) <= pkt_wdata;
                    end if;
                    if (pkt_wdata_cnt(0)='0') then
                        pkt_buff_wdata(63 downto 32)<= pkt_wdata;
                    end if;
                else
                    pkt_buff_wen    <= not pkt_wdata_cnt(0);
                    pkt_buff_wdata(69 downto 68)<= "11";
                    pkt_buff_wdata(67)          <= '0';     -- tlast
                    pkt_buff_wdata(66 downto 64)<= "111";   -- tkeep
                    if (pkt_wdata_cnt(0)='1') then
                        pkt_buff_wdata(31 downto 0) <= pkt_wdata;
                    end if;
                    if (pkt_wdata_cnt(0)='0') then
                        pkt_buff_wdata(63 downto 32)<= pkt_wdata;
                    end if;
                end if;
            else
                pkt_buff_wen    <= '0';
            end if;
        end if;
    end process;
             
    --------------------------------------------------------------
    -- Buffer
    --------------------------------------------------------------  
    pkt_data_buffer: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,
        RAM_TYPE                => "block",
        FIFO_DEPTH_LOG2         => 8,
        FIFO_WIDTH              => 70,
        ALMOST_FULL_OFFSET      => 8,
        ALMOST_EMPTY_OFFSET     => 4
    )
    port map(
        iRST            => reset,       -- reset, active high
        
        iWR_CLK         => iPKT_CLK,          
        iWR_EN          => pkt_buff_wen,       
        iWR_DIN         => pkt_buff_wdata,
    
        iRD_CLK         => iAXIS_CLK,  
        iRD_EN          => iAXIS_FIFO_REN,    
        oRD_DOUT        => oAXIS_FIFO_RDATA,
        
        oFULL           => pkt_buff_full,
        oALMOST_FULL    => open,
        oEMPTY          => open,
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
 
    --------------------------------------------------------------
    -- Request Control
    --------------------------------------------------------------      
    process(iPKT_CLK)
    begin
        if (iPKT_CLK'event and iPKT_CLK='1') then
            if (iPKT_WEN='1' and pkt_wdata_cnt=pkt_wdata_num) then
                pkt_info_wen    <= '1';
            else
                pkt_info_wen    <= '0';
            end if;
        end if;
    end process;
    pkt_info_wdata(0)   <= '0';    -- no used
           
    pkt_info_buffer: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,
        RAM_TYPE                => "distributed",
        FIFO_DEPTH_LOG2         => 3,
        FIFO_WIDTH              => 1,
        ALMOST_FULL_OFFSET      => 2,
        ALMOST_EMPTY_OFFSET     => 2
    )
    port map(
        iRST            => reset,       -- reset, active high
        
        iWR_CLK         => iPKT_CLK,          
        iWR_EN          => pkt_info_wen,       
        iWR_DIN         => pkt_info_wdata,
    
        iRD_CLK         => iAXIS_CLK,  
        iRD_EN          => pkt_info_ren,    
        oRD_DOUT        => open,
        
        oFULL           => pkt_info_full,
        oALMOST_FULL    => open,
        oEMPTY          => pkt_info_empty,
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (reset='1') then
                axis_req    <= '0';
                req_state   <= IDLE;
            else
                case req_state is
                when IDLE   =>
                                if (pkt_info_empty='0') then
                                    axis_req    <= '1';
                                    pkt_info_ren<= '1';
                                    req_state   <= WAIT_ACK;
                                else
                                    axis_req    <= '0';
                                    pkt_info_ren<= '0';
                                    req_state   <= IDLE;
                                end if;
                when WAIT_ACK   =>
                                pkt_info_ren    <= '0';
                                if (iAXIS_FIFO_REN='1') then
                                    req_state   <= IDLE;
                                    axis_req    <= '0';
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    oAXIS_REQ   <= axis_req;
    
    --------------------------------------------------------------
    -- Info
    --------------------------------------------------------------
    -- when client_rst is asserted, it indicates the data isn't correct in the pkt_data_buffer
    process(iCLIENT_RESET,iPKT_CLK)
    begin
        if (iCLIENT_RESET='1') then
            client_rst  <= '1';
        elsif (iPKT_CLK'event and iPKT_CLK='1') then
            if (client_rst='1') then
                client_rst  <= '0';
            end if;
        end if;
    end process;
    process(iSYS_RESET,iPKT_CLK)
    begin
        if (iSYS_RESET='1') then
            errors(0)   <= '0';
        elsif (iPKT_CLK'event and iPKT_CLK='1') then
            if (client_rst='1') then
                errors(0)   <= '1';
            end if;
        end if;
    end process;
    
    -- when pkt_buff_full or pkt_info_full is asserted, it indicates the bandwidth is not enough
    process(iSYS_RESET,iPKT_CLK)
    begin
        if (iSYS_RESET='1') then
            errors(1)   <= '0';
        elsif (iPKT_CLK'event and iPKT_CLK='1') then
            if (pkt_buff_wen='1' and pkt_buff_full='1') then
                errors(1)   <= '1';
            end if;
        end if;
    end process;

    process(iSYS_RESET,iPKT_CLK)
    begin
        if (iSYS_RESET='1') then
            errors(2)   <= '0';
        elsif (iPKT_CLK'event and iPKT_CLK='1') then
            if (pkt_info_wen='1' and pkt_info_full='1') then
                errors(2)   <= '1';
            end if;
        end if;
    end process;
    oERRORS <= errors;
    
end RTL;





