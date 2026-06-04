
--*******************************************************************************************************************
--  Description:    Motion Box on the Video
--      --------------------------------------------       
--                  Rules of SIZE/RATE
--      --------------------------------------------
--      iMOTION_SIZE should be
--              Even number
--              Bigger than 0xC 
--              A common divisor of active H and V
--      iMOTION_RATE should be
--              Even number
--              A divisor of iMOTION_SIZE
--   
--      --------------------------------------------       
--                  Preferred Settings
--      --------------------------------------------
--      Standard        iMOTION_SIZE    iMOTION_RATE
--      525i/625i               0x30            0x4
--      720p/23,24,25,29,30     0x50            0x8
--      720p/50,59,60           0x50            0x4
--      1080i/50,59,60          0x78            0x6
--      1080p/25,29,30          0x78            0xC
--      1080p/50,59,60          0x78            0x6
--
--      --------------------------------------------       
--                      Notes
--      --------------------------------------------
--      If gFPGA_SELF=FALSE, 
--          whenever iVID_STD, iMOTION_SIZE or iMOTION_RATE changes, 
--          it is required to de-assert iMOTION_EN once and then assert it again.
--      If gFPGA_SELF=TRUE,
--          it requires extra 55 slices (6 LUTs + 49 Regs). 
--          the overall utilization will be increased from 484 slices to 539, compiled in Array 7 FPGAs
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/01/10  ZK          First draft
--  1.2     2018/01/23  ZK          Modify the video interface to 20b/13M5 for SD standard
--  1.3     2018/02/01  ZK          Support 4K format
--*******************************************************************************************************************

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

entity motion_box is
generic(
    gFPGA_SELF  : boolean:=TRUE
    );
port (
    iVID_CLK        : in    std_logic;
    iVID_CLK_EN     : in    std_logic;                      -- 148M/74M/13M
    iVID_DATA       : in    std_logic_vector(79 downto 0);  -- 20b Y/C for all standards
    iVID_STD        : in    std_logic_vector(8 downto 0);
    oVID_DOUT       : out   std_logic_vector(79 downto 0);
    
    iMOTION_EN      : in    std_logic;                      -- '1' to enable motion box
    iMOTION_SIZE    : in    std_logic_vector(7 downto 0);   -- motion box size
    iMOTION_RATE    : in    std_logic_vector(7 downto 0)    -- motion rate, smaller favors slower
);
end motion_box;

