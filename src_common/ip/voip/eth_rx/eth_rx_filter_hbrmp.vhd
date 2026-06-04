
--*******************************************************************************************************************
--  Description:
--      HBRMP Packet filter based on parameters
--      The header of IPv4/UDP/RTP layer will be filtered out
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/06/29  ZK          Use x"0000" of iPA_VLAN_TAG as no VLAN flag
--  1.3     2019/06/10  ZK          Adopt 128ms stable window to assert pkt_act_pres_q
--  1.4     2019/08/07  ZK          Support ST2110-20/30
--  1.5     2019/11/05  ligx        Release limitation of ipv4_total_len minimum value
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_filter_hbrmp is
port (
    iSYS_RESET      : in    std_logic;
    iAXIS_CLK       : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    iTIMER_1S       : in    std_logic;
    -- ETH header info
    iMAC_DST_ADDR   : in    std_logic_vector(47 downto 0);
    iMAC_SRC_ADDR   : in    std_logic_vector(47 downto 0);
    iVLAN_FLAG      : in    std_logic;                      -- '1' indicate the VLAN flag is 0x8100
    iVLAN_TAG       : in    std_logic_vector(15 downto 0);
    iLENGTH_TYPE    : in    std_logic_vector(15 downto 0);
    -- Stream info
    iETH_PKT_VALID  : in    std_logic;
    iETH_PKT_DATA   : in    std_logic_vector(63 downto 0);
    iETH_PKT_FLAG   : in    std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    iETH_PKT_TKEEP  : in    std_logic_vector(7 downto 0);   -- bytes number for the last packet
    -- Filtered Output (starts from HBRMP data)
    oFLT_PKT_VALID  : out   std_logic;
    oFLT_PKT_DATA   : out   std_logic_vector(63 downto 0);
    oFLT_PKT_FLAG   : out   std_logic_vector(1 downto 0);   -- b0: not used; b1: end (aligned to the last VALID)
    oFLT_PKT_TKEEP  : out   std_logic_vector(7 downto 0);   -- bytes number for the last packet
    -- Filtered Output for ST2110 Audio Data
    oAUD_PKT_VALID  : out   std_logic;
    oAUD_PKT_DATA   : out   std_logic_vector(63 downto 0);
    oAUD_PKT_FLAG   : out   std_logic_vector(1 downto 0);   -- b0: not used; b1: end (aligned to the last VALID)
    oAUD_PKT_TKEEP  : out   std_logic_vector(7 downto 0);   -- bytes number for the last packet
    -- Common Packet Info
    oRTP_MARKER     : out   std_logic;                       -- marker flag of RTP, meaning the last packet of one video frame
    oRTP_MARKER_SET : out   std_logic;                       -- indicates whether the marker flag is detected (1s duration)
    oRTP_SEQ_NUMBER : out   std_logic_vector(15 downto 0);
    oRTP_SEQ_NUM_ERR: out   std_logic_vector(7 downto 0);   -- Seq Num Error Counter, reset by iPKT_NUM_CLR
    oRTP_TIMESTAMP  : out   std_logic_vector(31 downto 0);
    -- Filter Parameters
    iPA_MASK_EN     : in    std_logic_vector(15 downto 0);
    iPA_MAC_DST_ADDR: in    std_logic_vector(47 downto 0);
    iPA_VLAN_TAG    : in    std_logic_vector(15 downto 0);
    iPA_SRC_IP_ADDR : in    std_logic_vector(31 downto 0);
    iPA_DST_IP_ADDR : in    std_logic_vector(31 downto 0);
    iPA_UDP_DST_PORT: in    std_logic_vector(15 downto 0);
    iPA_IPv4_DSCP   : in    std_logic_vector(5 downto 0);
    -- Info
    iPKT_NUM_CLR    : in    std_logic;
    oPKT_ACTIVE_NUM : out   std_logic_vector(15 downto 0);  -- indicate the active packet number after filter
    oPKT_ACTIVE_PRES: out   std_logic;                       -- indicate if the packet is presence (1ms duration)
    oPKT_IS_ST2110  : out   std_logic                        -- indicate if it is 2022-6 packet
);
end eth_rx_filter_hbrmp;

