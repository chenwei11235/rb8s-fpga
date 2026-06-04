--*******************************************************************************************************************
-- Description:
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/11/10  ZK          Initial version
--  1.2     2017/12/06  ZK          Change APP port to 128b
--                                  Fix some reset sequency problems for cmd_fifo and rid_fifo
--  1.3     2018/01/09  ZK          Increase gALMOST_EMPTY_OFFSET of ddr_cmd_fifo_inst to 5 to avoid fifo underflow
--  1.4     2018/01/22  ZK          Enlarge ddr_cmd_fifo_inst and request 24 data at one time to improve the DDR performance
--  1.5     2018/02/05  ZK          Add port iBUFF_QUAD_SQ
--  1.6     2018/03/01  ZK          Add port iAUD_BUFF_EN to reset rd_addr_ctrl_aud additionally
--                                  Connect oDEBUG of rd_addr_ctrl_aud
--  1.7     2018/03/27  ZK          Add port iVID_LINE_NUM for interleave buffer mode
--  1.8     2018/05/01  ZK          Change gALMOST_FULL_OFFSET of ddr_cmd_fifo_inst to (2**5-12) following the scan slot value in mig_arbiter/chan_scan
--                                  Increase rid_buffer to 256 depth
--  1.9     2019/05/05  ZK          Change gALMOST_FULL_OFFSET of ddr_cmd_fifo_inst to be 8 to improve DDR efficiency
--  1.10    2019/11/12  ligx        Support customer metadata
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_out_rd_engine is
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including configurations and video status
    -- Clock & Timing
    iVID_CLK        : in    std_logic;
    iVID_END        : in    std_logic;                      -- active high
    iVID_PAGE_NUM   : in    std_logic_vector(3 downto 0);   -- the page number that the video storage machine should write into DDR
    -- Info
    iVID_STD_I      : in    std_logic;                       -- '1' video is interlace standard
    iAUD_SMPL_NUM   : in    std_logic_vector(11 downto 0);  -- normal audio sample number per page
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);   -- 00:Interleave, 01:Block, 10:Field 
    iBUFF_QUAD_SQ   : in    std_logic;                      -- '1' quad link SQ format
    iBUFF_START_ADDR: in    std_logic_vector(27 downto 0);
    iBUFF_PAGE_SIZE : in    std_logic_vector(23 downto 0);
    iVID_PAGE_SIZE  : in    std_logic_vector(23 downto 0);
    iVID_LINE_SIZE  : in    std_logic_vector(11 downto 0);
    iVID_LINE_NUM   : in    std_logic_vector(10 downto 0);
    iAUD_PAGE_SIZE  : in    std_logic_vector(15 downto 0);
    iMETA_PAGE_SIZE : in    std_logic_vector(15 downto 0);
    -- Video
    iVID_BUFF_READY : in    std_logic;
    oVID_BUFF_RST   : out   std_logic;
    -- Audio
    iAUD_BUFF_EN    : in    std_logic;
    iAUD_BUFF_READY : in    std_logic;
    oAUD_BUFF_RST   : out   std_logic;
    -- Metadata
    iMETA_BUFF_EN   : in    std_logic;
    iMETA_BUFF_READY: in    std_logic;
    oMETA_BUFF_RST  : out   std_logic;
    -- DDR APP Interface
    iAPP_CLK        : in    std_logic;
    oAPP_RD_REQ     : out   std_logic;
    iAPP_RD_ACK     : in    std_logic;
    oAPP_RD_ADDR    : out   std_logic_vector(27 downto 0);
    iAPP_RD_VALID   : in    std_logic;
    iAPP_RD_DATA    : in    std_logic_vector(127 downto 0);
    iAPP_RD_MCNT    : in    std_logic_vector(1 downto 0);
    -- Stripped Output
    oAPP_VID_DVALID : out   std_logic;
    oAPP_AUD_DVALID : out   std_logic;
    oAPP_META_DVALID: out   std_logic;
    oAPP_RD_DATA    : out   std_logic_vector(127 downto 0);
    oAPP_RD_MCNT    : out   std_logic_vector(1 downto 0);       -- indicate the order of the 128b-data in a DDR burst
    -- Debugs
    oDEBUG          : out   std_logic_vector(31 downto 0)
);
end proc_out_rd_engine;

