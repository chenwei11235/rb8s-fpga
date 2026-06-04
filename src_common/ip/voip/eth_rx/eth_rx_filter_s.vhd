
--*******************************************************************************************************************
--  Description:
--      ETH Packet filter based on length only
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/07/10  ligx        extended pkt_miss_rst width to 5 clocks for reset fifo reliably
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_filter_s is
port (
    iSYS_RESET      : in    std_logic;
    -- AXIS Interface
    iAXIS_CLK       : in    std_logic;
    iAXIS_RX_TVALID : in    std_logic;
    iAXIS_RX_DATA   : in    std_logic_vector(63 downto 0);
    iAXIS_RX_TKEEP  : in    std_logic_vector(7 downto 0);
    iAXIS_RX_TLAST  : in    std_logic;
    -- Filtered Output
    oETH_PKT_VALID  : out   std_logic;
    oETH_PKT_DATA   : out   std_logic_vector(63 downto 0);
    oETH_PKT_LENGTH : out   std_logic_vector(10 downto 0);  -- entire eth packet length counted in bytes
    oETH_PKT_FLAG   : out   std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    -- Filter Parameters
    iMAX_PKT_LENGTH : in    std_logic_vector(10 downto 0);  -- packet length counted in byte
    -- Info
    oPKT_ACTIVE_NUM : out   std_logic_vector(15 downto 0);  -- indicate the active packet number after filter
    oPKT_RST_NUM    : out   std_logic_vector(15 downto 0);  -- indicate the reset amount due to unexpected conditions
    -- Debugs
    oDEBUG_OUT      : out   std_logic_vector(7 downto 0)
);
end eth_rx_filter_s;

