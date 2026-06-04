
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/29  ligx        First draft

--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.smpte_4k_pkg.all;
use work.st2022_6_pkg.all;

entity eth_rd_buff_timing is
port (
    iSYS_RESET          : in    std_logic;
    -- Packet Type
    iPKT_ST2110         : in    std_logic;  -- '0' for ST2022-6; '1' for ST2110
    -- Video Interface
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;
    iVID_FVH            : in    std_logic_vector(2 downto 0);
    iVID_STD            : in    std_logic_vector(8 downto 0);
    -- frameBuffer read Interface
    oDDR_BUFF_WEN       : out   std_logic;                      -- DDR burst wen
    oVID_PKT_CNT        : out   std_logic_vector(12 downto 0);
    oVID_LAST_PKT       : out   std_logic;                     -- last packet of video frame
    oVID_START_PKT      : out   std_logic                       -- first packet of video frame
);
end eth_rd_buff_timing;

architecture RTL of eth_rd_buff_timing is    
    signal sys_rst_cnt          : std_logic_vector(4 downto 0);
    signal sys_rst_vclk         : std_logic;
    signal vid_std_sd           : std_logic;
    signal vid_std_720p         : std_logic;
    signal vid_std_525i         : std_logic;
    signal vid_std_i            : std_logic;
    signal sd_20b_ce            : std_logic;
    signal sd_20b_data          : std_logic_vector(19 downto 0);
    signal vid_ce_20b           : std_logic;
    signal vid_data_20b         : std_logic_vector(19 downto 0);
    signal trs_f                : std_logic;
    signal trs_v                : std_logic;
    signal trs_h                : std_logic;
    signal trs_v_d1             : std_logic;
    signal trs_h_d1             : std_logic;
    signal trs_v_up             : std_logic;
    signal trs_eav              : std_logic;
    signal vid_frm_st           : std_logic;
    signal vid_line_cnt_top     : std_logic_vector(11 downto 0);
    signal vid_line_cnt         : std_logic_vector(11 downto 0);
    signal trs_eav_d1           : std_logic;
    signal vid_frame_start      : std_logic;
    signal vid_frame_start_lat  : std_logic;
    signal vid_data_20b_d1      : std_logic_vector(19 downto 0);
    signal vid_data_20b_d2      : std_logic_vector(19 downto 0);
    signal vid_data_20b_d3      : std_logic_vector(19 downto 0);
    signal vid_data_20b_d4      : std_logic_vector(19 downto 0);
    signal vid_data_20b_d5      : std_logic_vector(19 downto 0);
    signal vid_data_in          : std_logic_vector(19 downto 0);
    signal vid_data_in_d1       : std_logic_vector(19 downto 0);
    signal vid_frame_start_d1   : std_logic;
    
    type tD3_x5 is array(4 downto 0) of std_logic_vector(2 downto 0);
    signal trs_fvh              : std_logic_vector(2 downto 0);
    signal trs_fvh_dly          : tD3_x5;
    signal vid_fvh              : std_logic_vector(2 downto 0);
    signal vid_fvh_d1           : std_logic_vector(2 downto 0);
    signal vid_v_fall_asst      : std_logic;
    signal vid_active_start     : std_logic;
    signal vid_active           : std_logic;

    signal packet_num_per_frame : std_logic_vector(12 downto 0);
    signal norm_packet_data_num : std_logic_vector(7 downto 0);
    signal last_packet_data_num : std_logic_vector(7 downto 0);
    signal last_packet_size_byte: std_logic_vector(10 downto 0);
    signal packet_data_num_2110 : std_logic_vector(7 downto 0);  
    signal pkt_length_2110      : std_logic_vector(10 downto 0);
    signal start_of_frame_pkt   : std_logic;
    
    signal shift_mod_cnt        : std_logic_vector(3 downto 0);
    signal shift_vid_data       : std_logic_vector(63 downto 0);
    signal buff_wdata_cnt_top   : std_logic_vector(7 downto 0);
    signal buff_wdata_cnt       : std_logic_vector(7 downto 0);
    signal packet_counter       : std_logic_vector(12 downto 0);
    signal last_packet          : std_logic;
    signal last_2packet         : std_logic;
    signal last_packet_sent     : std_logic;
    signal last_packet_sentcnt  : std_logic_vector(1 downto 0);
    
    signal vid_buff_wen         : std_logic;    
    
    signal ddr_buff_wen         : std_logic;
    signal ddr_buff_cnt         : std_logic_vector(7 downto 0);
    
    attribute mark_debug        : string;
