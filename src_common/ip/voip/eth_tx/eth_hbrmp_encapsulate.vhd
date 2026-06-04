
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/07/19  ZK          Support VLAN packet
--  1.3     2019/08/07  ZK          Support ST2110-20/30
--                                  Disable VLAN packet
--  1.4     2019/08/08  ZK          Correct the timestamp generation
--  1.5     2019/09/30  ligx        Split iRTP_TS_VID over two independent port iRTP_TS_VID_2022 and iRTP_TS_VID_2110
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.array_data_pkg.all;

entity eth_hbrmp_encapsulate is
port (
    iSYS_RESET          : in    std_logic;
    iAXIS_CLK           : in    std_logic;
    iETH_PACKET         : in    tETH_PACKET;
    iPKT_ST2110         : in    std_logic;          -- '0' for ST2022-6; '1' for ST2110
    -- Video Buffer Interface
    iVID_BUFF_REQ       : in    std_logic;                      -- video buffer request, cleared by oVID_BUFF_ACK
    iVID_PAYLOAD_LENGTH : in    std_logic_vector(10 downto 0);  -- number of video payload data for currnet request (counted in bytes)
    oVID_BUFF_ACK       : out   std_logic;                      -- one clock high
    oVID_BUFF_REN       : out   std_logic;
    iVID_BUFF_RDATA     : in    std_logic_vector(63 downto 0);
    -- ST2110 info
    iST2110_SEQ_NUM_EXT : in    std_logic_vector(15 downto 0);
    iST2110_SDR_LENGTH  : in    std_logic_vector(15 downto 0);
    iST2110_SDR_ROW_NUM : in    std_logic_vector(14 downto 0);
    iST2110_SDR_OFFSET  : in    std_logic_vector(14 downto 0);
    iST2110_F_BIT       : in    std_logic;
    -- Audio/Metadata Buffer Interface
    iAM_BUFF_REQ        : in    std_logic; 
    iAM_PAYLOAD_LENGTH  : in    std_logic_vector(10 downto 0);
    oAM_BUFF_ACK        : out   std_logic;
    oAM_BUFF_REN        : out   std_logic;
    iAM_BUFF_RDATA      : in    std_logic_vector(63 downto 0);
    iAM_SEQ_NUM         : in    std_logic_vector(15 downto 0);
    -- ETH AXIS arbiter interface
    iAXIS_FIFO_REN      : in    std_logic;
    oAXIS_FIFO_RDATA    : out   std_logic_vector(69 downto 0);
    oAXIS_REQ           : out   std_logic;
    -- timestamps
    iRTP_TS_VID_2022    : in    std_logic_vector(31 downto 0);      -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
    iRTP_TS_VID_2110    : in    std_logic_vector(31 downto 0);
    iRTP_TS_AUD         : in    std_logic_vector(31 downto 0);      -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
    iVID_TS_CLK         : in    std_logic;
    iVID_TS_VALUE       : in    std_logic_vector(31 downto 0)       -- ST2022-6 HBRMP header video timestamp
);
end eth_hbrmp_encapsulate;

