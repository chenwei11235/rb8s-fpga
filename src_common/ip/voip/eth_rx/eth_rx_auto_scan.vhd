
--*******************************************************************************************************************
--  Description:
--      Auto search ST2022-6 stream ID
--      The stream ID will be in order based on the following fields from smaller to bigger
--          VLAN Tag
--          DSCP
--          Src IP Address
--          Dst IP Address
--          Dst UDP Port
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/02/21  ZK          First draft
--  1.2     2019/02/24  ZK          Add safe guard by masking ram write based on scan_running
--  1.3     2019/05/24  ZK          Extend scan_running flag to 4s
--  1.4     2019/05/29  ZK          Adopt two scan_running flags for internal processing and external message      
--  1.5		2019/06/21	WYK			Generate the signal oSCAN_RUNNING(2s high) after the auto_scan finished(32ms)
--  1.6     2019/08/07  ZK          Support detecting ST2110-20 packet
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_auto_scan is
port (
    iSYS_RESET      : in    std_logic;
    iAXIS_CLK       : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    -- ETH header info
    iVLAN_FLAG      : in    std_logic;                      -- '1' indicate the VLAN flag is 0x8100
    iVLAN_TAG       : in    std_logic_vector(15 downto 0);
    -- Stream info
    iETH_PKT_VALID  : in    std_logic;
    iETH_PKT_DATA   : in    std_logic_vector(63 downto 0);
    -- Auto Scan Interface
    iSCAN_HOST_CLK  : in    std_logic;                      -- should be faster than 43MHz
    iSCAN_ENABLE    : in    std_logic;                      -- enable auto scan
    iSCAN_TRIGGER   : in    std_logic;                      -- low-to-high to trigger a scan
    oSCAN_RUNNING   : out   std_logic;                      -- high to indicate scan is running
    iSCAN_RAM_ADDR  : in    std_logic_vector(4 downto 0);  -- RAM read address
    oSCAN_RAM_DATA  : out   std_logic_vector(31 downto 0)  -- RAM read data
);
end eth_rx_auto_scan;

