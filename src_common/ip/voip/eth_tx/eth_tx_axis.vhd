
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/06/29  ZK          Add gSD_BUS_20b
--  1.3     2019/08/07  ZK          Support ST2110-20/30
--  1.4     2019/09/30  ligx        Split iRTP_TS_VID over two independent port iRTP_TS_VID_2022 and iRTP_TS_VID_2110 
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.array_data_pkg.all;
use work.eth_packet_pkg.all;

entity eth_tx_axis is
generic(
    gSTRM_VID_EN    : std_logic_vector(5 downto 0):="111111";
    gSTRM_2110_EN   : std_logic_vector(5 downto 0):="111111";
    gSD_BUS_20b     : std_logic:='0'                        -- configure video bus is 20b (13.5MHz) or 10b (27MHz) for SD format
    );
port (
    -- General
    iSYS_RESET      : in    std_logic;
    iRTP_TS_VID_2022     : in    std_logic_vector(31 downto 0);  -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
    iRTP_TS_VID_2110     : in    std_logic_vector(31 downto 0);
    iRTP_TS_AUD     : in    std_logic_vector(31 downto 0);  -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
    -- MC Pakcet Bus
    iMC_PKT_RST     : in    std_logic;
    iMC_PKT_CLK     : in    std_logic;
    iMC_PKT_REQ     : in    std_logic;                      -- low-to-high for a request
    iMC_PKT_LENGTH  : in    std_logic_vector(10 downto 0);  -- counted in byte, should be ready before iPKT_REQ is high
    iMC_PKT_WEN     : in    std_logic; 
    iMC_PKT_WDATA   : in    std_logic_vector(31 downto 0);
    oMC_PKT_ERROR   : out   std_logic_vector(3 downto 0);
    -- Video Streaming Controls
    iVID_STRM_EN    : in    tD1_x8;                         -- b[5:0] for video streaming client; b[7:6] unused
    iVID_STRM_2110  : in    tD1_x8;
    iVID_ETH_CFG    : in    tETH_PACKET_x8;                 -- array [5:0] for video streaming client
    -- Video Bus (only bus 0-5 are useful)
    iVID_CLK        : in    tD1_x8;
    iVID_CE         : in    tD1_x8;
    iVID_DATA       : in    tD20_x8;
    iVID_PRES       : in    tD1_x8;
    iVID_STD        : in    tD9_x8;
    -- Audio Bus (for ST2110, only bus 0-5 are useful)
    iAUD_CLK48M     : in    tD1_x8;
    iAUD_VALID      : in    tD1_x8;
    iAUD_CHAN       : in    tD4_x8;
    iAUD_DATA       : in    tD24_x8;
    iAUD_CUVZ       : in    tD4_x8;
    -- ETH Core AXIS Interface
    iAXIS_CLK       : in    std_logic;
    oAXIS_TX_TVALID : out   std_logic;
    oAXIS_TX_DATA   : out   std_logic_vector(63 downto 0);
    oAXIS_TX_TKEEP  : out   std_logic_vector(7 downto 0);
    oAXIS_TX_TLAST  : out   std_logic;
    iAXIS_TX_TREADY : in    std_logic;
    oAXIS_TX_BW     : out   std_logic_vector(13 downto 0)
);
end eth_tx_axis;