architecture RTL of eth_rx_filter_hbrmp is

    signal eth_pkt_valid_d1 : std_logic;
    signal eth_pkt_valid_up : std_logic;
    signal mac_dst_addr     : std_logic_vector(47 downto 0);
    signal mac_src_addr     : std_logic_vector(47 downto 0);
    
    signal eth_pkt_data_0   : std_logic_vector(31 downto 0);
    signal eth_pkt_data_1   : std_logic_vector(31 downto 0);
    signal dec_cnt          : std_logic_vector(3 downto 0);
    
    signal ipv4_version     : std_logic_vector(3 downto 0);
    signal ipv4_ihl         : std_logic_vector(3 downto 0);
    signal ipv4_dscp        : std_logic_vector(5 downto 0);
    signal ipv4_total_len   : std_logic_vector(15 downto 0);
    signal ipv4_protocol    : std_logic_vector(7 downto 0);
    signal ipv4_src_ip_addr : std_logic_vector(31 downto 0);
    signal ipv4_dst_ip_addr : std_logic_vector(31 downto 0);
    signal udp_src_port     : std_logic_vector(15 downto 0);
    signal udp_dst_port     : std_logic_vector(15 downto 0);
    
    signal rtp_extension    : std_logic;
    signal rtp_csrc_count   : std_logic_vector(3 downto 0);
    signal rtp_marker       : std_logic;
    signal rtp_payload_type : std_logic_vector(6 downto 0);
    signal rtp_seq_number   : std_logic_vector(15 downto 0);
    signal rtp_timestamp    : std_logic_vector(31 downto 0);
    signal rtp_marker_set   : std_logic;
    signal rtp_marker_set_q : std_logic;
    
    signal pkt_flt_point    : std_logic;
    signal pkt_hbrmp_en     : std_logic;
    signal pkt_not_match    : std_logic_vector(15 downto 0);
    signal pkt_match        : std_logic;
    signal is_st2022_6      : std_logic;
    signal pktAud_not_match : std_logic;
    signal pktAud_match     : std_logic;
        
    signal flt_pkt_valid    : std_logic;
    signal flt_pkt_data     : std_logic_vector(63 downto 0);
    signal flt_pkt_flag     : std_logic_vector(1 downto 0);
    signal flt_pkt_tkeep    : std_logic_vector(7 downto 0);
    
    signal flt_pkt_valid_d1 : std_logic;
    signal flt_pkt_valid_up : std_logic;
    signal pkt_active_num   : std_logic_vector(15 downto 0);
    signal timer_1ms_cnt    : std_logic_vector(1 downto 0);
    signal timer_4ms        : std_logic;
    signal pkt_act_pres     : std_logic;
    signal pkt_act_pres_q   : std_logic;
    signal pkt_pres_cnt     : std_logic_vector(5 downto 0);
    
    signal rtp_seq_number_q1: std_logic_vector(15 downto 0);
    signal rtp_seq_number_q2: std_logic_vector(15 downto 0);
    signal rtp_seq_num_err  : std_logic_vector(7 downto 0);
               
--    attribute mark_debug    : string;
--    attribute mark_debug of iETH_PKT_VALID  : signal is "true";
--    attribute mark_debug of iETH_PKT_DATA   : signal is "true";
--    attribute mark_debug of iETH_PKT_FLAG   : signal is "true";
--    attribute mark_debug of iETH_PKT_TKEEP  : signal is "true";
--    attribute mark_debug of eth_pkt_valid_up: signal is "true";
    
--    attribute mark_debug of dec_cnt         : signal is "true";
--    attribute mark_debug of ipv4_version    : signal is "true";
--    attribute mark_debug of ipv4_ihl        : signal is "true";
--    attribute mark_debug of ipv4_total_len  : signal is "true";
--    attribute mark_debug of ipv4_protocol   : signal is "true";
--    attribute mark_debug of ipv4_src_ip_addr: signal is "true";
--    attribute mark_debug of ipv4_dst_ip_addr: signal is "true";
--    attribute mark_debug of udp_src_port    : signal is "true";
--    attribute mark_debug of udp_dst_port    : signal is "true";
        