--    attribute mark_debug of iVID_CE             : signal is "true";
--    attribute mark_debug of iVID_DATA           : signal is "true";
--    attribute mark_debug of vid_ce_20b          : signal is "true";
--    attribute mark_debug of vid_data_20b        : signal is "true";
--    attribute mark_debug of trs_f               : signal is "true";
--    attribute mark_debug of trs_v               : signal is "true";
--    attribute mark_debug of trs_h               : signal is "true";
--    attribute mark_debug of trs_v_up            : signal is "true";
--    attribute mark_debug of trs_eav             : signal is "true";
--    attribute mark_debug of vid_frm_st          : signal is "true";
--    attribute mark_debug of vid_line_cnt        : signal is "true";
--    attribute mark_debug of trs_eav_d1          : signal is "true";
--    attribute mark_debug of vid_frame_start     : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_data_in_d1      : signal is "true";
--    attribute mark_debug of vid_frame_start_d1  : signal is "true";
--    attribute mark_debug of vid_frmt_err        : signal is "true"; 
    
--    attribute mark_debug of shift_mod_cnt       : signal is "true";
--    attribute mark_debug of buff_wdata_cnt      : signal is "true";
--    attribute mark_debug of packet_counter      : signal is "true";
--    attribute mark_debug of last_packet         : signal is "true";     -- iVID_CLK
--    attribute mark_debug of last_2packet         : signal is "true";     -- iVID_CLK
--    attribute mark_debug of last_packet_sent         : signal is "true";     -- iVID_CLK
--    attribute mark_debug of last_packet_sentcnt         : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_frame_good      : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_buff_rst_vclk   : signal is "true";     -- iVID_CLK
--    attribute mark_debug of start_of_frame_pkt   : signal is "true"; 
    
--    attribute mark_debug of vid_buff_wen        : signal is "true";     -- iVID_CLK
--    attribute mark_debug of oDDR_BUFF_WEN        : signal is "true";     -- iVID_CLK
--    attribute mark_debug of ddr_buff_cnt        : signal is "true";     -- iVID_CLK
--    attribute mark_debug of ddr_buff_wen        : signal is "true"; 



