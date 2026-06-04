
--*******************************************************************************************************************
--  Description:
--  Received eth st2022 payload,storage into frame buffer
--  According to jitter of eth packet,smoothing eth data stream rate
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/21  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_wr_top is
Port ( 
    iRESET          : in   std_logic;
    iAXIS_CLK       : in    std_logic;
    
    -- HBRMP Media Payload In    
    iMD_PL_VALID    : in   std_logic;
    iMD_PL_FSTART   : in   std_logic;                       -- flag for the first packet of video frame 
    iMD_PL_DATA     : in   std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    
    -- buffer parameter  
    iBUFF_PAGE_SIZE : in    std_logic_vector(21 downto 0);  
    iBUFF_PAGE_NUM  : in    std_logic_vector(5 downto 0);  
    oBUFF_PKT_NUM   : out   std_logic_vector(12 downto 0);  
    
    -- DDR32 APP Interface
    iAPP_CLK        : in    std_logic;
    oAPP_WR_REQ     : out   std_logic;
    iAPP_WR_ACK     : in    std_logic;
    oAPP_WR_ADDR    : out   std_logic_vector(27 downto 0);
    oAPP_WR_DATA    : out   std_logic_vector(255 downto 0)
    );
end eth_wr_top;

architecture Behavioral of eth_wr_top is
    signal pl_valid     : std_logic;
    signal pl_valid_i   : std_logic;
    signal pl_fstart    : std_logic;
    signal pl_data      : std_logic_vector(63 downto 0);
    signal pl_start_msk : std_logic;
    
    signal buff_page_num                : std_logic_vector(5 downto 0);
    signal strg_data_en                 : std_logic;
    signal strg_addr                    : std_logic_vector(27 downto 0);
    signal strg_data                    : std_logic_vector(255 downto 0);
    signal strg_data_dbg                : std_logic_vector(63 downto 0);
    
    signal pkt_cnt                      : std_logic_vector(15 downto 0);
    signal data_cnt                     : std_logic_vector(7 downto 0);
    
    signal pl_fstart_d1                 : std_logic;
    signal pl_fstart_dn                 : std_logic;
    
    signal eth2axi_fifo_ren             : std_logic;
    signal eth2axi_fifo_rdata           : std_logic_vector(256+28-1 downto 0);  
    signal eth2axi_fifo_wen             : std_logic;
    signal eth2axi_fifo_wdata           : std_logic_vector(256+28-1 downto 0);  
    
    signal eth2axi_fifo_full            : std_logic;
    signal eth2axi_fifo_alfull          : std_logic;
    signal eth2axi_fifo_alfull_d1       : std_logic;
    signal eth2axi_fifo_alempty         : std_logic;
    
    signal eth2axi_fifo_alfull_rclk     : std_logic;
    signal app_wr_req                   : std_logic;
    signal fifo_oflow                   : std_logic;
    
    attribute mark_debug        : string;
--    attribute mark_debug of pl_valid            : signal is "true";
--    attribute mark_debug of pl_fstart           : signal is "true";
--    attribute mark_debug of iMD_PL_VALID             : signal is "true";
--    attribute mark_debug of iMD_PL_FSTART             : signal is "true";
--    attribute mark_debug of iMD_PL_DATA             : signal is "true";
--    attribute mark_debug of strg_data_en            : signal is "true";
--    attribute mark_debug of strg_addr               : signal is "true";
--    attribute mark_debug of strg_data_dbg           : signal is "true";
--    attribute mark_debug of pkt_cnt               : signal is "true";
--    attribute mark_debug of eth2axi_fifo_alfull     : signal is "true";    
--    attribute mark_debug of fifo_oflow              : signal is "true";
    
