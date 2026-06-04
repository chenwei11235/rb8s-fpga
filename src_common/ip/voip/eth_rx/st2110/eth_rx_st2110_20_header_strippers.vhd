
--*******************************************************************************************************************
--  Description:
--      Remove the ST2110-20 header, only video media payload data will be push out.
--
--      oMD_PL_VALID    __________|--------------|__________________|--------------|__________________|--------------|__________________
--      oVID_F_BIT      __________________________________________|---------------------------------------------------------------------
--      oVID_F_END      ________|---------------------------------|_____________________________________________________________________
--      oVID_F_START    __________________________________________|---------------------------------|___________________________________
--      oVID_H_END      _______________________|-|______________________________________________________________________________________
--      oVID_H_START    ____________________________________________|-|_________________________________________________________________
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/06/24  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity eth_rx_st2110_20_header_strippers is
port (
    iAXIS_CLK       : in    std_logic;
    iTIMER_1MS      : in    std_logic;
    -- Input
    iHBRMP_PKT_VALID: in    std_logic;
    iHBRMP_PKT_DATA : in    std_logic_vector(63 downto 0);
    iHBRMP_PKT_FLAG : in    std_logic_vector(1 downto 0);   -- b0: start (aligned to the first VALID); b1: end (aligned to the last VALID)
    iHBRMP_PKT_TKEEP: in    std_logic_vector(7 downto 0);
    iRTP_MARKER     : in    std_logic;                      -- marker flag of RTP, meaning the last packet of one video frame/field
    -- ST2110-20 Header Info
    oVID_F_BIT      : out   std_logic;                       -- f bit for interlaced format
    oSDR_LEGNTH     : out   std_logic_vector(15 downto 0);  -- the length of current media payload (in byte)
    oSDR_ROW_NUM    : out   std_logic_vector(14 downto 0);  -- the acitive line number for current media payload
    oSDR_OFFSET     : out   std_logic_vector(14 downto 0);  -- the active pixel index for the first data in current media payload 
    -- ST2110-20 Media Payload Out
    oMD_PL_VALID    : out   std_logic;
    oMD_PL_DATA     : out   std_logic_vector(63 downto 0);  -- the data are reverted back to normal order (b[63:56] is the first byte)
    -- Status
    oVID_F_END      : out   std_logic;                      -- flag for field/frame end, should be captured under oMD_PL_VALID
    oVID_F_START    : out   std_logic;                      -- flag for field/frame start, should be captured under oMD_PL_VALID
    oVID_H_END      : out   std_logic;                      -- flag for line end, should be captured under oMD_PL_VALID
    oVID_H_START    : out   std_logic;                      -- flag for line start, should be captured under oMD_PL_VALID
    oVID_STD        : out   std_logic_vector(8 downto 0)
);
end eth_rx_st2110_20_header_strippers;

