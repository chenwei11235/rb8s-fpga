-----------------------------------------------------------------------------------------
-- . 
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.0  XX          20XX/XX/XX  Initial Version
-- 1.1  KZ          2017/08/21  Support 1080p/23,24,25,29,30 format
-- 1.2  ligx        2018/04/02  code type re-format
-----------------------------------------------------------------------------------------
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

library work;
use work.smpte_4k_pkg.all;

ENTITY hdmi_rx_adaptive_top IS
  PORT (
    fix_clk               : IN  std_logic;
    fix_reset_n           : IN  std_logic;

    hundred_us_toggle     : IN  std_logic;

    -- video inputs
    hdmi_in_clk           : IN  std_logic;
    hdmi_in_fsync         : IN  std_logic;
    hdmi_in_vsync         : IN  std_logic;
    hdmi_in_hsync         : IN  std_logic;
    hdmi_in_de            : IN  std_logic;
    hdmi_in_ydata         : IN  std_logic_vector(9 DOWNTO 0); 
    hdmi_in_cdata         : IN  std_logic_vector(9 DOWNTO 0);

    --status outputs
    hdmi_rx_locked        : OUT std_logic;
    hdmi_rx_clk           : OUT std_logic;
    hdmi_rx_ync           : OUT std_logic_vector(1 DOWNTO 0);
    hdmi_rx_fvh           : OUT std_logic_vector(2 DOWNTO 0);
    hdmi_rx_pic           : OUT std_logic;
    hdmi_rx_data          : OUT std_logic_vector(19 DOWNTO 0);
    hdmi_rx_std           : OUT std_logic_vector(8 DOWNTO 0);
    hdmi_rx_std_4k        : OUT std_logic;
    
    hdmi_rx_std_detect    : OUT std_logic_vector(5 DOWNTO 0);  
    hdmi_rx_std_changed   : OUT std_logic
  );
END hdmi_rx_adaptive_top;

ARCHITECTURE rtl OF hdmi_rx_adaptive_top IS
  
    COMPONENT hdmi_in_std_detect IS
    PORT (
        fix_clk               : IN  std_logic;
        fix_reset_n           : IN  std_logic;
        
        hundred_us_toggle     : IN  std_logic;
        
        -- video inputs
        hsync_in              : IN  std_logic;
        vsync_in              : IN  std_logic;
        
        --status outputs
        vid_std_out           : OUT std_logic_vector(5 DOWNTO 0);
        vid_std_4k            : OUT std_logic;  -- '1' to indicate 4K standard
        vid_in_locked         : OUT std_logic;
        vid_std_changed       : OUT std_logic
    );
    END COMPONENT;
  
	COMPONENT VHF_generator
	PORT(
		rst           : IN std_logic;
		clk           : IN std_logic;
		f_in          : IN std_logic;
		vs_in         : IN std_logic;
		hs_in         : IN std_logic;
		de_in         : IN std_logic;
		video_datain  : IN std_logic_vector(19 downto 0);
		hd_sdn        : IN std_logic;
		ntsc_paln     : IN std_logic;
		i1080_720p    : IN std_logic;
		rx_3g_1_5gn   : IN std_logic;
		is_24p        : IN std_logic;          
		f_out         : OUT std_logic;
		v_out         : OUT std_logic;
		h_out         : OUT std_logic;
		ync_out       : OUT std_logic;
		pic_out       : OUT std_logic;
		video_dataout : OUT std_logic_vector(19 downto 0)
		);
	END COMPONENT;
  
    SIGNAL logic1                              : std_logic;
    SIGNAL logic0                              : std_logic;
    
    SIGNAL hdmi_rx_std_detect_i                : std_logic_vector(5 DOWNTO 0);
    SIGNAL hdmi_rx_std_4k_i                    : std_logic;
    SIGNAL hdmi_rx_std_changed_i               : std_logic;
    
    SIGNAL hd_sdn                              : std_logic;
    SIGNAL ntsc_paln                           : std_logic;
    SIGNAL i1080_720p                          : std_logic;
    SIGNAL rx_3g_1_5gn                         : std_logic;
    SIGNAL is_24p                              : std_logic;
    SIGNAL rx_video_format_hdmi                : std_logic_vector(4 DOWNTO 0);
    
    signal hdmi_in_fsync_r                     : std_logic;
    signal de_count                            : std_logic_vector(12 downto 0); 
    signal is_smpte_24p                        : std_logic;
       
