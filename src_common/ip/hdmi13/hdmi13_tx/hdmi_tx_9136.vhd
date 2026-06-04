 -----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.1  WYK         2018/4/13   First draft   Generate the hs,vs,de signal for SD,HD,3G
-- 1.2	WYK			2018/5/3 	In SD, The signal DE delay three clocks backward
--                              Change the order of various video formats
--
-----------------------------------------------------------------------------------------
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;
library work;
use work.smpte_4k_pkg.all;

entity hdmi_tx_9136 is
port ( 
    -- hdmi tx signals      
    iTX_CLK_IN          : in    std_logic;                          -- tx video sys clk sd:13.5M; hd:74M; 3G: 148.5M
    iTX_CLK_CE          : in    std_logic;
    iTX_DATA_IN         : in    std_logic_vector(19 downto 0);
    iTX_STD_IN          : in    std_logic_vector(8 downto 0);      -- tx video standard: defined in "smpte_4k_pkg.vhd"
    iTX_FVH_IN          : in    std_logic_vector(2 downto 0);
    
    oHDMI_OUT_CLK       : out   std_logic;
    oHDMI_OUT_B_CB      : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_R_CR      : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_G_Y       : out   std_logic_vector(7 downto 0);
    oHDMI_OUT_HSYNC     : out   std_logic;
    oHDMI_OUT_VSYNC     : out   std_logic;
    oHDMI_OUT_DE        : out   std_logic
);
end hdmi_tx_9136;

architecture Behavioral of hdmi_tx_9136 is   

    signal h_counter        : std_logic_vector(12 downto 0);
    signal v_counter        : std_logic_vector(11 downto 0);
    signal vid_h_d1         : std_logic;
    signal vid_h_d2         : std_logic;
    signal vid_v_d1         : std_logic;
    signal vid_v_d2         : std_logic;
    signal vid_v_d3         : std_logic;
    signal vid_h_rise       : std_logic;
    signal vid_v_rise       : std_logic;
    signal hdmi_de          : std_logic;
    signal hdmi_hsync       : std_logic;
    signal hdmi_vsync       : std_logic;    
    signal hdmi_out_de      : std_logic;
    signal hdmi_out_hsync   : std_logic;
    signal hdmi_out_vsync   : std_logic;       
    signal hdmi_out_b_cb_p  : std_logic_vector(7 downto 0);
    signal hdmi_out_g_y_p   : std_logic_vector(7 downto 0);
    signal hdmi_out_r_cr_p  : std_logic_vector(7 downto 0);
    
    signal vid_sd           : std_logic;        -- 1:SD
    signal vid_std_i        : std_logic;        -- 1:interlace
    signal vid_data_out     : std_logic_vector(22 downto 0);
    signal vid_data_out_d1  : std_logic_vector(22 downto 0);

--    attribute mark_debug    : string;
--    attribute mark_debug of h_counter           : signal is "true";
--    attribute mark_debug of v_counter           : signal is "true";
--    attribute mark_debug of vid_h_d1            : signal is "true";
--    attribute mark_debug of vid_h_d2            : signal is "true";
--    attribute mark_debug of vid_v_d1            : signal is "true";
--    attribute mark_debug of vid_v_d2            : signal is "true";
--    attribute mark_debug of vid_v_d3            : signal is "true";
--    attribute mark_debug of vid_h_rise          : signal is "true";    
--    attribute mark_debug of vid_v_rise          : signal is "true";
--    attribute mark_debug of hdmi_de             : signal is "true";
--    attribute mark_debug of hdmi_hsync          : signal is "true";
--    attribute mark_debug of hdmi_vsync          : signal is "true";
--    attribute mark_debug of hdmi_out_de         : signal is "true";
--    attribute mark_debug of hdmi_out_hsync      : signal is "true";
--    attribute mark_debug of hdmi_out_vsync      : signal is "true";
--    attribute mark_debug of hdmi_out_b_cb_p     : signal is "true";    
--    attribute mark_debug of hdmi_out_g_y_p      : signal is "true";      
--    attribute mark_debug of hdmi_out_r_cr_p     : signal is "true";      