architecture RTL of eth_hbrmp_encapsulate is

    -- ETH header
    signal eth_header_len       : std_logic_vector(4 downto 0);
    signal eth_mac_dst          : std_logic_vector(47 downto 0);
    signal eth_mac_src          : std_logic_vector(47 downto 0);
    signal eth_vlan_flag        : std_logic_vector(15 downto 0);
    signal eth_vlan_tag         : std_logic_vector(15 downto 0);
    signal len_or_type          : std_logic_vector(15 downto 0);
    signal vlan_en              : std_logic;
    signal eth_header_dat       : tD32_x8;
    signal eth_header_data      : tD32_x8;
    -- IPv4 header
    signal ipv4_header_len      : std_logic_vector(15 downto 0);
    signal ipv4_version         : std_logic_vector(3 downto 0);
    signal ipv4_ihl             : std_logic_vector(3 downto 0);
    signal ipv4_dscp            : std_logic_vector(5 downto 0);
    signal ipv4_ecn             : std_logic_vector(1 downto 0);
    signal ipv4_total_length    : std_logic_vector(15 downto 0);
    signal ipv4_id              : std_logic_vector(15 downto 0);
    signal ipv4_flags           : std_logic_vector(2 downto 0);
    signal ipv4_frag_offs       : std_logic_vector(12 downto 0);
    signal ipv4_time_to_live    : std_logic_vector(7 downto 0);
    signal ipv4_protocol        : std_logic_vector(7 downto 0);
    signal ipv4_header_cs_t1    : std_logic_vector(19 downto 0);
    signal ipv4_header_cs_t2    : std_logic_vector(16 downto 0);
    signal ipv4_header_cs_t3    : std_logic_vector(15 downto 0);
    signal ipv4_header_cs       : std_logic_vector(15 downto 0);
    signal ipv4_src_ip_addr     : std_logic_vector(31 downto 0);
    signal ipv4_dst_ip_addr     : std_logic_vector(31 downto 0);
    signal ipv4_header_dat      : tD32_x8;
    signal ipv4_header_data     : tD32_x8;
    -- UDP header
    signal udp_header_len       : std_logic_vector(15 downto 0);
    signal udp_src_port         : std_logic_vector(15 downto 0);
    signal udp_dst_port         : std_logic_vector(15 downto 0);
    signal udp_length           : std_logic_vector(15 downto 0);
    signal udp_checksum         : std_logic_vector(15 downto 0);
    signal udp_header_dat       : tD32_x8;
    signal udp_header_data      : tD32_x8;
    -- RTP header
    signal rtp_header_len       : std_logic_vector(15 downto 0);
    signal rtp_version          : std_logic_vector(1 downto 0);
    signal rtp_padding          : std_logic;
    signal rtp_extension        : std_logic;
    signal rtp_csrc_count       : std_logic_vector(3 downto 0);
    signal rtp_marker           : std_logic;
    signal rtp_payload_type     : std_logic_vector(6 downto 0);
    signal rtp_seq_number       : std_logic_vector(15 downto 0);
    signal rtp_mark_vid         : std_logic;
    signal rtp_timestamp_vid    : std_logic_vector(31 downto 0);
    signal rtp_timestamp        : std_logic_vector(31 downto 0);
    signal rtp_ssrc_id          : std_logic_vector(31 downto 0);
    signal rtp_header_dat       : tD32_x8;
    signal rtp_header_data      : tD32_x8;
    signal rtp_ts_vid           : std_logic_vector(31 downto 0);
    -- HBRMP header
    signal hbrmp_header_len     : std_logic_vector(15 downto 0);
    signal hbrmp_extension      : std_logic_vector(3 downto 0);
    signal hbrmp_frmt_flag      : std_logic;
    signal hbrmp_vsid           : std_logic_vector(2 downto 0);
    signal hbrmp_frame_count    : std_logic_vector(7 downto 0);
    signal hbrmp_ref_for_ts     : std_logic_vector(1 downto 0);
    signal hbrmp_vpld_scrmb     : std_logic_vector(1 downto 0);
    signal hbrmp_fec_usage      : std_logic_vector(2 downto 0);
    signal hbrmp_clock_freq     : std_logic_vector(3 downto 0);
    signal hbrmp_reserve        : std_logic_vector(4 downto 0);
    signal hbrmp_frmt_map       : std_logic_vector(3 downto 0);
    signal hbrmp_frmt_frame     : std_logic_vector(7 downto 0);
    signal hbrmp_frmt_frate     : std_logic_vector(7 downto 0);
    signal hbrmp_frmt_sample    : std_logic_vector(3 downto 0);
    signal hbrmp_frmt_reserve   : std_logic_vector(7 downto 0);
    signal hbrmp_vid_ts_xfer    : std_logic_vector(31 downto 0);
    signal hbrmp_vid_ts_in      : std_logic_vector(31 downto 0);
    signal hbrmp_vid_ts         : std_logic_vector(31 downto 0);
    signal hbrmp_header_dat     : tD32_x8;
    signal hbrmp_header_data    : tD32_x8;
    -- ST2110 info
    signal pkt_st2110           : std_logic;
    signal st2110_seq_num_ext   : std_logic_vector(15 downto 0);
    signal st2110_sdr_length    : std_logic_vector(15 downto 0);
    signal st2110_sdr_row_num   : std_logic_vector(14 downto 0);
    signal st2110_sdr_offset    : std_logic_vector(14 downto 0);
    signal st2110_vid_f_bit     : std_logic;
    -- packet total length for ETH IP core
    signal packet_total_len     : std_logic_vector(15 downto 0);
    -- axis stream packet length, counted in 64b (8 Octets)
    signal axis_packet_len      : std_logic_vector(7 downto 0);
    signal axis_tkeep_s_last    : std_logic_vector(2 downto 0);

    -- Encapsulate State Machine
    signal sys_rst              : std_logic;
    
    type tENC_STATE is (IDLE,WRITE_AXIS_FIFO_HEADER,WRITE_ETH_PACKET,WRITE_ETH_PACKET_LAST);
    signal enc_state            : tENC_STATE;
    signal vid_buff_req         : std_logic;
    signal vid_buff_ack         : std_logic;
    signal vlan_en_q            : std_logic;
    signal vid_payload_length   : std_logic_vector(10 downto 0);
    signal vid_payload_len      : std_logic_vector(10 downto 0);
    signal axis_packet_cnt      : std_logic_vector(7 downto 0);
    signal am_buff_req          : std_logic;
    signal am_payload_length    : std_logic_vector(10 downto 0);
    signal pkt_vid0_am1         : std_logic;
    
    type tLOAD_STATE is (IDLE,LOAD_HEADER1,LOAD_HEADER2,LOAD_HEADER3,LOAD_HEADER4,LOAD_HEADER5,LOAD_HEADER6,LOAD_HEADER7,LOAD_HEADER8,LOAD_MEDIA_PAYLOAD,SHIFT_LAST);
    signal load_state           : tLOAD_STATE;
    signal vid_buff_ren         : std_logic;
    signal vid_buff_rdata       : std_logic_vector(63 downto 0);
    signal vid_buff_rdata_d1    : std_logic_vector(63 downto 0);
    signal eth_packet_load_en   : std_logic;
    signal eth_packet_data_80b  : std_logic_vector(79 downto 0);
    signal vid_buff_ren_ext     : std_logic;
    
    signal axis_fifo_wen        : std_logic;     
    signal axis_fifo_wdata      : std_logic_vector(69 downto 0);
    signal axis_fifo_alfull     : std_logic;
    signal axis_fifo_alempty    : std_logic;
    