architecture RTL of eth_tx_axis is
     
    signal vid_packer_rst       : tD1_x8;
    signal vid_enc_reset        : tD1_x8;
    signal vid_buff_req         : tD1_x8;
    signal vid_payload_length   : tD11_x8;
    signal vid_buff_ack         : tD1_x8;
    signal vid_buff_ren         : tD1_x8;
    signal vid_buff_rdata       : tD64_x8;
    signal vid_eth_pkt_cfg      : tETH_PACKET_x8;
    signal vid_eth_pkt_enc      : tETH_PACKET_x8;
    signal vid_packer_status    : tD4_x8;
    signal vid_ts_clk           : tD1_x8;
    signal vid_timestamp        : tD32_x8;
    signal st2110_seq_num_ext   : tD16_x8; 
    signal st2110_sdr_length    : tD16_x8;
    signal st2110_sdr_row_num   : tD15_x8;
    signal st2110_sdr_offset    : tD15_x8;
    signal st2110_vid_f_bit     : tD1_x8;
    signal am_payload_length    : tD11_x8;
    signal am_buff_req          : tD1_x8;
    signal am_buff_ack          : tD1_x8;
    signal am_buff_ren          : tD1_x8;
    signal am_buff_rdata        : tD64_x8;
    signal am_seq_num           : tD16_x8;
    
    signal client_req           : tD1_x8;
    signal client_ack           : tD1_x8;
    signal client_rst           : tD1_x8;
    signal client_fifo_ren      : tD1_x8;
    signal client_fifo_rdata    : tD70_x8;
             
    signal brdg_fifo_rst        : std_logic;
    signal brdg_fifo_alfull     : std_logic;
    signal brdg_fifo_wen        : std_logic;
    signal brdg_fifo_wdata      : std_logic_vector(67 downto 0); 
    
    signal axis_tx_tvalid       : std_logic;
    
--    attribute mark_debug        : string;
--    attribute mark_debug of client_req      : signal is "true";
--    attribute mark_debug of client_ack      : signal is "true";
--    attribute mark_debug of client_fifo_ren : signal is "true";
    
--    attribute mark_debug of brdg_fifo_alfull: signal is "true";
--    attribute mark_debug of brdg_fifo_wen   : signal is "true";
--    attribute mark_debug of brdg_fifo_wdata : signal is "true";
    
--    attribute mark_debug of oAXIS_TX_TVALID : signal is "true";
--    attribute mark_debug of oAXIS_TX_DATA   : signal is "true";
--    attribute mark_debug of oAXIS_TX_TKEEP  : signal is "true";
--    attribute mark_debug of oAXIS_TX_TLAST  : signal is "true";
--    attribute mark_debug of iAXIS_TX_TREADY : signal is "true";
--    attribute mark_debug of oAXIS_TX_BW     : signal is "true";
           
