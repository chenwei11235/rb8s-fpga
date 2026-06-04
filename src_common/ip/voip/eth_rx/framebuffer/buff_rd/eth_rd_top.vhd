
--*******************************************************************************************************************
--  Description:
--  Received eth st2022 payload,storage into frame buffer
--  According to jitter of eth packet,smoothing eth data stream rate
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/30  ligx        First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rd_top is
Port (
    iRESET          : in    std_logic;
    iRD_PTR_RESET   : in    std_logic;   
    
    iVID_CLK        : in    std_logic;                      --clk150m
    iVID_CE         : in    std_logic_vector(7 downto 0);  -- video clock enable for each standard running under iPROC_CLK150M
    iVID_STD        : in    std_logic_vector(8 downto 0);
    oVID_START_PKT  : out   std_logic;
    
    -- HBRMP Media Payload Out
    iETH_AXI_CLK    : in    std_logic;    
    oMD_PL_VALID    : out  std_logic;
    oMD_PL_FSTART   : out  std_logic;                       -- flag for the first packet of video frame 
    oMD_PL_DATA     : out  std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)    
    
    -- buffer parameter    
    iBUFF_PAGE_NUM  : in   std_logic_vector(5 downto 0);   -- current read DDR buffer pgae,
    iBUFF_PAGE_SIZE : in   std_logic_vector(21 downto 0);
    
    -- DDR32 APP Interface
    iAPP_CLK            : in    std_logic;
    oAPP_RD_REQ         : out   std_logic;
    iAPP_RD_ACK         : in    std_logic;
    oAPP_RD_ADDR        : out   std_logic_vector(27 downto 0);
    iAppRdDataVal       : in    std_logic;
    iAPP_RD_DATA        : in    std_logic_vector(255 downto 0)
);
end eth_rd_top;

architecture Behavioral of eth_rd_top is
    
    signal rd_ptr_reset         : std_logic;
    signal vid_gen_ce           : std_logic;
    signal vid_gen_ce_out_int   : std_logic;
    signal vid_gen_fvh_out_int  : std_logic_vector(2 downto 0);
    signal ddr_burst_wen        : std_logic;
    signal pkt_interval_cnt     : std_logic_vector(5 downto 0);
    signal vid_last_pkt         : std_logic;
    signal vid_start_pkt        : std_logic;
    signal app_start_pkt        : std_logic;
    signal app_start_pkt_d1     : std_logic;
    signal app_last_pkt         : std_logic;
    signal app_last_pkt_d1      : std_logic;
    signal app_last_pkt_d2      : std_logic;
    signal app_last_pkt_dn      : std_logic;
    
    signal vid_pkt_cnt          : std_logic_vector(12 downto 0);    
    
    signal fifo_rst             : std_logic;
    signal data_fifo_wen        : std_logic;
    signal data_fifo_wdata      : std_logic_vector(256 downto 0);
    signal data_fifo_ren        : std_logic;
    signal data_fifo_ren_d1     : std_logic;
    signal data_fifo_rdata      : std_logic_vector(255+1 downto 0);
    signal data_fifo_full       : std_logic;
    signal data_fifo_alfull     : std_logic;
    signal data_fifo_alfull_d1  : std_logic;
    signal data_fifo_alfull_rclk : std_logic;
    signal data_fifo_alempty    : std_logic;  
    signal data_fifo_empty      : std_logic;  
    
    signal last_pkt_fifo_rdata  : std_logic_vector(0 downto 0);    
    signal last_pkt_fifo_wdata  : std_logic_vector(0 downto 0);  
    signal last_pkt_fifo_wen    : std_logic; 
    signal last_pkt_fifo_empty  : std_logic;   
    signal last_pkt_fifo_full  : std_logic;   
    
    signal pkt_ready            : std_logic;
    signal eth_pvalid           : std_logic;
    signal eth_pvalid_d1        : std_logic;
    signal eth_pstart           : std_logic;
    signal eth_pstart_d1        : std_logic;
    signal eth_pstart_mask      : std_logic;
    
    signal eth_pdata            : std_logic_vector(63 downto 0); 
    signal eth_pdata_d1         : std_logic_vector(63 downto 0); 
    signal eth_pdata_cnt        : std_logic_vector(1 downto 0); 
    signal eth_data_cnt         : std_logic_vector(7 downto 0);
    signal burst_num_per_pkt    : std_logic_vector(7 downto 0);   -- 1376/burst width= 1376/32 = 43    
    
    signal app_rd_data_valid    : std_logic;
    signal app_rd_data          : std_logic_vector(255 downto 0);
    signal app_rd_data_dbg1         : std_logic_vector(27 downto 0);
    signal app_rd_data_dbg2         : std_logic_vector(15 downto 0);
    --signal eth_pstart_d1            : std_logic;
    signal eth_pstart_up            : std_logic;
    signal eth_rd_data          : std_logic_vector(63 downto 0);
    attribute mark_debug        : string;