--    attribute mark_debug of rtp_extension   : signal is "true";
--    attribute mark_debug of rtp_csrc_count  : signal is "true";
--    attribute mark_debug of rtp_marker      : signal is "true";
--    attribute mark_debug of rtp_payload_type: signal is "true";
--    attribute mark_debug of rtp_seq_number  : signal is "true";
--    attribute mark_debug of pkt_flt_point   : signal is "true";
--    attribute mark_debug of pkt_hbrmp_en    : signal is "true";
--    attribute mark_debug of pkt_not_match   : signal is "true";
--    attribute mark_debug of pkt_match       : signal is "true";
--    attribute mark_debug of pktAud_match    : signal is "true";
--    attribute mark_debug of pktAud_not_match    : signal is "true";
--    attribute mark_debug of oFLT_PKT_VALID  : signal is "true";
--    attribute mark_debug of oFLT_PKT_DATA   : signal is "true";
--    attribute mark_debug of oFLT_PKT_FLAG   : signal is "true";
--    attribute mark_debug of oFLT_PKT_TKEEP  : signal is "true";
--    attribute mark_debug of oPKT_ACTIVE_NUM : signal is "true";
        
begin
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            eth_pkt_valid_d1    <= iETH_PKT_VALID;
            eth_pkt_valid_up    <= iETH_PKT_VALID and (not eth_pkt_valid_d1);
            if (eth_pkt_valid_up='1') then
                mac_dst_addr    <= iMAC_DST_ADDR(7 downto 0) & iMAC_DST_ADDR(15 downto 8) &
                                   iMAC_DST_ADDR(23 downto 16) & iMAC_DST_ADDR(31 downto 24) &
                                   iMAC_DST_ADDR(39 downto 32) & iMAC_DST_ADDR(47 downto 40);
                mac_src_addr    <= iMAC_SRC_ADDR(7 downto 0) & iMAC_SRC_ADDR(15 downto 8) &
                                   iMAC_SRC_ADDR(23 downto 16) & iMAC_SRC_ADDR(31 downto 24) &
                                   iMAC_SRC_ADDR(39 downto 32) & iMAC_SRC_ADDR(47 downto 40);
            end if;
        end if;
    end process;
    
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
                    ipv4_version    <= eth_pkt_data_0(31 downto 28);
                    ipv4_ihl        <= eth_pkt_data_0(27 downto 24);
                    ipv4_dscp       <= eth_pkt_data_0(23 downto 18);
                    ipv4_total_len  <= eth_pkt_data_0(15 downto 0);
                end if;
                
                if (dec_cnt=conv_std_logic_vector(1,4)) then
                    ipv4_protocol   <= eth_pkt_data_0(23 downto 16);
                    ipv4_src_ip_addr<= eth_pkt_data_1;
                end if;
                
                if (dec_cnt=conv_std_logic_vector(2,4)) then
                    ipv4_dst_ip_addr<= eth_pkt_data_0;
                    udp_src_port    <= eth_pkt_data_1(31 downto 16);
                    udp_dst_port    <= eth_pkt_data_1(15 downto 0);
                end if; 
                                    
                 if (dec_cnt=conv_std_logic_vector(3,4)) then
                    rtp_extension   <= eth_pkt_data_1(28);
                    rtp_csrc_count  <= eth_pkt_data_1(27 downto 24);
                    rtp_marker      <= eth_pkt_data_1(23);
                    rtp_payload_type<= eth_pkt_data_1(22 downto 16);
                    rtp_seq_number  <= eth_pkt_data_1(15 downto 0);
                end if;
                
                if (dec_cnt=conv_std_logic_vector(4,4)) then
                    rtp_timestamp   <= eth_pkt_data_0;
                end if;         
            end if;
        end if;
    end process;
    oRTP_MARKER     <= rtp_marker;
    oRTP_SEQ_NUMBER <= rtp_seq_number;
    oRTP_TIMESTAMP  <= rtp_timestamp;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iTIMER_1S='1') then
                rtp_marker_set  <= '0';
                rtp_marker_set_q<= rtp_marker_set;
            elsif (iETH_PKT_VALID='1' and rtp_marker='1') then
                rtp_marker_set <= '1';
            end if;
        end if;
    end process;
    oRTP_MARKER_SET <= rtp_marker_set_q;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1' and dec_cnt=conv_std_logic_vector(3,4)) then
                pkt_flt_point   <= '1';
            else
                pkt_flt_point   <= '0';
            end if;
            
            if (iETH_PKT_VALID='0') then
                pkt_hbrmp_en    <= '0';
            elsif (iETH_PKT_VALID='1' and dec_cnt=conv_std_logic_vector(4,4)) then
                pkt_hbrmp_en    <= '1';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then    
            if (iETH_PKT_VALID='0') then
                pkt_not_match   <= (others=>'0');
            elsif (iETH_PKT_VALID='1' and pkt_flt_point='1') then
                -- match the user configurations
                if (iPA_MASK_EN(0)='1' or mac_dst_addr=iPA_MAC_DST_ADDR) then
                    pkt_not_match(0)    <= '0';
                else
                    pkt_not_match(0)    <= '1';
                end if;
                                
                if (iPA_MASK_EN(1)='1' or (iVLAN_FLAG='0' and iPA_VLAN_TAG=x"0000") or (iVLAN_FLAG='1' and iVLAN_TAG=iPA_VLAN_TAG)) then
                    pkt_not_match(1)    <= '0';
                else
                    pkt_not_match(1)    <= '1';
                end if;
                
                if (iPA_MASK_EN(2)='1' or ipv4_src_ip_addr=iPA_SRC_IP_ADDR) then
                    pkt_not_match(2)    <= '0';
                else
                    pkt_not_match(2)    <= '1';
                end if;
                
                if (iPA_MASK_EN(3)='1' or ipv4_dst_ip_addr=iPA_DST_IP_ADDR) then
                    pkt_not_match(3)    <= '0';
                else
                    pkt_not_match(3)    <= '1';
                end if;
                
                if (iPA_MASK_EN(4)='1' or udp_dst_port=iPA_UDP_DST_PORT) then
                    pkt_not_match(4)    <= '0';
                else
                    pkt_not_match(4)    <= '1';
                end if;
                -- for ST2110 Audio
                if (iPA_MASK_EN(4)='1' or udp_dst_port=(iPA_UDP_DST_PORT+'1')) then
                    pktAud_not_match    <= '0';
                else
                    pktAud_not_match    <= '1';
                end if;
                                
                if (iPA_MASK_EN(5)='1' or iPA_IPv4_DSCP="000000" or ipv4_dscp=iPA_IPv4_DSCP) then
                    pkt_not_match(5)    <= '0';
                else
                    pkt_not_match(5)    <= '1';
                end if;
                
                -- match packet format