architecture rtl of proc_out_rd_engine is

    signal reset                : std_logic;
    signal vid_end_d1           : std_logic;
    signal vid_end_d2           : std_logic;
    signal cur_page_start_addr  : std_logic_vector(27 downto 0);
    signal vid_page_start_addr  : std_logic_vector(27 downto 0);
    signal aud_page_start_addr  : std_logic_vector(27 downto 0);
    signal meta_page_start_addr : std_logic_vector(27 downto 0);
    
    signal aud_reset            : std_logic;
    signal req_buff_empty_vid   : std_logic;
    signal req_buff_ren_vid     : std_logic;
    signal req_buff_dout_vid    : std_logic_vector(27 downto 0);
    signal aud_header_valid     : std_logic;
    signal aud_header_data      : std_logic_vector(511 downto 0);
    signal req_buff_empty_aud   : std_logic;
    signal req_buff_ren_aud     : std_logic;
    signal req_buff_dout_aud    : std_logic_vector(28 downto 0);
    signal meta_rst             : std_logic;
    signal req_buff_empty_meta  : std_logic;
    signal req_buff_ren_meta    : std_logic;
    signal req_buff_dout_meta   : std_logic_vector(27 downto 0);

    type tD29_x4 is array (0 to 3) of std_logic_vector(28 downto 0);
    signal client_buff_ready    : std_logic_vector(3 downto 0);
    signal client_req_buff_valid: std_logic_vector(3 downto 0);
    signal client_req_buff_dout : tD29_x4;
    signal arbiter_rst          : std_logic;
    signal arbiter_rst_cnt      : std_logic_vector(4 downto 0);
    signal client_id_int        : integer range 0 to 3;
    signal client_id            : std_logic_vector(1 downto 0);
    signal client_ack_cnt       : std_logic_vector(3 downto 0);
    signal slot_cnt             : std_logic_vector(1 downto 0);
    signal rd_cmd               : std_logic;
    signal rd_aud_header        : std_logic;
    signal rd_addr              : std_logic_vector(27 downto 0);
    signal rd_client            : std_logic_vector(1 downto 0);
    signal req_buff_ren         : std_logic;
       
    signal cmd_fifo_rst         : std_logic;
    signal cmd_fifo_wen         : std_logic;
    signal cmd_fifo_wdata       : std_logic_vector(27 downto 0);
    signal cmd_fifo_ren         : std_logic;
    signal cmd_fifo_rdata       : std_logic_vector(27 downto 0);
    signal cmd_fifo_full        : std_logic;
    signal cmd_fifo_alfull      : std_logic;
    signal cmd_fifo_empty       : std_logic;
    signal cmd_fifo_alempty     : std_logic;
    signal cmd_fifo_alfull_d1   : std_logic;
    signal cmd_fifo_alfull_rclk : std_logic;
    signal app_rd_req           : std_logic;
        
    signal rid_fifo_rst         : std_logic;
    signal rid_fifo_ren         : std_logic;
    signal rid_fifo_rdata       : std_logic_vector(2 downto 0);
    signal rid_fifo_full        : std_logic;
    signal rid_fifo_empty       : std_logic;
    signal reset_app            : std_logic;
    
    signal aud_dvalid           : std_logic;
    signal aud_header_i         : std_logic;
    signal meta_dvalid          : std_logic;
    signal vid_dvalid           : std_logic;
    signal app_rd_valid_d1      : std_logic;
    signal app_rd_data_d1       : std_logic_vector(127 downto 0);
    signal app_rd_data_d2       : std_logic_vector(127 downto 0);
    signal app_rd_mcnt_d1       : std_logic_vector(1 downto 0);
    signal app_rd_mcnt_d2       : std_logic_vector(1 downto 0);
    signal aud_header_cnt       : std_logic_vector(3 downto 0);
    
    signal cmd_fifo_rst_appclk  : std_logic;
    signal req_buff_ren_vid_cnt : std_logic_vector(23 downto 0);
    signal cmd_fifo_ren_cnt     : std_logic_vector(23 downto 0);
    signal rid_fifo_ren_cnt     : std_logic_vector(23 downto 0);
    signal app_rd_valid_d1_cnt  : std_logic_vector(23 downto 0);
    signal app_rd_data_d1_0     : std_logic_vector(15 downto 0);
    
