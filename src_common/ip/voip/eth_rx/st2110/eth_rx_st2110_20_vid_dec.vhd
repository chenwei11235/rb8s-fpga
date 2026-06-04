
--*******************************************************************************************************************
--  Description:
--      Transfer eth packet to video bus, adding VANC/HANC area.
--      The inner buffer is 64b x 1024, suitable for upto 6.82 packets in 1080i/p standard (1200 bytes each packet)
--      The maximum reading speed for the buffer is 20b * 150MHz (3Gb/s bandwidth), therefore the sender should have
--          a nice performance and not send a heavy burst.
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/06/26  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity eth_rx_st2110_20_vid_dec is
port (
    -- Ethernet AXIS side
    iAXIS_CLK       : in    std_logic;
    iMD_PL_VALID    : in    std_logic;
    iMD_PL_DATA     : in    std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    iVID_F_BIT      : in    std_logic;                      -- F bit
    iVID_F_END      : in    std_logic;                       -- flag for field/frame end, should be captured under oMD_PL_VALID
    iVID_F_START    : in    std_logic;                       -- flag for field/frame start, should be captured under oMD_PL_VALID
    iVID_H_END      : in    std_logic;                       -- flag for line end, should be captured under oMD_PL_VALID
    iVID_H_START    : in    std_logic;                       -- flag for line start, should be captured under oMD_PL_VALID
    -- Video Side
    iVID_PRES       : in    std_logic;
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iVID_CLK        : in    std_logic;
    oVID_CE         : out   std_logic;
    oVID_DATA       : out   std_logic_vector(19 downto 0);  -- Y/C 20b for all standards
    -- Status
    oVID_BUFF_FULL  : out   std_logic
);
end eth_rx_st2110_20_vid_dec;

architecture RTL of eth_rx_st2110_20_vid_dec is
    
    signal vid_std_d1           : std_logic_vector(8 downto 0);
    signal vid_std_d2           : std_logic_vector(8 downto 0);
    signal vid_std_x_cnt        : std_logic_vector(3 downto 0);
                
    signal vid_buff_rst         : std_logic;
    signal vid_buff_wen         : std_logic;
    signal vid_buff_wdata       : std_logic_vector(68 downto 0);
    signal vid_buff_ren         : std_logic;
    signal vid_buff_rdata       : std_logic_vector(68 downto 0);
    signal vid_buff_alfull      : std_logic;
    signal vid_buff_full        : std_logic;
    signal vid_buff_full_q      : std_logic;
    signal vid_buff_full_v      : std_logic;
    signal vid_buff_alempty     : std_logic;
    signal vid_buff_empty       : std_logic;
    
    type tBUFF_READ_STATE is (IDLE,WAIT_DATA,LATCH_DATA,ASSERT_READY);
    signal buff_read_state      : tBUFF_READ_STATE;
    signal vid_buff_rst_v       : std_logic;
    signal buff_data_320b       : std_logic_vector(319 downto 0);
    signal buff_data_320b_q     : std_logic_vector(319 downto 0);
    signal buff_data_cnt        : std_logic_vector(2 downto 0);
    signal buff_data_ready      : std_logic;
    signal vid_f_bit            : std_logic;
    signal vid_f_end            : std_logic;
    signal vid_f_end_i          : std_logic;
    signal vid_h_end            : std_logic;
    signal vid_h_end_i          : std_logic;
                              
    signal vid_std_i            : std_logic;
    signal vid_std_sd           : std_logic;
    signal ratio_ctrl           : std_logic;
    signal ratio_cnt_top        : std_logic_vector(3 downto 0);
    signal ratio_cnt            : std_logic_vector(3 downto 0);
    
    type tVID_CONV_STATE is (IDLE,SHIFT_ACT_PXL,APPEND_AREA);
    signal vid_conv_state       : tVID_CONV_STATE;
    signal vid_data_done        : std_logic;
    signal vid_pixel_cnt        : integer range 0 to 15;
    signal vid_f_bit_q          : std_logic;
    signal vid_h_end_q          : std_logic;
    signal vid_f_end_q          : std_logic;
    signal vid_ce_out           : std_logic;
    signal vid_data_out         : std_logic_vector(19 downto 0);
    signal vid_f_out            : std_logic;
    signal vid_v_out            : std_logic;
    signal vid_h_out            : std_logic;
    signal appd_vanc            : std_logic;
    signal appd_area_cnt        : std_logic_vector(10 downto 0);
    signal vid_data_emb         : std_logic_vector(95 downto 0);
    
    signal vid_data_emb_Y       : std_logic_vector(9 downto 0);
    signal vid_data_emb_C       : std_logic_vector(9 downto 0);
    signal vid_data_dbg         : std_logic_vector(95 downto 0);
    signal vid_fvh_dbg          : std_logic_vector(2 downto 0);
    signal vid_h_emb            : std_logic;
    signal vid_h_emb_d1         : std_logic;
    signal vid_h_emb_dn         : std_logic;
    signal vid_h_emb_up         : std_logic;
    signal vid_v_emb            : std_logic;
    signal vid_v_emb_d1         : std_logic; 
    signal vid_v_emb_dn         : std_logic;
    signal vid_f_emb            : std_logic;
    signal vid_pxl_cnt          : std_logic_vector(10 downto 0);
    signal vid_line_cnt         : std_logic_vector(10 downto 0);
        
