--*******************************************************************************************************************
-- Description:
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2017/11/02  ZK          Initial version
--  1.2     2018/01/03  ZK          Add iBUFF_HOLD_LAST
--  1.3     2018/01/10  ZK          Add buffer page hold function
--                                  Use reset_d1 instead of reset_up
--  1.4     2018/03/02  ZK          Optimize the buffer hold function
--  1.5     2018/03/18  ZK          Fix the host_page_num calculation of output buffer
--  1.6     2018/03/27  ZK          Update the buffer hold mechanism to benifit reading out each frozen page
--  1.7     2018/06/06  ZK          Fix buffer overlapped when capturing or playing in field mode
--  1.8     2018/06/20  ZK          Correct the judgment for vid_f_curr
--  1.9     2018/07/28  ZK          Optimize the hold procedures for seek function
--  1.10    2019/03/01  ZK          Freeze page number when iVID_PRES='0' for FS processing
--  1.11    2019/04/15  ZK          Add oBUFF_HOLD_FLAG      
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_interrupt is
generic(
    gPROC_IN0_OUT1  : std_logic:='0'                        -- '0' for proc input; '1' for proc output
    );
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Video Clock and Timing
    iVID_PRES       : in    std_logic;
    iVID_CLK        : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD_I      : in    std_logic;                      -- '1' video is interlace standard
    -- Control
    iBUFF_MAX_PAGE  : in    std_logic_vector(3 downto 0);   -- max page number (frame or field)
    iBUFF_RD_DELAY  : in    std_logic_vector(3 downto 0);   -- delay number for read side (host side), used as video delay and sequency length
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);   -- 00:Interleave, 01:Block, 10:Field
    iBUFF_HOLD_EN   : in    std_logic;                       -- buffer freeze enable
    iBUFF_HOLD_PAGE : in    std_logic_vector(7 downto 0);   -- buffer freeze page
    oBUFF_HOLD_FLAG : out   std_logic;                       -- indicate buffer is hold, to mute output audio
    -- Outputs (to video storage machine)
    oVID_END        : out   std_logic;                      -- one clock active high
    oVID_PAGE_NUM   : out   std_logic_vector(3 downto 0);   -- the page number that the video storage machine should write into DDR    
    -- Outputs (to host)
    oHOST_INTERRUPT : out   std_logic;                      -- active high (hold as long as HANC area)
    oHOST_PAGE_NUM  : out   std_logic_vector(3 downto 0);   -- the page number that the host should read out from DDR
    -- Debugs
    oDEBUG          : out   std_logic_vector(31 downto 0)
);
end proc_interrupt;

architecture rtl of proc_interrupt is

    signal reset_d1         : std_logic;
    
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_f_d2         : std_logic;
    signal vid_f_d3         : std_logic;
    signal vid_f_d4         : std_logic;
    signal vid_h_up         : std_logic;
    signal vid_h_dn         : std_logic;
    signal vid_v_up         : std_logic;
    signal vid_v_dn         : std_logic;
    signal vid_f_curr       : std_logic;
    
    signal vid_start        : std_logic;
    signal vid_end_i        : std_logic;
    signal vid_end_dly_cnt  : std_logic_vector(1 downto 0);
    signal vid_end          : std_logic;
    signal vid_end_d1       : std_logic;
    signal vid_end_d2       : std_logic;

    signal reset_assert     : std_logic;
    signal vid_page_num     : std_logic_vector(3 downto 0);
    signal vid_page_num_lst : std_logic_vector(3 downto 0);
    signal buff_hold_en     : std_logic;
    signal buff_hold_page_w : std_logic_vector(3 downto 0);
    signal buff_hold_page_r : std_logic_vector(3 downto 0);
    signal buff_hold_wait   : std_logic;
    signal host_cntns_cnt   : std_logic_vector(3 downto 0);
        
    signal reset_assert_d1  : std_logic;
    signal buff_dly_cnt     : std_logic_vector(3 downto 0);
    signal vid_start_mask   : std_logic;
    signal vid_start_d1     : std_logic;
    signal vid_start_dly    : std_logic;
    signal host_interrupt   : std_logic;
    signal host_page_num    : std_logic_vector(3 downto 0);
    signal host_page_num_ext: std_logic_vector(4 downto 0);
    signal host_page_num_out: std_logic_vector(4 downto 0);
    
    signal vid_page_num_t1  : std_logic_vector(3 downto 0);
    signal vid_page_num_ok  : std_logic;
    signal host_page_num_t1: std_logic_vector(3 downto 0);
    signal host_page_num_ok : std_logic;
    