--    attribute mark_debug        : string;
      
--    attribute mark_debug of load_state          : signal is "true";   
--    attribute mark_debug of vid_buff_req        : signal is "true";
--    attribute mark_debug of vid_buff_ack        : signal is "true";
--    attribute mark_debug of pkt_vid0_am1        : signal is "true";
--    attribute mark_debug of eth_packet_load_en  : signal is "true";
--    attribute mark_debug of vid_buff_ren        : signal is "true";
--    attribute mark_debug of vid_buff_rdata      : signal is "true";
--    attribute mark_debug of vid_buff_rdata_d1   : signal is "true";
--    attribute mark_debug of eth_packet_data_80b : signal is "true";
     
--    attribute mark_debug of enc_state           : signal is "true";
--    attribute mark_debug of axis_packet_cnt     : signal is "true";
    
--    attribute mark_debug of axis_fifo_wen       : signal is "true";     
--    attribute mark_debug of axis_fifo_wdata     : signal is "true";
--    attribute mark_debug of axis_fifo_alfull    : signal is "true"; 
--    attribute mark_debug of iAXIS_FIFO_REN      : signal is "true";   
--    attribute mark_debug of oAXIS_FIFO_RDATA    : signal is "true";
--    attribute mark_debug of oAXIS_REQ           : signal is "true";
    
--    attribute mark_debug of vid_payload_len     : signal is "true";
--    attribute mark_debug of packet_total_len    : signal is "true";
        