BEGIN
  
    logic1 <= '1';
    logic0 <= '0';
  
    u_hdmi_in_std_detect : hdmi_in_std_detect
    PORT MAP(
        fix_clk               => fix_clk,
        fix_reset_n           => fix_reset_n,
        
        hundred_us_toggle     => hundred_us_toggle,
        
        -- video inputs
        hsync_in              => hdmi_in_hsync,
        vsync_in              => hdmi_in_vsync,
        
        --status outputs
        vid_std_out           => hdmi_rx_std_detect_i,
        vid_std_4k            => hdmi_rx_std_4k_i,
        vid_in_locked         => hdmi_rx_locked,
        vid_std_changed       => hdmi_rx_std_changed_i
    );
    hdmi_rx_std_detect  <= hdmi_rx_std_detect_i;
    hdmi_rx_std_4k      <= hdmi_rx_std_4k_i;
    hdmi_rx_std_changed <= hdmi_rx_std_changed_i;
  
  --convter to smpte 4K standard
    PROCESS(hdmi_rx_std_detect_i)
    BEGIN    
        CASE hdmi_rx_std_detect_i IS
          WHEN "000001" => hdmi_rx_std <= vidStd_SD_625;             -- PAL
          WHEN "000010" => hdmi_rx_std <= vidStd_SD_525;             -- NTSC
          WHEN "000100" => hdmi_rx_std <= vidStd_1080i_50;             -- 1080I/50
          WHEN "000101" => hdmi_rx_std <= vidStd_1080i_59;             -- 1080I/59
          WHEN "000110" => hdmi_rx_std <= vidStd_1080i_60;             -- 1080I/60
          WHEN "001000" => hdmi_rx_std <= vidStd_720p_50;             -- 720P/50
          WHEN "001001" => hdmi_rx_std <= vidStd_720p_59;             -- 720P/59
          WHEN "001010" => hdmi_rx_std <= vidStd_720p_60;             -- 720P/60
          WHEN "010000" => hdmi_rx_std <= vidStd_1080p_50;             -- 1080P/50
          WHEN "010001" => hdmi_rx_std <= vidStd_1080p_59;             -- 1080P/59
          WHEN "010010" => hdmi_rx_std <= vidStd_1080p_60;             -- 1080P/60
    
          WHEN "100001" => hdmi_rx_std <= vidStd_1080p_23;             -- 1080P/23       
          WHEN "100010" =>
                        if is_smpte_24p='0' then
                          hdmi_rx_std <= vidStd_1080p_24;              -- 1080P/24 
                        else
                          hdmi_rx_std <= (others=>'0');              -- 2K/24 not support
                        end if;  
          WHEN "100100" => hdmi_rx_std <= vidStd_1080p_25;             -- 1080P/25  
          WHEN "101000" => hdmi_rx_std <= vidStd_1080p_29;             -- 1080P/29 
          WHEN "110000" => hdmi_rx_std <= vidStd_1080p_30;             -- 1080P/30
    
          WHEN OTHERS   => hdmi_rx_std <=(others=>'0');
        END CASE;
    END PROCESS;
  
    -- ntsc_paln is actually used as a 60fps or 50fps indicator
    -- rx_3g_1_5gn is actually used as a progressive or interlaced indicator
    PROCESS(fix_clk)
    BEGIN
        IF RISING_EDGE(fix_clk) THEN
            IF fix_reset_n = '0' THEN
                hd_sdn               <= logic1;
                ntsc_paln            <= logic0;
                i1080_720p           <= logic1;
                rx_3g_1_5gn          <= logic1;
                is_24p               <= logic0;
                
            ELSIF (hdmi_rx_std_4k_i='0') THEN      
                CASE hdmi_rx_std_detect_i IS        
                  WHEN "000001" => hd_sdn               <= logic0;       -- PAL
                                   ntsc_paln            <= logic0;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
        
                  WHEN "000010" => hd_sdn               <= logic0;       -- NTSC
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                                  
                  WHEN "010010"| "110000" => hd_sdn   <= logic1;       -- 1080P/60 or 1080P/30
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic1;
                                   is_24p               <= logic0;
                  
                  WHEN "010001" | "101000" => hd_sdn <= logic1;       -- 1080P/59 or 1080P/29
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic1;
                                   is_24p               <= logic0;
                  
                  WHEN "010000" | "100100" => hd_sdn <= logic1;       -- 1080P/50 or 1080P/25
                                   ntsc_paln            <= logic0;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic1;
                                   is_24p               <= logic0;
                  
                  WHEN "100001" | "100010" =>hd_sdn <= logic1;       -- 1080P/23 or 1080P/24
                                  ntsc_paln            <= logic0;
                                  i1080_720p           <= logic1;
                                  rx_3g_1_5gn          <= logic1;
                                  is_24p               <= logic1;
                  
                  WHEN "001010" => hd_sdn               <= logic1;       -- 720P/60
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic0;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                  
                  WHEN "001001" => hd_sdn               <= logic1;       -- 720P/59
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic0;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                  
                  WHEN "001000" => hd_sdn               <= logic1;       -- 720P/50
                                   ntsc_paln            <= logic0;
                                   i1080_720p           <= logic0;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                  
                  WHEN "000110" => hd_sdn               <= logic1;       -- 1080I/60
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                  
                  WHEN "000101" => hd_sdn               <= logic1;       -- 1080I/59
                                   ntsc_paln            <= logic1;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                  
                  WHEN "000100" => hd_sdn               <= logic1;       -- 1080I/50
                                   ntsc_paln            <= logic0;
                                   i1080_720p           <= logic1;
                                   rx_3g_1_5gn          <= logic0;
                                   is_24p               <= logic0;
                                                                                                                        
                  WHEN OTHERS  => hd_sdn               <= logic1;
                                  ntsc_paln            <= logic0;
                                  i1080_720p           <= logic1;
                                  rx_3g_1_5gn          <= logic1;
                                  is_24p               <= logic0;
                END CASE;
            ELSE    
                hd_sdn               <= logic1;
                ntsc_paln            <= logic0;
                i1080_720p           <= logic1;
                rx_3g_1_5gn          <= logic1;
                is_24p               <= logic0;
            END IF;
        END IF;
    END PROCESS;
  
	u_VHF_generator: VHF_generator 
	PORT MAP(
		rst           => '0',
		clk           => hdmi_in_clk,
		
		f_in          => hdmi_in_fsync,
		vs_in         => hdmi_in_vsync,
		hs_in         => hdmi_in_hsync,
		de_in         => hdmi_in_de,
		video_datain  => (hdmi_in_ydata & hdmi_in_cdata),
		
		hd_sdn        => hd_sdn,		
		ntsc_paln     => ntsc_paln,
		i1080_720p    => i1080_720p,
		rx_3g_1_5gn   => rx_3g_1_5gn,
		is_24p        => is_24p,
		
		f_out         => hdmi_rx_fvh(2),
		v_out         => hdmi_rx_fvh(1),
		h_out         => hdmi_rx_fvh(0),
		ync_out       => hdmi_rx_ync(0),
		pic_out       => hdmi_rx_pic,
		video_dataout => hdmi_rx_data
	);
	
	hdmi_rx_clk <= hdmi_in_clk;
	
	process(hdmi_in_clk)
	begin
        if rising_edge(hdmi_in_clk) then	  
            hdmi_in_fsync_r <= hdmi_in_fsync;
        end if;
	end process;
	
    process(hdmi_in_clk)
    begin
        if rising_edge(hdmi_in_clk) then      
            if hdmi_in_fsync='0' then
                de_count <= (others=>'0');
            else
                de_count <= de_count + 1;
            end if;         
        end if;
    end process;
  
    process(hdmi_in_clk)
    begin
        if rising_edge(hdmi_in_clk) then      
            if hdmi_in_fsync='0' and hdmi_in_fsync_r='1' then
                if de_count=2048 then
                    is_smpte_24p <= '1';
                else
                    is_smpte_24p <= '0';
                end if;
            end if;         
        end if;
    end process;  
	      
END rtl;