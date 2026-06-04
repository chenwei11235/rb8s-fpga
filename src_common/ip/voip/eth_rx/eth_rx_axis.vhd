
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/26  ZK          First draft
--  1.2     2018/06/29  ZK          Add gSD_BUS_20b
--  1.3     2018/07/10  ZK          Connect iMC_RST to module eth_rx_filter_s
--  1.4     2018/07/11  ZK          Change the max length for MC to 1000 bytes
--  1.5     2019/02/22  ZK          Support auto scan mechanism
--  1.6     2019/03/20  ZK          Use iVID_PA_MASK bit 15 as "Rx Stream Disable" control
--  1.7     2019/06/15  ZK          Support PIT detection
--  1.8     2019/08/07  ZK          Support ST2110-20/30
--  1.9     2019/08/09  ZK          Add ports for ST2110 A/V measurement
--  1.10    2019/11/05  ligx        Support receive buffered
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.array_data_pkg.all;
use work.ddr32_intf_pkg.all;

entity eth_rx_axis is
generic(
    gSTRM_VID_EN    : std_logic_vector(5 downto 0):="111111";
    gSTRM_BUFF_EN   : std_logic_vector(5 downto 0):="111111";
    gSD_BUS_20b     : std_logic:='0' -- configure oVID_DATA is 20b (13.5MHz) or 10b (27MHz) for SD format
    );
port (
    iSYS_RESET      : in    std_logic;
    -- ETH Packets
    iAXIS_CLK       : in    std_logic;
    iAXIS_RX_TVALID : in    std_logic;
    iAXIS_RX_DATA   : in    std_logic_vector(63 downto 0);
    iAXIS_RX_TKEEP  : in    std_logic_vector(7 downto 0);
    iAXIS_RX_TLAST  : in    std_logic;
    oAXIS_RX_BW     : out   std_logic_vector(13 downto 0);  -- active number every 10000 clocks
    -- ETH Packets Info
    iETH_PKT_NUM_CLR: in    std_logic;                      -- active high to clear oETH_PKT_NUM
    oETH_PKT_NUM    : out   std_logic_vector(31 downto 0);  -- total ETH packets received in this port
    -- MC Interface
    iMC_RST         : in    std_logic;                      -- this reset should be controlled by MC as well, to clear the FIFO once oMC_PKT_ERROR are asserted
    iMC_CLK         : in    std_logic;
    oMC_PKT_READY   : out   std_logic;                      -- active high indicates there is a pakcet available
    oMC_PKT_LENGTH  : out   std_logic_vector(10 downto 0);  -- entire eth packet length counted in bytes
    iMC_PKT_ACK     : in    std_logic;                       -- one-clock high to indicates reading is completed
    iMC_PKT_REN     : in    std_logic;                       -- one-clock high
    oMC_PKT_RDATA   : out   std_logic_vector(31 downto 0);  -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
    oMC_PKT_ERROR   : out   std_logic_vector(3 downto 0);   -- b0: packet start flag error; b1: buffer full error
    -- Auto Scan Interface
    iSCAN_HOST_CLK  : in    std_logic;
    iSCAN_ENABLE    : in    std_logic;                      -- enable auto scan
    iSCAN_TRIGGER   : in    std_logic;                      -- low-to-high to trigger a scan
    oSCAN_RUNNING   : out   std_logic;                      -- high to indicate scan is running
    iSCAN_RAM_ADDR  : in    std_logic_vector(4 downto 0);  -- RAM read address
    oSCAN_RAM_DATA  : out   std_logic_vector(31 downto 0); -- RAM read data
    -- Video Streaming Controls (b[5:0] for video streaming; b[7:6] unused)
    iVID_PA_MASK    : in    tD16_x8;
    iVID_PA_ETH     : in    tETH_PACKET_x8;
    
    iVID_CE         : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    -- Video Out
    iVID_CLK        : in    tD1_x8;
    oVID_CE         : out   tD1_x8;
    oVID_DATA       : out   tD20_x8;
    oVID_PRES       : out   tD1_x8;
    oVID_STD        : out   tD9_x8;
    oVID_BUFF_FULL  : out   tD1_x8;
    -- ST2110 Audio Output
    iAUD_CLK48M     : in    tD1_x8;
    oAUD_VALID      : out   tD1_x8;
    oAUD_CHAN       : out   tD4_x8;
    oAUD_DATA       : out   tD24_x8;
    oAUD_PRES       : out   tD1_x8;
    oA2V_STATUS     : out   tD32_x8;        -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done; 
    -- Info
    oRTP_SEQ_NUM    : out   tD16_x8;
    oRTP_SEQ_NUM_ERR: out   tD8_x8;         -- Seq Num Error Counter, reset by iETH_PKT_NUM_CLR
    oRTP_TIMESTAMP  : out   tD32_x8;
    iVID_PKT_NUM_CLR: in    tD1_x8;
    oVID_PKT_NUM    : out   tD16_x8;        -- Video packet number for each streaming
    oVID_HBRMP_HD   : out   tHBRMP_HEADER_x8;-- Video HBRMP header info
    oPKT_IS_ST2110  : out   tD1_x8;
    -- PIT Measurement
    iREF_CLK27M     : in    std_logic;
    oPIT_MAX        : out   tD16_x8;        -- cleared by iPKT_NUM_CLR
    oPIT_MIN        : out   tD16_x8;         -- cleared by iPKT_NUM_CLR
    oPIT_MAX_US     : out   tD24_x8;        -- cleared by iPKT_NUM_CLR
    oPIT_MIN_US     : out   tD8_x8;         -- cleared by iPKT_NUM_CLR
    -- ETH RX Buffer control
    iETH_RX_BUFF_EN     : in    tD1_x8;
    iETH_RX_BUFF_FRM    : in    tD8_x8;
    -- DDR32 APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_WR_REQ         : out   tARBITER32_CMD_GRP;
    iAPP_WR_ACK         : in    tARBITER32_CMD_GRP;
    oAPP_WR_ADDR        : out   tARBITER32_ADDR_GRP;
    oAPP_WR_DATA        : out   tARBITER32_DATA_GRP;
    oAPP_RD_REQ         : out   tARBITER32_CMD_GRP;
    iAPP_RD_ACK         : in    tARBITER32_CMD_GRP;
    oAPP_RD_ADDR        : out   tARBITER32_ADDR_GRP;
    iAppRdDataVal       : in    tARBITER32_CMD_GRP;
    iAPP_RD_DATA        : in    tARBITER32_DATA_GRP
    
);
end eth_rx_axis;

