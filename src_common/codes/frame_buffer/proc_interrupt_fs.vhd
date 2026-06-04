--*******************************************************************************************************************
-- Description:
--
-- Limitation:
--      延时功能尚未完善。如果iVID_FRM_DELAY>0，在信号恢复瞬间，可能会出现图像内容错乱的现象。
--      因此，该模块仅建议使用以下一种情形：
--          1. 仅用于帧同步机制，即iVID_FRM_DELAY=0
--          2. 仅用于视频延时，此时需保证输入信号始终正确（如FS的输出）或者不关心信号恢复瞬间的图像错位
--      最大延时量为“帧存最大数-1”。例如，如果iBUFF_MAX_PAGE=15，
--          对于逐行信号或隔行信号非field模式，帧存数为16帧。FS会引入1帧延时，iVID_FRM_DELAY可设置范围为0-14，最大延时为1+14=15帧
--          对于隔行信号且为field模式，帧存数为8帧。FS会引入1帧延时，iVID_FRM_DELAY可设置范围为0-6，最大延时为1+6=7帧
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2019/03/01  ZK          Initial version
--  1.2     2019/03/06  ZK          Add oVID_SWITCH_WND
--                                  Remove latching iSRC_PAGE_NUM by iSRC_VID_END
--  1.3     2019/06/03  ZK          Support video frame delay (see Limitations)   
--*******************************************************************************************************************
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity proc_interrupt_fs is
port (
    -- Reset
    iRESET          : in    std_logic;                      -- this reset is necessary every time the buffer state is changed, including controls and video state
    -- Source State
    iSRC_VID_PRES   : in    std_logic;
    iSRC_VID_END    : in    std_logic;
    iSRC_PAGE_NUM   : in    std_logic_vector(3 downto 0);
    -- Video Clock and Timing
    iVID_CLK        : in    std_logic;
    iVID_FVH        : in    std_logic_vector(2 downto 0);
    iVID_STD_I      : in    std_logic;                      -- '1' video is interlace standard
    -- Control
    iBUFF_MAX_PAGE  : in    std_logic_vector(3 downto 0);   -- max page number (frame or field)
    iBUFF_I_MODE    : in    std_logic_vector(1 downto 0);   -- 00:Interleave, 01:Block, 10:Field
    iBUFF_HOLD_EN   : in    std_logic;                       -- buffer freeze enable
    iBUFF_HOLD_PAGE : in    std_logic_vector(7 downto 0);   -- buffer freeze page
    iVID_FRM_DELAY  : in    std_logic_vector(3 downto 0);   -- video delay value in frame
    -- Outputs (to video storage machine)
    oVID_END        : out   std_logic;                      -- one clock active high
    oVID_PAGE_NUM   : out   std_logic_vector(3 downto 0);   -- the page number that the video storage machine should write into DDR
    oVID_PAGE_FROZEN: out   std_logic;                      -- indicate whether the video page is frozen
    oVID_SWITCH_WND : out   std_logic;                      -- active high (HANC of one line) for switching
    -- Debugs
    oDEBUG          : out   std_logic_vector(31 downto 0)
);
end proc_interrupt_fs;

architecture rtl of proc_interrupt_fs is
  
    signal vid_fvh_d1       : std_logic_vector(2 downto 0);
    signal vid_f_d2         : std_logic;
    signal vid_f_d3         : std_logic;
    signal vid_f_d4         : std_logic;
    signal vid_h_up         : std_logic;
    signal vid_h_dn         : std_logic;
    signal vid_v_up         : std_logic;
    signal vid_v_dn         : std_logic;
    signal vid_f_curr       : std_logic;
    
    signal vid_end_i        : std_logic;
    signal vid_end_dly_cnt  : std_logic_vector(1 downto 0);
    signal vid_end          : std_logic;
    signal vid_end_d1       : std_logic;
    signal vid_end_d2       : std_logic;
    
    signal src_vid_pres     : std_logic;
    signal pres_flt_cnt     : std_logic_vector(2 downto 0);
    signal src_page_num     : std_logic_vector(3 downto 0);
    signal vid_page_num     : std_logic_vector(3 downto 0);
    signal src_frame_num    : std_logic_vector(3 downto 0);
    signal vid_page_over    : std_logic;
    signal vid_page_num_ext : std_logic_vector(4 downto 0);
    
    signal vid_page_num_d1  : std_logic_vector(3 downto 0);
    signal fs_active        : std_logic;
    signal fs_active_cnt    : std_logic_vector(12 downto 0);
    
--    attribute mark_debug    : string;
--    attribute mark_debug of vid_fvh_d1      : signal is "true";
--    attribute mark_debug of vid_f_curr      : signal is "true";
--    attribute mark_debug of vid_end         : signal is "true";
--    attribute mark_debug of iSRC_VID_PRES   : signal is "true";
--    attribute mark_debug of src_vid_pres    : signal is "true";
--    attribute mark_debug of src_page_num    : signal is "true";
--    attribute mark_debug of vid_page_num    : signal is "true";
--    attribute mark_debug of src_frame_num   : signal is "true";
--    attribute mark_debug of vid_page_over   : signal is "true";
    
