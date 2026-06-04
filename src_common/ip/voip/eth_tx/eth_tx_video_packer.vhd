
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/06/22  ZK          First draft
--  1.2     2018/07/11  ZK          Disable using vid_buff_under to reset the module. See the description in code.
--  1.3     2019/08/07  ZK          Support ST2110-20/30
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.eth_packet_pkg.all;
use work.smpte_4k_pkg.all;
use work.st2022_6_pkg.all;

entity eth_tx_video_packer is
generic(
    gSD_BUS_20b         : std_logic:='1'    -- whether the input bus is 20b for SD standard, if false, then 10bto20 block will be added.
    );
port (
    iSYS_RESET          : in    std_logic;
    oENC_RESET          : out   std_logic;
    -- Packet Type
    iPKT_ST2110         : in    std_logic;  -- '0' for ST2022-6; '1' for ST2110
    -- Video Interface
    iVID_CLK            : in    std_logic;
    iVID_CE             : in    std_logic;
    iVID_DATA           : in    std_logic_vector(19 downto 0);  -- b[19:10]=Y; b[9:0]=C
    iVID_PRES           : in    std_logic;
    iVID_STD            : in    std_logic_vector(8 downto 0);
    -- eth_hbrmp_encapsulate Interface
    iAXIS_CLK           : in    std_logic;
    oVID_BUFF_REQ       : out   std_logic;                      -- video buffer request, cleared by oVID_BUFF_ACK
    oVID_PAYLOAD_LENGTH : out   std_logic_vector(10 downto 0);  -- number of video payload data for currnet request (counted in bytes)
    iVID_BUFF_ACK       : in    std_logic;                      -- one clock high
    iVID_BUFF_REN       : in    std_logic;
    oVID_BUFF_RDATA     : out   std_logic_vector(63 downto 0);
    -- ST2110 Info
    oST2110_SEQ_NUM_EXT : out   std_logic_vector(15 downto 0);  -- extend sequency number
    oST2110_SDR_LENGTH  : out   std_logic_vector(15 downto 0);
    oST2110_SDR_ROW_NUM : out   std_logic_vector(14 downto 0);
    oST2110_SDR_OFFSET  : out   std_logic_vector(14 downto 0);
    oST2110_F_BIT       : out   std_logic;
    -- Ethernect Packets
    iETH_PACKET_CFG     : in    tETH_PACKET;
    oETH_PACKET_ENC     : out   tETH_PACKET;
    -- timestamps
    oVID_TS_CLK         : out   std_logic;
    oVID_TIMESTAMP      : out   std_logic_vector(31 downto 0);
    -- debugs
    oSTATUS             : out   std_logic_vector(3 downto 0)    -- b0: frame good; b1: video buffer overflow
);
end eth_tx_video_packer;

