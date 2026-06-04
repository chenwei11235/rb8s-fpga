
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2019/06/15  ZK          Support PIT detection
--  1.3     2019/06/24  ZK          Clip pit_cnt to avoid overflow
--  1.4     2019/08/07  ZK          Support ST2110-20/30
--  1.5     2019/08/09  ZK          Support ST2110 A/V measurement
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.st2022_6_pkg.all;

entity eth_rx_video_top is
generic(
    gSD_BUS_20b     : std_logic:='0';  -- configure oVID_DATA is 20b (13.5MHz) or 10b (27MHz) for SD format
    gBUFF_EN        : std_logic:='0'
    );
port (
    iSYS_RESET      : in    std_logic;
    iAXIS_CLK       : in    std_logic;
    iTIMER_1US      : in    std_logic;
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
    -- Filter Parameters
    iPA_MASK_EN     : in    std_logic_vector(15 downto 0);
    iPA_MAC_DST_ADDR: in    std_logic_vector(47 downto 0);
    iPA_VLAN_TAG    : in    std_logic_vector(15 downto 0);
    iPA_SRC_IP_ADDR : in    std_logic_vector(31 downto 0);
    iPA_DST_IP_ADDR : in    std_logic_vector(31 downto 0);
    iPA_UDP_DST_PORT: in    std_logic_vector(15 downto 0);
    iPA_IPv4_DSCP   : in    std_logic_vector(5 downto 0);
    -- Packets Status
    iPKT_NUM_CLR    : in    std_logic;
    oPKT_ACTIVE_NUM : out   std_logic_vector(15 downto 0);  -- indicate the active packet number after filter
    oPKT_ACTIVE_PRES: out   std_logic;
    oPKT_IS_ST2110  : out   std_logic;
    oRTP_SEQ_NUMBER : out   std_logic_vector(15 downto 0);
    oRTP_SEQ_NUM_ERR: out   std_logic_vector(7 downto 0);   -- Seq Num Error Counter, reset by iPKT_NUM_CLR
    oRTP_TIMESTAMP  : out   std_logic_vector(31 downto 0);
    oRTP_MARKER_SET : out   std_logic;
    oHBRMP_HEADER   : out   tHBRMP_HEADER;
    -- PIT Measurement
    iREF_CLK27M     : in    std_logic;
    oPIT_MAX        : out   std_logic_vector(15 downto 0);  -- cleared by iPKT_NUM_CLR
    oPIT_MIN        : out   std_logic_vector(15 downto 0);  -- cleared by iPKT_NUM_CLR
    oPIT_MAX_US     : out   std_logic_vector(23 downto 0);  -- cleared by iPKT_NUM_CLR
    oPIT_MIN_US     : out   std_logic_vector(7 downto 0);  -- cleared by iPKT_NUM_CLR
    -- Buffer control
    iBUFFER_ENABLE  : in    std_logic;
    iBUFFER_FRAME   : in    std_logic_vector(6 downto 0);
    
    -- Video Out
    iVID_CLK        : in    std_logic;                      -- high speed video clock, like 148.5MHz
    iVID_CE         : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    oVID_CE         : out   std_logic;
    oVID_DATA       : out   std_logic_vector(19 downto 0);  -- Y/C 20b for all formats
    oVID_PRES       : out   std_logic;
    oVID_STD        : out   std_logic_vector(8 downto 0);
    oVID_BUFF_FULL  : out   std_logic;
    -- ST2110 Audio Output
    iAUD_CLK48M     : in    std_logic;
    oAUD_VALID      : out   std_logic;
    oAUD_CHAN       : out   std_logic_vector(3 downto 0);
    oAUD_DATA       : out   std_logic_vector(23 downto 0);
    oAUD_PRES       : out   std_logic;
    oA2V_STATUS     : out   std_logic_vector(31 downto 0);   -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done;      
    
    -- DDR32 APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   std_logic;
    iAPP_WR_ACK         : in    std_logic;
    oAPP_WR_ADDR        : out   std_logic_vector(27 downto 0);
    oAPP_WR_DATA        : out   std_logic_vector(255 downto 0);
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(27 downto 0);
    iAppRdDataVal       : in    std_logic;
    iAPP_RD_DATA        : in    std_logic_vector(255 downto 0)
);
end eth_rx_video_top;