architecture RTL of eth_rx_auto_scan is

    signal eth_pkt_valid_d1 : std_logic;
    signal eth_pkt_valid_up : std_logic;
    signal eth_pkt_data_0   : std_logic_vector(31 downto 0);
    signal eth_pkt_data_1   : std_logic_vector(31 downto 0);
    signal dec_cnt          : std_logic_vector(3 downto 0);
    signal ipv4_ihl         : std_logic_vector(3 downto 0);
    signal ipv4_dscp        : std_logic_vector(5 downto 0);
    signal ipv4_total_len   : std_logic_vector(15 downto 0);
    signal ipv4_protocol    : std_logic_vector(7 downto 0);
    signal ipv4_src_ip_addr : std_logic_vector(31 downto 0);
    signal ipv4_dst_ip_addr : std_logic_vector(31 downto 0);
    signal udp_dst_port     : std_logic_vector(15 downto 0);
    signal rtp_extension    : std_logic;
    signal rtp_csrc_count   : std_logic_vector(3 downto 0);
    signal rtp_payload_type : std_logic_vector(6 downto 0);
    signal pkt_flt_point    : std_logic;
    signal pkt_not_match    : std_logic_vector(5 downto 0);
    signal pkt_match        : std_logic;
    signal is_st2022_6      : std_logic;
    signal timer_1ms_toggle : std_logic;
    
    signal pkt_match_d1     : std_logic;
    signal pkt_match_d2     : std_logic;
    signal pkt_match_d3     : std_logic;
    signal pkt_match_d4     : std_logic;
    signal hbrmp_pkt_valid  : std_logic;
    signal hbrmp_vlan_tag   : std_logic_vector(15 downto 0);
    signal hbrmp_dscp       : std_logic_vector(5 downto 0);
    signal hbrmp_src_ip     : std_logic_vector(31 downto 0);
    signal hbrmp_dst_ip     : std_logic_vector(31 downto 0);
    signal hbrmp_dst_port   : std_logic_vector(15 downto 0);
    
    signal timer_1ms_t1     : std_logic;
    signal timer_1ms_t2     : std_logic;
    signal timer_1ms_host   : std_logic;
    signal scan_trigger     : std_logic;
    signal scan_trigger_d1  : std_logic;
    signal scan_trigger_d2  : std_logic;
    signal scan_trigger_up  : std_logic;
    signal scan_time_cnt    : std_logic_vector(5 downto 0);
    signal scan_running     : std_logic;
    signal scan_running_d1  : std_logic;
    signal scan_running_d2  : std_logic;
    signal scan_running_dn  : std_logic;
    signal scan_time_cnt_ex : std_logic_vector(11 downto 0);
    
    type tCTRL_STATE is (RESET_RAM,IDLE,WAIT_DATA1,WAIT_DATA2,LATCH_DATA1,LATCH_DATA2,LATCH_DATA3,LATCH_DATA4,CMPR_LAST,CMPR_ALL);
    signal ctrl_state       : tCTRL_STATE;
    signal ram_strm_id      : std_logic_vector(2 downto 0);
    signal ram_para_id      : std_logic_vector(1 downto 0);
    signal n_vlan_tag       : std_logic_vector(15 downto 0);
    signal n_dscp           : std_logic_vector(5 downto 0);
    signal n_src_ip         : std_logic_vector(31 downto 0);
    signal n_dst_ip         : std_logic_vector(31 downto 0);
    signal n_udp_port       : std_logic_vector(15 downto 0);
    signal s_vlan_tag       : std_logic_vector(15 downto 0);
    signal s_dscp           : std_logic_vector(5 downto 0);
    signal s_src_ip         : std_logic_vector(31 downto 0);
    signal s_dst_ip         : std_logic_vector(31 downto 0);
    signal s_udp_port       : std_logic_vector(15 downto 0);
    signal n_field          : std_logic_vector(31 downto 0);
    signal s_field          : std_logic_vector(31 downto 0);
    signal new_strm         : std_logic_vector(4 downto 0);
    signal old_strm         : std_logic_vector(4 downto 0);
    signal new_data_0       : std_logic_vector(31 downto 0);
    signal new_data_1       : std_logic_vector(31 downto 0);
    signal new_data_2       : std_logic_vector(31 downto 0);
    signal new_data_3       : std_logic_vector(31 downto 0);
    signal new_data_id      : std_logic_vector(2 downto 0);
    signal new_data_en      : std_logic;
    signal new_data_en_d1   : std_logic;
    signal new_data_en_d2   : std_logic;
    signal new_data_en_d3   : std_logic;    
    signal ram_reset_done   : std_logic;
    
    signal ram_wen          : std_logic;
    signal ram_waddr        : std_logic_vector(4 downto 0);  
    signal ram_wdata        : std_logic_vector(31 downto 0);
    signal ram_raddr        : std_logic_vector(4 downto 0);
    signal ram_rdata        : std_logic_vector(31 downto 0);
    type tSTRM_INFO_RAM is array (0 to 31) of std_logic_vector(31 downto 0);
    signal strm_info_ram    : tSTRM_INFO_RAM;
     
--    attribute mark_debug    : string;
--    attribute mark_debug of iETH_PKT_VALID  : signal is "true";
--    attribute mark_debug of iETH_PKT_DATA   : signal is "true";
--    attribute mark_debug of eth_pkt_valid_up: signal is "true";
--    attribute mark_debug of dec_cnt         : signal is "true";
--    attribute mark_debug of ipv4_ihl        : signal is "true";
--    attribute mark_debug of ipv4_total_len  : signal is "true";
--    attribute mark_debug of ipv4_protocol   : signal is "true";
--    attribute mark_debug of ipv4_src_ip_addr: signal is "true";
--    attribute mark_debug of ipv4_dst_ip_addr: signal is "true";
--    attribute mark_debug of udp_dst_port    : signal is "true";
--    attribute mark_debug of rtp_extension   : signal is "true";
--    attribute mark_debug of rtp_csrc_count  : signal is "true";
--    attribute mark_debug of rtp_payload_type: signal is "true";
--    attribute mark_debug of pkt_flt_point   : signal is "true";
--    attribute mark_debug of pkt_not_match   : signal is "true";
--    attribute mark_debug of pkt_match       : signal is "true";
    
--    attribute mark_debug of hbrmp_pkt_valid : signal is "true";
--    attribute mark_debug of hbrmp_vlan_tag  : signal is "true";
--    attribute mark_debug of hbrmp_dscp      : signal is "true";
--    attribute mark_debug of hbrmp_src_ip    : signal is "true";
--    attribute mark_debug of hbrmp_dst_ip    : signal is "true";
--    attribute mark_debug of hbrmp_dst_port  : signal is "true";
      
--    attribute mark_debug of timer_1ms_host  : signal is "true";
--    attribute mark_debug of scan_trigger_up : signal is "true";
--    attribute mark_debug of scan_running    : signal is "true";
      