--                if (iPA_MASK_EN(8)='1' or ipv4_total_len=conv_std_logic_vector(1428,16)) then    -- IP packet length for ST2022-6
                --if (iPA_MASK_EN(8)='1' or (ipv4_total_len(15 downto 11)="00000" and ipv4_total_len(10 downto 9)/="00")) then    -- IP packet length from 512 bytes to 2048 bytes 
                if (iPA_MASK_EN(8)='1' or (ipv4_total_len(15 downto 11)="00000")) then    
                    pkt_not_match(8)    <= '0';
                else
                    pkt_not_match(8)    <= '1';
                end if;
                
                if (iPA_MASK_EN(9)='1' or ipv4_ihl=conv_std_logic_vector(5,4)) then  -- IP header length
                    pkt_not_match(9)    <= '0';
                else
                    pkt_not_match(9)    <= '1';
                end if;
               
                if (iPA_MASK_EN(10)='1' or ipv4_protocol=conv_std_logic_vector(17,8)) then  -- IP protocal for UDP
                    pkt_not_match(10)   <= '0';
                else
                    pkt_not_match(10)   <= '1';
                end if;

                if (iPA_MASK_EN(12)='1' or rtp_extension='0') then  -- no extension of RTP header
                    pkt_not_match(12)   <= '0';
                else
                    pkt_not_match(12)   <= '1';
                end if;
                
                if (iPA_MASK_EN(13)='1' or rtp_csrc_count="0000") then  -- no CSRC identifiers
                    pkt_not_match(13)   <= '0';
                else
                    pkt_not_match(13)   <= '1';
                end if;
                
                -- ignore detecting the UDP payload type