architecture RTL of eth_rx_video_top is
    
    signal pkt_active_pres      : std_logic;
    signal pkt_is_2110          : std_logic;
    signal hbrmp_pkt_valid      : std_logic;
    signal hbrmp_pkt_data       : std_logic_vector(63 downto 0);
    signal hbrmp_pkt_flag       : std_logic_vector(1 downto 0);
    signal hbrmp_pkt_tkeep      : std_logic_vector(7 downto 0);
    signal aud_pkt_valid        : std_logic;
    signal aud_pkt_data         : std_logic_vector(63 downto 0);
    signal aud_pkt_flag         : std_logic_vector(1 downto 0);
    signal aud_pkt_tkeep        : std_logic_vector(7 downto 0);
    signal rtp_marker           : std_logic;
    signal rtp_marker_set       : std_logic;
    signal rtp_seq_number       : std_logic_vector(15 downto 0);
    signal rtp_seq_num_err      : std_logic_vector(7 downto 0);
    signal rtp_timestamp        : std_logic_vector(31 downto 0);
    
    signal hbrmp_header         : tHBRMP_HEADER;
    signal md_pl_valid          : std_logic;
    signal md_pl_fstart         : std_logic;
    signal md_pl_data           : std_logic_vector(63 downto 0);
    signal md_pl_valid_fb_out   : std_logic;
    signal md_pl_fstart_fb_out  : std_logic;
    signal md_pl_data_fb_out    : std_logic_vector(63 downto 0);
    
    signal md_pl_valid_fb_dec   : std_logic;
    signal md_pl_fstart_fb_dec  : std_logic;
    signal md_pl_data_fb_dec    : std_logic_vector(63 downto 0);
    
    signal vid_std_2022         : std_logic_vector(8 downto 0);
    signal vid_ce_st2022        : std_logic;
    signal vid_data_st2022      : std_logic_vector(19 downto 0);
    
    signal vid_dec_in_valid     : std_logic;
    signal vid_dec_in_fstart    : std_logic;
    signal vid_dec_in_data      : std_logic_vector(63 downto 0);    
    
    signal md_pl_valid_2110     : std_logic; 
    signal md_pl_data_2110      : std_logic_vector(63 downto 0);
    signal vid_fbit_2110        : std_logic;
    signal vid_f_end_2110       : std_logic;
    signal vid_f_start_2110     : std_logic;
    signal vid_h_end_2110       : std_logic;
    signal vid_h_start_2110     : std_logic;
    signal vid_std_2110         : std_logic_vector(8 downto 0);
    signal vid_ce_st2110        : std_logic;
    signal vid_data_st2110      : std_logic_vector(19 downto 0);
           
    signal vid_smpte_std        : std_logic_vector(8 downto 0);
    signal dec_vid_ce           : std_logic;
    signal dec_vid_data         : std_logic_vector(19 downto 0);
    
    signal vid_std_sd           : std_logic;
    signal vid_ce_sd10b         : std_logic;
    signal vid_data_sd10b       : std_logic_vector(9 downto 0);
    signal vid_ce_out           : std_logic;
    signal vid_data_out         : std_logic_vector(19 downto 0);
    
    signal hbrmp_pkt_valid_d1   : std_logic;
    signal hbrmp_pkt_valid_d2   : std_logic;
    signal hbrmp_pkt_valid_up   : std_logic;
    signal pit_cnt              : std_logic_vector(15 downto 0);
    signal pit_max              : std_logic_vector(15 downto 0);
    signal pit_min              : std_logic_vector(15 downto 0);
    signal pit_max_us           : std_logic_vector(23 downto 0);
    signal pit_min_us           : std_logic_vector(7 downto 0);
    
    attribute mark_debug        : string;