begin
    
    vid_eth_cfg_assign: for i in 1 to 6 generate
        vid_eth_pkt_cfg(i)  <= iVID_ETH_CFG(i-1);
    end generate vid_eth_cfg_assign;
        
    -- client 0 is used for protocal link (microblaze)
    mc_client: entity work.eth_tx_protocol_packer
    generic map(
        gPKT_ETH_ORDER      => '1'    -- configure whether PKT data is ETH order, if not, the bus will be re-ordered inner this module
        )
    port map(
        iSYS_RESET          => (iSYS_RESET or iMC_PKT_RST),
        iCLIENT_RESET       => client_rst(0),       -- client request from eth_tx_arbiter
        -- Protocol Interface
        iPKT_CLK            => iMC_PKT_CLK,
        iPKT_REQ            => iMC_PKT_REQ,         -- low-to-high for a request
        iPKT_LENGTH         => iMC_PKT_LENGTH,      -- counted in byte, should be ready before iPKT_REQ is high
        iPKT_WEN            => iMC_PKT_WEN, 
        iPKT_WDATA          => iMC_PKT_WDATA,
        -- ETH AXIS arbiter interface
        iAXIS_CLK           => iAXIS_CLK,
        iAXIS_FIFO_REN      => client_fifo_ren(0),
        oAXIS_FIFO_RDATA    => client_fifo_rdata(0),
        oAXIS_REQ           => client_req(0),
        -- debugs
        oERRORS             => oMC_PKT_ERROR
    );
    
    -- client 1-6 is used for video streaming
    video_clients_grp: for i in 1 to 6 generate
    video_clients_ch: if gSTRM_VID_EN(i-1)='1' generate
        
        vid_packer_rst(i)   <= iSYS_RESET or client_rst(i) or (not iVID_STRM_EN(i-1));
        video_packer_inst: entity work.eth_tx_video_packer
        generic map(
            gSD_BUS_20b         => gSD_BUS_20b      -- whether the input bus is 20b for SD standard, if false, then 10bto20 block will be added.
            )
        port map(
            iSYS_RESET          => vid_packer_rst(i),
            oENC_RESET          => vid_enc_reset(i),
            -- Packet Type
            iPKT_ST2110         => (iVID_STRM_2110(i-1) and gSTRM_2110_EN(i-1)),    -- '0' for ST2022-6; '1' for ST2110
            -- Video Interface
            iVID_CLK            => iVID_CLK(i-1),
            iVID_CE             => iVID_CE(i-1),
            iVID_DATA           => iVID_DATA(i-1),
            iVID_PRES           => iVID_PRES(i-1),
            iVID_STD            => iVID_STD(i-1),
            -- eth_hbrmp_encapsulate Interface
            iAXIS_CLK           => iAXIS_CLK,
            oVID_BUFF_REQ       => vid_buff_req(i),         -- video buffer request, cleared by oVID_BUFF_ACK
            oVID_PAYLOAD_LENGTH => vid_payload_length(i),   -- number of video payload data for currnet request (counted in bytes)
            iVID_BUFF_ACK       => vid_buff_ack(i),         -- one clock high
            iVID_BUFF_REN       => vid_buff_ren(i),
            oVID_BUFF_RDATA     => vid_buff_rdata(i),
            -- ST2110 Info
            oST2110_SEQ_NUM_EXT => st2110_seq_num_ext(i), 
            oST2110_SDR_LENGTH  => st2110_sdr_length(i),
            oST2110_SDR_ROW_NUM => st2110_sdr_row_num(i),
            oST2110_SDR_OFFSET  => st2110_sdr_offset(i),
            oST2110_F_BIT       => st2110_vid_f_bit(i),
            -- Ethernect Packets
            iETH_PACKET_CFG     => vid_eth_pkt_cfg(i),
            oETH_PACKET_ENC     => vid_eth_pkt_enc(i),
            -- timestamps
            oVID_TS_CLK         => vid_ts_clk(i),
            oVID_TIMESTAMP      => vid_timestamp(i),
            -- debugs
            oSTATUS             => vid_packer_status(i)
        );
        
        st2110_tx_en: if (gSTRM_2110_EN(i-1)='1') generate
            am_packer_inst: entity work.eth_tx_2110_am_packer
            generic map(
                gCHAN_REORDER_EN    => '1'    -- see description in the file header
                )
            port map(
                iSYS_RESET          => (vid_packer_rst(i) or (not iVID_STRM_2110(i-1))),
                -- Audio Interface
                iAUD_CLK48M         => iAUD_CLK48M(i-1),        -- audio clock, 48MHz
                iAUD_VALID          => iAUD_VALID(i-1), 
                iAUD_CHAN           => iAUD_CHAN(i-1),          -- audio channel, bit 3 for L/R
                iAUD_DATA           => iAUD_DATA(i-1), 
                iAUD_CUVZ           => iAUD_CUVZ(i-1), 
                -- eth_hbrmp_encapsulate Interface
                iAXIS_CLK           => iAXIS_CLK,
                oPAYLOAD_LENGTH     => am_payload_length(i),   -- number of video payload data for currnet request (counted in bytes)
                oBUFF_REQ           => am_buff_req(i),                      --  buffer request, cleared by iBUFF_ACK
                iBUFF_ACK           => am_buff_ack(i),                      -- one clock high
                iBUFF_REN           => am_buff_ren(i),
                oBUFF_RDATA         => am_buff_rdata(i),
                -- RTP Sequency Number
                iSEQ_NUM_CLEAR      => '0',
                oAM_SEQ_NUM         => am_seq_num(i),  -- under iAXIS_CLK domain
                -- debugs
                oSTATUS             => open
            );
        end generate st2110_tx_en;
        
        hbrmp_encapsulate_inst:entity work.eth_hbrmp_encapsulate
		port map(
            iSYS_RESET          => vid_enc_reset(i),
            iAXIS_CLK           => iAXIS_CLK,
            iETH_PACKET         => vid_eth_pkt_enc(i),
            iPKT_ST2110         => iVID_STRM_2110(i-1),    -- '0' for ST2022-6; '1' for ST2110
    		-- Video Buffer Interface
            iVID_BUFF_REQ       => vid_buff_req(i),         -- video buffer request, cleared by oVID_BUFF_ACK
            iVID_PAYLOAD_LENGTH => vid_payload_length(i),   -- number of video payload data for currnet request (counted in bytes)
    		oVID_BUFF_ACK    	=> vid_buff_ack(i),         -- one clock high
    		oVID_BUFF_REN    	=> vid_buff_ren(i),
    		iVID_BUFF_RDATA     => vid_buff_rdata(i),
            -- ST2110 info
            iST2110_SEQ_NUM_EXT => st2110_seq_num_ext(i),  
            iST2110_SDR_LENGTH  => st2110_sdr_length(i),
            iST2110_SDR_ROW_NUM => st2110_sdr_row_num(i),
            iST2110_SDR_OFFSET  => st2110_sdr_offset(i),
            iST2110_F_BIT       => st2110_vid_f_bit(i),
            -- Audio/Metadata Buffer Interface
            iAM_BUFF_REQ        => am_buff_req(i),
            iAM_PAYLOAD_LENGTH  => am_payload_length(i),
            oAM_BUFF_ACK        => am_buff_ack(i),
            oAM_BUFF_REN        => am_buff_ren(i),
            iAM_BUFF_RDATA      => am_buff_rdata(i),
            iAM_SEQ_NUM         => am_seq_num(i),
    		-- ETH AXIS arbiter interface
    		iAXIS_FIFO_REN      => client_fifo_ren(i),
    		oAXIS_FIFO_RDATA    => client_fifo_rdata(i),
    		oAXIS_REQ           => client_req(i),
    		-- timestamps
            iRTP_TS_VID_2022    => iRTP_TS_VID_2022,     -- RTP timestamp for video, under iAXIS_CLK domain (counted in 27MHz, used for ST2022-6/ST2110)
            iRTP_TS_VID_2110    => iRTP_TS_VID_2110,
            iRTP_TS_AUD         => iRTP_TS_AUD,     -- RTP timestamp for audio, under iAXIS_CLK domain (counted in 48KHz, used for ST2110)
    		iVID_TS_CLK         => vid_ts_clk(i), 
    		iVID_TS_VALUE       => vid_timestamp(i)
		);
    end generate video_clients_ch;
    end generate video_clients_grp;
    
    eth_tx_arbiter_inst: entity work.eth_tx_arbiter
    port map(
        iSYS_RST        => iSYS_RESET,
        iSYS_CLK        => iAXIS_CLK,
        iCLIENT_REQ     => client_req,
        oCLIENT_ACK     => client_ack,
        oCLIENT_RST     => client_rst,
        oCLIENT_FREN    => client_fifo_ren,
        iCLIENT_FDATA   => client_fifo_rdata,
        oBRDG_FIFO_RST  => brdg_fifo_rst,
        iBRDG_FIFO_ALFUL=> brdg_fifo_alfull,
        oBRDG_FIFO_WEN  => brdg_fifo_wen,
        oBRDG_FIFO_WDATA=> brdg_fifo_wdata
    );
    
    axis_tx_fifo_bridge_inst: entity work.axis_tx_fifo_bridge
    generic map(
        gFIFO_DEPTH_LOG2=> 8
        )
    port map(
        iFIFO_RESET     => brdg_fifo_rst,
        iFIFO_WCLK      => iAXIS_CLK,
        iFIFO_WEN       => brdg_fifo_wen,
        iFIFO_WDATA     => brdg_fifo_wdata,
        oFIFO_ALFULL    => brdg_fifo_alfull,
        iAXIS_CLK       => iAXIS_CLK,
        oAXIS_TX_TVALID => axis_tx_tvalid,
        oAXIS_TX_DATA   => oAXIS_TX_DATA,
        oAXIS_TX_TKEEP  => oAXIS_TX_TKEEP,
        oAXIS_TX_TLAST  => oAXIS_TX_TLAST,
        iAXIS_TX_TREADY => iAXIS_TX_TREADY
    );
    oAXIS_TX_TVALID <= axis_tx_tvalid;
    
    -- Bandwidth Detection   
    axis_bandwidth_inst: entity work.axis_bandwidth
    port map(
        iAXIS_CLK       => iAXIS_CLK,
        iAXIS_TVALID    => axis_tx_tvalid,
        iAXIS_TREADY    => iAXIS_TX_TREADY,
        oAXIS_BW        => oAXIS_TX_BW  -- active number every 10000 clocks
    );
                    
end RTL;