--    attribute mark_debug of eth2axi_fifo_alfull_rclk : signal is "true";
--    attribute mark_debug of eth2axi_fifo_alempty    : signal is "true";
--    attribute mark_debug of eth2axi_fifo_ren        : signal is "true";
--    attribute mark_debug of app_wr_req              : signal is "true";
--    attribute mark_debug of oAPP_WR_ADDR : signal is "true";
    
    
begin
    
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK = '1') then
            if(iRESET='1') then
                pl_start_msk    <= '0';
            else
                if(iMD_PL_FSTART = '1') then
                    pl_start_msk    <= '1';
                end if;
                
                pl_valid_i  <= iMD_PL_VALID;
                pl_fstart   <= iMD_PL_FSTART;
                pl_data     <= iMD_PL_DATA;                
            end if;
        end if;        
    end process;
    
    pl_valid    <= pl_valid_i and pl_start_msk;
    
    eth_strg_wr_ctrl_inst : entity work.eth_strg_wr_ctrl
    Port map( 
        iRESET              => iRESET,
        iAXIS_CLK           => iAXIS_CLK,
        -- HBRMP Media Payload In
        iMD_PL_VALID        => pl_valid,
        iMD_PL_FSTART       => pl_fstart,                       -- flag for the first packet of video frame 
        iMD_PL_DATA         => pl_data,                     -- the data are reverted back to normal order (b[63:56] is the first byte)
        
        -- buffer parameter        
        iBUFF_PAGE_NUM      => iBUFF_PAGE_NUM,
        iBUFF_PAGE_SIZE     => iBUFF_PAGE_SIZE,
        
        oSTRG_DATA_EN       => strg_data_en,  --to fifo
        oSTRG_ADDR          => strg_addr,
        oSTRG_DATA          => strg_data
    );
    
    process(iAXIS_CLK)
    begin
        if(iAXIS_CLK'event and iAXIS_CLK='1') then
            pl_fstart_d1    <= iMD_PL_VALID;
            pl_fstart_dn    <= pl_fstart_d1 and (not iMD_PL_VALID);
            if(iMD_PL_FSTART = '1') then
                pkt_cnt <= (others=>'0');
            elsif(pl_fstart_dn = '1') then
                pkt_cnt <= pkt_cnt + '1';
            end if;
        end if;
    end process;
    
    --fifo at last depth 43   
    eth2axi_fifo_wen    <= strg_data_en;
    eth2axi_fifo_wdata  <= strg_addr & strg_data;
--    eth2axi_fifo_wdata  <= strg_addr & conv_std_logic_vector(0,64-28-18) & "11" & pkt_cnt & strg_addr & conv_std_logic_vector(0,64-28-18) & "10" & pkt_cnt & strg_addr
--                                     & conv_std_logic_vector(0,64-28-18) & "01"& pkt_cnt & strg_addr & conv_std_logic_vector(0,64-28-18) & "00" & pkt_cnt & strg_addr;
    strg_data_dbg   <= strg_data(255 downto 192);
    
    -- Error Detection
    process(iAXIS_CLK)  
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iRESET='1') then
                fifo_oflow  <= '0';
            elsif (eth2axi_fifo_full='1' and eth2axi_fifo_wen='1') then
                fifo_oflow  <= '1';
            end if;
        end if;
    end process; 
    
    eth2axi_fifo_ren    <= iAPP_WR_ACK;   
    eth_axi_to_app_fifo: entity work.async_fifo_top
    generic map(
       USE_GB_TABLE            => FALSE,        -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
       RAM_TYPE                => "block",
       FIFO_DEPTH_LOG2         => 6,            -- fifo_depth = (2**FIFO_DEPTH_LOG2)
       FIFO_WIDTH              => (28+256),      
       ALMOST_FULL_OFFSET      => (8),          -- offset to full status
       ALMOST_EMPTY_OFFSET     => 8             -- offset to empty status
    )
    port map(
       iRST            => iRESET,        -- reset, active high
       
       iWR_CLK         => iAXIS_CLK,       
       iWR_EN          => eth2axi_fifo_wen,
       iWR_DIN         => eth2axi_fifo_wdata,
    
       iRD_CLK         => iAPP_CLK,   
       iRD_EN          => eth2axi_fifo_ren,   
       oRD_DOUT        => eth2axi_fifo_rdata,
       
       oFULL           => open,
       oALMOST_FULL    => eth2axi_fifo_alfull,
       oEMPTY          => open,
       oALMOST_EMPTY   => eth2axi_fifo_alempty,
       
       oOVERFLOW       => open
    );
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            eth2axi_fifo_alfull_d1  <= eth2axi_fifo_alfull;
        end if;
    end process;   
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            eth2axi_fifo_alfull_rclk<= eth2axi_fifo_alfull_d1;
            if (eth2axi_fifo_alempty='1') then
                app_wr_req  <= '0';
            elsif (eth2axi_fifo_alfull_rclk='1') then
                app_wr_req  <= '1';
            end if;
        end if;
    end process;
    
    oAPP_WR_REQ     <= app_wr_req;
    oAPP_WR_ADDR    <= eth2axi_fifo_rdata(283 downto 256);
    oAPP_WR_DATA    <= eth2axi_fifo_rdata(255 downto 0);   
    
end Behavioral;