begin
    
    --------------------------------------------------------------
    -- Packet Structure
    --------------------------------------------------------------
    -- the below length are all counted in octets(bytes)
    
    -- ETH header
    eth_header_len      <= conv_std_logic_vector(6+6+2,5) when vlan_en='0' else conv_std_logic_vector(6+6+4+2,5);
    eth_mac_dst         <= iETH_PACKET.eth_header.mac_dst;
    eth_mac_src         <= iETH_PACKET.eth_header.mac_src;
    eth_vlan_flag       <= iETH_PACKET.eth_header.vlan_flag;
    eth_vlan_tag        <= iETH_PACKET.eth_header.vlan_tag;
    len_or_type         <= x"0800"; -- type=IPv4
    vlan_en             <= '0'; --'1' when eth_vlan_flag=x"8100" else '0';     -- vlan_tag[31:16] should be 0x8100 for VLAN packet, otherwise it should be '0'
    eth_header_dat(0)   <= eth_mac_dst(47 downto 16);
    eth_header_dat(1)   <= eth_mac_dst(15 downto 0) & eth_mac_src(47 downto 32);
    eth_header_dat(2)   <= eth_mac_src(31 downto 0);
    eth_header_dat(3)   <= (len_or_type & x"0000") when vlan_en='0' else (eth_vlan_flag & eth_vlan_tag);
    eth_header_dat(4)   <= (len_or_type & x"0000") when vlan_en='1' else x"00000000";
    eth_header_data(0)  <= eth_header_dat(0)(7 downto 0) & eth_header_dat(0)(15 downto 8) & eth_header_dat(0)(23 downto 16) & eth_header_dat(0)(31 downto 24);
    eth_header_data(1)  <= eth_header_dat(1)(7 downto 0) & eth_header_dat(1)(15 downto 8) & eth_header_dat(1)(23 downto 16) & eth_header_dat(1)(31 downto 24);
    eth_header_data(2)  <= eth_header_dat(2)(7 downto 0) & eth_header_dat(2)(15 downto 8) & eth_header_dat(2)(23 downto 16) & eth_header_dat(2)(31 downto 24);
    eth_header_data(3)  <= eth_header_dat(3)(7 downto 0) & eth_header_dat(3)(15 downto 8) & eth_header_dat(3)(23 downto 16) & eth_header_dat(3)(31 downto 24);
    eth_header_data(4)  <= eth_header_dat(4)(7 downto 0) & eth_header_dat(4)(15 downto 8) & eth_header_dat(4)(23 downto 16) & eth_header_dat(4)(31 downto 24);
    
    -- IPv4 header
    ipv4_header_len     <= conv_std_logic_vector(5*4,16);   -- if ihl>5, then the field "Options" will be appended (Note: the field "Options" is not supported now, therefore ihl should be 5)
    ipv4_version        <= "0100";
    ipv4_ihl            <= "0101";
    ipv4_dscp           <= iETH_PACKET.ip_header.dscp;   -- "011001" (25d)
    ipv4_ecn            <= iETH_PACKET.ip_header.ecn;    -- "00"
    ipv4_total_length   <= ipv4_header_len + udp_header_len + rtp_header_len + hbrmp_header_len + vid_payload_len;  -- normal value should be 1428
    ipv4_id             <= x"0000";
    ipv4_flags          <= "010";   -- Don't fragment
    ipv4_frag_offs      <= "0000000000000";
    ipv4_time_to_live   <= iETH_PACKET.ip_header.time_to_live;    -- x"80" (128d)
    ipv4_protocol       <= iETH_PACKET.ip_header.protocol;        -- x"11" (17d)
    ipv4_header_cs_t1   <= ("0000" & ipv4_header_dat(0)(31 downto 16)) + ("0000" & ipv4_header_dat(0)(15 downto 0)) + 
                           ("0000" & ipv4_header_dat(1)(31 downto 16)) + ("0000" & ipv4_header_dat(1)(15 downto 0)) + 
                           ("0000" & ipv4_header_dat(2)(31 downto 16)) + 
                           ("0000" & ipv4_header_dat(3)(31 downto 16)) + ("0000" & ipv4_header_dat(3)(15 downto 0)) + 
                           ("0000" & ipv4_header_dat(4)(31 downto 16)) + ("0000" & ipv4_header_dat(4)(15 downto 0));
    ipv4_header_cs_t2   <= ('0' & ipv4_header_cs_t1(15 downto 0)) + ('0' & ipv4_header_cs_t1(19 downto 16));    -- the first carry value
    ipv4_header_cs_t3   <= ipv4_header_cs_t2(15 downto 0) + ipv4_header_cs_t2(16);                              -- the second carry value when calculating ipv4_header_cs_t2
    ipv4_header_cs      <= not ipv4_header_cs_t3;                                                               -- flip every bit in that value, to obtain the checksum
    ipv4_src_ip_addr    <= iETH_PACKET.ip_header.src_ip_addr;
    ipv4_dst_ip_addr    <= iETH_PACKET.ip_header.dst_ip_addr;
    ipv4_header_dat(0)  <= ipv4_version & ipv4_ihl & ipv4_dscp & ipv4_ecn & ipv4_total_length;
    ipv4_header_dat(1)  <= ipv4_id & ipv4_flags & ipv4_frag_offs;
    ipv4_header_dat(2)  <= ipv4_time_to_live & ipv4_protocol & ipv4_header_cs;
    ipv4_header_dat(3)  <= ipv4_src_ip_addr;
    ipv4_header_dat(4)  <= ipv4_dst_ip_addr;
    ipv4_header_data(0) <= ipv4_header_dat(0)(7 downto 0) & ipv4_header_dat(0)(15 downto 8) & ipv4_header_dat(0)(23 downto 16) & ipv4_header_dat(0)(31 downto 24);
    ipv4_header_data(1) <= ipv4_header_dat(1)(7 downto 0) & ipv4_header_dat(1)(15 downto 8) & ipv4_header_dat(1)(23 downto 16) & ipv4_header_dat(1)(31 downto 24);
    ipv4_header_data(2) <= ipv4_header_dat(2)(7 downto 0) & ipv4_header_dat(2)(15 downto 8) & ipv4_header_dat(2)(23 downto 16) & ipv4_header_dat(2)(31 downto 24);
    ipv4_header_data(3) <= ipv4_header_dat(3)(7 downto 0) & ipv4_header_dat(3)(15 downto 8) & ipv4_header_dat(3)(23 downto 16) & ipv4_header_dat(3)(31 downto 24);
    ipv4_header_data(4) <= ipv4_header_dat(4)(7 downto 0) & ipv4_header_dat(4)(15 downto 8) & ipv4_header_dat(4)(23 downto 16) & ipv4_header_dat(4)(31 downto 24);
    
    -- UDP header
    udp_header_len      <= conv_std_logic_vector(2*4,16);
    udp_src_port        <= iETH_PACKET.udp_header.src_port;
    udp_dst_port        <= iETH_PACKET.udp_header.dst_port when pkt_vid0_am1='0' else 
                          (iETH_PACKET.udp_header.dst_port + '1');                          -- for ST2110-30 (audio), dst port is the one of video plus 1.
    udp_length          <= udp_header_len + rtp_header_len + hbrmp_header_len + vid_payload_len;    -- normal value should be 1408
    udp_checksum        <= x"0000"; -- udp checksum should cover udp header and udp data / IPv4 Pseudo Header
    udp_header_dat(0)   <= udp_src_port & udp_dst_port;
    udp_header_dat(1)   <= udp_length & udp_checksum;
    udp_header_data(0)  <= udp_header_dat(0)(7 downto 0) & udp_header_dat(0)(15 downto 8) & udp_header_dat(0)(23 downto 16) & udp_header_dat(0)(31 downto 24);
    udp_header_data(1)  <= udp_header_dat(1)(7 downto 0) & udp_header_dat(1)(15 downto 8) & udp_header_dat(1)(23 downto 16) & udp_header_dat(1)(31 downto 24);
    
    -- RTP header
    rtp_header_len      <= conv_std_logic_vector(3*4,16);
    rtp_version         <= "10";
    rtp_padding         <= '0';
    rtp_extension       <= '0';
    rtp_csrc_count      <= "0000";