--    attribute mark_debug        : string;
    
--    attribute mark_debug of vid_buff_rst        : signal is "true";
--    attribute mark_debug of vid_buff_ren        : signal is "true";
--    attribute mark_debug of vid_buff_rdata      : signal is "true";
--    attribute mark_debug of vid_buff_empty      : signal is "true";
--    attribute mark_debug of vid_buff_full_v     : signal is "true";
--    attribute mark_debug of vid_buff_rst_v      : signal is "true";
    
--    attribute mark_debug of buff_read_state     : signal is "true";
--    attribute mark_debug of buff_data_cnt       : signal is "true";
--    attribute mark_debug of buff_data_ready     : signal is "true";
--    attribute mark_debug of vid_f_bit           : signal is "true";
--    attribute mark_debug of vid_f_end           : signal is "true";
--    attribute mark_debug of vid_h_end           : signal is "true";
--    attribute mark_debug of ratio_ctrl          : signal is "true";
--    attribute mark_debug of vid_conv_state      : signal is "true";
--    attribute mark_debug of vid_data_done       : signal is "true";
--    attribute mark_debug of vid_pixel_cnt       : signal is "true";
--    attribute mark_debug of vid_f_bit_q         : signal is "true";
--    attribute mark_debug of vid_h_end_q         : signal is "true";
--    attribute mark_debug of vid_f_end_q         : signal is "true";
--    attribute mark_debug of vid_ce_out          : signal is "true";
--    attribute mark_debug of vid_data_out        : signal is "true";
--    attribute mark_debug of vid_f_out           : signal is "true";
--    attribute mark_debug of vid_v_out           : signal is "true";
--    attribute mark_debug of vid_h_out           : signal is "true";
--    attribute mark_debug of appd_vanc           : signal is "true";
--    attribute mark_debug of appd_area_cnt       : signal is "true";
--    attribute mark_debug of vid_data_emb_Y      : signal is "true";
--    attribute mark_debug of vid_data_emb_C      : signal is "true";
    
--    attribute mark_debug of vid_h_emb           : signal is "true";
--    attribute mark_debug of vid_v_emb           : signal is "true";
--    attribute mark_debug of vid_f_emb           : signal is "true";
--    attribute mark_debug of vid_pxl_cnt         : signal is "true";
--    attribute mark_debug of vid_line_cnt        : signal is "true";
      