architecture RTL of eth_rx_axis is
    
    signal timer_1us            : std_logic;
    signal timer_1ms            : std_logic;
    signal timer_1s             : std_logic;
    
    signal mc_pkt_valid         : std_logic;
    signal mc_pkt_data          : std_logic_vector(63 downto 0);
    signal mc_pkt_length        : std_logic_vector(10 downto 0);
    signal mc_pkt_flag          : std_logic_vector(1 downto 0); 
            
    signal vid_mac_dst_addr     : std_logic_vector(47 downto 0);
    signal vid_mac_src_addr     : std_logic_vector(47 downto 0);
    signal vid_vlan_flag        : std_logic;
    signal vid_vlan_tag         : std_logic_vector(15 downto 0);
    signal vid_length_type      : std_logic_vector(15 downto 0);
    
    signal vid_pkt_valid        : std_logic;
    signal vid_pkt_data         : std_logic_vector(63 downto 0);
    signal vid_pkt_flag         : std_logic_vector(1 downto 0);
    signal vid_pkt_tkeep        : std_logic_vector(7 downto 0);
    
    signal rx_stream_enable     : tD1_x8;
    signal pkt_num_clr          : tD1_x8;
    signal pkt_active_num       : tD16_x8;
    signal pkt_active_pres      : tD1_x8;
    signal pkt_is_st2110        : tD1_x8;
    signal rtp_seq_number       : tD16_x8;
    signal rtp_seq_num_err      : tD8_x8;
    signal rtp_timestamp        : tD32_x8;
    signal rtp_marker_set       : tD1_x8;
    signal hbrmp_header         : tHBRMP_HEADER_x8;
                          