--                if (iPA_MASK_EN(14)='1' or is_st2022_6='0' or rtp_payload_type(6 downto 1)="110001") then   -- UDP payload type should be 98d/99d (0x62/0x63) for ST2022-6
--                    pkt_not_match(14)   <= '0';
--                else
--                    pkt_not_match(14)   <= '1';
--                end if;      
            end if;
        end if;
    end process;
    pkt_match       <= '1' when pkt_not_match=x"0000" else '0';
    pktAud_match    <= '1' when (pkt_not_match(15 downto 8)=x"00" and pktAud_not_match='0') else '0';
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1' and pkt_hbrmp_en='1' and pkt_match='1') then
                if (ipv4_total_len=conv_std_logic_vector(1428,16)) then
                    is_st2022_6 <= '1';
                else
                    is_st2022_6 <= '0';
                end if;
            end if;
        end if;
    end process;
    oPKT_IS_ST2110  <= not is_st2022_6;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1' and pkt_hbrmp_en='1' and pkt_match='1') then
                flt_pkt_valid   <= '1';
                flt_pkt_data    <= iETH_PKT_DATA;
                flt_pkt_flag    <= iETH_PKT_FLAG;
                flt_pkt_tkeep   <= iETH_PKT_TKEEP;
            else
                flt_pkt_valid   <= '0';
                flt_pkt_data    <= (others=>'0');
                flt_pkt_flag    <= (others=>'0');
                flt_pkt_tkeep   <= (others=>'0');
            end if;
        end if;
    end process;
    oFLT_PKT_VALID  <= flt_pkt_valid;
    oFLT_PKT_DATA   <= flt_pkt_data;
    oFLT_PKT_FLAG   <= flt_pkt_flag;
    oFLT_PKT_TKEEP  <= flt_pkt_tkeep;
    
    -- ST2110 Audio
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iETH_PKT_VALID='1' and pkt_hbrmp_en='1' and is_st2022_6='0' and pktAud_match='1') then
                oAUD_PKT_VALID  <= '1';
                oAUD_PKT_DATA   <= iETH_PKT_DATA;
                oAUD_PKT_FLAG   <= iETH_PKT_FLAG;
                oAUD_PKT_TKEEP  <= iETH_PKT_TKEEP;
            else
                oAUD_PKT_VALID  <= '0';
                oAUD_PKT_DATA   <= (others=>'0');
                oAUD_PKT_FLAG   <= (others=>'0');
                oAUD_PKT_TKEEP  <= (others=>'0');
            end if;
        end if;
    end process;
                    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            flt_pkt_valid_d1    <= flt_pkt_valid;
            flt_pkt_valid_up    <= flt_pkt_valid and (not flt_pkt_valid_d1);
            if (iPKT_NUM_CLR='1') then
                pkt_active_num  <= (others=>'0');
            elsif (flt_pkt_valid_up='1') then
                pkt_active_num  <= pkt_active_num + '1';
            end if;
        end if;
    end process;
    oPKT_ACTIVE_NUM <= pkt_active_num;
    
    -- for ST2110, the packet may be not available during VANC
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iTIMER_1MS='1') then
                timer_1ms_cnt   <= timer_1ms_cnt + '1';
            end if;
            timer_4ms   <= iTIMER_1MS and timer_1ms_cnt(0) and timer_1ms_cnt(1);
        end if;
    end process;
            
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (timer_4ms='1') then
                pkt_act_pres    <= '0';
                if (pkt_act_pres='0') then
                    pkt_pres_cnt    <= (others=>'0');
                elsif (pkt_pres_cnt(pkt_pres_cnt'high)='0') then
                    pkt_pres_cnt    <= pkt_pres_cnt + '1';
                end if;
            elsif (flt_pkt_valid_up='1') then
                pkt_act_pres    <= '1';
            end if;
        end if;
    end process;
    pkt_act_pres_q      <= pkt_pres_cnt(pkt_pres_cnt'high);
    oPKT_ACTIVE_PRES    <= pkt_act_pres_q;
    
    -- rtp seq number detection
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (flt_pkt_valid_up='1') then
                rtp_seq_number_q1   <= rtp_seq_number;
                rtp_seq_number_q2   <= rtp_seq_number_q1;
            end if;
            
            if (iPKT_NUM_CLR='1') then
                rtp_seq_num_err     <= (others=>'0');
            elsif (flt_pkt_valid_up='1') then
                if (rtp_seq_number_q1/=(rtp_seq_number_q2 + '1')) then
                    rtp_seq_num_err <= rtp_seq_num_err + '1';
                end if;
            end if;
        end if;
    end process;
    oRTP_SEQ_NUM_ERR    <= rtp_seq_num_err;
    
end RTL;