--    attribute mark_debug        : string;
--    attribute mark_debug of req_buff_ren_vid    : signal is "true";
--    attribute mark_debug of req_buff_dout_vid   : signal is "true";
--    attribute mark_debug of req_buff_ren_vid_cnt: signal is "true";
--    attribute mark_debug of arbiter_rst         : signal is "true";
--    attribute mark_debug of cmd_fifo_wen        : signal is "true";
--    attribute mark_debug of cmd_fifo_wdata      : signal is "true";
--    attribute mark_debug of cmd_fifo_empty      : signal is "true";
--    attribute mark_debug of cmd_fifo_alempty    : signal is "true";
--    attribute mark_debug of cmd_fifo_alfull_rclk: signal is "true";
--    attribute mark_debug of client_buff_ready   : signal is "true";
--    attribute mark_debug of cmd_fifo_alfull     : signal is "true";
--    attribute mark_debug of slot_cnt            : signal is "true";
--    attribute mark_debug of rd_cmd              : signal is "true";
--    attribute mark_debug of rd_aud_header       : signal is "true";
--    attribute mark_debug of rd_client           : signal is "true";
--    attribute mark_debug of req_buff_ren        : signal is "true";
--    attribute mark_debug of req_buff_ren_aud    : signal is "true";
--    attribute mark_debug of req_buff_ren_meta   : signal is "true";
--    attribute mark_debug of req_buff_ren_vid    : signal is "true";
        
--    -- app clock
--    attribute mark_debug of cmd_fifo_rst_appclk : signal is "true";
--    attribute mark_debug of cmd_fifo_ren        : signal is "true"; --iAPP_RD_ACK;
--    attribute mark_debug of cmd_fifo_rdata      : signal is "true"; --oAPP_RD_ADDR
--    attribute mark_debug of app_rd_req          : signal is "true"; --oAPP_RD_REQ
--    attribute mark_debug of cmd_fifo_ren_cnt    : signal is "true"; 
--    attribute mark_debug of rid_fifo_ren        : signal is "true"; 
--    attribute mark_debug of rid_fifo_rdata      : signal is "true"; 
--    attribute mark_debug of rid_fifo_ren_cnt    : signal is "true"; 
--    attribute mark_debug of app_rd_valid_d1     : signal is "true"; 
--    attribute mark_debug of app_rd_data_d1_0    : signal is "true"; 
--    attribute mark_debug of app_rd_valid_d1_cnt : signal is "true"; 
--    attribute mark_debug of vid_dvalid          : signal is "true"; 
--    attribute mark_debug of aud_dvalid          : signal is "true";
           