--    attribute mark_debug of vid_ce_out      : signal is "true";
--    attribute mark_debug of vid_data_out    : signal is "true";
--    attribute mark_debug of iBUFFER_ENABLE          : signal is "true";
--    attribute mark_debug of md_pl_valid_fb_dec      : signal is "true";
--    attribute mark_debug of md_pl_fstart_fb_dec     : signal is "true";
--    attribute mark_debug of md_pl_data_fb_dec       : signal is "true";
--    attribute mark_debug of pkt_active_pres         : signal is "true";
--    attribute mark_debug of iBUFFER_FRAME           : signal is "true";

--    attribute mark_debug of oPKT_ACTIVE_PRES    : signal is "true";
--    attribute mark_debug of oPKT_IS_ST2022_6    : signal is "true";
                    
begin

    --------------------------------------------------
    -- RTP/UDP/IP Filter
    --------------------------------------------------
    eth_rx_filter_hbrmp_inst: entity work.eth_rx_filter_hbrmp
    port map(
        iSYS_RESET      => iSYS_RESET,
        iAXIS_CLK       => iAXIS_CLK,
        iTIMER_1MS      => iTIMER_1MS,
        iTIMER_1S       => iTIMER_1S,
        -- ETH header info
        iMAC_DST_ADDR   => iMAC_DST_ADDR,
        iMAC_SRC_ADDR   => iMAC_SRC_ADDR,
        iVLAN_FLAG      => iVLAN_FLAG,          -- '1' indicate the VLAN flag is 0x8100
        iVLAN_TAG       => iVLAN_TAG,
        iLENGTH_TYPE    => iLENGTH_TYPE,
        -- Stream info
        iETH_PKT_VALID  => iETH_PKT_VALID,
        iETH_PKT_DATA   => iETH_PKT_DATA,
        iETH_PKT_FLAG   => iETH_PKT_FLAG,       -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
        iETH_PKT_TKEEP  => iETH_PKT_TKEEP,      -- bytes number for the last packet
        -- Filtered Output (starts from HBRMP data)
        oFLT_PKT_VALID  => hbrmp_pkt_valid,
        oFLT_PKT_DATA   => hbrmp_pkt_data,
        oFLT_PKT_FLAG   => hbrmp_pkt_flag,      -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
        oFLT_PKT_TKEEP  => hbrmp_pkt_tkeep,     -- bytes number for the last packet
        -- Filtered Output for ST2110 Audio Data
        oAUD_PKT_VALID  => aud_pkt_valid,
        oAUD_PKT_DATA   => aud_pkt_data,
        oAUD_PKT_FLAG   => aud_pkt_flag,        -- b0: not used; b1: end (aligned to the last VALID)
        oAUD_PKT_TKEEP  => aud_pkt_tkeep,       -- bytes number for the last packet
        -- Common Packet Info
        oRTP_MARKER     => rtp_marker,          -- marker flag of RTP, meaning the last packet of one video frame
        oRTP_MARKER_SET => rtp_marker_set,
        oRTP_SEQ_NUMBER => rtp_seq_number,
        oRTP_SEQ_NUM_ERR=> rtp_seq_num_err,
        oRTP_TIMESTAMP  => rtp_timestamp,
        -- Filter Parameters
        iPA_MASK_EN     => iPA_MASK_EN,
        iPA_MAC_DST_ADDR=> iPA_MAC_DST_ADDR,
        iPA_VLAN_TAG    => iPA_VLAN_TAG,
        iPA_SRC_IP_ADDR => iPA_SRC_IP_ADDR,
        iPA_DST_IP_ADDR => iPA_DST_IP_ADDR,
        iPA_UDP_DST_PORT=> iPA_UDP_DST_PORT,
        iPA_IPv4_DSCP   => iPA_IPv4_DSCP,
        -- Info
        iPKT_NUM_CLR    => iPKT_NUM_CLR,
        oPKT_ACTIVE_NUM => oPKT_ACTIVE_NUM,     -- indicate the active packet number after filter
        oPKT_ACTIVE_PRES=> pkt_active_pres,     -- indicate if the packet is presence (1ms duration)
        oPKT_IS_ST2110  => pkt_is_2110
    );
    oPKT_ACTIVE_PRES<= pkt_active_pres;
    oPKT_IS_ST2110  <= pkt_is_2110;
    oRTP_SEQ_NUMBER <= rtp_seq_number;
    oRTP_SEQ_NUM_ERR<= rtp_seq_num_err;
    oRTP_TIMESTAMP  <= rtp_timestamp;
    oRTP_MARKER_SET <= rtp_marker_set;
    
    --------------------------------------------------
    -- ST2022-6
    --------------------------------------------------
    -- HBRMP Header Strippers
    eth_rx_hbrmp_header_strippers_inst: entity work.eth_rx_hbrmp_header_strippers
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        -- Input
        iHBRMP_PKT_VALID=> hbrmp_pkt_valid,
        iHBRMP_PKT_DATA => hbrmp_pkt_data,
        iHBRMP_PKT_FLAG => hbrmp_pkt_flag,
        iHBRMP_PKT_TKEEP=> hbrmp_pkt_tkeep,
        iRTP_MARKER     => rtp_marker,      -- marker flag of RTP, meaning the last packet of one video frame
        -- HBRMP Header Info
        oHBRMP_HEADER   => hbrmp_header,
        -- HBRMP Media Payload Out
        oMD_PL_VALID    => md_pl_valid,
        oMD_PL_FSTART   => md_pl_fstart,    -- flag for the first packet of video frame 
        oMD_PL_DATA     => md_pl_data       -- the data are reverted back to normal order (b[63:56] is the first byte)
    );
    oHBRMP_HEADER   <= hbrmp_header;
    
    -----------------------------------------------------------
    --frame buffer to anti-jitter
    -----------------------------------------------------------
    RX_BUFF_GEN: if gBUFF_EN = '1' generate
    eth_rx_frame_buffer_top_inst: entity work.eth_rx_frame_buffer_top
    Port map( 
        iSYS_RESET      => iPKT_NUM_CLR,
        iETH_AXIS_CLK   => iAXIS_CLK,
        iTIMER_1US      => iTIMER_1US,
        iTIMER_1MS      => iTIMER_1MS,
        
        iVID_CLK        => iVID_CLK,
        iVID_CE         => iVID_CE,
        iVID_STD        => vid_std_2022,
        
        -- HBRMP Media Payload In,from eth_rx_hbrmp_header_strippers
        iMD_PL_VALID    => md_pl_valid,
        iMD_PL_FSTART   => md_pl_fstart,                      -- flag for the first packet of video frame 
        iMD_PL_DATA     => md_pl_data,  -- the data are reverted back to normal order (b[63:56] is the first byte)
        iPKT_ACT_PRES   => pkt_active_pres,
        -- Buffer control
        iBUFFER_ENABLE  => iBUFFER_ENABLE,
        iBUFFER_FRAME   => iBUFFER_FRAME,
        
        -- HBRMP Media Payload Out,to eth_rx_st2110_20_vid_dec
        oMD_PL_VALID    => md_pl_valid_fb_out,
        oMD_PL_FSTART   => md_pl_fstart_fb_out,                      -- flag for the first packet of video frame 
        oMD_PL_DATA     => md_pl_data_fb_out, -- the data are reverted back to normal order (b[63:56] is the first byte) 
            
        -- status and control 
        iBUFF_MAX_PAGE  => "001000",   --total number of video frame buffer page
        iBUFF_PAGE_SIZE => "10" & x"00000",  --
        iPKT_NUM_CLR    => iPKT_NUM_CLR,
        oPIT_MAX_US     => pit_max_us,  --maximum pit,unit ms
        oPIT_MIN_US     => pit_min_us,  --minimal pit,unit ms    
        
        -- DDR32 APP Interface
        iAPP_CLK            => iAPP_CLK,
        oAPP_WR_REQ         => oAPP_WR_REQ,
        iAPP_WR_ACK         => iAPP_WR_ACK,
        oAPP_WR_ADDR        => oAPP_WR_ADDR,
        oAPP_WR_DATA        => oAPP_WR_DATA,
        oAPP_RD_REQ         => oAPP_RD_REQ,
        iAPP_RD_ACK         => iAPP_RD_ACK,
        oAPP_RD_ADDR        => oAPP_RD_ADDR,
        iAppRdDataVal       => iAppRdDataVal,
        iAPP_RD_DATA        => iAPP_RD_DATA
    );
    oPIT_MAX_US <= pit_max_us;
    oPIT_MIN_US <= pit_min_us;
    end generate RX_BUFF_GEN;
    
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK = '1') then
            if(iBUFFER_ENABLE = '1') and (gBUFF_EN = '1') then
                md_pl_valid_fb_dec  <= md_pl_valid_fb_out;
                md_pl_fstart_fb_dec <= md_pl_fstart_fb_out;
                md_pl_data_fb_dec   <= md_pl_data_fb_out;
            else
                md_pl_valid_fb_dec  <= md_pl_valid;
                md_pl_fstart_fb_dec <= md_pl_fstart;
                md_pl_data_fb_dec   <= md_pl_data;
            end if;    
        end if;
    end process;   
    
     -- Video Bus Re-structure
    vid_std_2022    <= get_smpte_std( hbrmp_header.frmt_frame & hbrmp_header.frmt_frate(3 downto 0));
    video_decoder: entity work.eth_rx_hbrmp_payload_dec
    port map(
        -- Ethernet AXIS side
        iAXIS_CLK       => iAXIS_CLK,
        iMD_PL_FSTART   => md_pl_fstart_fb_dec,    -- flag for the first packet of video frame 
        iMD_PL_VALID    => md_pl_valid_fb_dec,
        iMD_PL_DATA     => md_pl_data_fb_dec,      -- the data are reverted back to normal order (b[63:56] is the first byte)
        -- Video Side
        iVID_STD        => vid_std_2022,
        iVID_CLK        => iVID_CLK,
        oVID_CE         => vid_ce_st2022,
        oVID_DATA       => vid_data_st2022,    -- Y/C 20b for all standards
        -- Status
        oVID_BUFF_FULL  => oVID_BUFF_FULL
    );
    
    --------------------------------------------------
    -- ST2110-20
    --------------------------------------------------
    eth_rx_st2110_20_header_strippers_inst: entity work.eth_rx_st2110_20_header_strippers
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        iTIMER_1MS      => iTIMER_1MS,
        -- Input
        iHBRMP_PKT_VALID=> hbrmp_pkt_valid,
        iHBRMP_PKT_DATA => hbrmp_pkt_data,
        iHBRMP_PKT_FLAG => hbrmp_pkt_flag,
        iHBRMP_PKT_TKEEP=> hbrmp_pkt_tkeep,
        iRTP_MARKER     => rtp_marker,          -- marker flag of RTP, meaning the last packet of one video frame
        -- ST2110-20 Header Info
        oVID_F_BIT      => vid_fbit_2110,       -- f bit for interlaced format
        oSDR_LEGNTH     => open,                -- the length of current media payload (in byte)
        oSDR_ROW_NUM    => open,                -- the acitive line number for current media payload
        oSDR_OFFSET     => open,                -- the active pixel index for the first data in current media payload 
        -- ST2110-20 Media Payload Out
        oMD_PL_VALID    => md_pl_valid_2110, 
        oMD_PL_DATA     => md_pl_data_2110,     -- the data are reverted back to normal order (b[63:56] is the first byte)
        -- Status
        oVID_F_END      => vid_f_end_2110,      -- flag for field/frame end, should be captured under oMD_PL_VALID
        oVID_F_START    => vid_f_start_2110,    -- flag for field/frame start, should be captured under oMD_PL_VALID
        oVID_H_END      => vid_h_end_2110,      -- flag for line end, should be captured under oMD_PL_VALID
        oVID_H_START    => vid_h_start_2110,    -- flag for line start, should be captured under oMD_PL_VALID
        oVID_STD        => vid_std_2110
    );
    
    eth_rx_st2110_20_vid_dec_inst: entity work.eth_rx_st2110_20_vid_dec
    port map(
        -- Ethernet AXIS side
        iAXIS_CLK       => iAXIS_CLK,
        iMD_PL_VALID    => md_pl_valid_2110,
        iMD_PL_DATA     => md_pl_data_2110,     -- the data are reverted back to normal order (b[63:56] is the first byte)
        iVID_F_BIT      => vid_fbit_2110,       -- F bit
        iVID_F_END      => vid_f_end_2110,      -- flag for field/frame end, should be captured under oMD_PL_VALID
        iVID_F_START    => vid_f_start_2110,    -- flag for field/frame start, should be captured under oMD_PL_VALID
        iVID_H_END      => vid_h_end_2110,      -- flag for line end, should be captured under oMD_PL_VALID
        iVID_H_START    => vid_h_start_2110,    -- flag for line start, should be captured under oMD_PL_VALID
        -- Video Side
        iVID_PRES       => pkt_active_pres,
        iVID_STD        => vid_std_2110,
        iVID_CLK        => iVID_CLK,
        oVID_CE         => vid_ce_st2110,
        oVID_DATA       => vid_data_st2110,     -- Y/C 20b for all standards
        -- Status
        oVID_BUFF_FULL  => open
    );
    
    --------------------------------------------------
     -- SD Bus Conversion
    --------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (pkt_is_2110='0') then
                dec_vid_ce      <= vid_ce_st2022;
                dec_vid_data    <= vid_data_st2022;
                vid_smpte_std   <= vid_std_2022;
            else
                dec_vid_ce      <= vid_ce_st2110;
                dec_vid_data    <= vid_data_st2110;
                vid_smpte_std   <= vid_std_2110;
            end if;
        end if;
    end process;
    
    vid_std_sd  <= vid_smpte_std(5);
    sd20b_to_10b: entity work.SD20TO10BIT
    port map(
        iCLK_VID    => iVID_CLK,
        iCLK_EN     => dec_vid_ce,
        iVID_FVH    => (others=>'0'),
        iVID_DATA   => dec_vid_data,
        iVID_ALPHA  => (others=>'0'),
        oDATA_EN    => vid_ce_sd10b,
        oVID_FVH    => open,
        oVID_DATA   => vid_data_sd10b,
        oVID_ALPHA  => open
    );
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_std_sd='1' and gSD_BUS_20b='0') then
                vid_ce_out  <= vid_ce_sd10b;
                vid_data_out<= vid_data_sd10b & vid_data_sd10b;
            else
                vid_ce_out  <= dec_vid_ce;
                vid_data_out<= dec_vid_data;
            end if;
        end if;
    end process;
    oVID_CE     <= vid_ce_out;
    oVID_DATA   <= vid_data_out;
    oVID_PRES   <= pkt_active_pres;
    oVID_STD    <= vid_smpte_std;

    --------------------------------------------------
     -- PIT Detection
    --------------------------------------------------
    -- 16 bit counter, the max duration is limited to 2^16 / 27MHz = 2.427ms
    process(iREF_CLK27M)
    begin
        if (iREF_CLK27M'event and iREF_CLK27M='1') then
            hbrmp_pkt_valid_d1  <= hbrmp_pkt_valid;
            hbrmp_pkt_valid_d2  <= hbrmp_pkt_valid_d1;
            hbrmp_pkt_valid_up  <= hbrmp_pkt_valid_d1 and (not hbrmp_pkt_valid_d2);
            if (hbrmp_pkt_valid_up='1') then
                pit_cnt     <= (others=>'0');
            elsif (pit_cnt/=x"FFFF") then
                pit_cnt     <= pit_cnt + '1';
            end if;
        end if;
    end process;
    
    process(iREF_CLK27M)
    begin
        if (iREF_CLK27M'event and iREF_CLK27M='1') then
            if (iPKT_NUM_CLR='1') then
                pit_max     <= (others=>'0');
            elsif (hbrmp_pkt_valid_up='1') then
                if (pit_cnt>pit_max) then
                    pit_max <= pit_cnt;
                end if;
            end if;
        end if;
    end process;
    
    process(iREF_CLK27M)
    begin
        if (iREF_CLK27M'event and iREF_CLK27M='1') then
            if (iPKT_NUM_CLR='1') then
                pit_min     <= (others=>'1');
            elsif (hbrmp_pkt_valid_up='1') then
                if (pit_cnt<pit_min) then
                    pit_min <= pit_cnt;
                end if;
            end if;
        end if;
    end process;
    oPIT_MAX    <= pit_max;
    oPIT_MIN    <= pit_min;
        
    --------------------------------------------------
     -- format error detection (debug only)
    --------------------------------------------------    
    frmt_err_inst: entity work.frmt_err
    generic map(
        gERR_EXT_WID    => 3    -- 2^(n-1) for extending error pulse
        )
    port map(
        iVID_CLK        => iVID_CLK,
        iVID_CLK_EN     => vid_ce_out,
        iVID_DATA       => vid_data_out,
        iVID_STD        => vid_smpte_std,
        iERR_MASK       => "0000",      -- '1' to mask error flag
        iERR_CNT_RST    => '0',
        oERR_CNT        => open,
        oERR_VALUE      => open,        -- Errors for F/V/SAV/EAV
        oERR_FLAG       => open,        -- active high to indicate error asserted
        -- Error Pulse Extension
        iREF_CLK        => '0',
        iTIMER_1MS      => '0',         -- one iREF_CLK clock high
        oERR_EXT        => open         -- Error extended
    );
    
    --------------------------------------------------
    -- ST2110-30
    --------------------------------------------------
    eth_rx_st2110_30_aud_dec_inst: entity work.eth_rx_st2110_30_aud_dec
    generic map(
        gAUD_LLLLRRRR   => '1',     -- audio ouput sequency is L1,L2,L3,L4,R1,R2,R3,R4
        gAUD_CLK_TRANS  => '1'      -- '1' use iVID_CLK for audio output bus, '0' use iAUD_CLK48M
        )
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        iTIMER_1MS      => iTIMER_1MS,
        iVID_F_END      => vid_f_end_2110,
        iVID_STD        => vid_std_2110,
        -- Input
        iAUD_PKT_VALID  => aud_pkt_valid,
        iAUD_PKT_DATA   => aud_pkt_data,
        iAUD_PKT_FLAG   => aud_pkt_flag,
        iAUD_PKT_TKEEP  => aud_pkt_tkeep,
        -- ST2110 Audio Output
        iVID_CLK        => iVID_CLK,
        iAUD_CLK48M     => iAUD_CLK48M,
        oAUD_VALID      => oAUD_VALID,
        oAUD_CHAN       => oAUD_CHAN,
        oAUD_DATA       => oAUD_DATA,
        oAUD_PRES       => oAUD_PRES
    );
    
    -- Video / Audio Distance Measurement
    st2110_va_dist_msr_inst: entity work.st2110_va_dist_msr
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        iRTP_TIMESTAMP  => rtp_timestamp,
        iVID_F_END      => vid_f_end_2110,
        iVID_F_BIT      => vid_fbit_2110,
        iVID_STD        => vid_std_2110,
        iAUD_PKT_VALID  => aud_pkt_valid,
        -- out
        oA2V_MS_OUT     => oA2V_STATUS(7 downto 0),     -- measured in ms, max 200 ms
        oA2V_FRAME_OUT  => oA2V_STATUS(19 downto 16),   -- measured in video frame, max 15 frames
        oA2V_POLARITY   => oA2V_STATUS(24),             -- '0' video is in advance of audio; '1' audio is in advance of video
        oA2V_OUT_RANGE  => oA2V_STATUS(25),             -- indicate the distance is out of range (>200ms)
        oA2V_CAL_DONE   => oA2V_STATUS(31)              -- one clock pulse high to indicate all the values are ready
    );

end RTL;