--    rtp_marker          <= iETH_PACKET.rtp_header.marker;
    rtp_payload_type    <= iETH_PACKET.rtp_header.payload_type;     -- 0x62 (98d)
--    rtp_seq_number      <= iETH_PACKET.rtp_header.seq_number;       -- generate internally
--    rtp_timestamp       <= rtp_timestamp_in;          -- transferred to ethernet clock
    rtp_ssrc_id         <= iETH_PACKET.rtp_header.ssrc_id;         -- 0x00000000
    rtp_header_dat(0)   <= rtp_version & rtp_padding & rtp_extension & rtp_csrc_count & rtp_marker & rtp_payload_type & rtp_seq_number;
    rtp_header_dat(1)   <= rtp_timestamp;
    rtp_header_dat(2)   <= rtp_ssrc_id;
    rtp_header_data(0)  <= rtp_header_dat(0)(7 downto 0) & rtp_header_dat(0)(15 downto 8) & rtp_header_dat(0)(23 downto 16) & rtp_header_dat(0)(31 downto 24);
    rtp_header_data(1)  <= rtp_header_dat(1)(7 downto 0) & rtp_header_dat(1)(15 downto 8) & rtp_header_dat(1)(23 downto 16) & rtp_header_dat(1)(31 downto 24);
    rtp_header_data(2)  <= rtp_header_dat(2)(7 downto 0) & rtp_header_dat(2)(15 downto 8) & rtp_header_dat(2)(23 downto 16) & rtp_header_dat(2)(31 downto 24);
    rtp_ts_vid          <= iRTP_TS_VID_2022 when pkt_st2110='0' else iRTP_TS_VID_2110;
    -- HBRMP header
    hbrmp_header_len    <= conv_std_logic_vector(0,16) when pkt_vid0_am1='1' else                                   -- ST2110-30, for audio packet
                           conv_std_logic_vector(2*4,16) when (hbrmp_clock_freq="0000" or pkt_st2110='1') else      -- ST2110-20, for video packet
                           conv_std_logic_vector(3*4,16);                                                           -- ST2022-6
    hbrmp_extension     <= "0000";      -- Payload header is extended by this number x 4 octets
    hbrmp_frmt_flag     <= '1';          -- Video source format flag
    hbrmp_vsid          <= "000";       -- Video source ID
--    hbrmp_frame_count   <= iETH_PACKET.hbrmp_header.frame_count;
    hbrmp_ref_for_ts    <= iETH_PACKET.hbrmp_header.ref_for_ts;    -- Reference for time stamp
    hbrmp_vpld_scrmb    <= "00";
    hbrmp_fec_usage     <= "000";       -- 000 = No FEC stream; 001 = L (Column) FEC utilized; 010 = L & D (Column & Row) FEC utilized
    hbrmp_clock_freq    <= iETH_PACKET.hbrmp_header.clock_freq;
    hbrmp_reserve       <= "00000";
    hbrmp_frmt_map      <= x"0";        -- no support for ST 425-1 Level B DL/DS
    hbrmp_frmt_frame    <= iETH_PACKET.hbrmp_header.frmt_frame;
    hbrmp_frmt_frate    <= iETH_PACKET.hbrmp_header.frmt_frate;
    hbrmp_frmt_sample   <= x"1";        -- 4:2:2 10 bits
    hbrmp_frmt_reserve  <= x"00";
    hbrmp_vid_ts        <= hbrmp_vid_ts_in;     -- video timestamp (present when clock_freq>0)
    hbrmp_header_dat(0) <= hbrmp_extension & hbrmp_frmt_flag & hbrmp_vsid & hbrmp_frame_count &
                           hbrmp_ref_for_ts & hbrmp_vpld_scrmb & hbrmp_fec_usage & hbrmp_clock_freq & hbrmp_reserve when pkt_st2110='0' else
                           st2110_seq_num_ext & st2110_sdr_length;
    hbrmp_header_dat(1) <= hbrmp_frmt_map & hbrmp_frmt_frame & hbrmp_frmt_frate & hbrmp_frmt_sample & hbrmp_frmt_reserve; -- not used for ST2110
    hbrmp_header_dat(2) <= rtp_header_dat(2) when pkt_vid0_am1='1' else
                           hbrmp_vid_ts      when pkt_st2110='0' else
                           st2110_vid_f_bit & st2110_sdr_row_num & '0' & st2110_sdr_offset; -- no "continue" bit
    hbrmp_header_data(0)<= hbrmp_header_dat(0)(7 downto 0) & hbrmp_header_dat(0)(15 downto 8) & hbrmp_header_dat(0)(23 downto 16) & hbrmp_header_dat(0)(31 downto 24);
    hbrmp_header_data(1)<= hbrmp_header_dat(1)(7 downto 0) & hbrmp_header_dat(1)(15 downto 8) & hbrmp_header_dat(1)(23 downto 16) & hbrmp_header_dat(1)(31 downto 24);
    hbrmp_header_data(2)<= hbrmp_header_dat(2)(7 downto 0) & hbrmp_header_dat(2)(15 downto 8) & hbrmp_header_dat(2)(23 downto 16) & hbrmp_header_dat(2)(31 downto 24);
    
    -- Video Payload (vid_payload_len should always be 1376)
    
    -- packet total length for ETH IP core
    packet_total_len    <= eth_header_len + ipv4_total_length;  -- 1442 bytes for non-VLAN packet; 1446 bytes for VLAN packet
    -- axis stream packet length, counted in 64b (8 Octets)
    axis_packet_len     <= packet_total_len(10 downto 3) when packet_total_len(2 downto 0)="000" else (packet_total_len(10 downto 3) + '1');
    axis_tkeep_s_last   <= (packet_total_len(2 downto 0) - '1');
    
    -- The following info should be loaded at ACK
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then    
            if (vid_buff_ack='1') then
                hbrmp_frame_count   <= iETH_PACKET.hbrmp_header.frame_count;
                hbrmp_vid_ts_in     <= hbrmp_vid_ts_xfer;
                -- ST2110 info
                pkt_st2110          <= iPKT_ST2110;
                st2110_seq_num_ext  <= iST2110_SEQ_NUM_EXT;
                st2110_sdr_length   <= iST2110_SDR_LENGTH;
                st2110_sdr_row_num  <= iST2110_SDR_ROW_NUM;
                st2110_sdr_offset   <= iST2110_SDR_OFFSET;
                st2110_vid_f_bit    <= iST2110_F_BIT;
                -- Multiplexing between video and audio/metadata (for ST2110 only)
                if (pkt_vid0_am1='0') then
                    rtp_marker      <= iETH_PACKET.rtp_header.marker;
                    rtp_mark_vid    <= iETH_PACKET.rtp_header.marker;
                    rtp_seq_number  <= iETH_PACKET.rtp_header.seq_number;
                    -- the video timestamp only advance at the start of video frame/field