architecture RTL of eth_rx_filter_s is
    
    signal sys_rst_in           : std_logic;
    signal sys_reset            : std_logic;
    
    signal pkt_data_cnt         : std_logic_vector(8 downto 0);
    signal pkt_len_in_byte      : std_logic_vector(10 downto 0);
    signal pkt_end              : std_logic;
    signal pkt_end_d1           : std_logic;
    signal pkt_jumbo            : std_logic;
    signal jumbo_rst            : std_logic;
    signal pkt_data_start       : std_logic;

    signal pkt_buff_rst         : std_logic;
    signal pkt_buff_wen         : std_logic;
    signal pkt_buff_wdata       : std_logic_vector(65 downto 0);
    signal pkt_buff_ren         : std_logic;  
    signal pkt_buff_rdata       : std_logic_vector(65 downto 0);
    signal pkt_buff_full        : std_logic; 
    signal pkt_buff_empty       : std_logic; 
    signal pkt_buff_over        : std_logic; 
    
    signal pkt_good_size        : std_logic; 
    signal pkt_good             : std_logic; 
    signal pktinfo_buff_wen     : std_logic; 
    signal pktinfo_buff_wdata   : std_logic_vector(11 downto 0);
    signal pktinfo_buff_ren     : std_logic; 
    signal pktinfo_buff_rdata   : std_logic_vector(11 downto 0);
    signal pktinfo_buff_full    : std_logic; 
    signal pktinfo_buff_empty   : std_logic; 
    signal pktinfo_buff_over    : std_logic; 

    type tBUFF_OUT_STATE is (IDLE,WAIT_PKT_INFO,LATCH_PKT_INFO,READ_PKT_DATA);
    signal buff_out_state       : tBUFF_OUT_STATE;
    signal pkt_good_out         : std_logic; 
    signal pkt_len_in_byte_out  : std_logic_vector(10 downto 0);
    signal pkt_data_out_cnt     : std_logic_vector(7 downto 0);
    signal pkt_buff_ren_d1      : std_logic;
    signal pkt_good_out_d1      : std_logic;
    
    signal pkt_buff_ren_d2      : std_logic;
    signal pkt_header_ok        : std_logic;
    signal pkt_miss_det         : std_logic;
    signal pkt_miss_rst         : std_logic;
    signal pkt_miss_rst_d0      : std_logic;
    signal pkt_miss_rst_d1      : std_logic;
    signal pkt_miss_rst_d2      : std_logic;
    signal pkt_miss_rst_d3      : std_logic;
    signal pkt_active_num       : std_logic_vector(15 downto 0);
    signal pkt_miss_rst_num     : std_logic_vector(15 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of pkt_data_cnt        : signal is "true";
--    attribute mark_debug of pkt_len_in_byte     : signal is "true";
--    attribute mark_debug of pkt_end             : signal is "true";
--    attribute mark_debug of pkt_end_d1          : signal is "true";
--    attribute mark_debug of pkt_jumbo           : signal is "true";
--    attribute mark_debug of pkt_data_start      : signal is "true";
    
--    attribute mark_debug of pkt_buff_wen        : signal is "true";
--    attribute mark_debug of pkt_buff_wdata      : signal is "true";
--    attribute mark_debug of pkt_buff_ren        : signal is "true";  
--    attribute mark_debug of pkt_buff_rdata      : signal is "true";
--    attribute mark_debug of pkt_buff_full       : signal is "true"; 
--    attribute mark_debug of pkt_buff_empty      : signal is "true"; 
        
--    attribute mark_debug of pkt_good            : signal is "true"; 
--    attribute mark_debug of pktinfo_buff_wen    : signal is "true"; 
--    attribute mark_debug of pktinfo_buff_wdata  : signal is "true";
--    attribute mark_debug of pktinfo_buff_ren    : signal is "true"; 
--    attribute mark_debug of pktinfo_buff_rdata  : signal is "true";
--    attribute mark_debug of pktinfo_buff_empty  : signal is "true"; 
--    attribute mark_debug of pktinfo_buff_over   : signal is "true"; 
    
--    attribute mark_debug of buff_out_state      : signal is "true";
--    attribute mark_debug of pkt_good_out        : signal is "true"; 
--    attribute mark_debug of pkt_len_in_byte_out : signal is "true";
--    attribute mark_debug of pkt_data_out_cnt    : signal is "true";
--    attribute mark_debug of pkt_buff_ren_d1     : signal is "true"; 
--    attribute mark_debug of pkt_good_out_d1     : signal is "true";
    
--    attribute mark_debug of pkt_header_ok       : signal is "true";
--    attribute mark_debug of pkt_miss_rst        : signal is "true";
--    attribute mark_debug of pkt_miss_det        : signal is "true";
    
--    attribute mark_debug of pkt_active_num      : signal is "true";
--    attribute mark_debug of pkt_miss_rst_num    : signal is "true";
    
--    attribute mark_debug of oETH_PKT_VALID      : signal is "true";
--    attribute mark_debug of oETH_PKT_DATA       : signal is "true";
--    attribute mark_debug of oETH_PKT_LENGTH     : signal is "true";
--    attribute mark_debug of oETH_PKT_FLAG       : signal is "true";
    
--    attribute mark_debug of iAXIS_RX_TVALID     : signal is "true";
--    attribute mark_debug of iAXIS_RX_DATA       : signal is "true";
--    attribute mark_debug of iAXIS_RX_TKEEP      : signal is "true";
--    attribute mark_debug of iAXIS_RX_TLAST      : signal is "true";
    
begin

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iSYS_RESET='1' or pkt_miss_rst='1') then
                sys_rst_in  <= '1';
            elsif (iAXIS_RX_TVALID='0') then
                sys_rst_in  <= '0';
            end if;
        end if;
    end process;