architecture RTL of motion_box is

    --------------------------------------------------------------
    -- FPGA Self Running
    --------------------------------------------------------------    
    signal motion_size_dflt : std_logic_vector(7 downto 0);
    signal motion_rate_dflt : std_logic_vector(7 downto 0);
    signal motion_size      : std_logic_vector(7 downto 0);
    signal motion_size_d1   : std_logic_vector(7 downto 0);
    signal motion_size_d2   : std_logic_vector(7 downto 0);
    signal motion_rate      : std_logic_vector(7 downto 0);
    signal motion_rate_d1   : std_logic_vector(7 downto 0);
    signal motion_rate_d2   : std_logic_vector(7 downto 0);
    signal vid_std_d1       : std_logic_vector(8 downto 0);
    signal vid_std_d2       : std_logic_vector(8 downto 0);
    signal motion_en        : std_logic;
                        
    --------------------------------------------------------------
    -- Video Standard & Parameters
    --------------------------------------------------------------
    signal std_i            : std_logic;
    signal std_sd           : std_logic;
    signal std_720p         : std_logic;
    signal std_4k           : std_logic;
    
    signal motion_size_x    : std_logic_vector(7 downto 0);
    signal motion_size_y    : std_logic_vector(7 downto 0);
    signal motion_rate_x    : std_logic_vector(7 downto 0);
    signal motion_rate_y    : std_logic_vector(7 downto 0);
    signal cord_x_min       : std_logic_vector(11 downto 0);
    signal cord_x_max       : std_logic_vector(11 downto 0);
    signal cord_y_min       : std_logic_vector(11 downto 0);
    signal cord_y_max       : std_logic_vector(11 downto 0);
    
    --------------------------------------------------------------
    -- Video Timing
    --------------------------------------------------------------
    component timing_slicer_20b
    port (
        iVid_Clk        : in    std_logic;
        iVid_din_en     : in    std_logic;
        iVid_din        : in    std_logic_vector(19 downto 0);
        oCb0Cr1         : out   std_logic;
        oTRS_F          : out   std_logic;
        oTRS_V          : out   std_logic;
        oTRS_H          : out   std_logic;
        oDL_Ch          : out   std_logic   -- aligned with input, '0':Link_B; '1':Link_A
    );
    end component;
    signal f_bit_n4k        : std_logic;
    signal v_bit_n4k        : std_logic;
    signal h_bit_n4k        : std_logic;
    signal f_bit_4k         : std_logic;
    signal v_bit_4k         : std_logic;
    signal h_bit_4k         : std_logic;
    signal f_bit            : std_logic;
    signal v_bit            : std_logic;
    signal h_bit            : std_logic;
    signal h_bit_d1         : std_logic;
    signal h_bit_up         : std_logic;
    signal h_bit_dn         : std_logic;
    signal v_bit_d1         : std_logic;
    signal v_bit_up         : std_logic;
    signal v_bit_dn         : std_logic;
    signal v_bit_up_d1      : std_logic;
    signal vid_h_cnt        : std_logic_vector(11 downto 0);
    signal vid_v_cnt        : std_logic_vector(11 downto 0);
    
    --------------------------------------------------------------
    -- Motion Area Calculation
    --------------------------------------------------------------
    signal motion_cord_x    : std_logic_vector(11 downto 0);
    signal motion_cord_x_inc: std_logic;
    signal motion_cord_y    : std_logic_vector(11 downto 0);
    signal motion_cord_y_inc: std_logic;
    
    signal motion_box_x     : std_logic;
    signal motion_box_y     : std_logic;
    signal motion_box       : std_logic;
    
    signal motion_box_bndryL: std_logic;
    signal motion_box_bndryR: std_logic;
    signal edgeL_proc_flag  : std_logic_vector(11 downto 0);
    signal edgeR_proc_flag  : std_logic_vector(11 downto 0);
    signal edge_25          : std_logic;
    signal edge_50          : std_logic;
    signal edge_75          : std_logic;
    
    --------------------------------------------------------------
    -- Box Luma & Chroma
    --------------------------------------------------------------
    signal vid_box_luma     : std_logic_vector(9 downto 0);
    signal vid_box_chro     : std_logic_vector(9 downto 0);
    
    --------------------------------------------------------------
    -- Output Muxing
    --------------------------------------------------------------
    signal motion_box_d3    : std_logic;
    signal vid_data_d1      : std_logic_vector(79 downto 0);
    signal vid_data_d2      : std_logic_vector(79 downto 0);
    signal vid_data_d3      : std_logic_vector(79 downto 0);
    signal vid_box_luma_d2  : std_logic_vector(9 downto 0);
    signal vid_box_luma_d3  : std_logic_vector(9 downto 0);
    signal vid_box_chro_d2  : std_logic_vector(9 downto 0);
    signal vid_box_chro_d3  : std_logic_vector(9 downto 0);
    signal vid_data_dly     : std_logic_vector(79 downto 0);
    signal vid_box_luma_dly : std_logic_vector(9 downto 0);
    signal vid_box_chro_dly : std_logic_vector(9 downto 0);
    signal motion_box_dly   : std_logic;
    signal motion_box_4k    : std_logic;
    signal vid_dout         : std_logic_vector(79 downto 0);

--    --------------------------------------------------------------
--    -- Debug Only
--    --------------------------------------------------------------
--    attribute mark_debug    : string;
--    
--    attribute mark_debug of vid_data_dly    : signal is "true";
--    attribute mark_debug of vid_box_luma_dly: signal is "true";
--    attribute mark_debug of vid_box_chro_dly: signal is "true";
--    attribute mark_debug of motion_box_dly  : signal is "true";
--    attribute mark_debug of edge_25         : signal is "true";
--    attribute mark_debug of edge_50         : signal is "true";
--    attribute mark_debug of edge_75         : signal is "true";
--    attribute mark_debug of vid_dout        : signal is "true";
    
--    attribute keep    : string;
    
