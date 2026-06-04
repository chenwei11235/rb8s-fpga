
--*******************************************************************************************************************
--  Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/08/09  ZK          First draft
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity st2110_va_dist_msr is
port (
    iAXIS_CLK       : in    std_logic;
    iRTP_TIMESTAMP  : in    std_logic_vector(31 downto 0);
    iVID_F_END      : in    std_logic;
    iVID_F_BIT      : in    std_logic;
    iVID_STD        : in    std_logic_vector(8 downto 0);
    iAUD_PKT_VALID  : in    std_logic;
    -- out
    oA2V_MS_OUT     : out   std_logic_vector(7 downto 0);   -- measured in ms, max 200 ms
    oA2V_FRAME_OUT  : out   std_logic_vector(3 downto 0);   -- measured in video frame, max 15 frames
    oA2V_POLARITY   : out   std_logic;                      -- '0' video is in advance of audio; '1' audio is in advance of video
    oA2V_OUT_RANGE  : out   std_logic;                      -- indicate the distance is out of range (>200ms)
    oA2V_CAL_DONE   : out   std_logic                       -- one clock pulse high to indicate all the values are ready
);
end st2110_va_dist_msr;

architecture RTL of st2110_va_dist_msr is

    signal vid_f_end_d1     : std_logic;
    signal vid_f_end_d2     : std_logic;
    signal vid_f_end_up     : std_logic;
    signal vid_f_end_up_d1  : std_logic;
    signal vid_f_end_up_d2  : std_logic;
    signal vid_ts_t1        : std_logic_vector(31 downto 0);
    signal vid_ts_t2        : std_logic_vector(31 downto 0);
    signal tick_per_frame   : std_logic_vector(11 downto 0);
    signal vid_ts_offs      : std_logic_vector(11 downto 0);

    signal aud_pkt_valid_d1 : std_logic;
    signal aud_pkt_valid_d2 : std_logic;
    signal aud_pkt_valid_up : std_logic;
    signal aud_ts_t1        : std_logic_vector(31 downto 0);
    signal aud_ts_t2        : std_logic_vector(31 downto 0);
    
    type tCAL_STATE is (CAL_MULT,CAL_DIV,CAL_DIST,CAL_MIN,CAL_RANGE,CAL_TIME,CAL_FRAME,CAL_DONE);     
    signal cal_state        : tCAL_STATE;     
    signal cal_cycle        : std_logic_vector(2 downto 0);
    signal aud_ts_x15       : std_logic_vector(35 downto 0);
    signal vid_ts_a2v       : std_logic_vector(31 downto 0);
    signal a2v_dist         : std_logic_vector(31 downto 0);
    signal a2v_pol          : std_logic;
    signal a2v_min_dist     : std_logic_vector(31 downto 0);
    signal a2v_min_pol      : std_logic;
    signal dist_out_range   : std_logic;
    signal a2v_tick         : std_logic_vector(14 downto 0);
    signal a2v_dist_ms      : std_logic_vector(7 downto 0);
    signal a2v_dist_frm     : std_logic_vector(3 downto 0);
    signal a2v_ms_out       : std_logic_vector(7 downto 0);
    signal a2v_frm_out      : std_logic_vector(3 downto 0);
    signal a2v_pol_out      : std_logic;
    signal cal_done_f       : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iRTP_TIMESTAMP      : signal is "true";
--    attribute mark_debug of iVID_F_END          : signal is "true";
--    attribute mark_debug of iVID_F_BIT          : signal is "true";
--    attribute mark_debug of vid_f_end_up        : signal is "true";
--    attribute mark_debug of vid_f_end_up_d1     : signal is "true";
--    attribute mark_debug of vid_f_end_up_d2     : signal is "true";
--    attribute mark_debug of vid_ts_t1           : signal is "true";
--    attribute mark_debug of vid_ts_t2           : signal is "true";
--    attribute mark_debug of vid_ts_offs         : signal is "true";
--    attribute mark_debug of aud_pkt_valid_up    : signal is "true";
--    attribute mark_debug of aud_ts_t1           : signal is "true";
--    attribute mark_debug of aud_ts_t2           : signal is "true";
        