begin
    
    ------------------------------------------------------------
    -- System Reset
    ------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iSYS_RESET='1') then
                sys_rst_cnt <= (others=>'1');
            elsif (sys_rst_cnt(sys_rst_cnt'high)='1') then
                sys_rst_cnt <= sys_rst_cnt - '1';
            end if;
        end if;
    end process;
    sys_rst_vclk    <= sys_rst_cnt(sys_rst_cnt'high);
    
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_720p<= iVID_STD(6);
    vid_std_525i<= vid_std_sd and (not iVID_STD(0));
    vid_std_i   <= get_vid_std_i(iVID_STD);    
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_ce_20b  <= iVID_CE;
            trs_f       <= iVID_FVH(2);
            trs_v       <= iVID_FVH(1);
            trs_h       <= iVID_FVH(0);
        end if;
    end process; 
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                trs_v_d1    <= trs_v;
                trs_h_d1    <= trs_h;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                trs_v_d1    <= trs_v;
                trs_h_d1    <= trs_h;
            end if;
        end if;
    end process;
    trs_v_up    <= trs_v and (not trs_v_d1);
    trs_eav     <= trs_h and (not trs_h_d1);
    vid_frm_st  <= trs_v_up and (not (trs_f xor vid_std_i));  
    
    vid_line_cnt_top    <= get_frame_line_num(iVID_STD);
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                if (vid_frm_st='1') then
                    vid_line_cnt    <= get_frame_start_line(iVID_STD);
                elsif (trs_eav='1') then
                    if (vid_line_cnt=vid_line_cnt_top) then
                        vid_line_cnt    <= conv_std_logic_vector(1,12);
                    else
                        vid_line_cnt    <= vid_line_cnt + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
 
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                trs_eav_d1  <= trs_eav;
                if (trs_eav_d1='1') then
                    if (vid_std_525i='1') then
                        if (vid_line_cnt=conv_std_logic_vector(4,12)) then
                            vid_frame_start <= '1';
                        else
                            vid_frame_start <= '0';
                        end if;
                    else
                        if (vid_line_cnt=conv_std_logic_vector(1,12)) then
                            vid_frame_start <= '1';
                        else
                            vid_frame_start <= '0';
                        end if;
                    end if;
                else
                    vid_frame_start <= '0';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                if(vid_frame_start = '1') then
                    vid_frame_start_lat <= '1';
                elsif(ddr_buff_cnt = x"2F") then
                    vid_frame_start_lat <= '0';
                end if;
            end if;
        end if;
    end process;
    
    -- trs_eav is asserted at the end of TRS, and vid_frame_start should be aligned to the start of TRS
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                vid_data_20b_d1     <= vid_data_20b;        -- aligned to trs_eav_d1
                vid_data_20b_d2     <= vid_data_20b_d1;
                vid_data_20b_d3     <= vid_data_20b_d2;
                vid_data_20b_d4     <= vid_data_20b_d3;
                vid_data_20b_d5     <= vid_data_20b_d4;
                vid_data_in         <= vid_data_20b_d5(9 downto 0) & vid_data_20b_d5(19 downto 10); -- vid_frame_start is aligned to vid_data_in at 0x3FF point, swap YC
                vid_data_in_d1      <= vid_data_in;
                vid_frame_start_d1  <= vid_frame_start;
            end if;
        end if;
    end process;
    
    -- video active area flag aligned to vid_data_in_d1
    trs_fvh <= trs_f & trs_v & trs_h;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                trs_fvh_dly     <= trs_fvh_dly(3 downto 0) & trs_fvh;
                -- vid_fvh aligned to vid_data_in
                vid_fvh(2)  <= trs_fvh_dly(0)(2);
                vid_fvh(1)  <= trs_fvh_dly(0)(1);
                vid_fvh(0)  <= trs_fvh_dly(0)(0) or trs_fvh_dly(4)(0);  -- active video flag (active low)
                -- vid_fvh_d1/vid_active/vid_active_start is aligned to vid_data_in_d1
                vid_fvh_d1  <= vid_fvh;
                if (vid_fvh(1)='0' and vid_fvh_d1(1)='1') then  -- V falling
                    vid_v_fall_asst <= '1';
                elsif (vid_fvh(0)='0' and vid_fvh_d1(0)='1') then  -- H falling
                    vid_active_start<= vid_v_fall_asst;
                    vid_v_fall_asst <= '0';
                else
                    vid_active_start<= '0';
                end if;
                vid_active  <= not (vid_fvh(1) or vid_fvh(0));
            end if;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- Data Packing
    ------------------------------------------------------------
    packet_num_per_frame    <= get_packet_num_per_frame(iVID_STD) when iPKT_ST2110='0' else     -- ST2022-6
                               conv_std_logic_vector(2880,13) when vid_std_720p='1' else    -- ST2110, 720p
                               conv_std_logic_vector(2160,13) when vid_std_i='1' else       -- ST2110, 1080i
                               conv_std_logic_vector(4320,13);                              -- ST2110, 1080p
    norm_packet_data_num    <= conv_std_logic_vector(1376/8,8);     -- =172, counted in 64b
    last_packet_data_num    <= norm_packet_data_num;--get_last_packet_data_num(iVID_STD);
    last_packet_size_byte   <= get_last_packet_size_byte(iVID_STD);    -- counted in bytes, should be integer of 4 (32b measured)
    -- Note: not support SD format, because half line is 900 bytes, can't be divided integerly by 64b
    pkt_length_2110         <= conv_std_logic_vector(800,11) when vid_std_720p='1' else
                               conv_std_logic_vector(1200,11);
    packet_data_num_2110    <= pkt_length_2110(10 downto 3);        -- counted in 64b
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                if (iSYS_RESET='1') then        -- stop here
                    shift_mod_cnt   <= "0000";
                    vid_buff_wen    <= '0';
                elsif (vid_frame_start_d1='1' and iPKT_ST2110='0') then     -- the first data of new frame
                    shift_mod_cnt   <= "0000";                    
                    vid_buff_wen    <= '0';
                elsif (vid_frame_start='1' and iPKT_ST2110='0') then        -- the last data of old frame
                    vid_buff_wen    <= '1';                    
                elsif (vid_active_start='1' and iPKT_ST2110='1') then
                    shift_mod_cnt   <= "0000";                    
                    vid_buff_wen    <= '0';
                elsif (iPKT_ST2110='0' or (iPKT_ST2110='1' and vid_active='1')) then
                    shift_mod_cnt   <= shift_mod_cnt + '1';                     
                    case shift_mod_cnt is
                    when "0000" => vid_buff_wen    <= '0';
                    when "0010" => vid_buff_wen    <= '1';
                    when "0011" => vid_buff_wen    <= '0';
                    when "0101" => vid_buff_wen    <= '1';
                    when "0110" => vid_buff_wen    <= '0';
                    when "1000" => vid_buff_wen    <= '1';
                    when "1001" => vid_buff_wen    <= '0';
                    when "1011" => vid_buff_wen    <= '1';
                    when "1100" => vid_buff_wen    <= '0';
                    when "1110" => vid_buff_wen    <= '1';
                    when "1111" => vid_buff_wen    <= '0';
                    when others =>
                    end case;
                elsif (iPKT_ST2110='1' and vid_active='0') then
                    vid_buff_wen    <= '0';
                end if;
            else
                vid_buff_wen    <= '0';
            end if;
        end if;
    end process;
    
    buff_wdata_cnt_top  <= --packet_data_num_2110 when iPKT_ST2110='1' else
                           norm_packet_data_num; --when last_packet='0' else last_packet_data_num;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (sys_rst_vclk='1' or             -- reset state
               (iPKT_ST2110='0' and vid_ce_20b='1' and vid_frame_start_d1='1') or   -- ST2022-6
               (iPKT_ST2110='1' and vid_ce_20b='1' and vid_active_start='1')) then  -- ST2110
                buff_wdata_cnt  <= conv_std_logic_vector(1,8);
                packet_counter  <= conv_std_logic_vector(1,13);
            elsif (vid_buff_wen='1') then
                if (buff_wdata_cnt=buff_wdata_cnt_top) then
                    buff_wdata_cnt  <= conv_std_logic_vector(1,8);
                    packet_counter  <= packet_counter + '1';
                else
                    buff_wdata_cnt  <= buff_wdata_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then             
            if (packet_counter=packet_num_per_frame-1) then
                last_2packet <= '1';
            else
                last_2packet <= '0';
            end if;   
                                  
            if (packet_counter=packet_num_per_frame) then
                last_packet <= '1';
            else
                last_packet <= '0';
            end if;            
        end if;
    end process;  
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then                        
            if (packet_counter=conv_std_logic_vector(1,13)) then
                start_of_frame_pkt <= '1';
            else
                start_of_frame_pkt <= '0';
            end if;            
        end if;
    end process;    
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then 
            if (last_2packet = '1') then
                if(ddr_buff_cnt  = conv_std_logic_vector(43,8)) then
                    last_packet_sentcnt <= last_packet_sentcnt + '1';
                    if(last_packet_sentcnt = "01") then
                        last_packet_sent    <= '1';
                    end if;
                end if;
            else
                last_packet_sent    <= '0';
                last_packet_sentcnt <= (others=>'0');                    
            end if;
            
            if(sys_rst_vclk = '1') then
                ddr_buff_wen <= '0';
            elsif(ddr_buff_cnt = conv_std_logic_vector(42,8)) or (last_packet = '1') or (last_packet_sent = '1') then    --1376/8/4
                ddr_buff_wen <= '0';
            elsif(buff_wdata_cnt  = conv_std_logic_vector(1,8)) or 
                 ((buff_wdata_cnt  = conv_std_logic_vector(160,8)) and last_2packet = '1') then
                ddr_buff_wen <= '1';
            end if;
            
            if(ddr_buff_wen = '1') then
                ddr_buff_cnt <= ddr_buff_cnt + '1'; 
            elsif(buff_wdata_cnt=buff_wdata_cnt_top) or 
                 (last_2packet = '1' and ddr_buff_cnt = conv_std_logic_vector(43,8)) or
                 (vid_frame_start_d1='1') then
                ddr_buff_cnt <= (others=>'0');
            end if;
        end if;
    end process;        
    
    oDDR_BUFF_WEN   <= ddr_buff_wen;
    
    oVID_START_PKT  <= start_of_frame_pkt;
    oVID_LAST_PKT   <= last_packet;
    oVID_PKT_CNT    <= packet_counter;
    
end RTL;