--    attribute mark_debug of iRESET                      : signal is "true";
--    attribute mark_debug of vid_gen_ce                  : signal is "true";
--    attribute mark_debug of vid_gen_ce_out_int          : signal is "true";
--    attribute mark_debug of vid_gen_fvh_out_int         : signal is "true";
--    attribute mark_debug of ddr_burst_wen               : signal is "true";
--    attribute mark_debug of last_pkt_fifo_wdata         : signal is "true";
--    attribute mark_debug of last_pkt_fifo_full          : signal is "true";
--    attribute mark_debug of last_pkt_fifo_rdata         : signal is "true";
--    attribute mark_debug of last_pkt_fifo_empty         : signal is "true";
    
--    attribute mark_debug of vid_pkt_cnt                 : signal is "true";
--    attribute mark_debug of vid_last_pkt                : signal is "true";
--    attribute mark_debug of eth_data_cnt                : signal is "true";
--    attribute mark_debug of oAPP_RD_REQ                 : signal is "true";
--    attribute mark_debug of iAPP_RD_ACK                 : signal is "true";
--    attribute mark_debug of oAPP_RD_ADDR                : signal is "true";
--    attribute mark_debug of iAppRdDataVal               : signal is "true";
--    attribute mark_debug of app_rd_data_dbg1            : signal is "true";
--    attribute mark_debug of app_rd_data_dbg2            : signal is "true";
--    attribute mark_debug of app_start_pkt               : signal is "true";
    
--    attribute mark_debug of data_fifo_ren               : signal is "true";
--    attribute mark_debug of data_fifo_wen               : signal is "true";
--    attribute mark_debug of data_fifo_full              : signal is "true";
--    attribute mark_debug of eth_data_cnt                : signal is "true";
--    attribute mark_debug of data_fifo_alfull_rclk             : signal is "true";
--    attribute mark_debug of data_fifo_alempty               : signal is "true";
--    attribute mark_debug of data_fifo_empty               : signal is "true";
--    attribute mark_debug of pkt_ready                       : signal is "true";
--    attribute mark_debug of app_last_pkt_dn         : signal is "true";
--    attribute mark_debug of eth_pdata_cnt                   : signal is "true";
    