--    attribute mark_debug of ctrl_state      : signal is "true";
--    attribute mark_debug of ram_strm_id     : signal is "true";
--    attribute mark_debug of ram_para_id     : signal is "true";
--    attribute mark_debug of n_vlan_tag      : signal is "true";
--    attribute mark_debug of n_dscp          : signal is "true";
--    attribute mark_debug of n_src_ip        : signal is "true";
--    attribute mark_debug of n_dst_ip        : signal is "true";
--    attribute mark_debug of n_udp_port      : signal is "true";
--    attribute mark_debug of s_vlan_tag      : signal is "true";
--    attribute mark_debug of s_dscp          : signal is "true";
--    attribute mark_debug of s_src_ip        : signal is "true";
--    attribute mark_debug of s_dst_ip        : signal is "true";
--    attribute mark_debug of s_udp_port      : signal is "true";
--    attribute mark_debug of new_strm        : signal is "true";
--    attribute mark_debug of old_strm        : signal is "true";
--    attribute mark_debug of new_data_en     : signal is "true";
    
--    attribute mark_debug of ram_reset_done  : signal is "true";
--    attribute mark_debug of ram_wen         : signal is "true";
--    attribute mark_debug of ram_waddr       : signal is "true";
--    attribute mark_debug of ram_wdata       : signal is "true";
--    attribute mark_debug of ram_raddr       : signal is "true";
--    attribute mark_debug of ram_rdata       : signal is "true";
      
begin
    
    -----------------------------------------------------------------------------
    -- Filter Out the HBRMP packets
    -----------------------------------------------------------------------------
    -- re-order the data
    eth_pkt_data_0  <= iETH_PKT_DATA(7 downto 0) & iETH_PKT_DATA(15 downto 8) & iETH_PKT_DATA(23 downto 16) & iETH_PKT_DATA(31 downto 24);
    eth_pkt_data_1  <= iETH_PKT_DATA(39 downto 32) & iETH_PKT_DATA(47 downto 40) & iETH_PKT_DATA(55 downto 48) & iETH_PKT_DATA(63 downto 56);
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='0') then
                dec_cnt     <= (others=>'0');
            elsif (dec_cnt/="1111") then
                dec_cnt     <= dec_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1') then
                if (dec_cnt=conv_std_logic_vector(0,4)) then
                    ipv4_ihl        <= eth_pkt_data_0(27 downto 24);    -- should be dedicated value
                    ipv4_dscp       <= eth_pkt_data_0(23 downto 18);    -- auto scan
                    ipv4_total_len  <= eth_pkt_data_0(15 downto 0);     -- should be dedicated value
                end if;
                
                if (dec_cnt=conv_std_logic_vector(1,4)) then
                    ipv4_protocol   <= eth_pkt_data_0(23 downto 16);    -- should be dedicated value
                    ipv4_src_ip_addr<= eth_pkt_data_1;                  -- auto scan
                end if;
                
                if (dec_cnt=conv_std_logic_vector(2,4)) then
                    ipv4_dst_ip_addr<= eth_pkt_data_0;                  -- auto scan
                    udp_dst_port    <= eth_pkt_data_1(15 downto 0);     -- auto scan
                end if; 
                                    
                 if (dec_cnt=conv_std_logic_vector(3,4)) then
                    rtp_extension   <= eth_pkt_data_1(28);              -- should be dedicated value
                    rtp_csrc_count  <= eth_pkt_data_1(27 downto 24);    -- should be dedicated value
                    rtp_payload_type<= eth_pkt_data_1(22 downto 16);    -- should be dedicated value
                end if;     
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1' and dec_cnt=conv_std_logic_vector(3,4)) then
                pkt_flt_point   <= '1';
            else
                pkt_flt_point   <= '0';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then    
            if (iETH_PKT_VALID='0') then
                pkt_not_match   <= (others=>'1');   -- default as not matched
            elsif (iETH_PKT_VALID='1' and pkt_flt_point='1') then
                -- match packet format                