--    sys_reset   <= sys_rst_in or pkt_miss_rst; 
    sys_reset   <= sys_rst_in; 
    
    --------------------------------------------------------------
    -- Packet Receiver
    --------------------------------------------------------------
    -- assume the packet length is shorter than 2048 bytes, therefore the data number should be shorter than 256
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_reset='1') then
                pkt_data_cnt    <= conv_std_logic_vector(0,9);
            elsif (iAXIS_RX_TVALID='1') then
                if (iAXIS_RX_TLAST='1') then
                    pkt_data_cnt    <= conv_std_logic_vector(0,9);
                    case iAXIS_RX_TKEEP is
                    when "00000001" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0001";
                    when "00000011" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0010";
                    when "00000111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0011";
                    when "00001111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0100";
                    when "00011111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0101";
                    when "00111111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0110";
                    when "01111111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "0111";
                    when "11111111" =>  pkt_len_in_byte <= (pkt_data_cnt(7 downto 0) & "000") + "1000";
                    when others =>
                    end case;
                else
                    if (pkt_data_cnt(8)='0') then
                        pkt_data_cnt    <= pkt_data_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iAXIS_RX_TVALID='1' and iAXIS_RX_TLAST='1') then
                pkt_end     <= '1';
                jumbo_rst   <= pkt_data_cnt(8);
                pkt_jumbo   <= pkt_data_cnt(8);
            else
                pkt_end     <= '0';
                jumbo_rst   <= '0';
            end if;
            pkt_end_d1  <= pkt_end;
        end if;
    end process;

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_reset='1' or (iAXIS_RX_TVALID='1' and iAXIS_RX_TLAST='1')) then
                pkt_data_start  <= '1';
            elsif (iAXIS_RX_TVALID='1' and iAXIS_RX_TLAST='0') then
                pkt_data_start  <= '0';
            end if;
            pkt_buff_wen    <= (not sys_reset) and iAXIS_RX_TVALID;
            pkt_buff_wdata  <= iAXIS_RX_TLAST & pkt_data_start & iAXIS_RX_DATA;
        end if;
    end process;
    
    -- jumbo packet would be filtered
    pkt_buff_rst    <= sys_reset or jumbo_rst;
    pkt_data_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 66,     
        ALMOST_FULL_OFFSET  => 4,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 6        -- offset to empty status
    )
    port map(
        iRST            => pkt_buff_rst,    -- reset, active high
        iCLK            => iAXIS_CLK, 
               
        iWR_EN          => pkt_buff_wen,       
        iWR_DIN         => pkt_buff_wdata,
 
        iRD_EN          => pkt_buff_ren,   
        oRD_DOUT        => pkt_buff_rdata,
        
        oFULL           => pkt_buff_full,
        oALMOST_FULL    => open,
        oEMPTY          => pkt_buff_empty,
        oALMOST_EMPTY   => open
    );
    -- data buffer could be overflowed if received jumbo packet
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_buff_rst='1') then
                pkt_buff_over   <= '0';
            elsif (pkt_buff_wen='1' and pkt_buff_full='1') then
                pkt_buff_over   <= '1';
            end if;
        end if;
    end process;
    
    --------------------------------------------------------------
    -- Packet Filter
    --------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_end='1') then    
                if (pkt_len_in_byte<iMAX_PKT_LENGTH) then
                    pkt_good_size   <= '1';
                else
                    pkt_good_size   <= '0';
                end if;
            end if;
        end if;
    end process;
               
    --------------------------------------------------------------
    -- Packet Info Buffer
    --------------------------------------------------------------
    pkt_good    <= pkt_good_size;
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_miss_rst='1') then
                pktinfo_buff_wen    <= '0';
                pktinfo_buff_wdata  <= (others=>'0');
            elsif (pkt_end_d1='1' and pkt_jumbo='0') then  -- for jumbo packet, don't write the info packet because the data fifo will be reset
                pktinfo_buff_wen    <= '1';
                pktinfo_buff_wdata  <= pkt_good & pkt_len_in_byte;
            else
                pktinfo_buff_wen    <= '0';
            end if;
        end if;
    end process;
    
    -- note: the depth of pkt_info_fifo should be properly considered,
    --       because once there is a huge packet received, and then in sequency many short packets arrives,
    --       then although pkt_data_fifo is good, pkt_info_fifo may be overlowed.
    pkt_info_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 4,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 12,     
        ALMOST_FULL_OFFSET  => 2,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 2        -- offset to empty status
    )
    port map(
        iRST            => sys_reset,   -- reset, active high
        iCLK            => iAXIS_CLK, 
               
        iWR_EN          => pktinfo_buff_wen,       
        iWR_DIN         => pktinfo_buff_wdata,
 
        iRD_EN          => pktinfo_buff_ren,
        oRD_DOUT        => pktinfo_buff_rdata,
        
        oFULL           => pktinfo_buff_full,
        oALMOST_FULL    => open,
        oEMPTY          => pktinfo_buff_empty,
        oALMOST_EMPTY   => open
    );
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_reset='1') then
                pktinfo_buff_over   <= '0';
            elsif (pktinfo_buff_wen='1' and pktinfo_buff_full='1') then
                pktinfo_buff_over   <= '1';
            end if;
        end if;
    end process;

    --------------------------------------------------------------
    -- Buffer Out Control
    --------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_reset='1') then
                buff_out_state  <= IDLE;
                pkt_buff_ren    <= '0';
                pkt_data_out_cnt<= (others=>'0');
                pktinfo_buff_ren<= '0';
            else
                case buff_out_state is
                when IDLE   =>  
                                if (pktinfo_buff_empty='0') then
                                    pktinfo_buff_ren    <= '1';
                                    buff_out_state      <= WAIT_PKT_INFO;
                                end if;
                when WAIT_PKT_INFO  =>
                                pktinfo_buff_ren    <= '0';
                                buff_out_state      <= LATCH_PKT_INFO;
                when LATCH_PKT_INFO =>
                                pkt_buff_ren        <= '1';
                                pkt_good_out        <= pktinfo_buff_rdata(11);
                                pkt_len_in_byte_out <= pktinfo_buff_rdata(10 downto 0);
                                if (pktinfo_buff_rdata(2 downto 0)="000") then
                                    pkt_data_out_cnt    <= pktinfo_buff_rdata(10 downto 3);
                                else
                                    pkt_data_out_cnt    <= pktinfo_buff_rdata(10 downto 3) + '1';
                                end if;
                                buff_out_state      <= READ_PKT_DATA;
                when READ_PKT_DATA  =>
                                pkt_data_out_cnt    <= pkt_data_out_cnt - '1';
                                if (pkt_data_out_cnt="00000001") then
                                    pkt_buff_ren    <= '0';
                                    pktinfo_buff_ren<= '0';
                                    if (pktinfo_buff_ren='1') then
                                        buff_out_state  <= LATCH_PKT_INFO;
                                    else
                                        buff_out_state  <= IDLE;
                                    end if;
                                end if;
                                if (pkt_data_out_cnt="00000010") then
                                    if (pktinfo_buff_empty='0') then
                                        pktinfo_buff_ren    <= '1';
                                    end if;
                                end if;
                when others     =>
                end case;   
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            pkt_buff_ren_d1 <= pkt_buff_ren;
            pkt_good_out_d1 <= pkt_good_out;
            
            if (pkt_buff_ren_d1='1') then
                oETH_PKT_VALID  <= pkt_good_out_d1;
                oETH_PKT_DATA   <= pkt_buff_rdata(63 downto 0);
                oETH_PKT_FLAG   <= pkt_buff_rdata(65 downto 64);
            else
                oETH_PKT_VALID  <= '0';
            end if;
            if (pkt_buff_ren_d1='0' and pkt_buff_ren='1') then
               oETH_PKT_LENGTH  <= pkt_len_in_byte_out;
            end if;
        end if;
    end process;

    --------------------------------------------------------------
    -- Error State Detection
    --------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            pkt_buff_ren_d2 <= pkt_buff_ren_d1;
            if (pkt_buff_ren_d1='1' and pkt_buff_ren_d2='0') then   -- first data
                pkt_header_ok   <= pkt_buff_rdata(64);
            end if;
            
            if (sys_reset='1') then
                pkt_miss_det    <= '0';
            elsif (pkt_buff_ren_d1='1' and pkt_buff_ren_d2='0') then    -- mask the pkt_miss_rst until the first pkt_header_ok is read out
                pkt_miss_det    <= '1';
            end if;            
               
            if (iAXIS_RX_TVALID='1' and iAXIS_RX_TLAST='1') then
                pkt_miss_rst_d0 <= (not pkt_header_ok) and pkt_miss_det;
            else
                pkt_miss_rst_d0 <= '0';
            end if;
            
            pkt_miss_rst_d1 <= pkt_miss_rst_d0; 
            pkt_miss_rst_d2 <= pkt_miss_rst_d1;
            pkt_miss_rst_d3 <= pkt_miss_rst_d2;
            pkt_miss_rst    <= pkt_miss_rst_d0 or pkt_miss_rst_d1 or pkt_miss_rst_d2 or pkt_miss_rst_d3;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_rst_in='1') then
                pkt_active_num  <= (others=>'0');
            elsif (pkt_buff_ren_d1='1' and pkt_buff_ren_d2='0') then    -- first data
                if (pkt_good_out_d1='1' and pkt_buff_rdata(64)='1') then    -- correct header and expected filter parameter
                    pkt_active_num  <= pkt_active_num + '1';
                end if;
            end if;
        end if;
    end process;
    oPKT_ACTIVE_NUM <= pkt_active_num;

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_rst_in='1') then
                pkt_miss_rst_num    <= (others=>'0');
            elsif (pkt_miss_rst='1') then
                pkt_miss_rst_num    <= pkt_miss_rst_num + '1';
            end if;
        end if;
    end process;
    oPKT_RST_NUM    <= pkt_miss_rst_num;
                
end RTL;