--    attribute mark_debug of oVID_SWITCH_WND : signal is "true";
--    attribute mark_debug of fs_active       : signal is "true";
--    attribute mark_debug of fs_active_cnt   : signal is "true";
    
begin
    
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
    
    -- source
    src_page_num    <= iSRC_PAGE_NUM;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iSRC_VID_PRES='0') then
                pres_flt_cnt    <= "000";
            elsif (vid_end='1') then
                if (pres_flt_cnt(2)='0') then
                    pres_flt_cnt<= pres_flt_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    -- wait 2 frames to assert src_vid_pres
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_STD_I='1' and iBUFF_I_MODE="10") then  -- interlaced format and field mode
                if (pres_flt_cnt(2)='0') then
                    src_vid_pres    <= '0';
                elsif (vid_end='1' and vid_f_curr='0') then
                    src_vid_pres    <= '1';
                end if;
            else
                src_vid_pres    <= pres_flt_cnt(2) or pres_flt_cnt(1);
            end if;
        end if;
    end process;
    
    -- vid_page_num is used for the next video frame/field                           
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end='1') then
                if (src_vid_pres='0') then  -- hold
                    vid_page_num_ext    <= vid_page_num_ext;
                elsif (iVID_STD_I='1' and iBUFF_I_MODE="10") then  -- field mode
                    if (vid_f_curr='1') then    -- current is field 2, next should be field 1
                        if (vid_page_over='1') then
                            vid_page_num_ext(4 downto 1)    <= ('0' & src_page_num(3 downto 1)) + ('0' & iBUFF_MAX_PAGE(3 downto 1)) - ('0' & iVID_FRM_DELAY(2 downto 0));
                        else
                            vid_page_num_ext(4 downto 1)    <= ('0' & src_page_num(3 downto 1)) - "0001" - ('0' & iVID_FRM_DELAY(2 downto 0));
                        end if;
                        vid_page_num_ext(0)             <= '0';
                    else
                        vid_page_num_ext(4 downto 1)    <= vid_page_num_ext(4 downto 1);    -- hold frame number
                        vid_page_num_ext(0)             <= '1';                             -- flip field number
                    end if;
                else
                    if (vid_page_over='1') then
                        vid_page_num_ext    <= ('0' & src_page_num) + ('0' & iBUFF_MAX_PAGE) - ('0' & iVID_FRM_DELAY);
                    else
                        vid_page_num_ext    <= ('0' & src_page_num) - "00001" - ('0' & iVID_FRM_DELAY);
                    end if;
                end if;
            end if;
        end if;
    end process;    
    src_frame_num   <= ('0' & src_page_num(3 downto 1)) when (iVID_STD_I='1' and iBUFF_I_MODE="10") else    -- interlace and field mode
                       src_page_num;
    vid_page_over   <= '1' when src_frame_num<(iVID_FRM_DELAY+'1') else '0';
    vid_page_num    <= vid_page_num_ext(3 downto 0);
    oVID_PAGE_NUM   <= vid_page_num;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end='1') then
                oVID_PAGE_FROZEN<= (not src_vid_pres);
            end if;
        end if;
    end process;
    
    -- switch window: only assert every video frame
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_v_up and (not (vid_f_d2 xor iVID_STD_I)))='1' then
                oVID_SWITCH_WND <= '1';
            elsif (vid_h_dn='1') then
                oVID_SWITCH_WND <= '0';
            end if;
        end if;
    end process;
                
    ----------------------------------------------------------
    -- Debug
    ----------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (vid_end_d1='1') then
                if (iVID_STD_I='1' and iBUFF_I_MODE="10" and vid_f_curr='1') then  -- field mode
                    vid_page_num_d1 <= vid_page_num;
                    if ((vid_page_num(3 downto 1)=(vid_page_num_d1(3 downto 1) + '1')) or
                        (vid_page_num(3 downto 1)="000" and vid_page_num_d1(3 downto 1)=iBUFF_MAX_PAGE(3 downto 1))) then
                        fs_active   <= '0';
                    else
                        fs_active   <= '1';
                    end if;
                else
                    vid_page_num_d1 <= vid_page_num;
                    if ((vid_page_num=(vid_page_num_d1 + '1')) or
                        (vid_page_num="0000" and vid_page_num_d1=iBUFF_MAX_PAGE)) then
                        fs_active   <= '0';
                    else
                        fs_active   <= '1';
                    end if;
                end if;
            else
                fs_active   <='0';
            end if;
        end if;
    end process;
    
    -- simple debug control
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iBUFF_HOLD_EN='1') then
                fs_active_cnt   <= (others=>'0');
            elsif (fs_active_cnt(fs_active_cnt'high)='0' and fs_active='1') then
                fs_active_cnt   <= fs_active_cnt + '1';
            end if;
        end if;
    end process;
            
end rtl;