--    attribute mark_debug    : string;
--    attribute mark_debug of iVID_FVH            : signal is "true";
--    attribute mark_debug of vid_fvh_d1          : signal is "true";
--    attribute mark_debug of vid_f_d4            : signal is "true";
--    attribute mark_debug of vid_h_up            : signal is "true";
--    attribute mark_debug of vid_h_dn            : signal is "true";
--    attribute mark_debug of vid_v_up            : signal is "true";
--    attribute mark_debug of vid_v_dn            : signal is "true";
    
--    attribute mark_debug of vid_start           : signal is "true";
--    attribute mark_debug of vid_end_i           : signal is "true";
--    attribute mark_debug of vid_end_dly_cnt     : signal is "true";
--    attribute mark_debug of vid_end             : signal is "true";
    
--    attribute mark_debug of reset_assert        : signal is "true";
--    attribute mark_debug of vid_page_num        : signal is "true";
--    attribute mark_debug of vid_start           : signal is "true";
--    attribute mark_debug of vid_start_d1        : signal is "true"; 
--    attribute mark_debug of vid_start_mask      : signal is "true";
--    attribute mark_debug of buff_dly_cnt        : signal is "true";
--    attribute mark_debug of vid_start_dly       : signal is "true";
--    attribute mark_debug of host_interrupt      : signal is "true";
--    attribute mark_debug of host_page_num       : signal is "true";
--    attribute mark_debug of host_page_num_ext   : signal is "true";
--    attribute mark_debug of buff_hold_en        : signal is "true";
--    attribute mark_debug of buff_hold_page_w    : signal is "true";
--    attribute mark_debug of buff_hold_page_r    : signal is "true";
--    attribute mark_debug of buff_hold_wait      : signal is "true";
--    attribute mark_debug of host_cntns_cnt      : signal is "true";
--    attribute mark_debug of vid_page_num_ok     : signal is "true";
--    attribute mark_debug of host_page_num_ok    : signal is "true";
    