--                if (ipv4_total_len(15 downto 11)="00000" and ipv4_total_len(10 downto 9)/="00") then    -- IP packet length from 512 bytes to 2048 bytes 
                if (ipv4_total_len=conv_std_logic_vector(1428,16) or        -- ST2022-6
                    ipv4_total_len=conv_std_logic_vector(1248,16) or        -- ST2110-20, 1080i/p, 2160p
                    ipv4_total_len=conv_std_logic_vector(848,16) or         -- ST2110-20, 720p
                    ipv4_total_len=conv_std_logic_vector(948,16)            -- ST2110-20, SD
                    ) then
                    pkt_not_match(0)    <= '0';
                else
                    pkt_not_match(0)    <= '1';
                end if;
                
                if (ipv4_ihl=conv_std_logic_vector(5,4)) then  -- IP header length
                    pkt_not_match(1)    <= '0';
                else
                    pkt_not_match(1)    <= '1';
                end if;
               
                if (ipv4_protocol=conv_std_logic_vector(17,8)) then  -- IP protocal for UDP
                    pkt_not_match(2)    <= '0';
                else
                    pkt_not_match(2)    <= '1';
                end if;

                if (rtp_extension='0') then  -- no extension of RTP header
                    pkt_not_match(3)    <= '0';
                else
                    pkt_not_match(3)    <= '1';
                end if;
                
                if (rtp_csrc_count="0000") then  -- no CSRC identifiers
                    pkt_not_match(4)    <= '0';
                else
                    pkt_not_match(4)    <= '1';
                end if;
                
                if (is_st2022_6='0' or rtp_payload_type(6 downto 1)="110001") then   -- UDP payload type should be 98d/99d (0x62/0x63) for ST2022-6
                    pkt_not_match(5)    <= '0';
                else
                    pkt_not_match(5)    <= '1';
                end if;      
            end if;
        end if;
    end process;
    is_st2022_6<= '1' when ipv4_total_len=conv_std_logic_vector(1428,16) else '0';
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_not_match="000000") then
                pkt_match   <= '1';
            else
                pkt_match   <= '0';
            end if;
        end if;
    end process;
    
    -- Conditions:
    --      iAXIS_CLK is 156.25MHz for 10GE PHY.
    --      one ST2022 packets is 1428 bytes which transfers around 178 clocks.
    --      meanwhile in full bandwidth scenario, pkt_match may be only de-asserted around 8 clocks.
    -- Based on above conditions, iSCAN_HOST_CLK should be at least 43MHz, because
    --      The entire state-machine (regardless of "RESET_RAM") is 8x6=48 host-clocks,and this should be done within one ST2022 packet.
    --      Therefore, the iSCAN_HOST_CLK should at least be max(156.25/8, 156.25/(178/48)) = 42.134 MHz
    -----------------------------------------------------------------------------
    -- Look up the parameters
    -----------------------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iTIMER_1MS='1') then
                timer_1ms_toggle    <= not timer_1ms_toggle;
            end if;
        end if;
    end process;
    
    -- transfer to Host Clock domain
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            pkt_match_d1    <= pkt_match;
            pkt_match_d2    <= pkt_match_d1;
            pkt_match_d3    <= pkt_match_d2;
            pkt_match_d4    <= pkt_match_d3;
            hbrmp_pkt_valid <= pkt_match_d3 and (not pkt_match_d4);
            if (hbrmp_pkt_valid='1') then
                if (iVLAN_FLAG='1') then
                    hbrmp_vlan_tag  <= iVLAN_TAG;
                else
                    hbrmp_vlan_tag  <= (others=>'0');
                end if;
                hbrmp_dscp      <= ipv4_dscp;
                hbrmp_src_ip    <= ipv4_src_ip_addr;
                hbrmp_dst_ip    <= ipv4_dst_ip_addr;
                hbrmp_dst_port  <= udp_dst_port;
            end if;
        end if;
    end process;
    
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            timer_1ms_t1    <= timer_1ms_toggle;
            timer_1ms_t2    <= timer_1ms_t1;
            timer_1ms_host  <= timer_1ms_t1 xor timer_1ms_t2;
        end if;
    end process;
    
    -- scan start control
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            scan_trigger    <= iSCAN_ENABLE and iSCAN_TRIGGER;
        end if;
    end process;
    
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            scan_trigger_d1 <= scan_trigger;
            scan_trigger_d2 <= scan_trigger_d1;
            scan_trigger_up <= scan_trigger_d1 and (not scan_trigger_d2);
            if (scan_trigger_up='1') then
                scan_time_cnt   <= (others=>'1');
            elsif (timer_1ms_host='1' and scan_time_cnt(scan_time_cnt'high)='1') then
                scan_time_cnt   <= scan_time_cnt - '1';
            end if;
        end if;
    end process;
    scan_running    <= scan_time_cnt(scan_time_cnt'high);           -- used for internal scan period
    
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            scan_running_d1 <= scan_running;
            scan_running_d2 <= scan_running_d1;
            scan_running_dn <= (not scan_running_d1) and scan_running_d2;
            
            if (scan_running_dn='1') then
                scan_time_cnt_ex    <= (others=>'1');
            elsif (timer_1ms_host='1' and scan_time_cnt_ex(scan_time_cnt_ex'high)='1') then
                scan_time_cnt_ex    <= scan_time_cnt_ex - '1';
            end if;
        end if;
    end process;    
    oSCAN_RUNNING   <= scan_time_cnt_ex(scan_time_cnt_ex'high);     -- used for external CPU's flag
    
    -- state control
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            if (scan_trigger_up='1') then
                ctrl_state  <= RESET_RAM;
            else
                case ctrl_state is
                when RESET_RAM  =>
                                    if (ram_reset_done='1') then
                                        ctrl_state  <= IDLE;
                                    end if;
                when IDLE       =>  
                                    ram_strm_id <= "000";
                                    ram_para_id <= "00";
                                    new_data_en <= '0';
                                    if (scan_running='1' and hbrmp_pkt_valid='1') then
                                        ctrl_state  <= WAIT_DATA1;
                                        n_vlan_tag  <= hbrmp_vlan_tag;
                                        n_dscp      <= hbrmp_dscp;
                                        n_src_ip    <= hbrmp_src_ip;
                                        n_dst_ip    <= hbrmp_dst_ip;
                                        n_udp_port  <= hbrmp_dst_port;
                                    end if;
                when WAIT_DATA1 =>
                                    ctrl_state  <= WAIT_DATA2;
                                    ram_para_id <= "01";
                                    new_data_en <= '0';
                when WAIT_DATA2 =>
                                    ctrl_state  <= LATCH_DATA1;
                                    ram_para_id <= "10";
                when LATCH_DATA1=>
                                    ctrl_state  <= LATCH_DATA2;
                                    ram_para_id <= "11";
                                    n_field     <= n_vlan_tag & "0000000000" & n_dscp;
                                    s_field     <= ram_rdata(15 downto 0) & "0000000000" & ram_rdata(21 downto 16);
                                    s_vlan_tag  <= ram_rdata(15 downto 0);
                                    s_dscp      <= ram_rdata(21 downto 16);
                when LATCH_DATA2=>
                                    ctrl_state  <= LATCH_DATA3;
                                    n_field     <= n_src_ip;
                                    s_field     <= ram_rdata(31 downto 0);
                                    s_src_ip    <= ram_rdata(31 downto 0);
                                    -- compare the previous field
                                    if (n_field(31 downto 16)<s_field(31 downto 16)) then
                                        new_strm(0) <= '1';
                                    else
                                        new_strm(0) <= '0';
                                    end if;
                                    if (n_field(31 downto 16)=s_field(31 downto 16)) then
                                        old_strm(0) <= '1';
                                    else
                                        old_strm(0) <= '0';
                                    end if;
                                    if (n_field(5 downto 0)<s_field(5 downto 0)) then
                                        new_strm(1) <= '1';
                                    else
                                        new_strm(1) <= '0';
                                    end if;
                                    if (n_field(5 downto 0)=s_field(5 downto 0)) then
                                        old_strm(1) <= '1';
                                    else
                                        old_strm(1) <= '0';
                                    end if;
                when LATCH_DATA3=>
                                    ctrl_state  <= LATCH_DATA4;
                                    n_field     <= n_dst_ip;
                                    s_field     <= ram_rdata(31 downto 0);
                                    s_dst_ip    <= ram_rdata(31 downto 0);
                                    -- compare the previous field
                                    if (n_field<s_field) then
                                        new_strm(2) <= '1';
                                    else
                                        new_strm(2) <= '0';
                                    end if;
                                    if (n_field=s_field) then
                                        old_strm(2) <= '1';
                                    else
                                        old_strm(2) <= '0';
                                    end if;
                when LATCH_DATA4=>
                                    ctrl_state  <= CMPR_LAST;
                                    n_field     <= n_udp_port & x"0000";
                                    s_field     <= ram_rdata(15 downto 0) & x"0000";
                                    s_udp_port  <= ram_rdata(15 downto 0);
                                    -- compare the previous field
                                    if (n_field<s_field) then
                                        new_strm(3) <= '1';
                                    else
                                        new_strm(3) <= '0';
                                    end if;
                                    if (n_field=s_field) then
                                        old_strm(3) <= '1';
                                    else
                                        old_strm(3) <= '0';
                                    end if;
                when CMPR_LAST  =>
                                    ctrl_state  <= CMPR_ALL;
                                    -- compare the previous field
                                    if (n_field(31 downto 16)<s_field(31 downto 16)) then
                                        new_strm(4) <= '1';
                                    else
                                        new_strm(4) <= '0';
                                    end if;
                                    if (n_field(31 downto 16)=s_field(31 downto 16)) then
                                        old_strm(4) <= '1';
                                    else
                                        old_strm(4) <= '0';
                                    end if;
                when CMPR_ALL   =>
                                    if (old_strm="11111") then   -- old stream already catpured in RAM
                                        ctrl_state  <= IDLE;
                                    else    -- a stream with different info
                                        if (ram_strm_id="101") then -- scan completed
                                            ctrl_state  <= IDLE;
                                        else
                                            ctrl_state  <= WAIT_DATA1;
                                            ram_strm_id <= ram_strm_id + '1';
                                            ram_para_id <= "00";  
                                        end if;
                                        -- a stream whose the info with higher priority is smaller than the one cpatured in RAM
                                        -- write the new stream info into RAM, meanwhile put the older info as "new stream" to compare to the next one
                                        if (new_strm(0)='1' or 
                                           (old_strm(0)='1' and new_strm(1)='1') or
                                           (old_strm(1 downto 0)="11" and new_strm(2)='1') or
                                           (old_strm(2 downto 0)="111" and new_strm(3)='1') or
                                           (old_strm(3 downto 0)="1111" and new_strm(4)='1')) then
                                            n_vlan_tag  <= s_vlan_tag;
                                            n_dscp      <= s_dscp;
                                            n_src_ip    <= s_src_ip;
                                            n_dst_ip    <= s_dst_ip;
                                            n_udp_port  <= s_udp_port;
                                            new_data_0  <= "0000000000" & n_dscp & n_vlan_tag;
                                            new_data_1  <= n_src_ip;
                                            new_data_2  <= n_dst_ip;
                                            new_data_3  <= x"0000" & n_udp_port;
                                            new_data_id <= ram_strm_id;
                                            new_data_en <= '1';
                                        end if;
                                    end if;
                when others     =>
                end case;
            end if;
        end if;  
    end process;
    
    -- ram control
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            if (scan_trigger_up='1') then
                ram_reset_done  <= '0';
            elsif (ram_waddr="11111") then
                ram_reset_done  <= '1';
            end if;
        end if;
    end process;
    
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            new_data_en_d1  <= new_data_en;
            new_data_en_d2  <= new_data_en_d1;
            new_data_en_d3  <= new_data_en_d2;
            if (scan_trigger_up='1') then
                ram_wen     <= '1';
                ram_waddr   <= (others=>'0');      
                ram_wdata   <= (others=>'1');
            elsif (ram_reset_done='0') then
                ram_wen     <= '1';
                ram_waddr   <= ram_waddr + '1';      
                ram_wdata   <= (others=>'1');
            elsif (scan_running='1') then
                if (new_data_en='1') then
                    ram_wen     <= '1';
                    ram_waddr   <= new_data_id & "00";
                    ram_wdata   <= new_data_0;
                elsif (new_data_en_d1='1') then
                    ram_wen     <= '1';
                    ram_waddr   <= new_data_id & "01";
                    ram_wdata   <= new_data_1;
                elsif (new_data_en_d2='1') then
                    ram_wen     <= '1';
                    ram_waddr   <= new_data_id & "10";
                    ram_wdata   <= new_data_2;
                elsif (new_data_en_d3='1') then
                    ram_wen     <= '1';
                    ram_waddr   <= new_data_id & "11";
                    ram_wdata   <= new_data_3;
                else
                    ram_wen     <= '0';
                end if;
            else
                ram_wen     <= '0';
            end if;
        end if;
    end process;
 
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            if (scan_running='1') then
                ram_raddr   <= ram_strm_id & ram_para_id;
            else
                ram_raddr   <= iSCAN_RAM_ADDR;
            end if;
        end if;
    end process;
    
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            if (ram_wen='1') then
                strm_info_ram(conv_integer(ram_waddr))  <= ram_wdata;
            end if;
        end if;
    end process;
    process(iSCAN_HOST_CLK)
    begin
        if (iSCAN_HOST_CLK'event and iSCAN_HOST_CLK='1') then
            ram_rdata   <= strm_info_ram(conv_integer(ram_raddr));
        end if;
    end process;
    oSCAN_RAM_DATA   <= ram_rdata;
    
end RTL;