architecture RTL of eth_rx_st2110_20_header_strippers is

    signal pkt_data_cnt     : std_logic_vector(4 downto 0);
    signal pkt_data_0       : std_logic_vector(31 downto 0);
    signal pkt_data_1       : std_logic_vector(31 downto 0);
    
    signal ext_seq_num      : std_logic_vector(15 downto 0);
    signal sdr_length       : std_logic_vector(15 downto 0);
    signal vid_f_bit        : std_logic;
    signal sdr_row_num      : std_logic_vector(14 downto 0);
    signal header_contin    : std_logic;
    signal sdr_offset       : std_logic_vector(14 downto 0);
                        
    signal md_pl_data       : std_logic_vector(63 downto 0);
    signal md_pl_valid      : std_logic;
    signal pkt_valid_d1     : std_logic;
    signal pkt_valid_up     : std_logic;
    
    signal vid_f_start      : std_logic;
    signal vid_f_end        : std_logic;
    signal vid_h_start      : std_logic;
    signal vid_h_end        : std_logic;
    signal vid_64b_cnt      : std_logic_vector(10 downto 0);
    signal vid_end_minus_2  : std_logic_vector(10 downto 0);

    signal std_uhd          : std_logic;
    signal std_1080         : std_logic;
    signal std_720p         : std_logic;
    signal std_sd           : std_logic;
    signal vid_f_bit_d1     : std_logic;
    signal vid_std_i        : std_logic;
    
    signal frame_rate_cnt   : std_logic_vector(5 downto 0);
    signal frame_period     : std_logic_vector(5 downto 0);
    signal vid_frame_rate   : std_logic_vector(3 downto 0);
    signal vid_line_cnt     : std_logic_vector(10 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iHBRMP_PKT_VALID    : signal is "true";
--    attribute mark_debug of iHBRMP_PKT_DATA     : signal is "true";
--    attribute mark_debug of iRTP_MARKER         : signal is "true";
--    attribute mark_debug of oMD_PL_VALID        : signal is "true";
--    attribute mark_debug of oMD_PL_DATA         : signal is "true";
--    attribute mark_debug of oVID_F_BIT          : signal is "true";
--    attribute mark_debug of oSDR_LEGNTH         : signal is "true";
--    attribute mark_debug of oSDR_ROW_NUM        : signal is "true";
--    attribute mark_debug of oSDR_OFFSET         : signal is "true";
--    attribute mark_debug of oVID_F_END          : signal is "true";
--    attribute mark_debug of oVID_F_START        : signal is "true";
--    attribute mark_debug of oVID_H_END          : signal is "true";
--    attribute mark_debug of oVID_H_START        : signal is "true";
--    attribute mark_debug of oVID_STD            : signal is "true";
    
--    attribute mark_debug of pkt_valid_up        : signal is "true";
--    attribute mark_debug of pkt_data_cnt        : signal is "true";
--    attribute mark_debug of vid_64b_cnt         : signal is "true";
--    attribute mark_debug of vid_f_bit_d1        : signal is "true";
--    attribute mark_debug of frame_rate_cnt      : signal is "true";
--    attribute mark_debug of frame_period        : signal is "true";
--    attribute mark_debug of vid_line_cnt        : signal is "true";
    
begin
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='0') then
                pkt_data_cnt    <= (others=>'0');
            elsif (pkt_data_cnt/="11111") then
                pkt_data_cnt    <= pkt_data_cnt + '1';
            end if;
        end if;
    end process;
    
    pkt_data_0  <= iHBRMP_PKT_DATA(7 downto 0) & iHBRMP_PKT_DATA(15 downto 8) & iHBRMP_PKT_DATA(23 downto 16) & iHBRMP_PKT_DATA(31 downto 24);
    pkt_data_1  <= iHBRMP_PKT_DATA(39 downto 32) & iHBRMP_PKT_DATA(47 downto 40) & iHBRMP_PKT_DATA(55 downto 48) & iHBRMP_PKT_DATA(63 downto 56);
   
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='1') then
                if (pkt_data_cnt=conv_std_logic_vector(0,5)) then
                    ext_seq_num     <= pkt_data_0(31 downto 16);
                    sdr_length      <= pkt_data_0(15 downto 0);
                    vid_f_bit       <= pkt_data_1(31);
                    sdr_row_num     <= pkt_data_1(30 downto 16);
                    header_contin   <= pkt_data_1(15);
                    sdr_offset      <= pkt_data_1(14 downto 0);
                end if;
            end if;
        end if;
    end process;
    oVID_F_BIT      <= vid_f_bit;
    oSDR_LEGNTH     <= sdr_length;
    oSDR_ROW_NUM    <= sdr_row_num;
    oSDR_OFFSET     <= sdr_offset;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='1') then
                if (pkt_data_cnt/=conv_std_logic_vector(0,5)) then
                    md_pl_valid <= '1';
                    md_pl_data  <= pkt_data_0 & pkt_data_1;
                end if;
            else
                md_pl_valid <= '0';
            end if;
        end if;
    end process;
    oMD_PL_VALID    <= md_pl_valid;
    oMD_PL_DATA     <= md_pl_data;
    
    ----------------------------------------------------
    -- Video Timing
    ----------------------------------------------------
    -- frame start based on marker flags
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            pkt_valid_d1  <= iHBRMP_PKT_VALID;
        end if;
    end process;
    pkt_valid_up  <= iHBRMP_PKT_VALID and (not pkt_valid_d1);
    
    -- vid_f_end is asserted at the beginning of the last packet of current frame/field, and de-asserted at the beginning of the first packet of next frame/field
    -- vid_f_start is asserted at the beginning of the first packet of current frame/field and de-asserted at the second packet
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (pkt_valid_up='1') then
                if (iRTP_MARKER='1') then
                    vid_f_end   <= '1';
                else
                    vid_f_end   <= '0';
                end if;
                
                if (vid_f_end='1') then
                    vid_f_start <= '1';
                else
                    vid_f_start <= '0';
                end if;
            end if;
        end if;
    end process;
    oVID_F_END      <= vid_f_end;
    oVID_F_START    <= vid_f_start; 
    
    -- vid_h_start is active high at the first packet data of video line
    -- vid_h_end is active high at the last packet data of video line
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (iHBRMP_PKT_VALID='1' and pkt_data_cnt=conv_std_logic_vector(1,5) and sdr_offset=conv_std_logic_vector(0,15)) then
                vid_h_start <= '1';
            else
                vid_h_start <= '0';
            end if;
        end if;
    end process;
    
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (md_pl_valid='1') then
                if (vid_h_start='1') then
                    vid_64b_cnt <= (others=>'0');
                else
                    vid_64b_cnt <= vid_64b_cnt + '1';
                end if;
                
                if (vid_64b_cnt=vid_end_minus_2) then
                    vid_h_end   <= '1';
                else
                    vid_h_end   <= '0';
                end if;
            end if;
        end if;
    end process;
    vid_end_minus_2 <= conv_std_logic_vector(3840*20/64-3,11) when std_uhd='1' else     -- 1200-3
                       conv_std_logic_vector(1920*20/64-3,11) when std_1080='1' else    -- 600-3
                       conv_std_logic_vector(1280*20/64-3,11) when std_720p='1' else    -- 400-3
                       conv_std_logic_vector(720*20/64-3,11)  when std_sd='1' else      -- 225-3
                       conv_std_logic_vector(1920*20/64-3,11);

    oVID_H_END      <= vid_h_end;
    oVID_H_START    <= vid_h_start;
                     
    ----------------------------------------------------
    -- Video Standard Detection
    ----------------------------------------------------
    -- resolution detection
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (md_pl_valid='1' and vid_h_start='1') then
                if (vid_64b_cnt=conv_std_logic_vector(3840*20/64-1,11)) then
                    std_uhd     <= '1';
                    std_1080    <= '0';
                    std_720p    <= '0';
                    std_sd      <= '0';
                elsif (vid_64b_cnt=conv_std_logic_vector(1920*20/64-1,11)) then
                    std_uhd     <= '0';
                    std_1080    <= '1';
                    std_720p    <= '0';
                    std_sd      <= '0';
                elsif (vid_64b_cnt=conv_std_logic_vector(1280*20/64-1,11)) then
                    std_uhd     <= '0';
                    std_1080    <= '0';
                    std_720p    <= '1';
                    std_sd      <= '0';
                elsif (vid_64b_cnt=conv_std_logic_vector(720*20/64-1,11)) then
                    std_uhd     <= '0';
                    std_1080    <= '0';
                    std_720p    <= '0';
                    std_sd      <= '1';
                end if;
            end if;
        end if;
    end process;
    
    -- interlace detection
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vid_h_start='1' and vid_f_start='1') then
                vid_f_bit_d1<= vid_f_bit;
                vid_std_i   <= vid_f_bit xor vid_f_bit_d1;
            end if;
        end if;
    end process;
    
    -- frame rate detection: only support distiguish 25/30/50/60 frame rate
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vid_h_start='1' and vid_f_start='1' and vid_f_bit='0') then
                frame_rate_cnt  <= (others=>'0');
                frame_period    <= frame_rate_cnt;
            elsif (iTIMER_1MS='1') then
                frame_rate_cnt  <= frame_rate_cnt + '1';
            end if;
        end if;
    end process;
    
    -- b[3:0]: frame rate 
    -- 0x5 = 25fps
    -- 0x7 = 30fps
    -- 0x9 = 50fps
    -- 0xB = 60fps  
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            -- frame_period is counted in milli-second
            case conv_integer(frame_period) is
            when 15 =>  vid_frame_rate  <= x"B";
            when 16 =>  vid_frame_rate  <= x"B";
            when 17 =>  vid_frame_rate  <= x"B";

            when 19 =>  vid_frame_rate  <= x"9";
            when 20 =>  vid_frame_rate  <= x"9";
            when 21 =>  vid_frame_rate  <= x"9";
            
            when 31 =>  vid_frame_rate  <= x"7";
            when 32 =>  vid_frame_rate  <= x"7";
            when 33 =>  vid_frame_rate  <= x"7";
            when 34 =>  vid_frame_rate  <= x"7";
            when 35 =>  vid_frame_rate  <= x"7";
            
            when 38 =>  vid_frame_rate  <= x"5";
            when 39 =>  vid_frame_rate  <= x"5";
            when 40 =>  vid_frame_rate  <= x"5";
            when 41 =>  vid_frame_rate  <= x"5";
            when 42 =>  vid_frame_rate  <= x"5";
            
            when others => vid_frame_rate   <= vid_frame_rate;
            end case;
        end if;
    end process;
    
    oVID_STD    <= std_uhd & '0' & std_720p & std_sd & vid_std_i & vid_frame_rate;
    
    ----------------------------------------------------
    -- Debug
    ----------------------------------------------------
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            if (vid_h_start='1') then
                if (vid_f_start='1') then
                    vid_line_cnt    <= conv_std_logic_vector(1,11);
                else
                    vid_line_cnt    <= vid_line_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
end RTL;