begin
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            reset   <= iRESET;
        end if;
    end process;
    
    -- the start address of current page
    cur_page_start_addr <= iBUFF_START_ADDR + iBUFF_PAGE_SIZE * iVID_PAGE_NUM;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            -- delay video end pulse two clocks
            vid_end_d1  <= iVID_END;
            vid_end_d2  <= vid_end_d1;
            -- calculate the address
            vid_page_start_addr <= cur_page_start_addr;
            aud_page_start_addr <= cur_page_start_addr + iVID_PAGE_SIZE;
            meta_page_start_addr<= cur_page_start_addr + iVID_PAGE_SIZE + iAUD_PAGE_SIZE;
        end if;
    end process;

    ----------------------------------------------------
    -- Address Calculation
    ----------------------------------------------------
    rd_addr_ctrl_vid_inst: entity work.rd_addr_ctrl_vid
    port map(
        -- Reset
        iRESET          => reset,               -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Clock & Timing
        iVID_CLK        => iVID_CLK,
        iVID_END        => vid_end_d2,          -- active high
        iPAGE_ST_AD     => vid_page_start_addr, --  page start address
        -- Info
        iVID_PAGE_SIZE  => iVID_PAGE_SIZE,
        iVID_LINE_SIZE  => iVID_LINE_SIZE,
        iVID_LINE_NUM   => iVID_LINE_NUM,
        iBUFF_I_MODE    => iBUFF_I_MODE, 
        iBUFF_QUAD_SQ   => iBUFF_QUAD_SQ,       -- '1' quad link SQ format  
        iVID_STD_I      => iVID_STD_I,
        -- Video Buffer
        oVID_BUFF_RST   => oVID_BUFF_RST,       -- active high to reset buffer
        -- Command Request Buffer
        oREQ_BUFF_EMPTY => req_buff_empty_vid,
        iREQ_BUFF_REN   => req_buff_ren_vid,
        oREQ_BUFF_DOUT  => req_buff_dout_vid,
        -- Debugs
        oDEBUG          => open
    );
    -- for debug only
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_d2='1') then
                req_buff_ren_vid_cnt    <= (others=>'0');
            elsif (req_buff_ren_vid='1') then
                req_buff_ren_vid_cnt    <= req_buff_ren_vid_cnt + '1';
            end if;
        end if;
    end process;
    
    aud_reset   <= reset or (not iAUD_BUFF_EN);
    rd_addr_ctrl_aud_inst: entity work.rd_addr_ctrl_aud
    port map(
        -- Reset
        iRESET          => aud_reset,           -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Clock & Timing
        iVID_CLK        => iVID_CLK,
        iVID_END        => vid_end_d2,          -- active high
        iPAGE_ST_AD     => aud_page_start_addr, -- page start address
        -- Info
        iAUD_SMPL_NUM   => iAUD_SMPL_NUM,       -- normal audio sample numbers per page, for value checking
        -- Audio Packet Header (in APP Clk)
        iPKT_HEADER_VAL => aud_header_valid,    -- rising edge to indicate the header
        iPKT_HEADER     => aud_header_data,     -- audio packet header
        -- Audio Buffer
        oAUD_BUFF_RST   => oAUD_BUFF_RST,       -- active high to reset audio buffer
        -- Command Request Buffer
        oREQ_BUFF_EMPTY => req_buff_empty_aud,
        iREQ_BUFF_REN   => req_buff_ren_aud,
        oREQ_BUFF_DOUT  => req_buff_dout_aud,
        -- Debugs
        oDEBUG          => oDEBUG(15 downto 8)
    );
    
    meta_rst    <= reset or (not iMETA_BUFF_EN);
    rd_addr_ctrl_meta_inst: entity work.rd_addr_ctrl_meta
    port map(
        -- Reset
        iRESET          => meta_rst,            -- this reset is necessary every time the buffer state is changed, including controls and video state
        -- Clock & Timing
        iVID_CLK        => iVID_CLK,
        iVID_END        => vid_end_d2,          -- active high
        iPAGE_ST_AD     => meta_page_start_addr,-- page start address
        -- Metadata Buffer
        oMETA_BUFF_RST  => oMETA_BUFF_RST,      -- active high to reset buffer
        -- Command Request Buffer
        oREQ_BUFF_EMPTY => req_buff_empty_meta,
        iREQ_BUFF_REN   => req_buff_ren_meta,
        oREQ_BUFF_DOUT  => req_buff_dout_meta
    );

    ----------------------------------------------------
    -- Aribiter Control
    ----------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            client_buff_ready(0)    <= iAUD_BUFF_READY; -- latch into iVID_CLK domain 
        end if;
    end process;
    client_req_buff_valid(0)<= (not req_buff_empty_aud);
    client_req_buff_dout(0) <= req_buff_dout_aud;
    req_buff_ren_aud        <= req_buff_ren when client_id="00" else '0';
    
    client_buff_ready(1)    <= iMETA_BUFF_READY;
    client_req_buff_valid(1)<= (not req_buff_empty_meta);
    client_req_buff_dout(1) <= '0' & req_buff_dout_meta;
    req_buff_ren_meta       <= req_buff_ren when client_id="01" else '0';
    
    client_buff_ready(2)    <= iVID_BUFF_READY;
    client_req_buff_valid(2)<= (not req_buff_empty_vid);
    client_req_buff_dout(2) <= '0' & req_buff_dout_vid;
    req_buff_ren_vid        <= req_buff_ren when client_id="10" else '0';
    
    client_buff_ready(3)    <= '0';
    client_req_buff_valid(3)<= '0';
    client_req_buff_dout(3) <= (others=>'0');
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_d2='1') then
                arbiter_rst_cnt <= (others=>'1');
            elsif (arbiter_rst_cnt(arbiter_rst_cnt'high)='1') then
                arbiter_rst_cnt <= arbiter_rst_cnt - '1';
            end if;
        end if;
    end process;
    arbiter_rst     <= arbiter_rst_cnt(arbiter_rst_cnt'high) or reset;
    
    client_id_int   <= conv_integer(client_id);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (arbiter_rst='1') then
                client_id       <= "00";
                client_ack_cnt  <= "0000";
                slot_cnt        <= "00";
                rd_cmd          <= '0';
                rd_aud_header   <= '0';
                rd_addr         <= (others=>'0');
                rd_client       <= "00";
                req_buff_ren    <= '0';
            else
                case slot_cnt is
                when "00"   => -- check whether should response to current client
                                rd_cmd  <= '0';
                                if (cmd_fifo_alfull='0') then   -- cmd buffer is ready
                                    if (client_buff_ready(client_id_int)='1' and client_req_buff_valid(client_id_int)='1') then
                                        slot_cnt        <= "01";
                                        req_buff_ren    <= '1';
                                    else
                                        client_id       <= client_id + '1';
                                        client_ack_cnt  <= "0000";
                                        slot_cnt        <= "00";
                                        req_buff_ren    <= '0';
                                    end if;
                                end if;
                when "01"   => -- wait buffer data out
                                slot_cnt    <= "10";
                                req_buff_ren<= '0';
                when "10"   => -- latch data and decide
                                slot_cnt    <= "00";
                                rd_cmd      <= '1';
                                rd_addr     <= client_req_buff_dout(client_id_int)(27 downto 0);
                                rd_client   <= client_id;
                                if (client_id="00") then
                                    rd_aud_header   <= client_req_buff_dout(0)(28);
                                else
                                    rd_aud_header   <= '0';
                                end if;
                                
                                client_ack_cnt  <= client_ack_cnt + '1';
                                if (client_ack_cnt="1111") then   -- only response up-to 16 continuous request for a single client
--                                if (client_ack_cnt="0111") then -- only response up-to 8 continuous request for a single client
                                    client_id   <= client_id + '1';
                                end if;
                when others =>
                end case;       
            end if;
        end if;
    end process;

    ----------------------------------------------------
    -- Command Buffer
    ----------------------------------------------------
    -- 在vid_end_d2到来时，我们可以复位cmd_fifo，因为
    -- 1. 有效区已经结束，有效视频数据一定都已发送完成，即使残留在cmd_fifo的需求也都是无效的。
    -- 2. 辅助数据也早已完成。
    -- 3. 由于aud_buffer具有一定的请求门限（比如其少于32个audio sample时就请求），因此在vid_end_d2到来时，
    --    其上一帧所需的音频数据一定已经全部加载完，cmd_fifo中也不会残留音频请求命令。
    cmd_fifo_rst    <= arbiter_rst;
    cmd_fifo_wen    <= rd_cmd;
    cmd_fifo_wdata  <= rd_addr;
    cmd_fifo_ren    <= iAPP_RD_ACK;
    oAPP_RD_ADDR    <= cmd_fifo_rdata;
    oAPP_RD_REQ     <= app_rd_req;

    -- !!! gALMOST_EMPTY_OFFSET can't be smaller than 5, otherwise the fifo may be read empty and trigger the first fall through mechanism
    -- Note: in the latest mig_arbiter, the request length would be limited for each client. Therefore,here we could buffer more commands to improve the DDR effiency. 
    ddr_cmd_fifo_inst: entity work.async_fifo_firstfall
    generic map(
        gRAM_TYPE               => "distributed",
        gFIFO_DEPTH_LOG2        => 8,       -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        gFIFO_WIDTH             => 28,      
--        gALMOST_FULL_OFFSET     => (2**5-12),-- offset to full status
        gALMOST_FULL_OFFSET     => (2**8-32),       -- offset to full status
        gALMOST_EMPTY_OFFSET    => 5        -- offset to empty status
    )
    port map(
        iRST            => cmd_fifo_rst,    -- reset, active high, must be asserted once after power up
        
        iWR_CLK         => iVID_CLK,         
        iWR_EN          => cmd_fifo_wen,          
        iWR_DIN         => cmd_fifo_wdata,
    
        iRD_CLK         => iAPP_CLK,   
        iRD_EN          => cmd_fifo_ren,    
        oRD_DOUT        => cmd_fifo_rdata,
        
        oFULL           => cmd_fifo_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => cmd_fifo_alfull,
        oEMPTY          => cmd_fifo_empty,              -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => cmd_fifo_alempty
    );
    
    -- request
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            cmd_fifo_alfull_d1  <= cmd_fifo_alfull;
        end if;
    end process;
        
    -- Read Request
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            cmd_fifo_alfull_rclk    <= cmd_fifo_alfull_d1;
            if (cmd_fifo_alempty='1') then
                app_rd_req  <= '0';
            elsif (cmd_fifo_alfull_rclk='1') then
                app_rd_req  <= '1';
            end if;
        end if;
    end process;
    
    -- for debug only
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            cmd_fifo_rst_appclk <= cmd_fifo_rst;
            if (cmd_fifo_rst_appclk='1') then
                cmd_fifo_ren_cnt    <= (others=>'0');
            elsif (cmd_fifo_ren='1') then
                cmd_fifo_ren_cnt    <= cmd_fifo_ren_cnt + '1';
            end if;
        end if;
    end process;
        
    ----------------------------------------------------
    -- ID record for read operation
    ----------------------------------------------------
    -- this fifo should be deep enough for handling the reponse delay of the app module
    rid_fifo_rst    <= cmd_fifo_rst;
    rid_fifo_ren    <= iAPP_RD_VALID and (not iAPP_RD_MCNT(0)) and (not iAPP_RD_MCNT(1));
    rid_buffer: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE            => FALSE,           -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE                => "distributed",
        FIFO_DEPTH_LOG2         => 8,               -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH              => 3,      
        ALMOST_FULL_OFFSET      => 4,               -- offset to full status
        ALMOST_EMPTY_OFFSET     => 4                -- offset to empty status
    )
    port map(
        iRST            => rid_fifo_rst,    -- reset, active high
       
        iWR_CLK         => iVID_CLK,         
        iWR_EN          => rd_cmd,          
        iWR_DIN         => (rd_aud_header & rd_client),
   
        iRD_CLK         => iAPP_CLK,    
        iRD_EN          => rid_fifo_ren,
        oRD_DOUT        => rid_fifo_rdata,
       
        oFULL           => rid_fifo_full,
        oALMOST_FULL    => open,
        oEMPTY          => rid_fifo_empty,
        oALMOST_EMPTY   => open,
       
        oOVERFLOW       => open
    );
    -- for debug only
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (cmd_fifo_rst_appclk='1') then
                rid_fifo_ren_cnt    <= (others=>'0');
            elsif (rid_fifo_ren='1') then
                rid_fifo_ren_cnt    <= rid_fifo_ren_cnt + '1';
            end if;
        end if;
    end process;
        
    -- Data valid for each client
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            reset_app   <= iRESET;
            if (reset_app='1') then
                app_rd_valid_d1 <= '0';
            else
                app_rd_valid_d1 <= iAPP_RD_VALID;
            end if;
            app_rd_data_d1  <= iAPP_RD_DATA;
            app_rd_data_d2  <= app_rd_data_d1;
            app_rd_mcnt_d1  <= iAPP_RD_MCNT;
            app_rd_mcnt_d2  <= app_rd_mcnt_d1;
            
            if (app_rd_valid_d1='1') then
                case rid_fifo_rdata(1 downto 0) is
                when "00"   =>  aud_dvalid  <= not rid_fifo_rdata(2);
                                aud_header_i<= rid_fifo_rdata(2);
                                meta_dvalid <= '0';
                                vid_dvalid  <= '0';
                                if (rid_fifo_rdata(2)='1' and app_rd_mcnt_d1="00") then
                                    aud_header_data(127 downto 0) <= app_rd_data_d1;
                                end if;
                when "01"   =>  aud_dvalid  <= '0';
                                aud_header_i<= '0';
                                meta_dvalid <= '1';
                                vid_dvalid  <= '0';
                when "10"   =>  aud_dvalid  <= '0';
                                aud_header_i<= '0';
                                meta_dvalid <= '0';
                                vid_dvalid  <= '1';
                when others =>  aud_dvalid  <= '0';
                                aud_header_i<= '0';
                                meta_dvalid <= '0';
                                vid_dvalid  <= '0';
                end case;
            else
                aud_dvalid  <= '0';
                aud_header_i<= '0';
                meta_dvalid <= '0';
                vid_dvalid  <= '0';
            end if;
        end if;
    end process;
    -- for debug only
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (cmd_fifo_rst_appclk='1') then
                app_rd_valid_d1_cnt <= (others=>'0');
            elsif (app_rd_valid_d1='1') then
                app_rd_valid_d1_cnt <= app_rd_valid_d1_cnt + '1';
            end if;
        end if;
    end process;
    app_rd_data_d1_0 <= app_rd_data_d1(15 downto 0);
    
    process(iAPP_CLK)
    begin
        if (iAPP_CLK'event and iAPP_CLK='1') then
            if (aud_header_i='1') then
                aud_header_cnt  <= (others=>'1');
            elsif (aud_header_cnt(aud_header_cnt'high)='1') then
                aud_header_cnt  <= aud_header_cnt - '1';
            end if;
        end if;
    end process;
    aud_header_valid    <= aud_header_cnt(aud_header_cnt'high);         

    oAPP_VID_DVALID     <= vid_dvalid;
    oAPP_AUD_DVALID     <= aud_dvalid;
    oAPP_META_DVALID    <= meta_dvalid;
    oAPP_RD_DATA        <= app_rd_data_d2;   
    oAPP_RD_MCNT        <= app_rd_mcnt_d2;
               
end rtl;