--    attribute mark_debug of cal_state           : signal is "true";    
--    attribute mark_debug of cal_cycle           : signal is "true";
--    attribute mark_debug of a2v_min_dist        : signal is "true";
--    attribute mark_debug of aud_ts_x15          : signal is "true";
--    attribute mark_debug of vid_ts_a2v          : signal is "true";
--    attribute mark_debug of a2v_dist            : signal is "true";
--    attribute mark_debug of a2v_pol             : signal is "true";
--    attribute mark_debug of a2v_min_pol         : signal is "true";
--    attribute mark_debug of dist_out_range      : signal is "true";
--    attribute mark_debug of a2v_tick            : signal is "true";
--    attribute mark_debug of a2v_dist_ms         : signal is "true";
--    attribute mark_debug of a2v_dist_frm        : signal is "true";
--    attribute mark_debug of a2v_ms_out          : signal is "true";
--    attribute mark_debug of a2v_frm_out         : signal is "true";
--    attribute mark_debug of a2v_pol_out         : signal is "true";
--    attribute mark_debug of cal_done_f          : signal is "true";
       
begin
    
    --------------------------------------------------------------------
    -- Timestamp Capture 
    --------------------------------------------------------------------
    -- video timestamp
    -- Video timestamp only updates at the start of frame/field. 
    -- Therefore when it is captured, the current value should be offset by 1 frame/field 
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_f_end_d1    <= iVID_F_END;
            vid_f_end_d2    <= vid_f_end_d1;
            -- capture video timestamp (every frame only)
            vid_f_end_up    <= (vid_f_end_d1 and (not vid_f_end_d2)) and (not iVID_F_BIT);
            if (vid_f_end_up='1') then
                vid_ts_t1   <= iRTP_TIMESTAMP;
            end if;
            -- add offset to current time point
            vid_f_end_up_d1 <= vid_f_end_up;
            if (vid_f_end_up_d1='1') then
                vid_ts_t2   <= vid_ts_t1 + vid_ts_offs;
            end if;
        end if;
    end process;
    
    -- b4: interlace format
    -- b[3:0]: frame rate -- 0x2 = 23fps
                          -- 0x3 = 24fps
                          -- 0x5 = 25fps
                          -- 0x6 = 29fps
                          -- 0x7 = 30fps
                          -- 0x9 = 50fps
                          -- 0xA = 59fps
                          -- 0xB = 60fps
    tick_per_frame  <= conv_std_logic_vector(1500,12) when (iVID_STD(3 downto 0)=x"B" or iVID_STD(3 downto 0)=x"A") else
                       conv_std_logic_vector(1800,12) when (iVID_STD(3 downto 0)=x"9") else
                       conv_std_logic_vector(3000,12) when (iVID_STD(3 downto 0)=x"7" or iVID_STD(3 downto 0)=x"6") else
                       conv_std_logic_vector(3600,12) when (iVID_STD(3 downto 0)=x"5") else
                       conv_std_logic_vector(3750,12);     
    vid_ts_offs     <= tick_per_frame when iVID_STD(4)='0' else ('0' & tick_per_frame(11 downto 1));

    -- audio timestamp
    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            aud_pkt_valid_d1<= iAUD_PKT_VALID;
            aud_pkt_valid_d2<= aud_pkt_valid_d1;
            -- capture audio timestamp
            aud_pkt_valid_up<= aud_pkt_valid_d1 and (not aud_pkt_valid_d2);
            if (aud_pkt_valid_up='1') then
                aud_ts_t1   <= iRTP_TIMESTAMP;
            end if;
            -- latch audio timestamp at video end
            if (vid_f_end_up_d1='1') then
                aud_ts_t2   <= aud_ts_t1;
            end if;
        end if;
    end process;
    
    --------------------------------------------------------------------
    -- Convert video timestamp to audio domain 
    --------------------------------------------------------------------
    -- video timestamp is calculated based on 90KHz clock, and audio timestamp is 48KHz
    -- thefore the equivalent video timestamp from audio side should be (aud_ts * 90 / 48) = (vid_ts * 15 / 8)
    -- 8 cycyles of aud_ts is exactly 15 cycles of vid_ts
    -- it is necessary to calculte 8 time point of aud_ts to decide the proper distance to vid_ts.
    -- 
    -- Cycle        Audio Timestamp         Video Timestamp
    -- 0            0x00000000              0x0,00000000 
    -- 1            0xFFFFFFFF              0x1,E0000000
    -- 2            0xFFFFFFFF              0x3,C0000000
    -- 3            0xFFFFFFFF              0x5,A0000000          
    -- 4            0xFFFFFFFF              0x7,80000000
    -- 5            0xFFFFFFFF              0x9,60000000
    -- 6            0xFFFFFFFF              0xB,40000000
    -- 7            0xFFFFFFFF              0xD,20000000
    -- 8            0xFFFFFFFF              0x0,00000000     

    process(iAXIS_CLK)
    begin
        if (iAXIS_CLK'event and iAXIS_CLK='1') then
            vid_f_end_up_d2 <= vid_f_end_up_d1;
            if (vid_f_end_up_d2='1') then
                cal_cycle   <= "000";
                a2v_min_dist<= (others=>'1');
                cal_state   <= CAL_MULT;
            else
                case cal_state is
                when CAL_MULT   =>  aud_ts_x15  <= aud_ts_t2 * "1111";
                                    cal_state   <= CAL_DIV;
                when CAL_DIV    =>  vid_ts_a2v  <= aud_ts_x15(34 downto 3);
                                    cal_state   <= CAL_DIST;
                when CAL_DIST   =>  if (vid_ts_t2>vid_ts_a2v) then
                                        a2v_dist<= vid_ts_t2 - vid_ts_a2v;
                                        a2v_pol <= '0';     -- video is in advance of audio, should delay video for align V/A
                                    else
                                        a2v_dist<= vid_ts_a2v - vid_ts_t2;
                                        a2v_pol <= '1';     -- audio is in advance of video, should delay audio for align V/A
                                    end if;
                                    cal_state   <= CAL_MIN;
                when CAL_MIN    =>  if (a2v_min_dist>a2v_dist) then
                                        a2v_min_dist<= a2v_dist;
                                        a2v_min_pol <= a2v_pol;
                                    end if;
                                    cal_cycle   <= cal_cycle + '1';
                                    vid_ts_a2v  <= vid_ts_a2v + x"20000000";
                                    if (cal_cycle="111") then
                                        cal_state   <= CAL_RANGE;
                                    else
                                        cal_state   <= CAL_DIST;
                                    end if;
                when CAL_RANGE  =>  -- 1ms = 90 ticks, assuming the max supported range is 200ms, the max tick is 18000
                                    if (a2v_min_dist>conv_std_logic_vector(18000,32)) then
                                        dist_out_range  <= '1';
                                    else
                                        dist_out_range  <= '0';
                                    end if;
                                    a2v_tick    <= a2v_min_dist(14 downto 0);
                                    a2v_dist_ms <= (others=>'0');
                                    cal_state   <= CAL_TIME;
                when CAL_TIME   =>  -- divide by 90 to convert to ms
                                    if (dist_out_range='1') then    -- illegal data, ignore
                                        cal_state   <= CAL_DONE;
                                    elsif (a2v_tick>=conv_std_logic_vector(90,15)) then
                                        a2v_tick    <= a2v_tick - conv_std_logic_vector(90,15);
                                        a2v_dist_ms <= a2v_dist_ms + '1';
                                    else
                                        cal_state   <= CAL_FRAME;
                                        a2v_tick    <= a2v_min_dist(14 downto 0);
                                        a2v_dist_frm<= (others=>'0');
                                    end if;
                when CAL_FRAME  =>  -- divide different value by video frame rate
                                    if (a2v_tick>=("000" & tick_per_frame)) then
                                        a2v_tick    <= a2v_tick - tick_per_frame;
                                        a2v_dist_frm<= a2v_dist_frm + '1';
                                    else
                                        cal_state   <= CAL_DONE;
                                        a2v_frm_out <= a2v_dist_frm;                                        
                                        a2v_ms_out  <= a2v_dist_ms;
                                        a2v_pol_out <= a2v_min_pol;
                                        cal_done_f  <= '1';
                                    end if;
                when CAL_DONE   =>  -- idle
                                    cal_done_f  <= '0';
                when others     =>
                end case;
            end if;
        end if;
    end process;
                   
    oA2V_MS_OUT     <= a2v_ms_out;
    oA2V_FRAME_OUT  <= a2v_frm_out;
    oA2V_POLARITY   <= a2v_pol_out;
    oA2V_OUT_RANGE  <= dist_out_range;
    oA2V_CAL_DONE   <= cal_done_f;
    
end RTL;