begin
    
    ------------------------------------------------------------
    -- Ethernet Side
    ------------------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_std_d1  <= iVID_STD;
            vid_std_d2  <= vid_std_d1;
            if (vid_std_d1/=vid_std_d2) then
                vid_std_x_cnt   <= (others=>'1');
            elsif (iMD_PL_VALID='0' and vid_std_x_cnt(vid_std_x_cnt'high)='1') then   -- de-assert when no data is valid
                vid_std_x_cnt   <= vid_std_x_cnt - '1';
            end if;
        end if;
    end process;
    vid_buff_rst    <= (not iVID_PRES) or vid_buff_full_q or vid_std_x_cnt(vid_std_x_cnt'high);
    vid_buff_wen    <= iMD_PL_VALID;
    vid_buff_wdata  <= iVID_F_BIT & (iVID_F_END and iVID_H_END) & (iVID_F_START and iVID_H_START) & iVID_H_END & iVID_H_START & iMD_PL_DATA;

    ------------------------------------------------------------
    -- Video Buffer
    ------------------------------------------------------------
    -- for ST2022-10, the normalized paylaod size is 1200 bytes for 1080i/p, 150 64b-data.
    -- The deeper buffer benifits to handle heavier bursts (1024 depth for upto 6.82 packets)
    vid_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 10,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 69,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,              -- reset, active high
        
        iWR_CLK         => iAXIS_CLK,          
        iWR_EN          => vid_buff_wen,      
        iWR_DIN         => vid_buff_wdata,
    
        iRD_CLK         => iVID_CLK,   
        iRD_EN          => vid_buff_ren,   
        oRD_DOUT        => vid_buff_rdata,
        
        oFULL           => vid_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => vid_buff_alfull,
        oEMPTY          => vid_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => vid_buff_alempty,
        
        oOVERFLOW       => open
    );
    -- self reset if the buffer is full
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_buff_full_q <= vid_buff_full;
        end if;
    end process;
    oVID_BUFF_FULL  <= vid_buff_full_q;
    
    ------------------------------------------------------------
    -- Video Side
    ------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_buff_rst_v  <= vid_buff_rst;
            vid_buff_full_v <= vid_buff_full_q;
        end if;
    end process;
    
    -- buffer read control
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_buff_rst_v='1') then
                buff_read_state <= IDLE;
                vid_buff_ren    <= '0';
                buff_data_ready <= '0';
                vid_h_end_i     <= '0';
                vid_f_end_i     <= '0';
            else
                case buff_read_state is 
                when IDLE       =>  
                                if (vid_buff_empty='0') then
                                    vid_buff_ren    <= '1';
                                    buff_read_state <= WAIT_DATA;
                                end if;
                                buff_data_ready <= '0';
                when WAIT_DATA  =>
                                vid_buff_ren    <= '0';
                                buff_data_ready <= '0';
                                buff_read_state <= LATCH_DATA;
                when LATCH_DATA =>
                                if (vid_buff_rdata(64)='1') then    -- h_start flag is asserted, the first data
                                    buff_data_320b  <= conv_std_logic_vector(0,320-64) & vid_buff_rdata(63 downto 0);
                                    buff_data_cnt   <= "001";
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        buff_read_state <= WAIT_DATA; 
                                    else
                                        buff_read_state <= IDLE;
                                    end if;
                                else
                                    buff_data_320b  <= buff_data_320b(255 downto 0) & vid_buff_rdata(63 downto 0);
                                    if (buff_data_cnt(2)='1') then  -- achieve to 4
                                        buff_data_cnt   <= "000";
                                        buff_read_state <= ASSERT_READY;
                                    else
                                        buff_data_cnt   <= buff_data_cnt + '1';
                                        if (vid_buff_empty='0') then
                                            vid_buff_ren    <= '1';
                                            buff_read_state <= WAIT_DATA; 
                                        else
                                            buff_read_state <= IDLE;
                                        end if;
                                    end if;
                                end if;
                                -- f bit is latched at f_start
                                if (vid_buff_rdata(66)='1') then
                                    vid_f_bit   <= vid_buff_rdata(68);
                                end if;
                                -- timing info, hold flag
                                if (vid_buff_rdata(65)='1') then
                                    vid_h_end_i     <= '1';
                                end if;
                                if (vid_buff_rdata(67)='1') then
                                    vid_f_end_i     <= '1';
                                end if;
                    when ASSERT_READY   =>
                                if (vid_conv_state=IDLE) then   -- wait data conversion is done
                                    buff_data_ready <= '1';
                                    vid_h_end       <= vid_h_end_i;
                                    vid_f_end       <= vid_f_end_i;
                                    vid_h_end_i     <= '0';
                                    vid_f_end_i     <= '0';
                                    if (vid_buff_empty='0') then
                                        vid_buff_ren    <= '1';
                                        buff_read_state <= WAIT_DATA; 
                                    else
                                        buff_read_state <= IDLE;
                                    end if;
                                end if;
                    when others =>
                    end case;
                end if;
            end if;
        end process;
        
        -- bus conversion
        vid_std_i   <= get_vid_std_i(iVID_STD);
        vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
        -- read ratio control, avoid burst of output clock enable for SD format
        ratio_cnt_top   <= "0110" when vid_std_sd='1' else 
                           "0000";
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (ratio_cnt=ratio_cnt_top) then
                    ratio_cnt   <= "0000";
                    ratio_ctrl  <= '1';
                else
                    ratio_cnt   <= ratio_cnt + '1';
                    ratio_ctrl  <= '0';
                end if;
            end if;
        end process;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_buff_rst_v='1') then
                    vid_conv_state  <= IDLE;
                    vid_ce_out      <= '0';
                else
                    case vid_conv_state is
                    when IDLE   =>
                                vid_ce_out  <= '0';
                                if (buff_data_ready='1') then
                                    buff_data_320b_q<= buff_data_320b;
                                    vid_conv_state  <= SHIFT_ACT_PXL;
                                    vid_data_done   <= '0';
                                    vid_pixel_cnt   <= 15;
                                    vid_f_bit_q     <= vid_f_bit;
                                    vid_h_end_q     <= vid_h_end;
                                    vid_f_end_q     <= vid_f_end;
                                end if;
                    when SHIFT_ACT_PXL =>
                                if (ratio_ctrl='1') then
                                    vid_pixel_cnt   <= vid_pixel_cnt - 1;
                                    vid_ce_out      <= '1';
                                    vid_data_out    <= buff_data_320b_q(309 downto 300) & buff_data_320b_q(319 downto 310);
                                    buff_data_320b_q<= buff_data_320b_q(299 downto 0) & conv_std_logic_vector(0,20);
                                    vid_f_out       <= vid_f_bit_q and vid_std_i;
                                    vid_v_out       <= '0';
                                    vid_h_out       <= '0';
                                else
                                    vid_ce_out      <= '0';
                                end if;
                                if (ratio_ctrl='1' and vid_pixel_cnt=0) then
                                    if (vid_h_end_q='1') then
                                        vid_conv_state  <= APPEND_AREA;
                                        if (vid_f_end_q='1') then
                                            appd_vanc       <= '1';
                                            appd_area_cnt   <= "11110" & "111111"; -- append 15 (HANC + ACT) and 1 HANC
                                        else
                                            appd_vanc       <= '0';
                                            appd_area_cnt   <= "00000" & "111111"; -- append 1 HANC for the next video line
                                        end if;
                                    else
                                        vid_conv_state  <= IDLE;
                                        vid_data_done   <= '1';
                                    end if;
                                end if;
                    when APPEND_AREA    =>
                                if (ratio_ctrl='1') then
                                    vid_ce_out      <= '1';
                                    vid_data_out    <= "0001000000" & "1000000000";
                                    appd_area_cnt   <= appd_area_cnt - '1';
                                    if (appd_area_cnt="00000000000") then
                                        vid_conv_state  <= IDLE;
                                        appd_vanc       <= '0';
                                        vid_data_done   <= '1';
                                    end if;
                                    vid_h_out   <= not appd_area_cnt(6);
                                    if (appd_vanc='1') then
                                        -- for VANC appending, the last HANC is for the next active video line ,therefore v bit should be '0'
                                        vid_v_out   <= appd_area_cnt(10) or appd_area_cnt(9) or appd_area_cnt(8) or appd_area_cnt(7) or appd_area_cnt(6);
                                    else
                                        vid_v_out   <= '0';
                                    end if;
                                    if (vid_std_i='1' and appd_vanc='1') then
                                        if (appd_area_cnt="10000111111") then
                                            vid_f_out   <= not vid_f_out;   -- altered for next field
                                        end if;
                                    end if;
                                else
                                    vid_ce_out  <= '0';
                                end if;
                    when others =>
                    end case;
                end if;
            end if;
        end process;
        
        -- trs embedding
        vid_trs_emb_inst: entity work.vid_trs_emb
        generic map(
            gSD_BUS_20b     => '1'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
            )
        port map(
            iVID_CLK        => iVID_CLK,
            iVID_CE         => vid_ce_out,                        -- 13.5M or 27M/74M/148M
            iVID_DATA       => (conv_std_logic_vector(0,96-20) & vid_data_out),      -- 20b bus in none 4K
            iVID_ALPHA      => (others=>'0'),
            iVID_FVH        => (vid_f_out & vid_v_out & vid_h_out),       -- H: active low for active video pixel
            iVID_STD_4K     => '0',
            iVID_STD_SD     => vid_std_sd,
            oVID_DATA       => vid_data_emb,
            oVID_ALPHA      => open,
            oVID_FVH        => open
        );
        
        -- output
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                oVID_CE     <= vid_ce_out;
                oVID_DATA   <= vid_data_emb(19 downto 0);
            end if;
        end process;

    ------------------------------------------------------------
    -- Debug
    ------------------------------------------------------------
    dbg_timing_slicer:entity work.video_info
    generic map(
        gSD525_CRRCT=> '0',   -- '1' enable SD525 VANC correction block
        gSD525_MODE => '0',   -- '0': 480 active lines; '1': 487 active lines
        gSD_BUS_20b => '1'    -- '0': 27MHz with 10b; '1':13.5MHz with 20b
        )
    port map(
        iSTD_4K     => '0',
        iSTD_SD     => vid_std_sd,
        iCLK        => iVID_CLK,
        iCLK_EN     => vid_ce_out,
        iVID_IN     => vid_data_emb,
        iALPHA_IN   => (others=>'0'),
        oVID_OUT    => vid_data_dbg,
        oALPHA_OUT  => open,
        oVID_YnC    => open,
        oVID_TRS    => open,
        oVID_FVH    => vid_fvh_dbg
    );
    vid_f_emb       <= vid_fvh_dbg(2);
    vid_v_emb       <= vid_fvh_dbg(1);
    vid_h_emb       <= vid_fvh_dbg(0);
    vid_data_emb_Y  <= vid_data_dbg(19 downto 10);
    vid_data_emb_C  <= vid_data_dbg(9 downto 0);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_out='1') then
                vid_h_emb_d1    <= vid_h_emb;
                vid_v_emb_d1    <= vid_v_emb;
                
                if (vid_h_emb_up='1') then
                    vid_pxl_cnt <= (others=>'0');
                elsif (vid_h_emb='0') then
                    vid_pxl_cnt <= vid_pxl_cnt + '1';
                end if;
                
                if (vid_v_emb_dn='1') then
                    vid_line_cnt<= conv_std_logic_vector(1,11);
                elsif (vid_h_emb_up='1' and vid_v_emb='0') then
                    vid_line_cnt<= vid_line_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    vid_h_emb_dn    <= (not vid_h_emb) and vid_h_emb_d1;
    vid_h_emb_up    <= vid_h_emb and (not vid_h_emb_d1);
    vid_v_emb_dn    <= (not vid_v_emb) and vid_v_emb_d1;
            
end RTL;