architecture RTL of eth_tx_video_packer is

    signal sys_rst_cnt          : std_logic_vector(4 downto 0);
    signal sys_rst_vclk         : std_logic;
    signal sys_rst_aclk         : std_logic;
    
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
    
    signal shift_mod_cnt        : std_logic_vector(3 downto 0);
    signal shift_vid_data       : std_logic_vector(63 downto 0);
    signal buff_wdata_cnt_top   : std_logic_vector(7 downto 0);
    signal buff_wdata_cnt       : std_logic_vector(7 downto 0);
    signal packet_counter       : std_logic_vector(12 downto 0);
    signal packet_cnt_inc       : std_logic;
    signal last_packet          : std_logic;
    signal vid_frame_good       : std_logic;
    
    signal vid_buff_wen         : std_logic; 
    signal vid_buff_wdata       : std_logic_vector(63 downto 0);
    signal vid_buff_ren         : std_logic; 
    signal vid_buff_rdata       : std_logic_vector(63 downto 0);
    signal vid_buff_ren_cnt     : std_logic_vector(7 downto 0);
    signal vid_buff_ren_mask    : std_logic; 
    signal vid_buff_full        : std_logic;
    signal vid_buff_alfull      : std_logic;
    signal vid_buff_empty       : std_logic;
    signal vid_buff_alempty     : std_logic;
    signal vid_buff_over        : std_logic;
    signal vid_buff_under       : std_logic;
    signal vid_buff_error       : std_logic;
    signal vid_buff_empty_q     : std_logic;
    signal vid_buff_empty_vclk  : std_logic;
    
    signal pktinfo_buff_wen     : std_logic;
    signal pktinfo_buff_wdata   : std_logic_vector(12 downto 0);
    signal pktinfo_buff_ren     : std_logic;   
    signal pktinfo_buff_rdata   : std_logic_vector(12 downto 0);
    signal pktinfo_buff_full    : std_logic;
    signal pktinfo_buff_empty   : std_logic;
    signal req_state_cnt        : std_logic_vector(1 downto 0);
                            
    signal vid_frame_good_d1    : std_logic;
    signal vid_frame_good_d2    : std_logic;
    signal vid_frame_good_dn    : std_logic;
    signal vid_buff_rst_cnt     : std_logic_vector(9 downto 0);
    signal vid_buff_rst         : std_logic;
    signal vid_buff_rst_vclk    : std_logic;
    
    signal last_packet_out      : std_logic;
    signal frame_count          : std_logic_vector(31 downto 0);
    signal seq_number           : std_logic_vector(31 downto 0);
    
    signal pkt_out_cnt          : std_logic_vector(1 downto 0);
    signal sdr_step             : std_logic_vector(8 downto 0);
    signal sdr_offset           : std_logic_vector(14 downto 0);
    signal sdr_row_num          : std_logic_vector(14 downto 0);
    signal vid_f_bit_out        : std_logic;
    
    signal vid_ts_cnt           : std_logic_vector(31 downto 0);
    
--    attribute mark_debug        : string;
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
--    attribute mark_debug of packet_cnt_inc      : signal is "true";
--    attribute mark_debug of last_packet         : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_frame_good      : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_buff_rst_vclk   : signal is "true";     -- iVID_CLK
    
--    attribute mark_debug of vid_buff_wen        : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_buff_wdata      : signal is "true";
--    attribute mark_debug of vid_buff_full       : signal is "true";
--    attribute mark_debug of vid_buff_empty      : signal is "true";
--    attribute mark_debug of iVID_BUFF_REN       : signal is "true";
--    attribute mark_debug of oVID_BUFF_RDATA     : signal is "true";
--    attribute mark_debug of vid_buff_ren        : signal is "true";
--    attribute mark_debug of vid_buff_ren_cnt    : signal is "true";
--    attribute mark_debug of vid_buff_ren_mask   : signal is "true";
--    attribute mark_debug of vid_buff_over       : signal is "true";     -- iVID_CLK
--    attribute mark_debug of vid_buff_under      : signal is "true";     -- iAXIS_CLK
        
--    attribute mark_debug of pktinfo_buff_wen    : signal is "true";     -- iVID_CLK
--    attribute mark_debug of pktinfo_buff_wdata  : signal is "true";     -- iVID_CLK
--    attribute mark_debug of pktinfo_buff_ren    : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of pktinfo_buff_rdata  : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of pktinfo_buff_full   : signal is "true";     -- iVID_CLK
--    attribute mark_debug of pktinfo_buff_empty  : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of req_state_cnt       : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of oVID_BUFF_REQ       : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of oVID_PAYLOAD_LENGTH : signal is "true";     -- iAXIS_CLK  
--    attribute mark_debug of iVID_BUFF_ACK       : signal is "true";     -- iAXIS_CLK  