begin

    --------------------------------------------------
    -- Bandwidth Detection
    --------------------------------------------------    
    axis_bandwidth_inst: entity work.axis_bandwidth
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        iAXIS_TVALID    => iAXIS_RX_TVALID,
        iAXIS_TREADY    => '1',
        oAXIS_BW        => oAXIS_RX_BW  -- active number every 10000 clocks
    );

    --------------------------------------------------
    -- Clock Timer
    --------------------------------------------------
    clock_timer_inst: entity work.clock_timer
    port map(
        iRESET          => '0',                      -- low-to-high to reset
        iREFCLK         => iAXIS_CLK,
        iREFCLK_1M_DIV  => conv_std_logic_vector(156-1,10),  -- value to divide iREFCLK to 1MHz
        oTIMER_1US      => timer_1us,
        oTIMER_1MS      => timer_1ms,
        oTIMER_1S       => timer_1s
    );
    
    --------------------------------------------------
    -- MC Receiver
    --------------------------------------------------
    -- filter based on packet length only
    eth_rx_filter_s_inst: entity work.eth_rx_filter_s
    port map(
        iSYS_RESET      => (iSYS_RESET or iMC_RST),
        -- AXIS Interface
        iAXIS_CLK       => iAXIS_CLK,
        iAXIS_RX_TVALID => iAXIS_RX_TVALID,
        iAXIS_RX_DATA   => iAXIS_RX_DATA,
        iAXIS_RX_TKEEP  => iAXIS_RX_TKEEP,
        iAXIS_RX_TLAST  => iAXIS_RX_TLAST,
        -- Filtered Output
        oETH_PKT_VALID  => mc_pkt_valid,
        oETH_PKT_DATA   => mc_pkt_data,
        oETH_PKT_LENGTH => mc_pkt_length,    -- entire eth packet length counted in bytes
        oETH_PKT_FLAG   => mc_pkt_flag,    -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
        -- Filter Parameters
        iMAX_PKT_LENGTH => conv_std_logic_vector(512,11),  -- packet length counted in byte
        -- Info
        oPKT_ACTIVE_NUM => open,    -- indicate the active packet number after filter
        oPKT_RST_NUM    => open,    -- indicate the reset amount due to unexpected conditions
        -- Debugs
        oDEBUG_OUT      => open
     );
     
    -- MC interface
    eth_rx_mc_intf_inst: entity work.eth_rx_mc_intf
    port map(
        iSYS_RESET      => iSYS_RESET,                      
        -- ETH Packets
        iAXIS_CLK       => iAXIS_CLK,
        iETH_PKT_VALID  => mc_pkt_valid,
        iETH_PKT_DATA   => mc_pkt_data,
        iETH_PKT_LENGTH => mc_pkt_length,       -- entire eth packet length counted in bytes
        iETH_PKT_FLAG   => mc_pkt_flag,         -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
        -- MC Interface
        iMC_RST         => iMC_RST,             -- this reset should be controlled by MC as well, to clear the FIFO once oMC_PKT_ERROR are asserted
        iMC_CLK         => iMC_CLK,
        oMC_PKT_READY   => oMC_PKT_READY,
        oMC_PKT_LENGTH  => oMC_PKT_LENGTH,      -- entire eth packet length counted in bytes
        iMC_PKT_ACK     => iMC_PKT_ACK,         -- one-clock high to indicates reading is completed
        iMC_PKT_REN     => iMC_PKT_REN,         -- one-clock high
        oMC_PKT_RDATA   => oMC_PKT_RDATA,       -- ETH order (b[7:0] is the first byte), the data is ready in three clocks after iMC_PKT_REN is asserted
        oMC_PKT_ERROR   => oMC_PKT_ERROR        -- b0: packet start flag error; b1: buffer full error
    );
     
    --------------------------------------------------
     -- Video Receiver
     --------------------------------------------------
     -- eth header strippers
     eth_rx_header_strippers_inst: entity work.eth_rx_header_strippers
     port map(
        iSYS_RESET      => iSYS_RESET,
        -- AXIS Interface
        iAXIS_CLK       => iAXIS_CLK,
        iAXIS_RX_TVALID => iAXIS_RX_TVALID,
        iAXIS_RX_DATA   => iAXIS_RX_DATA,
        iAXIS_RX_TKEEP  => iAXIS_RX_TKEEP,
        iAXIS_RX_TLAST  => iAXIS_RX_TLAST,
         -- ETH header info
        oMAC_DST_ADDR   => vid_mac_dst_addr,
        oMAC_SRC_ADDR   => vid_mac_src_addr,
        oVLAN_FLAG      => vid_vlan_flag,      -- '1' indicate the VLAN flag is 0x8100
        oVLAN_TAG       => vid_vlan_tag,
        oLENGTH_TYPE    => vid_length_type,
        -- Stream info
        oETH_PKT_VALID  => vid_pkt_valid,
        oETH_PKT_DATA   => vid_pkt_data,
        oETH_PKT_FLAG   => vid_pkt_flag,       -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
        oETH_PKT_TKEEP  => vid_pkt_tkeep,      -- bytes number for the last packet
        -- Packet Counter
        iETH_PKT_NUM_CLR=> iETH_PKT_NUM_CLR,
        oETH_PKT_NUM    => oETH_PKT_NUM,
        -- Debugs
        oDEBUG_OUT      => open
    );
    
    -- auto scan 
    eth_rx_auto_scan_inst: entity work.eth_rx_auto_scan
    port map(
        iSYS_RESET      => iSYS_RESET,
        iAXIS_CLK       => iAXIS_CLK,
        iTIMER_1MS      => timer_1ms,
        -- ETH header info
        iVLAN_FLAG      => vid_vlan_flag,   -- '1' indicate the VLAN flag is 0x8100
        iVLAN_TAG       => vid_vlan_tag,
        -- Stream info
        iETH_PKT_VALID  => vid_pkt_valid,
        iETH_PKT_DATA   => vid_pkt_data,
        -- Auto Scan Interface
        iSCAN_HOST_CLK  => iSCAN_HOST_CLK,
        iSCAN_ENABLE    => iSCAN_ENABLE,    -- enable auto scan
        iSCAN_TRIGGER   => iSCAN_TRIGGER,   -- low-to-high to trigger a scan
        oSCAN_RUNNING   => oSCAN_RUNNING,   -- high to indicate scan is running
        iSCAN_RAM_ADDR  => iSCAN_RAM_ADDR,  -- RAM read address
        oSCAN_RAM_DATA  => oSCAN_RAM_DATA   -- RAM read data
    );
            
    -- eth filters based on parameters
    stream_video_grp: for i in 0 to 5 generate
    stream_video_ch: if gSTRM_VID_EN(i)='1' generate
        
        pkt_num_clr(i)      <= iVID_PKT_NUM_CLR(i);
        oVID_PKT_NUM(i)     <= pkt_active_num(i);
        oVID_HBRMP_HD(i)    <= hbrmp_header(i);
        oRTP_SEQ_NUM(i)     <= rtp_seq_number(i);
        oRTP_SEQ_NUM_ERR(i) <= rtp_seq_num_err(i);
        oRTP_TIMESTAMP(i)   <= rtp_timestamp(i);
        oPKT_IS_ST2110(i)   <= pkt_is_st2110(i);
        
        process(iAXIS_CLK)
        begin
            if (iAXIS_CLK'event and iAXIS_CLK='1') then
                rx_stream_enable(i) <= (not iVID_PA_MASK(i)(15));   -- iVID_PA_MASK bit 15 is used as "disable" control
            end if;
        end process;
        
        eth_rx_video_top_inst: entity work.eth_rx_video_top
        generic map(
            gSD_BUS_20b     => gSD_BUS_20b,  -- configure oVID_DATA is 20b (13.5MHz) or 10b (27MHz) for SD format
            gBUFF_EN        => gSTRM_BUFF_EN(i)
            )
        port map(
            iSYS_RESET      => iSYS_RESET,
            iAXIS_CLK       => iAXIS_CLK,              
            iTIMER_1US      => timer_1us,
            iTIMER_1MS      => timer_1ms,
            iTIMER_1S       => timer_1s,
            -- ETH header info
            iMAC_DST_ADDR   => vid_mac_dst_addr,
            iMAC_SRC_ADDR   => vid_mac_src_addr,
            iVLAN_FLAG      => vid_vlan_flag,                     -- '1' indicate the VLAN flag is 0x8100
            iVLAN_TAG       => vid_vlan_tag,
            iLENGTH_TYPE    => vid_length_type,
            -- Stream info
            iETH_PKT_VALID  => (vid_pkt_valid and rx_stream_enable(i)),
            iETH_PKT_DATA   => vid_pkt_data,
            iETH_PKT_FLAG   => vid_pkt_flag,       -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
            iETH_PKT_TKEEP  => vid_pkt_tkeep,      -- bytes number for the last packet
            -- Filter Parameters
            iPA_MASK_EN     => iVID_PA_MASK(i),
            iPA_MAC_DST_ADDR=> iVID_PA_ETH(i).eth_header.mac_dst,
            iPA_VLAN_TAG    => iVID_PA_ETH(i).eth_header.vlan_tag,
            iPA_SRC_IP_ADDR => iVID_PA_ETH(i).ip_header.src_ip_addr,
            iPA_DST_IP_ADDR => iVID_PA_ETH(i).ip_header.dst_ip_addr,
            iPA_UDP_DST_PORT=> iVID_PA_ETH(i).udp_header.dst_port,
            iPA_IPv4_DSCP   => iVID_PA_ETH(i).ip_header.dscp,
            -- Packets Status
            iPKT_NUM_CLR    => pkt_num_clr(i),
            oPKT_ACTIVE_NUM => pkt_active_num(i),  -- indicate the active packet number after filter
            oPKT_ACTIVE_PRES=> pkt_active_pres(i),
            oPKT_IS_ST2110  => pkt_is_st2110(i),
            oRTP_SEQ_NUMBER => rtp_seq_number(i),
            oRTP_SEQ_NUM_ERR=> rtp_seq_num_err(i),
            oRTP_TIMESTAMP  => rtp_timestamp(i),
            oRTP_MARKER_SET => rtp_marker_set(i),
            oHBRMP_HEADER   => hbrmp_header(i),
            -- PIT Measurement
            iREF_CLK27M     => iREF_CLK27M,
            oPIT_MAX        => oPIT_MAX(i),      -- cleared by iPKT_NUM_CLR
            oPIT_MIN        => oPIT_MIN(i),      -- cleared by iPKT_NUM_CLR
            oPIT_MAX_US     => oPIT_MAX_US(i),      -- cleared by iPKT_NUM_CLR
            oPIT_MIN_US     => oPIT_MIN_US(i),      -- cleared by iPKT_NUM_CLR
            iVID_CE         => iVID_CE,
            
            iBUFFER_ENABLE  => iETH_RX_BUFF_EN(i),
            iBUFFER_FRAME   => iETH_RX_BUFF_FRM(i)(6 downto 0),
            -- Video Out
            iVID_CLK        => iVID_CLK(i),         -- high speed video clock, like 148.5MHz
            oVID_CE         => oVID_CE(i),
            oVID_DATA       => oVID_DATA(i),        -- Y/C 20b for all formats
            oVID_PRES       => oVID_PRES(i),
            oVID_STD        => oVID_STD(i),
            oVID_BUFF_FULL  => oVID_BUFF_FULL(i),
            -- ST2110 Audio Output
            iAUD_CLK48M     => iAUD_CLK48M(i),
            oAUD_VALID      => oAUD_VALID(i),
            oAUD_CHAN       => oAUD_CHAN(i),   -- only support 8 channels
            oAUD_DATA       => oAUD_DATA(i),
            oAUD_PRES       => oAUD_PRES(i),
            oA2V_STATUS     => oA2V_STATUS(i),   -- b[7:0] a2v in ms; b[19:16] a2v in frame; b[24] polority; b[25] out of range; b[31] cal done;  
            -- DDR32 APP Interface
            iAPP_CLK            => iAPP_CLK,
            oAPP_WR_REQ         => oAPP_WR_REQ(i),
            iAPP_WR_ACK         => iAPP_WR_ACK(i),
            oAPP_WR_ADDR        => oAPP_WR_ADDR(i),
            oAPP_WR_DATA        => oAPP_WR_DATA(i),
            oAPP_RD_REQ         => oAPP_RD_REQ(i),
            iAPP_RD_ACK         => iAPP_RD_ACK(i),
            oAPP_RD_ADDR        => oAPP_RD_ADDR(i),
            iAppRdDataVal       => iAppRdDataVal(i),
            iAPP_RD_DATA        => iAPP_RD_DATA(i)
        );
    
    end generate stream_video_ch;
    end generate stream_video_grp;
                
end RTL;