begin
    
    buff_hold_page_r    <= iBUFF_HOLD_PAGE(3 downto 0);
    buff_hold_page_w    <= iBUFF_HOLD_PAGE(7 downto 4);
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            reset_d1    <= iRESET;
        end if;
    end process;
    
    -- video start and end generation
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_fvh_d1  <= iVID_FVH;
            vid_f_d2    <= vid_fvh_d1(2);
            vid_f_d3    <= vid_f_d2;
            vid_f_d4    <= vid_f_d3;
            vid_h_up    <= iVID_FVH(0) and (not vid_fvh_d1(0));     -- line start flag (end of active video)
            vid_h_dn    <= (not iVID_FVH(0)) and vid_fvh_d1(0);
            vid_v_up    <= iVID_FVH(1) and (not vid_fvh_d1(1));
            vid_v_dn    <= (not iVID_FVH(1)) and vid_fvh_d1(1);
            
            -- vid_start: the start of active video area, used for host interrupt to read the previous page 
            if (iVID_STD_I='1' and iBUFF_I_MODE="10") then
                vid_start   <= vid_v_dn;                    -- assert every field
            else
                vid_start   <= vid_v_dn and (not vid_f_d2); -- assert every frame
            end if;
            
            -- vid_end: the start of vanc area (delay 2 lines then), used for calculating the page number where video storage machine to write in
            if ((iVID_STD_I='1' and iBUFF_I_MODE="10") or iVID_STD_I='0')  then -- assert every frame or every field
                vid_end_i   <= vid_v_up;
            else    -- only assert at the start of vanc area in field 2
                vid_end_i   <= vid_v_up and vid_f_d2;
            end if;
            if (vid_end_i='1') then
                vid_end_dly_cnt <= "00";
            elsif (vid_h_up='1' and vid_end_dly_cnt/="11") then
                vid_end_dly_cnt <= vid_end_dly_cnt + '1';
            end if;
            if (vid_h_up='1' and vid_end_dly_cnt="01") then -- vid_h_up is one clock delayed to vid_end_i, therefore the delay is 2 lines when vid_end_dly_cnt="01"
                vid_end <= '1';     -- one clock high
            else
                vid_end <= '0';
            end if;
            
            -- delay two clocks for outputs, therefore vid_page_num is ready when oVID_END is asserted
            vid_end_d1  <= vid_end;
            vid_end_d2  <= vid_end_d1;
        end if;
    end process;
    oVID_END    <= vid_end_d2;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_v_up='1') then
                vid_f_curr  <= vid_f_d2;
            end if;
        end if;
    end process;
    
    -- vid_page_num is used for the next video frame/field                           
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (reset_d1='1') then
                reset_assert    <= '1';
            elsif (vid_end='1') then
                reset_assert    <= '0';
            end if;
            if (reset_assert='1') then
                vid_page_num    <= (others=>'0');
                vid_page_num_lst<= (others=>'0');
            elsif (vid_end='1') then
                vid_page_num_lst    <= vid_page_num;
                if (gPROC_IN0_OUT1='0' and iVID_PRES='0') then -- video lost
                    if (iVID_STD_I='1' and iBUFF_I_MODE="10") then  -- field mode
                        vid_page_num(3 downto 1)<= vid_page_num(3 downto 1);
                        vid_page_num(0)         <= not vid_f_curr;
                    else
                        vid_page_num    <= vid_page_num;
                    end if;
                elsif (gPROC_IN0_OUT1='0' and buff_hold_en='1') then
                    vid_page_num    <= vid_page_num;
                elsif (gPROC_IN0_OUT1='1' and buff_hold_en='1') then
                    vid_page_num    <= buff_hold_page_r;
                elsif (gPROC_IN0_OUT1='1' and buff_hold_wait='1') then
                    vid_page_num    <= vid_page_num;    
                elsif (vid_page_num=iBUFF_MAX_PAGE) then
                    vid_page_num    <= (others=>'0');
                else
                    if (iVID_STD_I='1' and iBUFF_I_MODE="10") then  -- field mode
                        if (vid_f_curr='1') then    -- current is field 2, next should be field 1
                            vid_page_num(3 downto 1)<= vid_page_num(3 downto 1) + '1';
                            vid_page_num(0)         <= '0';
                        else
                            vid_page_num(3 downto 1)<= vid_page_num(3 downto 1);
                            vid_page_num(0)         <= '1';
                        end if;
                    else
                        vid_page_num    <= vid_page_num + '1';
                    end if;
                end if;
            end if;
        end if;
    end process;
    oVID_PAGE_NUM   <= vid_page_num;
    
    ---------------------------------------------------
    -- Interface to Host
    --------------------------------------------------
    oHOST_INTERRUPT <= host_interrupt;
    oHOST_PAGE_NUM  <= host_page_num;
         
    proc_input_side: if gPROC_IN0_OUT1='0' generate
           
        -- buffer hold
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                -- start to hold until current vid_page_num is the expected page, therefore the other pages are continuous
                if (iBUFF_HOLD_EN='0') then
                    buff_hold_en    <= '0';
                elsif (vid_page_num=buff_hold_page_w) then
                    buff_hold_en    <= '1';
                end if;
            end if;
        end process;
        
        -- host page number
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (reset_assert='1') then
                    reset_assert_d1 <= '1';
                elsif (vid_end='1') then -- hold reset until the first page is written done
                    reset_assert_d1 <= '0';
                end if;
                if (reset_assert_d1='1') then 
                    buff_dly_cnt    <= (others=>'0');
                    vid_start_mask  <= '1';
                elsif (vid_start='1') then
                    buff_dly_cnt    <= buff_dly_cnt + '1';
                    if (buff_dly_cnt=iBUFF_RD_DELAY) then
                        vid_start_mask  <= '0';
                    end if;
                end if;
                
                vid_start_d1    <= vid_start;
                vid_start_dly   <= vid_start_d1 and (not vid_start_mask);
                if (vid_start_dly='1') then
                    host_interrupt  <= '1';
                    if (buff_hold_en='1') then
                        host_page_num   <= buff_hold_page_r;
                    elsif (vid_page_num_lst<iBUFF_RD_DELAY) then
                        host_page_num   <= iBUFF_MAX_PAGE - iBUFF_RD_DELAY + vid_page_num_lst + '1';
                    else
                        host_page_num   <= vid_page_num_lst - iBUFF_RD_DELAY;
                    end if;
                elsif (vid_h_dn='1') then
                    host_interrupt  <= '0';
                end if;
            end if;
        end process;
        
        buff_hold_wait  <= '0';
        
    end generate proc_input_side;

    proc_output_side: if gPROC_IN0_OUT1='1' generate
        
        -- for seek function
        -- When hold_en is asserted, vid_page_num should be contiously running and stop at the hold page. Meanwhile host_page_num should stay at the same position.
        -- After hold_en is released, host_page_num (for CPU write page) should increase contiously from the hold page (not calculated
        --      based on vid_page_num in this duration). And vid_page_num (for FPGFA read page) should still stay at the hold page. 
        -- When the distance between host_page_num and vid_page_num is equal to iBUFF_RD_DELAY, and vid_page_num starts to increase contiously. 
        --      Meanwhile, host_page_num is calculated based on vid_page_num again.
        --
        -- Timing illustration (buff_hold_page_r=0, iBUFF_RD_DELAY=1 meaning seq_length is 2)
        --
        -- vid_end          __________|--|__________|--|__________|--|__________|--|__________|--|__________|--|__________|--|__________
        -- buff_hold_en     -------------------|________________________________________________________________________________________
        -- buff_hold_wait   ------------------------------------------|_________________________________________________________________
        -- host_cntns_cnt                 0            |      1
        -- vid_page_num     ---                               0                    |      1      |      2      |      3      |
        -- host_page_num    ---           0            |      1      |      2      |      3      |      4      |      5      |
        --                                     |host_page_num=host_page_num+1   | host_page_num = vid_page_num(0) + 2 + iBUFF_RD_DELAY(1) = 3
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iBUFF_HOLD_EN='0') then
                    buff_hold_en    <= '0';
                elsif (vid_page_num=buff_hold_page_r) then
                    buff_hold_en    <= '1';
                end if;
            end if;
        end process;
        
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (buff_hold_en='1') then
                    buff_hold_wait  <= '1';
                    host_cntns_cnt  <= "0000";
                elsif (buff_hold_en='0' and buff_hold_wait='1' and vid_end='1') then
                    if (host_cntns_cnt=iBUFF_RD_DELAY) then
                        buff_hold_wait  <= '0';
                        host_cntns_cnt  <= host_cntns_cnt;
                    else
                        buff_hold_wait  <= '1';
                        host_cntns_cnt  <= host_cntns_cnt + '1';
                    end if;
                end if;
            end if;
        end process;
            
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (vid_end='1') then
                    -- when vid_end is high, vid_page_num is the page for the previous video frame, and iBUFF_RD_DELAY starts from 0
                    -- therefore it is neceesary to add 2 to calcuate the host_page_num
                    if (buff_hold_en='1') then