--    attribute keep of vid_data_dly      : signal is "true";
--    attribute keep of vid_box_luma_dly  : signal is "true";
--    attribute keep of vid_box_chro_dly  : signal is "true";
--    attribute keep of motion_box_dly    : signal is "true";     -- trigger
--    attribute keep of edge_25           : signal is "true";
--    attribute keep of edge_50           : signal is "true";
--    attribute keep of edge_75           : signal is "true";
--    attribute keep of vid_dout          : signal is "true";
    
--    attribute keep of motion_cord_x_inc : signal is "true";     -- trigger
--    attribute keep of motion_cord_y_inc : signal is "true";     -- trigger
--    attribute keep of motion_cord_x     : signal is "true";
--    attribute keep of motion_cord_y     : signal is "true";
--    attribute keep of vid_h_cnt         : signal is "true";
--    attribute keep of vid_v_cnt         : signal is "true";
                            
begin

    std_sd      <= vidStd_is_rate_SD(iVID_STD);
    std_i       <= get_vid_std_i(iVID_STD);
    std_720p    <= iVID_STD(6);
    std_4k      <= iVID_STD(8);
    
    --------------------------------------------------------------
    -- FPGA Self Running
    --------------------------------------------------------------
    FPGA_SELF_RUN: if gFPGA_SELF=TRUE generate
        -- default value
        motion_size_dflt    <= x"30" when std_sd='1' else
                               x"50" when std_720p='1' else
                               x"F0" when std_4k='1' else
                               x"78";    
                               
        with iVID_STD select
        motion_rate_dflt    <= x"04" when vidStd_SD_525 |  vidStd_SD_625,
                               x"04" when vidStd_720p_60 | vidStd_720p_59 | vidStd_720p_50,
                               x"08" when vidStd_720p_30 | vidStd_720p_29 | vidStd_720p_25 | vidStd_720p_24 | vidStd_720p_23,
                               x"0C" when vidStd_1080p_30 |  vidStd_1080p_29 | vidStd_1080p_25 | vidStd_1080p_24 |  vidStd_1080p_23,     
                               x"06" when others;
                               
        motion_size <= motion_size_dflt when iMOTION_SIZE=x"00" else iMOTION_SIZE;
        motion_rate <= motion_rate_dflt when iMOTION_RATE=x"00" else iMOTION_RATE;
        
        -- reset
        process(iVID_CLK)
        begin
            if (iVID_CLK'event and iVID_CLK='1') then
                if (iVID_CLK_EN='1') then
                    motion_size_d1  <= motion_size;
                    motion_size_d2  <= motion_size_d1;
                    motion_rate_d1  <= motion_rate;
                    motion_rate_d2  <= motion_rate_d1;
                    vid_std_d1      <= iVID_STD;
                    vid_std_d2      <= vid_std_d1;
                    if (motion_size_d1/=motion_size_d2 or 
                        motion_rate_d1/=motion_rate_d2 or 
                        vid_std_d1/=vid_std_d2) then
                        motion_en   <= '0';
                    else
                        motion_en   <= iMOTION_EN;
                    end if;
                end if;
            end if;
        end process;
    end generate FPGA_SELF_RUN;
    
    FPGA_CTRL_EXT: if gFPGA_SELF=FALSE generate
        motion_size <= iMOTION_SIZE;
        motion_rate <= iMOTION_RATE;
        motion_en   <= iMOTION_EN;
    end generate;
    
    --------------------------------------------------------------
    -- Video Standard & Parameters
    --------------------------------------------------------------
    motion_size_x   <= "00" & motion_size(7 downto 2) when std_4k='1' else motion_size;
    motion_size_y   <= '0' & motion_size(7 downto 1) when std_i='1' else motion_size;
    
    motion_rate_x   <= motion_rate;
    motion_rate_y   <= '0' & motion_rate(7 downto 1) when std_i='1' else motion_rate;
    
    with iVID_STD select
    cord_x_max  <= conv_std_logic_vector(720,12)    when vidStd_SD_525,
                   conv_std_logic_vector(720,12)    when vidStd_SD_625,
                   conv_std_logic_vector(1280,12)   when vidStd_720p_23 | vidStd_720p_24 | vidStd_720p_25 | vidStd_720p_29 | vidStd_720p_30 |
                                                          vidStd_720p_50 | vidStd_720p_59 | vidStd_720p_60,
                   conv_std_logic_vector(3840/4,12) when vidStd_2160p_60 | vidStd_2160p_59 | vidStd_2160p_50 |
                                                            vidStd_2160p_30 | vidStd_2160p_29 | vidStd_2160p_25 | vidStd_2160p_24 | vidStd_2160p_23,
                   conv_std_logic_vector(4096/4,12) when vidStd_2160p4k_60 | vidStd_2160p4k_59 | vidStd_2160p4k_50 |
                                                            vidStd_2160p4k_30 | vidStd_2160p4k_29 | vidStd_2160p4k_25 | vidStd_2160p4k_24 | vidStd_2160p4k_23,
                   conv_std_logic_vector(1920,12)   when others;
    with iVID_STD select            
    cord_y_max  <= conv_std_logic_vector(480/2+1,12) when vidStd_SD_525,
                   conv_std_logic_vector(576/2+1,12) when vidStd_SD_625,
                   conv_std_logic_vector(720+1,12)   when vidStd_720p_23 | vidStd_720p_24 | vidStd_720p_25 | vidStd_720p_29 | vidStd_720p_30 |
                                                          vidStd_720p_50 | vidStd_720p_59 | vidStd_720p_60,
                   conv_std_logic_vector(1080/2+1,12)when vidStd_1080i_50 | vidStd_1080i_59 | vidStd_1080i_60 |
                                                          vidStd_1080psf_23 | vidStd_1080psf_24 | vidStd_1080psf_25 | vidStd_1080psf_29 | vidStd_1080psf_30,
                   conv_std_logic_vector(2160+1,12)  when vidStd_2160p_60 | vidStd_2160p_59 | vidStd_2160p_50 |
                                                          vidStd_2160p_30 | vidStd_2160p_29 | vidStd_2160p_25 | vidStd_2160p_24 | vidStd_2160p_23 | 
                                                          vidStd_2160p4k_60 | vidStd_2160p4k_59 | vidStd_2160p4k_50 |
                                                          vidStd_2160p4k_30 | vidStd_2160p4k_29 | vidStd_2160p4k_25 | vidStd_2160p4k_24 | vidStd_2160p4k_23,
                   conv_std_logic_vector(1080+1,12)  when others;                                                      
    cord_x_min  <= conv_std_logic_vector(0,12);
    cord_y_min  <= conv_std_logic_vector(1,12);
    
    --------------------------------------------------------------
    -- Video Timing
    --------------------------------------------------------------
    vid_timing:timing_slicer_20b
    port map(
        iVid_Clk    => iVID_CLK,
        iVid_din_en => iVID_CLK_EN,
        iVid_din    => iVID_DATA(19 downto 0),
        oCb0Cr1     => open,
        oTRS_F      => f_bit_n4k,
        oTRS_V      => v_bit_n4k,
        oTRS_H      => h_bit_n4k,
        oDL_Ch      => open     -- aligned with input, '0':Link_B; '1':Link_A
    );
    -- fvh for 4K
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (iVID_DATA(79 downto 72)=x"FF" and iVID_DATA(59 downto 52)=x"00" and iVID_DATA(39 downto 32)=x"00") then
                    f_bit_4k    <= iVID_DATA(18);
                    v_bit_4k    <= iVID_DATA(17);
                    h_bit_4k    <= iVID_DATA(16);
                end if;
            end if;
        end if;
    end process;
    f_bit   <= f_bit_4k when std_4k='1' else f_bit_n4k;
    v_bit   <= v_bit_4k when std_4k='1' else v_bit_n4k;
    h_bit   <= h_bit_4k when std_4k='1' else h_bit_n4k;
    
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                v_bit_d1    <= v_bit;
                v_bit_up_d1 <= v_bit_up;
                h_bit_d1    <= h_bit;
            end if;
        end if;
    end process;
    h_bit_up    <= h_bit and (not h_bit_d1);
    h_bit_dn    <= (not h_bit) and h_bit_d1;
    v_bit_up    <= v_bit and (not v_bit_d1);
    v_bit_dn    <= (not v_bit) and v_bit_d1;
    
    -- H/V Counter Starts from Active Video Area
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (h_bit_dn='1') then
                    vid_h_cnt   <= (others=>'0');
                else
                    vid_h_cnt   <= vid_h_cnt + '1';
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (v_bit_dn='1') then
                    vid_v_cnt   <= conv_std_logic_vector(1,12);
                elsif (h_bit_up='1') then
                    vid_v_cnt   <= vid_v_cnt + '1';
                end if;
            end if;
        end if;
    end process;
    
    --------------------------------------------------------------
    -- Motion Area Calculation
    --------------------------------------------------------------
    -- Coordinate X/Y of the Left-Top Point of the Box
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (v_bit_up='1') then
                    if (motion_cord_x= cord_x_min) then
                        motion_cord_x_inc   <= '1';
                    elsif ((motion_cord_x+motion_size_x)= cord_x_max) then
                        motion_cord_x_inc   <= '0';
                    end if;
                end if;
                
                if (motion_en='0') then
                    motion_cord_x   <= conv_std_logic_vector(0,12);
                elsif (v_bit_up_d1='1') then    -- next clock when inc flag is ready
                    if (motion_cord_x_inc='1') then
                        motion_cord_x   <= motion_cord_x + motion_rate_x;
                    else
                        motion_cord_x   <= motion_cord_x - motion_rate_x;
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (v_bit_up='1') then
                    if (motion_cord_y= cord_y_min) then
                        motion_cord_y_inc   <= '1';
                    elsif ((motion_cord_y+motion_size_y)= cord_y_max) then
                        motion_cord_y_inc   <= '0';
                    end if;
                end if;
                
                if (motion_en='0') then
                    motion_cord_y   <= conv_std_logic_vector(1,12);
                elsif (v_bit_up_d1='1') then    -- next clock when inc flag is ready
                    if (motion_cord_y_inc='1') then
                        motion_cord_y   <= motion_cord_y + motion_rate_y;
                    else
                        motion_cord_y   <= motion_cord_y - motion_rate_y;
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    -- Box Area
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (motion_en='0') then
                    motion_box_x    <= '0';
                elsif (vid_h_cnt=motion_cord_x) then
                    motion_box_x    <= '1';
                elsif (vid_h_cnt=motion_cord_x+motion_size_x) then
                    motion_box_x    <= '0';
                end if;
                
                if (motion_en='0') then
                    motion_box_y    <= '0';
                elsif (vid_v_cnt=motion_cord_y) then
                    motion_box_y    <= '1';
                elsif (vid_v_cnt=motion_cord_y+motion_size_y) then
                    motion_box_y    <= '0';
                end if;
            end if;
        end if;
    end process;
    motion_box  <= motion_box_x and motion_box_y;

    -- Horizontal Boundary for Edge Processing
    -- six pixels on both left and right boundary are necessary for 25%,50% and 75% edge processing
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                -- left boundary
                if (motion_en='0') then
                    motion_box_bndryL   <= '0';
                elsif (vid_h_cnt=motion_cord_x) then
                    motion_box_bndryL   <= '1';
                else
                    motion_box_bndryL   <= '0';
                end if;
                -- right boundary
                if (motion_en='0') then
                    motion_box_bndryR   <= '0';
                else
                    if (vid_h_cnt=motion_cord_x+motion_size_x-"110") then
                        motion_box_bndryR   <= '1';
                    else
                        motion_box_bndryR   <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
    
    edgeL_proc_flag(0)  <= motion_box_bndryL;
    edgeR_proc_flag(0)  <= motion_box_bndryR;
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                edgeL_proc_flag(11 downto 1)    <= edgeL_proc_flag(10 downto 0);
                edgeR_proc_flag(11 downto 1)    <= edgeR_proc_flag(10 downto 0);
                edge_25 <= edgeL_proc_flag(0) or edgeL_proc_flag(1) or edgeR_proc_flag(4) or edgeR_proc_flag(5);
                edge_50 <= edgeL_proc_flag(2) or edgeL_proc_flag(3) or edgeR_proc_flag(2) or edgeR_proc_flag(3);
                edge_75 <= edgeL_proc_flag(4) or edgeL_proc_flag(5) or edgeR_proc_flag(0) or edgeR_proc_flag(1);
            end if;
        end if;
    end process;
         
    --------------------------------------------------------------
    -- Box Luma & Chroma
    --------------------------------------------------------------
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then 
                if (iVID_DATA(19 downto 10)>="1110101100") then     -- >= 0x3AC
                    vid_box_luma    <= "0001000000";
                elsif (iVID_DATA(19 downto 16)="0000") then         -- <= 0x040
                    vid_box_luma    <= "1110101100";
                else
                    vid_box_luma    <= "1110101100" - iVID_DATA(19 downto 10) + "0001000000";
                end if;
                if (iVID_DATA(9 downto 6)="1111") then              -- >= 0x3C0
                    vid_box_chro    <= "0001000000";
                elsif (iVID_DATA(9 downto 6)="0000") then           -- <= 0x040
                    vid_box_chro    <= "1111000000";
                else
                    vid_box_chro    <= not iVID_DATA(9 downto 0) + '1';
                end if;
            end if;
        end if;
    end process;        
    
    --------------------------------------------------------------
    -- Output Muxing
    --------------------------------------------------------------
    -- Video Delay to Match Timing
    -- 1 clock delay for vid_h_cnt
    -- 1 clock delay for motion_box_x
    -- 1 clock for edge calcuation
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                vid_data_d1     <= iVID_DATA;
                vid_data_d2     <= vid_data_d1;
                vid_data_d3     <= vid_data_d2;
                
                vid_box_luma_d2 <= vid_box_luma;
                vid_box_luma_d3 <= vid_box_luma_d2;
                
                vid_box_chro_d2 <= vid_box_chro;
                vid_box_chro_d3 <= vid_box_chro_d2;
                
                motion_box_d3   <= motion_box;
            end if;
        end if;
    end process;
    vid_data_dly    <= vid_data_d3;
    vid_box_luma_dly<= vid_box_luma_d3;
    vid_box_chro_dly<= vid_box_chro_d3;
    motion_box_dly  <= motion_box_d3;
    
    -- Muxing
    -- The edge processing is not perfect here. In theory, the the luma/chroma offset should be removed firstly.
    -- But since here the purpose is only to avoid high-frequency spectrum, the design should be acceptable
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                if (motion_box_dly='0') then
                    vid_dout    <= vid_data_dly;
                else
                    if (edge_25='1') then
                        vid_dout(19 downto 10)  <= ('0' & vid_data_dly(19 downto 11)) + ("00" & vid_data_dly(19 downto 12)) +
                                                   ("00" & vid_box_luma_dly(9 downto 2));
                        vid_dout(9 downto 0)    <= ('0' & vid_data_dly(9 downto 1))   + ("00" & vid_data_dly(9 downto 2)) +
                                                   ("00" & vid_box_chro_dly(9 downto 2));
                    elsif (edge_50='1') then
                        vid_dout(19 downto 10)  <= ('0' & vid_data_dly(19 downto 11)) + 
                                                   ('0' & vid_box_luma_dly(9 downto 1));
                        vid_dout(9 downto 0)    <= ('0' & vid_data_dly(9 downto 1)) +
                                                   ('0' & vid_box_chro_dly(9 downto 1));
                    elsif (edge_75='1') then
                        vid_dout(19 downto 10)  <= ("00" & vid_data_dly(19 downto 12)) + 
                                                   ('0' & vid_box_luma_dly(9 downto 1)) + ("00" & vid_box_luma_dly(9 downto 2));
                        vid_dout(9 downto 0)    <= ("00" & vid_data_dly(9 downto 2)) +
                                                   ('0' & vid_box_chro_dly(9 downto 1)) + ("00" & vid_box_chro_dly(9 downto 2));
                    else
                        vid_dout(19 downto 10)  <= vid_box_luma_dly;
                        vid_dout(9 downto 0)    <= vid_box_chro_dly;
                    end if;
                end if;
            end if;
        end if;
    end process;
        
    -- additional processing for 4K
    process(iVID_CLK)
    begin
        if (iVID_CLK'event and iVID_CLK='1') then
            if (iVID_CLK_EN='1') then
                motion_box_4k   <= motion_box_dly;
                if (std_4k='0' or motion_box_4k='0') then
                    oVID_DOUT   <= vid_dout;
                else
                    oVID_DOUT   <= vid_dout(19 downto 0) & vid_dout(19 downto 0) & vid_dout(19 downto 0) & vid_dout(19 downto 0);
                end if;
            end if;
        end if;
    end process;
    
end RTL;