--    attribute mark_debug of vid_buff_error      : signal is "true";     -- iAXIS_CLK                        
--    attribute mark_debug of vid_frame_good_dn   : signal is "true";     -- iAXIS_CLK
--    attribute mark_debug of vid_buff_rst_cnt    : signal is "true";
--    attribute mark_debug of vid_buff_rst        : signal is "true";     -- iAXIS_CLK
--    attribute mark_debug of last_packet_out       : signal is "true";   -- iAXIS_CLK
--    attribute mark_debug of frame_count         : signal is "true";

    -- ST2110 debugging
--    attribute mark_debug of vid_fvh             : signal is "true";
--    attribute mark_debug of vid_fvh_d1          : signal is "true";
--    attribute mark_debug of vid_v_fall_asst     : signal is "true";
--    attribute mark_debug of vid_active_start    : signal is "true";
--    attribute mark_debug of vid_active          : signal is "true";
    
--    attribute mark_debug of pkt_out_cnt         : signal is "true";
--    attribute mark_debug of sdr_offset          : signal is "true";
--    attribute mark_debug of sdr_row_num         : signal is "true";
--    attribute mark_debug of vid_f_bit_out       : signal is "true";

begin
    
    ------------------------------------------------------------
    -- System Reset
    ------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iSYS_RESET='1' or iVID_PRES='0') then
                sys_rst_cnt <= (others=>'1');
            elsif (sys_rst_cnt(sys_rst_cnt'high)='1') then
                sys_rst_cnt <= sys_rst_cnt - '1';
            end if;
        end if;
    end process;
    sys_rst_vclk    <= sys_rst_cnt(sys_rst_cnt'high);
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            sys_rst_aclk    <= sys_rst_vclk;
        end if;
    end process;
    
    ------------------------------------------------------------
    -- SD 10b to 20b Conversion
    ------------------------------------------------------------
    vid_std_sd  <= vidStd_is_rate_SD(iVID_STD);
    vid_std_720p<= iVID_STD(6);
    vid_std_525i<= vid_std_sd and (not iVID_STD(0));
    vid_std_i   <= get_vid_std_i(iVID_STD);
    
    sd_bus_conv: if (gSD_BUS_20b='0') generate
        sd_10to20_inst: entity work.SD10TO20BIT
        port map(
            iCLK_VID    => iVID_CLK,
            iDATA_EN    => iVID_CE,
            iVID_DATA   => iVID_DATA(9 downto 0),
            iVID_ALPHA  => (others=>'0'),
            oCLK_EN     => sd_20b_ce,
            oVID_DATA   => sd_20b_data,
            oVID_ALPHA  => open
        );
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_std_sd='1') then
                    vid_ce_20b  <= sd_20b_ce;
                    vid_data_20b<= sd_20b_data;
                else
                    vid_ce_20b  <= iVID_CE;
                    vid_data_20b<= iVID_DATA;
                end if;
            end if;
        end process;
    end generate sd_bus_conv;
    
    sd_bus_pass: if (gSD_BUS_20b='1') generate
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                vid_ce_20b  <= iVID_CE;
                vid_data_20b<= iVID_DATA;
            end if;
        end process;
    end generate sd_bus_pass;
    
    ------------------------------------------------------------
    -- Video Timing
    ------------------------------------------------------------    
    -- st2022-6, The start of the digital frame is the EAV sequence immediately preceding the 0H datum of 
    -- the first line of the digital frame, which is line 1 in the HD formats and in 625 systems, but line 4 in 525 systems.
    timing_slicer: entity work.timing_slicer_20b
    port map(
        iVid_Clk        => iVID_CLK,
        iVid_din_en     => vid_ce_20b,      -- 13.5MHz/74MHz/148MHz
        iVid_din        => vid_data_20b,    -- Y@19..10; C@9..0
        oCb0Cr1         => open,
        oTRS_F          => trs_f,
        oTRS_V          => trs_v,
        oTRS_H          => trs_h,
        oDL_Ch          => open   -- aligned with input, '0':Link_B; '1':Link_A
    );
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
    last_packet_data_num    <= get_last_packet_data_num(iVID_STD);
    last_packet_size_byte   <= get_last_packet_size_byte(iVID_STD);    -- counted in bytes, should be integer of 4 (32b measured)
    -- Note: not support SD format, because half line is 900 bytes, can't be divided integerly by 64b
    pkt_length_2110         <= conv_std_logic_vector(800,11) when vid_std_720p='1' else
                               conv_std_logic_vector(1200,11);
    packet_data_num_2110    <= pkt_length_2110(10 downto 3);        -- counted in 64b
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                if (vid_frame_good='0') then        -- stop here
                    shift_mod_cnt   <= "0000";
                    vid_buff_wen    <= '0';
                elsif (vid_frame_start_d1='1' and iPKT_ST2110='0') then     -- the first data of new frame
                    shift_mod_cnt   <= "0000";
                    shift_vid_data  <= conv_std_logic_vector(0,64-20) & vid_data_in_d1;
                    vid_buff_wen    <= '0';
                elsif (vid_frame_start='1' and iPKT_ST2110='0') then        -- the last data of old frame
                    vid_buff_wen    <= '1';
                    -- for each video standard, the shift_mod_cnt could only occur at the following listed points
                    case shift_mod_cnt is
                    when "0000" => -- 525i/59
                                    vid_buff_wdata  <= shift_vid_data(19 downto 0) & vid_data_in_d1 & conv_std_logic_vector(0,64-40);
                    when "0100" => -- 720p/23,720p/24,1080psf/23,1080psf/24,1080p/23,1080p/24
                                    vid_buff_wdata  <= shift_vid_data(35 downto 0) & vid_data_in_d1 & conv_std_logic_vector(0,64-56);
                    when "0110" => -- 720p/29,720p/30,720p/50,1080i/59,1080i/60,1080p/29,1080p/30,1080p/59,1080p/60
                                    vid_buff_wdata  <= shift_vid_data(11 downto 0) & vid_data_in_d1 & conv_std_logic_vector(0,64-32);
                    when "1010" => -- 720p/59,720p/60
                                    vid_buff_wdata  <= shift_vid_data(27 downto 0) & vid_data_in_d1 & conv_std_logic_vector(0,64-48);
                    when "1110" => -- 625i/50,720p/25,1080i/50,1080p/25,1080p/50
                                    vid_buff_wdata  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when others =>
                    end case;
                elsif (vid_active_start='1' and iPKT_ST2110='1') then
                    shift_mod_cnt   <= "0000";
                    shift_vid_data  <= conv_std_logic_vector(0,64-20) & vid_data_in_d1;
                    vid_buff_wen    <= '0';
                elsif (iPKT_ST2110='0' or (iPKT_ST2110='1' and vid_active='1')) then
                    shift_mod_cnt   <= shift_mod_cnt + '1';
                    case shift_mod_cnt is
                    when "0000" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
                    when "0001" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when "0010" => shift_vid_data  <= conv_std_logic_vector(0,64-16) & vid_data_in_d1(15 downto 0);
                                    vid_buff_wdata  <= shift_vid_data(59 downto 0) & vid_data_in_d1(19 downto 16);
                                    vid_buff_wen    <= '1';
                    when "0011" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
                    when "0100" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when "0101" => shift_vid_data  <= conv_std_logic_vector(0,64-12) & vid_data_in_d1(11 downto 0);
                                    vid_buff_wdata  <= shift_vid_data(55 downto 0) & vid_data_in_d1(19 downto 12);
                                    vid_buff_wen    <= '1';
                    when "0110" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
                    when "0111" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when "1000" => shift_vid_data  <= conv_std_logic_vector(0,64-8) & vid_data_in_d1(7 downto 0);
                                    vid_buff_wdata  <= shift_vid_data(51 downto 0) & vid_data_in_d1(19 downto 8);
                                    vid_buff_wen    <= '1';
                    when "1001" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
                    when "1010" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when "1011" => shift_vid_data  <= conv_std_logic_vector(0,64-4) & vid_data_in_d1(3 downto 0);
                                    vid_buff_wdata  <= shift_vid_data(47 downto 0) & vid_data_in_d1(19 downto 4);
                                    vid_buff_wen    <= '1';
                    when "1100" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
                    when "1101" => shift_vid_data  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                    when "1110" => shift_vid_data  <= conv_std_logic_vector(0,64);
                                    vid_buff_wdata  <= shift_vid_data(43 downto 0) & vid_data_in_d1;
                                    vid_buff_wen    <= '1';
                    when "1111" => shift_vid_data  <= conv_std_logic_vector(0,64-20) & vid_data_in_d1;
                                    vid_buff_wen    <= '0';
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
    
    buff_wdata_cnt_top  <= packet_data_num_2110 when iPKT_ST2110='1' else
                           norm_packet_data_num when last_packet='0' else last_packet_data_num;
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
            if (vid_buff_wen='1') then
                if (buff_wdata_cnt=buff_wdata_cnt_top) then
                    packet_cnt_inc  <= '1';
                else
                    packet_cnt_inc  <= '0';
                end if;
            else
                packet_cnt_inc  <= '0';
            end if;
                        
            if (packet_counter=packet_num_per_frame) then
                last_packet <= '1';
            else
                last_packet <= '0';
            end if;
            
        end if;
    end process;
    
    -- vid_frame_good flag generation
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_buff_rst_vclk   <= vid_buff_rst;
            if (sys_rst_vclk='1' or vid_buff_rst_vclk='1') then
                vid_frame_good  <= '0';
            elsif (vid_ce_20b='1') then
                if (iPKT_ST2110='0') then   -- ST2022-6, timing should be exactly aligned
                    if (vid_frame_start='1') then
                        if (vid_frame_good='0') then
                            vid_frame_good  <= '1';
                        elsif (last_packet='0') then
                            vid_frame_good  <= '0';
                        end if;
                    end if;
                else    -- ST2110, at the active start point, the data buffer should be empty
                    if (vid_frame_start='1') then
                        vid_frame_good  <= '1';
                    elsif (vid_active_start='1' and vid_buff_empty_vclk/='1') then
                        vid_frame_good  <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
    oSTATUS(0)  <= vid_frame_good;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_buff_empty_q    <= vid_buff_empty;
        end if;
    end process;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_buff_empty_vclk <= vid_buff_empty_q;
        end if;
    end process;
                                          
    ------------------------------------------------------------
    -- Video Data Buffer & Request Control
    ------------------------------------------------------------
    -- rd_en mask for the last packet
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iVID_BUFF_ACK='1') then
                vid_buff_ren_cnt    <= conv_std_logic_vector(1,8);
                vid_buff_ren_mask   <= '0';
            elsif (iVID_BUFF_REN='1') then
                vid_buff_ren_cnt    <= vid_buff_ren_cnt + '1';
                if (iPKT_ST2110='1') then
                    vid_buff_ren_mask   <= '0';
                elsif (vid_buff_ren_cnt=last_packet_data_num and last_packet_out='1') then
                    vid_buff_ren_mask   <= '1';
                end if;
            end if;
        end if;
    end process;
    vid_buff_ren    <= iVID_BUFF_REN and (not vid_buff_ren_mask);
    
    vid_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "block",
        FIFO_DEPTH_LOG2     => 9,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 64,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,                -- reset, active high
        
        iWR_CLK         => iVID_CLK,          
        iWR_EN          => vid_buff_wen,      
        iWR_DIN         => vid_buff_wdata,
    
        iRD_CLK         => iAXIS_CLK,   
        iRD_EN          => vid_buff_ren,   
        oRD_DOUT        => vid_buff_rdata,
        
        oFULL           => vid_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => vid_buff_alfull,
        oEMPTY          => vid_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => vid_buff_alempty,
        
        oOVERFLOW       => open
    );
    -- remap for network order
    oVID_BUFF_RDATA <= vid_buff_rdata(7 downto 0) & vid_buff_rdata(15 downto 8) & vid_buff_rdata(23 downto 16) & vid_buff_rdata(31 downto 24) &
                       vid_buff_rdata(39 downto 32) & vid_buff_rdata(47 downto 40) & vid_buff_rdata(55 downto 48) & vid_buff_rdata(63 downto 56);
    
    process(vid_buff_rst,iVID_CLK)
    begin
        if (vid_buff_rst='1') then
            vid_buff_over   <= '0';
        elsif (iVID_CLK'event and iVID_CLK='1') then
            if (vid_buff_wen='1' and vid_buff_full='1') then
                vid_buff_over   <= '1';
            end if;
        end if;
    end process;
    oSTATUS(1)  <= vid_buff_over;
    
    -- note: The flag vid_buff_under may be incorrectly asserted at the last packet in 625i standard.
    --       This is because at the last packet, there are only 18 data in the fifo, and it takes around
    --       27 iAXIS_CLK (156.25MHz) to complete reading the last packet. While at the data fifo write side, 
    --       it takes 32 iVID_CLK (148.5MHz) to write a data. Therefore, when reading the last data of the 
    --       last packet in the fifo, there is still no new data written in. The mechanism of empty flag is
    --       to assert in advance. Therefore even though there is still the last data which is not read out
    --       in the fifo, the empty flag may still asserted unexpectly.
    --       For the same reason as explained above, the format 720p/50 is very risky as well. 
    process(vid_buff_rst,iAXIS_CLK)
    begin
        if (vid_buff_rst='1') then
            vid_buff_under  <= '0';
        elsif (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iVID_BUFF_REN='1' and vid_buff_empty='1') then
                vid_buff_under  <= '1';
            end if;
        end if;
    end process;
    oSTATUS(2)  <= vid_buff_under;
    
    ------------------------------------------------------------
    -- Request Control
    ------------------------------------------------------------   
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (packet_cnt_inc='1') then
                pktinfo_buff_wdata(12)  <= vid_fvh_d1(2);   -- video f bit, used for ST2110
                pktinfo_buff_wdata(11)  <= last_packet;
                if (iPKT_ST2110='1') then
                    pktinfo_buff_wdata(10 downto 0) <= pkt_length_2110;
                else
                    pktinfo_buff_wdata(10 downto 0) <= conv_std_logic_vector(1376,11);
                end if;
            end if;
            pktinfo_buff_wen    <= packet_cnt_inc;
        end if;
    end process;
    
    payload_length_fifo: entity work.async_fifo_top
    generic map(
        USE_GB_TABLE        => FALSE,       -- use table for gray-bin conversion instead of formula, only support FIFO_DEPTH_LOG2 is 3
        RAM_TYPE            => "distributed",
        FIFO_DEPTH_LOG2     => 3,         -- fifo_depth = (2**FIFO_DEPTH_LOG2)
        FIFO_WIDTH          => 13,     
        ALMOST_FULL_OFFSET  => 4,         -- offset to full status
        ALMOST_EMPTY_OFFSET => 4           -- offset to empty status
    )
    port map(
        iRST            => vid_buff_rst,              -- reset, active high
        
        iWR_CLK         => iVID_CLK,          
        iWR_EN          => pktinfo_buff_wen,      
        iWR_DIN         => pktinfo_buff_wdata,
    
        iRD_CLK         => iAXIS_CLK,   
        iRD_EN          => pktinfo_buff_ren,   
        oRD_DOUT        => pktinfo_buff_rdata,
        
        oFULL           => pktinfo_buff_full,              -- when full flag is asserted, stop to write data into fifo
        oALMOST_FULL    => open,
        oEMPTY          => pktinfo_buff_empty,             -- when empty flag is asserted, stop to read data from fifo
        oALMOST_EMPTY   => open,
        
        oOVERFLOW       => open
    );
      
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vid_buff_rst='1') then
                oVID_BUFF_REQ   <= '0';
                req_state_cnt   <= "00";
                last_packet_out <= '0';
            else
                case req_state_cnt is
                when "00"   => if (pktinfo_buff_empty='0') then
                                    pktinfo_buff_ren<= '1';
                                    req_state_cnt   <= "01";
                                end if;
                when "01"   => pktinfo_buff_ren     <= '0';
                                req_state_cnt       <= "10";
                when "10"   => last_packet_out     <= pktinfo_buff_rdata(11);
                                oVID_PAYLOAD_LENGTH <= pktinfo_buff_rdata(10 downto 0);
                                oVID_BUFF_REQ       <= '1';
                                vid_f_bit_out       <= pktinfo_buff_rdata(12);
                                req_state_cnt       <= "11";
                when "11"   => if (iVID_BUFF_ACK='1') then
                                    oVID_BUFF_REQ   <= '0';
                                    req_state_cnt   <= "00";
                                end if;
                when others =>
                end case;
            end if;
        end if;
    end process;
                  
    ------------------------------------------------------------
    -- Reset Sequency
    ------------------------------------------------------------
    -- reset pulse should be longer than 256 clocks, to ensure eth_tx_arbiter finish for current client (max packet size is 1376/8=172 data)
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_frame_good_d1   <= vid_frame_good;
            vid_frame_good_d2   <= vid_frame_good_d1;
            vid_frame_good_dn   <= (not vid_frame_good_d1) and vid_frame_good_d2;
            vid_buff_error      <= vid_buff_over;   -- vid_buff_over or vid_buff_under
            if (sys_rst_aclk='1' or vid_frame_good_dn='1' or vid_buff_error='1') then
                vid_buff_rst_cnt    <= (others=>'1');
            elsif (vid_buff_rst_cnt(vid_buff_rst_cnt'high)='1') then
                vid_buff_rst_cnt    <= vid_buff_rst_cnt - '1';
            end if;
        end if;
    end process;
    vid_buff_rst    <= vid_buff_rst_cnt(vid_buff_rst_cnt'high);
    oENC_RESET      <= vid_buff_rst;
    oSTATUS(3)      <= vid_buff_rst;
    
    ------------------------------------------------------------
    -- Info
    ------------------------------------------------------------
    -- Sequency Number
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iVID_BUFF_ACK='1') then
                seq_number  <= seq_number + '1';
            end if;
        end if;
    end process;
    
    -- For ST2022-6
            -- frame counter is loaded when iVID_BUFF_ACK='1' in eth_hbrmp_encapsulate
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vid_buff_rst='1') then
                frame_count <= (others=>'0');
            elsif (last_packet_out='1' and req_state_cnt="11" and iVID_BUFF_ACK='1') then
                frame_count <= frame_count + '1';
            end if;
        end if;
    end process;
    
            -- video timestamp for ST2022-6
    process(vid_buff_rst,iVID_CLK)
    begin
        if (vid_buff_rst='1') then
            vid_ts_cnt  <= (others=>'0');
        elsif (iVID_CLK'event and iVID_CLK='1') then
            if (vid_ce_20b='1') then
                vid_ts_cnt  <= vid_ts_cnt + "10";   -- video timestamp is word clock frequency while vid_ce_20b is pixel clock frequency
            end if;
        end if;
    end process;
    oVID_TS_CLK     <= iVID_CLK;
    oVID_TIMESTAMP  <= vid_ts_cnt;
    
    -- For ST2110
    sdr_step    <= conv_std_logic_vector(320,9) when vid_std_720p='1' else
                   conv_std_logic_vector(480,9);        -- 1080i/p
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            -- for 720p/1080i/1080p, one video line is divided into 4 packets
            if (vid_buff_rst='1' or (last_packet_out='1' and req_state_cnt="11" and iVID_BUFF_ACK='1')) then  -- the info are already loaded, prepare for the next packet
                pkt_out_cnt <= "00";
                sdr_row_num <= (others=>'1');   -- will increase to 0 at pktinfo_buff_ren
            elsif (pktinfo_buff_ren='1') then
                pkt_out_cnt <= pkt_out_cnt + '1';
                if (pkt_out_cnt="00") then  -- the first for one video line
                    sdr_offset  <= conv_std_logic_vector(0,15);
                    sdr_row_num <= sdr_row_num + '1';
                else
                    sdr_offset  <= sdr_offset + sdr_step;
                end if;
            end if;
        end if;
    end process;
    oST2110_SEQ_NUM_EXT <= seq_number(31 downto 16);
    oST2110_SDR_LENGTH  <= "00000" & pkt_length_2110;
    oST2110_SDR_ROW_NUM <= sdr_row_num;
    oST2110_SDR_OFFSET  <= sdr_offset;
    oST2110_F_BIT       <= vid_f_bit_out;
    
    ------------------------------------------------------------
    -- ETH Packet Header
    ------------------------------------------------------------
    oETH_PACKET_ENC.eth_header.mac_dst      <= iETH_PACKET_CFG.eth_header.mac_dst; --x"01005E010101";    -- x"01005E010101"
    oETH_PACKET_ENC.eth_header.mac_src      <= iETH_PACKET_CFG.eth_header.mac_src; --x"0020FC32027F";    -- x"0020FC32027F"
    oETH_PACKET_ENC.eth_header.vlan_flag    <= iETH_PACKET_CFG.eth_header.vlan_flag;
    oETH_PACKET_ENC.eth_header.vlan_tag     <= iETH_PACKET_CFG.eth_header.vlan_tag; 
    
    oETH_PACKET_ENC.ip_header.dscp          <= iETH_PACKET_CFG.ip_header.dscp;      --"011001";    --(25d)
    oETH_PACKET_ENC.ip_header.ecn           <= "00";
    oETH_PACKET_ENC.ip_header.time_to_live  <= x"80";       --(128d)
    oETH_PACKET_ENC.ip_header.protocol      <= x"11";       --(17d)
    oETH_PACKET_ENC.ip_header.src_ip_addr   <= iETH_PACKET_CFG.ip_header.src_ip_addr; --x"C0A80064"; -- 192.168.0.100
    oETH_PACKET_ENC.ip_header.dst_ip_addr   <= iETH_PACKET_CFG.ip_header.dst_ip_addr; --x"EE010101"; -- 238.1.1.1
    
    oETH_PACKET_ENC.udp_header.src_port     <= iETH_PACKET_CFG.udp_header.src_port;    --x"0010";      --16d
    oETH_PACKET_ENC.udp_header.dst_port     <= iETH_PACKET_CFG.udp_header.dst_port;    --x"2710";     -- 10000d
    
    oETH_PACKET_ENC.rtp_header.marker       <= last_packet_out;
    oETH_PACKET_ENC.rtp_header.payload_type <= "1100010";   --(98d)
    oETH_PACKET_ENC.rtp_header.ssrc_id      <= x"00000000";
    oETH_PACKET_ENC.rtp_header.seq_number   <= seq_number(15 downto 0);
    
    oETH_PACKET_ENC.hbrmp_header.frame_count<= frame_count;
    oETH_PACKET_ENC.hbrmp_header.ref_for_ts <= "00";
    oETH_PACKET_ENC.hbrmp_header.clock_freq <= get_st2022_clock_freq(iVID_STD);
    oETH_PACKET_ENC.hbrmp_header.frmt_frame <= get_st2022_frame(iVID_STD);
    oETH_PACKET_ENC.hbrmp_header.frmt_frate <= get_st2022_frate(iVID_STD);
    
end RTL;