begin

    vid_sd              <= iTX_STD_IN(5);
	vid_std_i           <= iTX_STD_IN(4);

    oHDMI_OUT_CLK       <= iTX_CLK_IN;
    oHDMI_OUT_B_CB      <= hdmi_out_b_cb_p;
    oHDMI_OUT_R_CR      <= hdmi_out_r_cr_p;
    oHDMI_OUT_G_Y       <= hdmi_out_g_y_p;
    oHDMI_OUT_HSYNC     <= hdmi_out_hsync;
    oHDMI_OUT_VSYNC     <= hdmi_out_vsync;
    oHDMI_OUT_DE        <= hdmi_out_de;
    	
    ----------------------------------------------------------
    ---- HDMI data logics end
    ----------------------------------------------------------    
    vid_data_out <= hdmi_de & hdmi_hsync & hdmi_vsync & iTX_DATA_IN;

    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then
            vid_data_out_d1 <= vid_data_out;
            hdmi_out_b_cb_p <= vid_data_out_d1(1 downto 0) & "00" & vid_data_out_d1(11 downto 10) & "00";
            hdmi_out_g_y_p  <= vid_data_out_d1(19 downto 12);
            hdmi_out_r_cr_p <= vid_data_out_d1(9 downto 2);
            hdmi_out_de     <= vid_data_out_d1(22);        
            hdmi_out_hsync  <= vid_data_out_d1(21);    
            hdmi_out_vsync  <= vid_data_out_d1(20); 
        end if;
        end if;       
    end process;
    
    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then
            vid_h_d1 <= iTX_FVH_IN(0);
            vid_h_d2 <= vid_h_d1;
            
            vid_v_d1 <= iTX_FVH_IN(1);
            vid_v_d2 <= vid_v_d1;
            vid_v_d3 <= vid_v_d2;            

            vid_h_rise <= iTX_FVH_IN(0) and (not vid_h_d1);
            vid_v_rise <= iTX_FVH_IN(1) and (not vid_v_d1);    
        end if;
        end if;
    end process;

    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then
            if(vid_h_rise = '1')then 
                h_counter <= (OTHERS => '0');
            else
                h_counter <= h_counter + 1;   
            end if;             
            
            if (vid_v_rise = '1' and iTX_FVH_IN(2) = '1' and vid_std_i = '1') or    -- interlaced, pick the rising-edge at the end of the frame(F signal is 1)
                 (vid_v_rise = '1' and vid_std_i = '0')THEN                         -- progressive, F signal is always 0 and only one rising-edge per frame
                v_counter <= conv_std_logic_vector(1,12);
            ELSIF vid_h_rise = '1' THEN
                v_counter <= v_counter + 1;
            END IF;
        end if;  
        end if;
    end process;

    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then
            case iTX_STD_IN is
                when vidStd_SD_625 =>				-- PAL
                    if h_counter = conv_std_logic_vector(144,13) and iTX_FVH_IN(1) = '0' then         -- vid_v_d3 = '0'
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(0,13) and iTX_FVH_IN(1) = '0' then        -- vid_v_d3 = '0'
                        hdmi_de <= '0';
                    end if;            
                when vidStd_SD_525 =>				-- NTSC
                    if h_counter = conv_std_logic_vector(138,13) and iTX_FVH_IN(1) = '0' then         -- vid_v_d3 = '0'
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(0,13) and iTX_FVH_IN(1) = '0' then        -- vid_v_d3 = '0'
                        hdmi_de <= '0';
                    end if;            
                when vidStd_720p_50 =>				-- 720p50
                    if h_counter = conv_std_logic_vector(697,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(1977,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
                when vidStd_720p_60 | vidStd_720p_59 =>                -- 720p60
                    if h_counter = conv_std_logic_vector(367,13)  and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(1647,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;                                             
                when vidStd_1080i_50 =>                                 --1080i50
                    if(h_counter = conv_std_logic_vector(717,13) and iTX_FVH_IN(1) = '0') then
                         hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2637,13) and iTX_FVH_IN(1) = '0' then
                         hdmi_de <= '0';
                    end if;
                when vidStd_1080i_60 | vidStd_1080i_59 =>				-- 1080i60
                    if h_counter = conv_std_logic_vector(277,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2197,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
                when vidStd_1080p_24 | vidStd_1080p_23 =>				-- 1080p24
                    if h_counter = conv_std_logic_vector(827,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2747,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
                when vidStd_1080p_50 | vidStd_1080p_25 =>				-- 1080p50
                    if h_counter = conv_std_logic_vector(717,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2637,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
                when vidStd_1080p_60 | vidStd_1080p_59 | vidStd_1080p_30 | vidStd_1080p_29 =>				-- 1080p60
                    if h_counter = conv_std_logic_vector(277,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2197,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
                when OTHERS =>							--	default: 1080i50
                    if h_counter = conv_std_logic_vector(717,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '1';
                    elsif h_counter = conv_std_logic_vector(2637,13) and iTX_FVH_IN(1) = '0' then
                        hdmi_de <= '0';
                    end if;
            end case; 
	   end if;
	   end if;
    end process;
    
    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then       
            case iTX_STD_IN IS
               when vidStd_SD_625 =>				-- PAL
                   if h_counter = conv_std_logic_vector(9,13) then
                       hdmi_hsync <= '1';
                   elsif h_counter = conv_std_logic_vector(72,13) then
                       hdmi_hsync <= '0';
                   end if;
               when vidStd_SD_525 =>                -- NTSC
                   if h_counter = conv_std_logic_vector(16,13) then
                       hdmi_hsync <= '1';
                   elsif h_counter = conv_std_logic_vector(78,13) then
                       hdmi_hsync <= '0';
                   end if;
               when vidStd_720p_50 =>				-- 720p50
                   if h_counter = conv_std_logic_vector(437,13) then
                       hdmi_hsync <= '1';
                   elsif h_counter = conv_std_logic_vector(477,13) then
                       hdmi_hsync <= '0';
                   end if;
               when vidStd_720p_60 | vidStd_720p_59 =>                -- 720p60
                   if h_counter = conv_std_logic_vector(107,13) then
                       hdmi_hsync <= '1';
                   elsif h_counter = conv_std_logic_vector(147,13) then
                       hdmi_hsync <= '0';
                   end if;                                          
                when vidStd_1080i_50 =>				-- 1080i50
                    if h_counter = conv_std_logic_vector(525,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(569,13) then
                        hdmi_hsync <= '0';
                    end if;
                when vidStd_1080i_60 | vidStd_1080i_59 =>				-- 1080i60
                    if h_counter = conv_std_logic_vector(85,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(129,13) then
                        hdmi_hsync <= '0';
                    end if;
                when vidStd_1080p_24 | vidStd_1080p_23 =>				-- 1080p24
                    if h_counter = conv_std_logic_vector(635,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(679,13) then
                        hdmi_hsync <= '0';
                    end if;
                when vidStd_1080p_50 | vidStd_1080p_25 =>				-- 1080p50
                    if h_counter = conv_std_logic_vector(525,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(569,13) then
                        hdmi_hsync <= '0';
                    end if;
                when vidStd_1080p_60 | vidStd_1080p_59 | vidStd_1080p_30 | vidStd_1080p_29 =>				-- 1080p59
                    if h_counter = conv_std_logic_vector(85,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(129,13) then
                        hdmi_hsync <= '0';
                    end if;
                when OTHERS =>							--	default: 1080i50
                    if h_counter = conv_std_logic_vector(525,13) then
                        hdmi_hsync <= '1';
                    elsif h_counter = conv_std_logic_vector(569,13) then
                        hdmi_hsync <= '0';
                    end if;
            end case;
        end if;
        end if;
    end process;
                     
    process(iTX_CLK_IN)
    begin
        if (iTX_CLK_IN'event and iTX_CLK_IN='1') then
        if (iTX_CLK_CE='1') then				
            case iTX_STD_IN IS
                when vidStd_SD_625 =>				-- PAL
                    if (v_counter = conv_std_logic_vector(3,12) and h_counter = conv_std_logic_vector(12,13)) OR        -- 24      9-29
                            (v_counter = conv_std_logic_vector(315,12) and h_counter = conv_std_logic_vector(444,13))then  -- 888  441-461
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(6,12) and h_counter = conv_std_logic_vector(12,13)) OR     -- 24
                            (v_counter = conv_std_logic_vector(318,12) and h_counter = conv_std_logic_vector(444,13))then   -- 888
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_SD_525 =>                -- NTSC
                    if (v_counter = conv_std_logic_vector(4,12) and h_counter = conv_std_logic_vector(19,13)) OR                    
                            (v_counter = conv_std_logic_vector(266,12) and h_counter = conv_std_logic_vector(448,13))then             
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(7,12) and h_counter = conv_std_logic_vector(19,13)) OR             
                            (v_counter = conv_std_logic_vector(269,12) and h_counter = conv_std_logic_vector(448,13))then   
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_720p_50 =>                -- 720p50
                    if (v_counter = conv_std_logic_vector(6,12) and h_counter = conv_std_logic_vector(437,13)) then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(11,12) and h_counter = conv_std_logic_vector(437,13)) then
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_720p_60 | vidStd_720p_59 =>                -- 720p60
                    if (v_counter = conv_std_logic_vector(6,12) and h_counter = conv_std_logic_vector(107,13)) then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(11,12) and h_counter = conv_std_logic_vector(107,13)) then
                        hdmi_vsync <= '0';
                    end if;                                  
                when vidStd_1080i_50 =>				-- 1080i50
                    if (v_counter = conv_std_logic_vector(3,12) and h_counter = conv_std_logic_vector(525,13)) OR
                            (v_counter = conv_std_logic_vector(565,12) and h_counter = conv_std_logic_vector(1845,13))then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(8,12) and h_counter = conv_std_logic_vector(525,13)) OR
                            (v_counter = conv_std_logic_vector(570,12) and h_counter = conv_std_logic_vector(1845,13))then
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_1080i_60 | vidStd_1080i_59 =>				-- 1080i60
                    if (v_counter = conv_std_logic_vector(3,12) and h_counter = conv_std_logic_vector(85,13)) OR
                         (v_counter = conv_std_logic_vector(565,12) and h_counter = conv_std_logic_vector(1185,13))then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(8,12) and h_counter = conv_std_logic_vector(85,13)) OR
                                (v_counter = conv_std_logic_vector(570,12) and h_counter = conv_std_logic_vector(1185,13))then
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_1080p_24 | vidStd_1080p_23 =>				-- 1080p24
                    if (v_counter = conv_std_logic_vector(5,12) and h_counter = conv_std_logic_vector(635,13)) then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(10,12) and h_counter = conv_std_logic_vector(635,13)) then
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_1080p_50 | vidStd_1080p_25 =>				-- 1080p50
                    if (v_counter = conv_std_logic_vector(5,12) and h_counter = conv_std_logic_vector(525,13)) then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(10,12) and h_counter = conv_std_logic_vector(525,13)) then
                        hdmi_vsync <= '0';
                    end if;
                when vidStd_1080p_60 | vidStd_1080p_59 | vidStd_1080p_30 | vidStd_1080p_29 =>				-- 1080p60
                    if (v_counter = conv_std_logic_vector(5,12) and h_counter = conv_std_logic_vector(85,13)) then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(10,12) and h_counter = conv_std_logic_vector(85,13)) then
                        hdmi_vsync <= '0';
                    end if;
                when OTHERS =>							--	default: 1080i50
                    if (v_counter = conv_std_logic_vector(3,12) and h_counter = conv_std_logic_vector(525,13)) OR
                            (v_counter = conv_std_logic_vector(565,12) and h_counter = conv_std_logic_vector(1845,13))then
                        hdmi_vsync <= '1';
                    elsif (v_counter = conv_std_logic_vector(8,12) and h_counter = conv_std_logic_vector(525,13)) OR
                            (v_counter = conv_std_logic_vector(570,12) and h_counter = conv_std_logic_vector(1845,13))then
                        hdmi_vsync <= '0';
                    end if;
            end case; 
		end if;
		end if;
	end process;

end Behavioral;
