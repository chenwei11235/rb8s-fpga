
--*******************************************************************************************************************
--  Description:
--  Received eth st2022 payload,storage into frame buffer
--  According to jitter of eth packet,smoothing eth data stream rate
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/06/26  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.array_data_pkg.all;

entity eth_rx_frame_buffer_top is
Port ( 
    iSYS_RESET      : in    std_logic;
    iETH_AXIS_CLK   : in    std_logic;
    iTIMER_1US      : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    
    iVID_CLK        : in    std_logic;
    iVID_CE         : in    std_logic_vector(7 downto 0);
    iVID_STD        : in    std_logic_vector(8 downto 0);
    
    -- HBRMP Media Payload In,from eth_rx_hbrmp_header_strippers
    iMD_PL_VALID    : in   std_logic;
    iMD_PL_FSTART   : in   std_logic;                       -- flag for the first packet of video frame 
    iMD_PL_DATA     : in   std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    iPKT_ACT_PRES   : in   std_logic;                       -- indicate eth active packet present 
    -- Buffer control
    iBUFFER_ENABLE  : in    std_logic;
    iBUFFER_FRAME   : in    std_logic_vector(6 downto 0);
    -- HBRMP Media Payload Out,to eth_rx_st2110_20_vid_dec
    oMD_PL_VALID    : out   std_logic;
    oMD_PL_FSTART   : out   std_logic;                      -- flag for the first packet of video frame 
    oMD_PL_DATA     : out   std_logic_vector(63 downto 0);   -- the data are reverted back to normal order (b[63:56] is the first byte) 
        
    -- status and control 
    iBUFF_MAX_PAGE  : in    std_logic_vector(5 downto 0);   --total number of video frame buffer page
    iBUFF_PAGE_SIZE : in    std_logic_vector(21 downto 0);  --
    iPKT_NUM_CLR    : in    std_logic;
    oPIT_MAX_US     : out   std_logic_vector(23 downto 0);  --maximum pit,unit us
    oPIT_MIN_US     : out   std_logic_vector(7 downto 0);  --minimal pit,unit us    
    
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
end eth_rx_frame_buffer_top;

architecture Behavioral of eth_rx_frame_buffer_top is
    signal sys_rst              : std_logic;
    signal buff_wr_page_num     : std_logic_vector(5 downto 0);
    signal buff_rd_page_num     : std_logic_vector(5 downto 0);
    
    signal buff_wr_pkt_num      : std_logic_vector(12 downto 0);
    signal buff_rd_pkt_num      : std_logic_vector(12 downto 0);
    
    signal buff_wr_reset        : std_logic;
    signal buff_rd_reset        : std_logic;
    
    signal vid_start            : std_logic;
    signal eth_pkt_start        : std_logic;

begin
    
    PIT_detector_inst : entity work.PIT_detector
    Port map (
        iETH_AXIS_CLK   => iETH_AXIS_CLK,
        iTIMER_1US      => iTIMER_1US,
        
        -- HBRMP Media Payload In,from eth_rx_hbrmp_header_strippers
        iMD_PL_VALID    => iMD_PL_VALID,
        iPKT_NUM_CLR    => iPKT_NUM_CLR,
        
        oPIT_MAX        => oPIT_MAX_US,
        oPIT_MIN        => oPIT_MIN_US
    );
    
    sys_rst <= iSYS_RESET or (not iBUFFER_ENABLE);
    buff_ctrl_inst : entity work.buff_ctrl
    Port map(
       iETH_AXI_CLK            => iETH_AXIS_CLK,                    --use ETH_AXI_CLK
       iSYS_RST                => sys_rst,
       iTIMER_US               => iTIMER_1US,
       iMD_PL_FSTART           => iMD_PL_FSTART,
       iPKT_ACT_PRES           => iPKT_ACT_PRES,       
       iVID_START              => vid_start,
       
       iBUFF_MAX_PAGE           => iBUFF_MAX_PAGE,
       -- write buffer status
       oBUFF_WR_PAGE_NUM       => buff_wr_page_num,     -- current write ddr page number 
       iBUFF_WR_PKT_NUM        => buff_wr_pkt_num,      -- current write packet number inside page
       -- read buffer status
       oBUFF_RD_PAGE_NUM       => buff_rd_page_num,       -- current read ddr page number 
       iBUFF_RD_PKT_NUM        => buff_rd_pkt_num,      -- current read packet number inside page
       -- wr/rd buffer control
       iBUFF_DELAY_FRAME       => iBUFFER_FRAME(5 downto 0)
    );     
    
    buff_wr_reset   <= (iSYS_RESET or (NOT iPKT_ACT_PRES));
    eth_wr_top_inst: entity work.eth_wr_top
    Port map( 
        iRESET          => iSYS_RESET,
        iAXIS_CLK       => iETH_AXIS_CLK,
        
        -- HBRMP Media Payload In        
        iMD_PL_VALID    => iMD_PL_VALID,
        iMD_PL_FSTART   => iMD_PL_FSTART,                   -- flag for the first packet of video frame 
        iMD_PL_DATA     => iMD_PL_DATA,                     -- the data are reverted back to normal order (b[63:56] is the first byte)
        
        -- buffer parameter             
        iBUFF_PAGE_NUM  => buff_wr_page_num,
        iBUFF_PAGE_SIZE => iBUFF_PAGE_SIZE,
        oBUFF_PKT_NUM   => open,
        
        -- DDR32 APP Interface
        iAPP_CLK        => iAPP_CLK,
        oAPP_WR_REQ     => oAPP_WR_REQ,
        iAPP_WR_ACK     => iAPP_WR_ACK,
        oAPP_WR_ADDR    => oAPP_WR_ADDR,
        oAPP_WR_DATA    => oAPP_WR_DATA
    );
    
    buff_rd_reset   <= (iSYS_RESET or (NOT iPKT_ACT_PRES));
    eth_rd_top_inst : entity work.eth_rd_top
    Port map(
        iRESET          => buff_rd_reset,
        iRD_PTR_RESET   => '0',
        
        iVID_CLK        => iVID_CLK,                --clk150m
        iVID_CE         => iVID_CE,                 -- video clock enable for each standard running under iPROC_CLK150M
        iVID_STD        => iVID_STD,
        oVID_START_PKT  => vid_start,
        
        -- buffer parameter
        iBUFF_PAGE_NUM  => buff_rd_page_num,   -- current read DDR buffer pgae,
        iBUFF_PAGE_SIZE => iBUFF_PAGE_SIZE,
        
        -- HBRMP Media Payload Out    
        iETH_AXI_CLK    => iETH_AXIS_CLK,
        oMD_PL_VALID    => oMD_PL_VALID,
        oMD_PL_FSTART   => oMD_PL_FSTART,                      -- flag for the first packet of video frame 
        oMD_PL_DATA     => oMD_PL_DATA,  -- the data are reverted back to normal order (b[63:56] is the first byte)       
        
        -- DDR32 APP Interface
        iAPP_CLK        => iAPP_CLK,
        oAPP_RD_REQ     => oAPP_RD_REQ,
        iAPP_RD_ACK     => iAPP_RD_ACK,
        oAPP_RD_ADDR    => oAPP_RD_ADDR,
        iAppRdDataVal   => iAppRdDataVal,
        iAPP_RD_DATA    => iAPP_RD_DATA
    );

end Behavioral;