--                    if ((iETH_PACKET.hbrmp_header.frame_count(0) xor hbrmp_frame_count(0))='1') then
                    if (rtp_mark_vid='1') then    -- the first packet of current video frame
                        rtp_timestamp       <= rtp_ts_vid;     -- latch in
                        rtp_timestamp_vid   <= rtp_ts_vid;     -- keep the value
                    else
                        rtp_timestamp   <= rtp_timestamp_vid;
                    end if;
                else
                    rtp_marker      <= '0';
                    rtp_seq_number  <= iAM_SEQ_NUM;
                    rtp_timestamp   <= iRTP_TS_AUD;
                end if;
            end if;
        end if;
    end process;

    --------------------------------------------------------------
    -- Encapsulate State Machine
    --------------------------------------------------------------
    vid_buff_req        <= iVID_BUFF_REQ;
    vid_payload_length  <= iVID_PAYLOAD_LENGTH;
    oVID_BUFF_ACK       <= vid_buff_ack and (not pkt_vid0_am1);
    am_buff_req         <= iAM_BUFF_REQ;
    am_payload_length   <= iAM_PAYLOAD_LENGTH;
    oAM_BUFF_ACK        <= vid_buff_ack and pkt_vid0_am1;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            sys_rst <= iSYS_RESET;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then    
            if (sys_rst='1') then
                enc_state       <= IDLE;
                vid_buff_ack    <= '0';
                axis_fifo_wen   <= '0';
            else
                case enc_state is
                when IDLE   =>  axis_fifo_wen   <= '0';
                                if (vid_buff_req='1' or am_buff_req='1') then
                                    enc_state       <= WRITE_AXIS_FIFO_HEADER;
                                    vlan_en_q       <= vlan_en;
                                    vid_buff_ack    <= '1';
                                    if (vid_buff_req='1') then      -- video has higher priority
                                        pkt_vid0_am1    <= '0'; 
                                        vid_payload_len <= vid_payload_length;
                                    else
                                        pkt_vid0_am1    <= '1'; 
                                        vid_payload_len <= am_payload_length;
                                    end if;
                                end if;
                when WRITE_AXIS_FIFO_HEADER =>
                                vid_buff_ack    <= '0';
                                axis_packet_cnt <= axis_packet_len;
                                if (axis_fifo_alfull='0') then
                                    enc_state           <= WRITE_ETH_PACKET;
                                    axis_fifo_wen       <= '1';
                                    axis_fifo_wdata(7 downto 0)     <= axis_packet_len;
                                    axis_fifo_wdata(67 downto 8)    <= (others=>'0');
                                    axis_fifo_wdata(69 downto 68)   <= "01";
                                end if;
                when WRITE_ETH_PACKET   =>
                                if (axis_fifo_alfull='0') then
                                    axis_packet_cnt <= axis_packet_cnt - '1';
                                    axis_fifo_wen   <= '1';
                                    axis_fifo_wdata(63 downto 0)    <= eth_packet_data_80b(63 downto 0);
                                    axis_fifo_wdata(66 downto 64)   <= "111";  -- tkeep
                                    axis_fifo_wdata(67)             <= '0';    -- last
                                    axis_fifo_wdata(69 downto 68)   <= "11";   -- flag
                                    if (axis_packet_cnt=conv_std_logic_vector(2,8)) then
                                        enc_state   <= WRITE_ETH_PACKET_LAST;
                                    end if;
                                else
                                    axis_fifo_wen   <= '0';
                                end if;
                when WRITE_ETH_PACKET_LAST  =>
                                if (axis_fifo_alfull='0') then
                                    axis_packet_cnt <= axis_packet_cnt - '1';
                                    axis_fifo_wen   <= '1';
                                    axis_fifo_wdata(63 downto 0)    <= eth_packet_data_80b(63 downto 0);
                                    axis_fifo_wdata(66 downto 64)   <= axis_tkeep_s_last;  -- tkeep
                                    axis_fifo_wdata(67)             <= '1';    -- last
                                    axis_fifo_wdata(69 downto 68)   <= "11";   -- flag
                                    enc_state       <= IDLE;
                                else
                                    axis_fifo_wen   <= '0';
                                end if;
                when others     =>
                end case;
            end if;
        end if;
    end process;
    
    -- high risky timing for the combinational logic of oVID_BUFF_REN/oAM_BUFF_REN/vid_buff_rdata
    eth_packet_load_en  <= '1' when ((enc_state=WRITE_ETH_PACKET or enc_state=WRITE_ETH_PACKET_LAST) and axis_fifo_alfull='0') else '0';
    vid_buff_ren        <= '1' when (eth_packet_load_en='1' and (
                                                                (load_state=LOAD_HEADER5 and pkt_vid0_am1='1') or  -- for ST2110-30 only
                                                                (load_state=LOAD_HEADER6 and pkt_st2110='1') or    -- for ST2110-20 only
                                                                load_state=LOAD_HEADER7 or 
                                                                load_state=LOAD_HEADER8 or 
                                                                load_state=LOAD_MEDIA_PAYLOAD 
                                                                or vid_buff_ren_ext='1'))  else 
                           '0';
    vid_buff_rdata      <= iVID_BUFF_RDATA when pkt_vid0_am1='0' else iAM_BUFF_RDATA;   -- very risky timing
    oVID_BUFF_REN       <= vid_buff_ren and (not pkt_vid0_am1);
    oAM_BUFF_REN        <= vid_buff_ren and pkt_vid0_am1;
    
    -- state control
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (sys_rst='1') then
                load_state  <= IDLE;
            else
                case load_state is
                when IDLE   =>  
                                if (enc_state=WRITE_AXIS_FIFO_HEADER) then
                                    eth_packet_data_80b     <= eth_header_data(2)(15 downto 0) & eth_header_data(1) & eth_header_data(0);
                                    load_state              <= LOAD_HEADER1;
                                end if;
                when LOAD_HEADER1    =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= ipv4_header_data(0) & eth_header_data(3)(15 downto 0) & eth_header_data(2)(31 downto 16) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER2;
                                    else
                                        eth_packet_data_80b <= eth_header_data(4)(15 downto 0) & eth_header_data(3) & eth_header_data(2)(31 downto 16) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER2;
                                    end if;
                                end if;
                when LOAD_HEADER2    =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= ipv4_header_data(2) & ipv4_header_data(1) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER3;
                                    else
                                        eth_packet_data_80b <= ipv4_header_data(1) & ipv4_header_data(0) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER3;
                                    end if;
                                end if;
                when LOAD_HEADER3    =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= ipv4_header_data(4) & ipv4_header_data(3) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER4;
                                    else
                                        eth_packet_data_80b <= ipv4_header_data(3) & ipv4_header_data(2) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER4;
                                    end if;
                                end if;
                when LOAD_HEADER4    =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= udp_header_data(1) & udp_header_data(0) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER5;
                                    else
                                        eth_packet_data_80b <= udp_header_data(0) & ipv4_header_data(4) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER5;
                                    end if;
                                end if;
                when LOAD_HEADER5     =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= rtp_header_data(1) & rtp_header_data(0) & eth_packet_data_80b(79 downto 64);
                                        if (pkt_vid0_am1='1') then  -- ST2110-20
                                            load_state      <= LOAD_HEADER8;
                                        else
                                            load_state      <= LOAD_HEADER6;
                                        end if;
                                    else
                                        eth_packet_data_80b <= rtp_header_data(0) & udp_header_data(1) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER6;
                                    end if;
                                end if;
               when LOAD_HEADER6   =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= hbrmp_header_data(0) & rtp_header_data(2) & eth_packet_data_80b(79 downto 64);
                                        if (pkt_st2110='0') then   -- ST2022-6, contains 12 octs header
                                            load_state      <= LOAD_HEADER7;
                                        else                        -- ST2110, contains 8 octs header
                                            load_state      <= LOAD_HEADER8;
                                        end if;
                                    else
                                        eth_packet_data_80b <= rtp_header_data(2) & rtp_header_data(1) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER7;
                                    end if;
                                end if;
                when LOAD_HEADER7   =>
                                if (eth_packet_load_en='1') then
                                    if (vlan_en='0') then
                                        eth_packet_data_80b <= hbrmp_header_data(2) & hbrmp_header_data(1) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_MEDIA_PAYLOAD;
                                    else
                                        eth_packet_data_80b <= hbrmp_header_data(1) & hbrmp_header_data(0) & eth_packet_data_80b(79 downto 64);
                                        load_state          <= LOAD_HEADER8;
                                    end if;
                                end if;
                when LOAD_HEADER8   => -- state for VLAN or for ST2110
                                if (eth_packet_load_en='1') then
                                    vid_buff_rdata_d1   <= vid_buff_rdata;
                                    eth_packet_data_80b <= vid_buff_rdata(31 downto 0) & hbrmp_header_data(2) & eth_packet_data_80b(79 downto 64);
                                    load_state          <= LOAD_MEDIA_PAYLOAD;
                                end if;
                when LOAD_MEDIA_PAYLOAD =>
                                if (eth_packet_load_en='1') then
                                    vid_buff_rdata_d1       <= vid_buff_rdata;
                                    if (vlan_en='0' and pkt_st2110='0') then
                                        eth_packet_data_80b     <= vid_buff_rdata & eth_packet_data_80b(79 downto 64);
                                        if (packet_total_len(2 downto 0)="000") then
                                            if (axis_packet_cnt=conv_std_logic_vector(3,8)) then
                                                load_state      <= SHIFT_LAST;
                                                vid_buff_ren_ext<= vid_payload_len(0) or vid_payload_len(1) or vid_payload_len(2);  -- if video payload size is not integer of 8 bytes (64b), then read extra one
                                            end if;
                                        else
                                            if (axis_packet_cnt=conv_std_logic_vector(4,8)) then
                                                load_state      <= SHIFT_LAST;
                                                vid_buff_ren_ext<= vid_payload_len(0) or vid_payload_len(1) or vid_payload_len(2); 
                                            end if;
                                        end if;
                                    else
                                        eth_packet_data_80b     <= vid_buff_rdata(31 downto 0) & vid_buff_rdata_d1(63 downto 32) & eth_packet_data_80b(79 downto 64);
                                        vid_buff_ren_ext        <= '0';     -- only suitable for video payload size is constant 1376 bytes
                                                                            -- note: compared to non-VLAN state, vid_buff_ren has one extra clock asserted (load_state=LOAD_HEADER8)
                                        if (packet_total_len(2 downto 0)="000") then
                                            if (axis_packet_cnt=conv_std_logic_vector(3,8)) then
                                                load_state      <= SHIFT_LAST;
                                            end if;
                                        else
                                            if (axis_packet_cnt=conv_std_logic_vector(4,8)) then
                                                load_state      <= SHIFT_LAST;
                                            end if;
                                        end if;
                                    end if;
                                end if;
                 when SHIFT_LAST    =>
                                 if (eth_packet_load_en='1') then
                                    vid_buff_ren_ext        <= '0';
                                    vid_buff_rdata_d1       <= vid_buff_rdata;
                                    if (vlan_en='0' and pkt_st2110='0') then
                                        eth_packet_data_80b <= vid_buff_rdata & eth_packet_data_80b(79 downto 64);
                                    else
                                        eth_packet_data_80b <= vid_buff_rdata(31 downto 0) & vid_buff_rdata_d1(63 downto 32) & eth_packet_data_80b(79 downto 64);
                                    end if;
                                    if (axis_packet_cnt=conv_std_logic_vector(2,8)) then
                                        load_state          <= IDLE;
                                    end if;
                                end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
        
    --------------------------------------------------------------
    -- Video Buffer
    --------------------------------------------------------------
    client_fifo: entity work.sync_fifo_top
    generic map(
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 70,     
        ALMOST_FULL_OFFSET  => 4,       -- offset to full status
        ALMOST_EMPTY_OFFSET => 6        -- offset to empty status
    )
    port map(
        iRST            => sys_rst,  -- reset, active high
        iCLK            => iAXIS_CLK, 
               
        iWR_EN          => axis_fifo_wen,       
        iWR_DIN         => axis_fifo_wdata,
 
        iRD_EN          => iAXIS_FIFO_REN,   
        oRD_DOUT        => oAXIS_FIFO_RDATA,
        
        oFULL           => open,
        oALMOST_FULL    => axis_fifo_alfull,
        oEMPTY          => open,
        oALMOST_EMPTY   => axis_fifo_alempty
    );
    oAXIS_REQ   <= not axis_fifo_alempty;

    --------------------------------------------------------------
    -- Timestamp Transferring
    --------------------------------------------------------------
    -- iAXIS_CLK is 156.25MHz and should be always faster than iRTP_TS_CLK (27MHz) or iVID_TS_CLK (up-to 148.5MHz)
    vid_ts_xfer: entity work.vid_clk_xfer
    generic map(
        gBUS_WIDTH  => 32
        )
    port map(
        iRX_CLK     => iVID_TS_CLK,
        iRX_CLK_EN  => '1',
        iRX_DATA    => iVID_TS_VALUE,
        iRX_PRES    => (not sys_rst),                      -- used for fifo reset
        
        iCLK150M    => iAXIS_CLK,
        oXFER_CLK_EN=> open,
        oXFER_DATA  => hbrmp_vid_ts_xfer
    );
                 
end RTL;