--                        host_page_num_ext   <= '0' & buff_hold_page_w;
                        host_page_num_ext   <= '0' & buff_hold_page_r;  -- at output side, the buff_hold_page_w is not used by CPU
                    elsif (buff_hold_wait='1') then
                        host_page_num_ext   <=  host_page_num_ext + '1';
                    else
                        host_page_num_ext   <= ('0' & vid_page_num) + "00010" + ('0' & iBUFF_RD_DELAY);
                    end if;
                end if;
                
                if (vid_end_d1='1') then
                    if (host_page_num_ext>('0' & iBUFF_MAX_PAGE)) then
                        host_page_num_out   <= host_page_num_ext - iBUFF_MAX_PAGE - '1';
                    else
                        host_page_num_out   <= host_page_num_ext;
                    end if;
                end if;
                
                if (vid_end_d1='1') then
                    host_interrupt  <= '1';
                elsif (vid_h_dn='1') then
                    host_interrupt  <= '0';
                end if;
            end if;
        end process;
        host_page_num   <= host_page_num_out(3 downto 0);
        
    end generate proc_output_side;
    
    -- delay one frame to de-assert oBUFF_HOLD_FLAG
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (buff_hold_wait='1') then
                oBUFF_HOLD_FLAG <= '1';
            elsif (vid_end='1' and buff_hold_wait='0') then -- buff_hold_wait is de-asserted at vid_end
                oBUFF_HOLD_FLAG <= '0';
            end if;
        end if;
    end process;
    
    ----------------------------------------------------------
    -- Debug
    ----------------------------------------------------------
    -- detect whether the page number is continous
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            vid_page_num_t1 <= vid_page_num;
            if (vid_page_num=vid_page_num_t1 or vid_page_num=(vid_page_num_t1 + '1') or (vid_page_num="0000" and vid_page_num_t1=iBUFF_MAX_PAGE)) then
                vid_page_num_ok <= '1';
            else
                vid_page_num_ok <= '0';
            end if;
        end if;
    end process;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            host_page_num_t1<= host_page_num;
            if (host_page_num=host_page_num_t1 or host_page_num=(host_page_num_t1 + '1') or (host_page_num="0000" and host_page_num_t1=iBUFF_MAX_PAGE)) then
                host_page_num_ok<= '1';
            else
                host_page_num_ok<= '0';
            end if;
        end if;
    end process;
            
end rtl;