--    attribute mark_debug of eth_pvalid                      : signal is "true";
--    attribute mark_debug of eth_pstart                      : signal is "true";
--    attribute mark_debug of eth_pdata                       : signal is "true";
--    attribute mark_debug of eth_rd_data                       : signal is "true";
begin

    burst_num_per_pkt   <= conv_std_logic_vector(1376/32,8);
    
    rd_ptr_reset    <= iRESET;
    -- video timing generator
    vid_ce_mux_inst: entity work.vid_ce_mux
    port map(
        iVID_STD        => iVID_STD,
        iSD_BUS_20b     => '1',      -- '0' select 27MHz for SD; '1' select 13.5MHz for SD
        iCLK_150M       => iVID_CLK,
        iVID_CE_CLK150M => iVID_CE,
        oVID_CE_MUX_OUT => vid_gen_ce
    );
    
    vid_timing_gen: entity work.vid_generator
    generic map(
        gSD525_MODE     => '0',     -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b     => '1',
        gSUPPORT_4K     => '0',
        gMOTION_BOX_EN  => '0'
        )
    port map( 
        -- inputs   
        iVID_CLK        => iVID_CLK,
        iVID_CE_SEL     => '0',                     -- '0': use iCLK_EN_IN; '1': use internal freerun enable
        iVID_CE         => vid_gen_ce,              -- Must be 13M5 for SD, no matter the setting of gSD_BUS_20b 
        iVID_STD        => iVID_STD,
        iVID_MODE       => (others=>'0'),
        iVID_FORCE_BLK  => '0',
        iPHASE_RST      => '0',
        iPHASE_LINE     => (others=>'0'),
        iPHASE_PIXEL    => (others=>'0'),
        -- outputs  
        oVID_CE         => vid_gen_ce_out_int,      -- 74M/148M for HD/3G, 13.5M/27M for SD based on gSD_BUS_20b
        oVID_FVH        => vid_gen_fvh_out_int,     -- H: active low for active video pixel
        oVID_DATA       => open,
        oVID_ALPHA      => open
    );
    
    -- reading buffer timing
    eth_rd_buff_timing : entity work.eth_rd_buff_timing
    port map(
        iSYS_RESET          => iRESET,
        -- Packet Type
        iPKT_ST2110         => '0',  -- '0' for ST2022-6; '1' for ST2110
        -- Video Interface
        iVID_CLK            => iVID_CLK,
        iVID_CE             => vid_gen_ce_out_int,
        iVID_FVH            => vid_gen_fvh_out_int,
        iVID_STD            => iVID_STD,
        -- frameBuffer read Interface
        oDDR_BUFF_WEN       => ddr_burst_wen,                   
        oVID_PKT_CNT        => vid_pkt_cnt,
        oVID_LAST_PKT       => vid_last_pkt,                -- last packet of video frame
        oVID_START_PKT      => vid_start_pkt                -- first packet of video frame
    );
    --oRD_PKT_CNT <= vid_pkt_cnt;
    
    oVID_START_PKT  <= vid_start_pkt;
    -- read ddr address generate
    eth_rd_ctrl_inst : entity work.eth_rd_ctrl
    Port map(    
        iRESET          => iRESET,
        iVID_CLK        => iVID_CLK,                      --clk150m
        
        -- buffer read timing
        iBUFF_WEN       => ddr_burst_wen,                      --video timing 20bit convert to 64bit timing 
        iSTART_PKT       => vid_start_pkt,
        -- buffer parameter
        iBURST_NUM_PER_PKT  => burst_num_per_pkt,
        iBUFF_PAGE_NUM  => iBUFF_PAGE_NUM,   -- current read DDR buffer pgae
        iBUFF_PAGE_SIZE => iBUFF_PAGE_SIZE,   
        oFIFO_WEN       => last_pkt_fifo_wen,
        -- Command Request Buffer
        iAPP_CLK        => iAPP_CLK,
        oAPP_RD_REQ     => oAPP_RD_REQ,
        iAPP_RD_ACK     => iAPP_RD_ACK,
        oAPP_RD_ADDR    => oAPP_RD_ADDR
    ); 
    
    last_pkt_fifo_wdata(0)  <= vid_start_pkt;    
    last_pkt_fifo_inst: entity work.async_fifo_top
    generic map(
        RAM_TYPE               => "distributed",
        FIFO_DEPTH_LOG2        => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH             => 1,      
--        gALMOST_FULL_OFFSET     => (2**5-12),-- offset to full status
        ALMOST_FULL_OFFSET     => 4,       -- offset to full status
        ALMOST_EMPTY_OFFSET    => 6            -- offset to empty status
    )
    port map(
        iRST            => fifo_rst,    -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iVID_CLK,         
        iWR_EN          => last_pkt_fifo_wen,          
        iWR_DIN         => last_pkt_fifo_wdata,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => iAppRdDataVal,    
        oRD_DOUT        => last_pkt_fifo_rdata,
        
        oFULL           => last_pkt_fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => open,
        oEMPTY          => last_pkt_fifo_empty ,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open
    );   
    
    app_start_pkt    <= last_pkt_fifo_rdata(0); 
     
    process(iAPP_CLK)
    begin
        if(iAPP_CLK'event and iAPP_CLK = '1') then
            if(iRESET = '1') then
                eth_pstart_mask <= '0';
            elsif(app_start_pkt = '1') then
                eth_pstart_mask <= '1';
            end if;
        end if;   
    end process;     
    
    ------------------------------------------------------------
    -- DDR 256bit to AXI 64bit
    ------------------------------------------------------------
    process(iAPP_CLK)
    begin
        if(iAPP_CLK'event and iAPP_CLK = '1') then
            app_rd_data_valid   <= iAppRdDataVal;
            app_rd_data         <= iAPP_RD_DATA;
            data_fifo_wen       <= app_rd_data_valid;
            data_fifo_wdata     <= app_start_pkt & app_rd_data; 
            
            app_rd_data_dbg1    <= app_rd_data(27 downto 0);
            app_rd_data_dbg2    <= app_rd_data(28+15 downto 28);
        end if;   
    end process;
    
    fifo_rst    <= rd_ptr_reset;
    ddr_rd_data_fifo_inst: entity work.async_fifo_top
    generic map(
        RAM_TYPE               => "block",
        FIFO_DEPTH_LOG2        => 8,           -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH             => (256+1),      
--        gALMOST_FULL_OFFSET     => (2**5-12),-- offset to full status
        ALMOST_FULL_OFFSET     => (2**8-84),       -- offset to full status
        ALMOST_EMPTY_OFFSET    => 6            -- offset to empty status
    )
    port map(
        iRST            => fifo_rst,    -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iAPP_CLK,         
        iWR_EN          => data_fifo_wen,          
        iWR_DIN         => data_fifo_wdata,
    
        iRD_CLK         => iETH_AXI_CLK,   
        iRD_EN          => data_fifo_ren,    
        oRD_DOUT        => data_fifo_rdata,
        
        oFULL           => data_fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => data_fifo_alfull,
        oEMPTY          => data_fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => data_fifo_alempty
    );   
    
    data_fifo_ren    <= '1' when (pkt_ready = '1') and (eth_pdata_cnt = "10") else '0';
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            data_fifo_ren_d1    <= data_fifo_ren;
            
            if(iRESET = '1') or ((eth_data_cnt = burst_num_per_pkt) and (eth_pdata_cnt = "11")) then
                eth_data_cnt    <= (others=>'0');--conv_std_logic_vector(1,8);
            elsif(data_fifo_ren_d1 = '1') then
                eth_data_cnt <= eth_data_cnt + '1';
            end if;
        end if;
    end process;   
    
    -- eth receiving axi timing
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            
            -- 256 clocks interval for last two packets
            if(iRESET = '1') or (eth_data_cnt = burst_num_per_pkt) then
                pkt_ready           <= '0';
                pkt_interval_cnt    <= (others=>'0');
            elsif(data_fifo_alfull_rclk = '1') and (pkt_interval_cnt(pkt_interval_cnt'high) = '1')then
                pkt_ready           <= '1';
            elsif(pkt_interval_cnt(pkt_interval_cnt'high) = '0') then
                pkt_interval_cnt    <= pkt_interval_cnt + '1';
            end if; 
            
            if(pkt_ready = '1') or (eth_data_cnt = burst_num_per_pkt) then 
                eth_pdata_cnt   <= eth_pdata_cnt + '1';
            else
                eth_pdata_cnt   <= "01"; 
            end if;
            
            if(iRESET = '1') then
                eth_pvalid  <= '0';
            elsif(eth_pdata_cnt = "11") and (pkt_ready = '1') then
                eth_pvalid  <= '1';
            elsif(eth_pdata_cnt = "11") and (eth_data_cnt = burst_num_per_pkt) then
                eth_pvalid  <= '0';
            end if;         
             
            case(eth_pdata_cnt) is
            when "11" => eth_pdata  <= data_fifo_rdata(255 downto 192);  --first data
            when "00" => eth_pdata  <= data_fifo_rdata(191 downto 128);
            when "01" => eth_pdata  <= data_fifo_rdata(127 downto 64);
            when "10" => eth_pdata  <= data_fifo_rdata(63 downto 0);     --last data
            when others => 
            end case;
            eth_pvalid_d1   <= eth_pvalid; 
            eth_pdata_d1    <= eth_pdata;
            eth_pstart      <= data_fifo_rdata(256); 
        end if;
    end process;
    eth_rd_data <= data_fifo_rdata(63 downto 0);
    -- register output signal
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then 
            oMD_PL_VALID    <= eth_pvalid_d1;            
            oMD_PL_DATA     <= eth_pdata_d1;
        end if;
    end process;        
    oMD_PL_FSTART   <= eth_pstart;
    
    process(iAPP_CLK)
    begin
        if(iAPP_CLK'event and iAPP_CLK='1') then
            data_fifo_alfull_d1 <= data_fifo_alfull;
        end if;
    end process;
    
    process(iETH_AXI_CLK)
    begin
        if(iETH_AXI_CLK'event and iETH_AXI_CLK='1') then
            data_fifo_alfull_rclk <= data_fifo_alfull_d1;
        end if;
    end process;
    
end Behavioral;
