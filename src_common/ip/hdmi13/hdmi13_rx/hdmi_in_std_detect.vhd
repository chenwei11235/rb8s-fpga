-----------------------------------------------------------------------------------------
-- . 
-----------------------------------------------------------------------------------------
-- Rev  Author      Date            Changes
-- ---- ------      ---------- ---------------------------------------------------
-- 1.0  XX          20XX/XX/XX  Initial Version
-- 1.1  KZ          2017/08/21  Support 1080p/23,24,25,29,30 format
--                              Add port vid_std_4k to distinguish 1080p and UHD
-----------------------------------------------------------------------------------------

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY hdmi_in_std_detect IS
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
END hdmi_in_std_detect;

ARCHITECTURE rtl OF hdmi_in_std_detect IS
	
	FUNCTION "+"(L: std_logic_vector; R: integer) RETURN std_logic_vector IS
  VARIABLE result  : std_logic_vector (L'range);
  BEGIN
  result := unsigned(L) + R;
  RETURN std_logic_vector(result);
  END;
	
	SIGNAL hundred_us_toggle_d1       : std_logic;
  SIGNAL us_pulse                   : std_logic;

  SIGNAL ms_counter                 : std_logic_vector(9 DOWNTO 0);
  SIGNAL ms_pulse                   : std_logic;

  SIGNAL hs_counter                 : std_logic_vector(2 DOWNTO 0);
  SIGNAL hs_pulse                   : std_logic;

  SIGNAL timeout_count              : std_logic_vector(3 DOWNTO 0);
  SIGNAL timeout                    : std_logic;
  SIGNAL timeout_dly                : std_logic;
  
	
	SIGNAL hsync_r                    : std_logic;
	SIGNAL hsync_rr                   : std_logic;
	SIGNAL hsync_rrr                  : std_logic;
	SIGNAL hsync_rising_edge          : std_logic;
	
	SIGNAL vsync_r                    : std_logic;
	SIGNAL vsync_rr                   : std_logic;
	SIGNAL vsync_rrr                  : std_logic;
	SIGNAL vsync_rising_edge          : std_logic;
	
  SIGNAL frm_line_count             : std_logic_vector(11 DOWNTO 0);
  SIGNAL frm_line_store             : std_logic_vector(11 DOWNTO 0);
  
  SIGNAL tim_line_count             : std_logic_vector(15 DOWNTO 0);
  SIGNAL tim_line_store             : std_logic_vector(15 DOWNTO 0);

  SIGNAL std_detected               : std_logic_vector(5 DOWNTO 0);
  SIGNAL std_detected_r             : std_logic_vector(5 DOWNTO 0);
  SIGNAL std_detected_rr            : std_logic_vector(5 DOWNTO 0);
  	
  SIGNAL delay                      : std_logic_vector(1 DOWNTO 0);
  
  
  attribute keep : string;
  attribute keep of hs_pulse : signal is "true"; 
  attribute keep of timeout : signal is "true"; 
  attribute keep of hsync_rising_edge : signal is "true"; 
  attribute keep of vsync_rising_edge : signal is "true"; 
  attribute keep of frm_line_count : signal is "true"; 
  attribute keep of frm_line_store : signal is "true"; 
  attribute keep of tim_line_count : signal is "true"; 
  attribute keep of tim_line_store : signal is "true"; 
  attribute keep of std_detected : signal is "true"; 
	
BEGIN
	
	-----------------------------------------------------------------------------
  -- CREATE THE EXTERNAL TIMING TOGGLE
  -----------------------------------------------------------------------------
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      hundred_us_toggle_d1 <= hundred_us_toggle;
      
      IF hundred_us_toggle /= hundred_us_toggle_d1 THEN
        us_pulse <= '1';
      ELSE
        us_pulse <= '0';
      END IF;

    END IF;
  END PROCESS;

  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF (fix_reset_n = '0') THEN
        ms_counter <= (OTHERS => '0');
        ms_pulse <= '0';
      ELSIF us_pulse = '1' THEN
        IF ms_counter = "1111100111" THEN
          ms_counter <= (OTHERS => '0');
          ms_pulse <= '1';
        ELSE
          ms_counter <= ms_counter + 1;
          ms_pulse <= '0';
        END IF;
      ELSE
        ms_pulse <= '0';
      END IF;

    END IF;
  END PROCESS;

  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF (fix_reset_n = '0') THEN
        hs_counter <= (OTHERS => '0');
        hs_pulse <= '0';
      ELSIF ms_pulse = '1' THEN
        IF hs_counter = "100" THEN
          hs_counter <= (OTHERS => '0');
          hs_pulse <= '1';
        ELSE
          hs_counter <= hs_counter + 1;
          hs_pulse <= '0';
        END IF;
      ELSE
        hs_pulse <= '0';
      END IF;

    END IF;
  END PROCESS;

  -----------------------------------------------------------------------------
  -- CONTROLLING TIMER
  -----------------------------------------------------------------------------
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF fix_reset_n = '0' THEN
        timeout_count <= (OTHERS => '0');
      ELSIF ms_pulse = '1' THEN
        timeout_count <= timeout_count + 1;
      END IF;

    END IF;
  END PROCESS;

  -- timeout is 16 * 100ms per channel
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF conv_integer(signed(timeout_count)) = -1 AND ms_pulse = '1' THEN
        timeout <= '1';
      ELSE
        timeout <= '0';
      END IF;

    END IF;
  END PROCESS;
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      timeout_dly <= timeout;
    END IF;
  END PROCESS;
  
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
    	hsync_r <= hsync_in;
    	hsync_rr <= hsync_r;
    	hsync_rrr <= hsync_rr;

    END IF;
  END PROCESS;
	
	hsync_rising_edge <= (NOT hsync_rrr) AND hsync_rr;
		
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
    	vsync_r <= vsync_in;
    	vsync_rr <= vsync_r;
    	vsync_rrr <= vsync_rr;

    END IF;
  END PROCESS;
	
	vsync_rising_edge <= (NOT vsync_rrr) AND vsync_rr;
		
	-----------------------------------------------------------------------------
  -- COUNT LINES PER PICTURE
  -----------------------------------------------------------------------------
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF vsync_rising_edge = '1' THEN
        frm_line_count <= (OTHERS => '0');
        frm_line_store <= frm_line_count;
      ELSIF hsync_rising_edge = '1' AND frm_line_count /= "111111111111" THEN
        frm_line_count <= frm_line_count + 1;
      END IF;

    END IF;
  END PROCESS;

  -----------------------------------------------------------------------------
  -- COUNT LINES PER HALF SECOND
  -----------------------------------------------------------------------------
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF hs_pulse = '1' THEN
        tim_line_count <= (OTHERS => '0');
        tim_line_store <= tim_line_count;
      ELSIF hsync_rising_edge = '1' THEN               --  AND tim_line_count /= X"FFFF" THEN
        tim_line_count <= tim_line_count + 1;
      END IF;

    END IF;
  END PROCESS;
  
  -----------------------------------------------------------------------------
  -- CHOOSE WHICH STANDARD
  -----------------------------------------------------------------------------
  -- PAL      : 000001; 
  -- NTSC     : 000010;
  -- 1080I/50 : 000100; 1080I/59 : 000101; 1080I/60 : 000110;
  -- 720P/50  : 001000; 720P/59  : 001001; 720P/60  : 001010;
  -- 1080P/50 : 010000; 1080P/59 : 010001; 1080P/60 : 010010;
  -- 1080P/23 : 100001; 1080P/24 : 100010; 1080P/25 : 100100; 1080P/29 : 101000; 1080P/30 : 110000; (vid_std_4k='0')
  -- 4K/23p   : 100001; 4K/24p   : 100010; 4K/25p   : 100100; 4K/29p   : 101000; 4K/30p   : 110000; (vid_std_4k='1')
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF fix_reset_n = '0' THEN
        vid_std_4k  <= '0';
        std_detected <= "000000";
        
      ELSIF frm_line_store(11 DOWNTO 6) = "000011" THEN
      	vid_std_4k  <= '0';
      	IF tim_line_store(14 DOWNTO 10) = "00111" THEN                                        -- 2008.4.28. cyd modify  
          std_detected <= "000000";
        ELSE
        	std_detected <= "000000";
        END IF;
        
      ELSIF frm_line_store(11 DOWNTO 6) = "000100" THEN
      	vid_std_4k  <= '0';
      	IF frm_line_store(5 DOWNTO 4) = "00" AND  tim_line_store(14 DOWNTO 10) = "00111" THEN -- 2008.4.28. cyd modify
      		std_detected <= "000010";
      	ELSIF  tim_line_store(14 DOWNTO 10) = "00111" THEN                                    -- 2008.4.28. cyd modify
      		std_detected <= "000001";
      	ELSE
      		std_detected <= "000000";
      	END IF;
        
      ELSIF frm_line_store(11 DOWNTO 7) = "01000" THEN
        vid_std_4k  <= '0';
        IF tim_line_store(15 DOWNTO 6) = "1000001111" OR tim_line_store(15 DOWNTO 6) = "1000010000" THEN
          std_detected <= "010010";                                  --1080P60
        ELSIF tim_line_store(15 DOWNTO 7) = "100000111" THEN
          std_detected <= "010001";                                  --1080P59
        ELSIF tim_line_store(15 DOWNTO 7) = "011011011" OR tim_line_store(15 DOWNTO 7) = "011011100"THEN
          std_detected <= "010000";                                  --1080P50
        ELSIF tim_line_store(15 DOWNTO 4) = "001101001010" OR (tim_line_store(15 DOWNTO 4) = "001101001011" AND tim_line_store(3 downto 2)="00") THEN 
          std_detected <= "100001";                                 --1080P/23, expected: 13486.5 -- 13472 ~ 13491
        ELSIF (tim_line_store(15 DOWNTO 4) = "001101001011" AND tim_line_store(3 downto 2)/="00") OR tim_line_store(15 DOWNTO 4) = "001101001100" THEN
          std_detected <= "100010";                                 --1080P/24, expected: 13500 -- 13492 ~ 13519
        ELSIF tim_line_store(15 DOWNTO 5) = "00110110111" THEN
          std_detected <= "100100";                                 --1080P/25, expected: 14062.5 -- 14048 ~ 14079
        ELSIF tim_line_store(15 DOWNTO 5) = "01000001110" THEN
          std_detected <= "101000";                                 --1080P/29, expected: 16858.1 -- 16832 ~ 16863
        ELSIF tim_line_store(15 DOWNTO 5) = "01000001111" THEN
          std_detected <= "110000";                                 --1080P/30, expected: 16875 -- 16864 ~ 16895
        ELSE
          std_detected <= "000000";
        END IF;
        	
      ELSIF frm_line_store(11 DOWNTO 7) = "00101" THEN
        vid_std_4k  <= '0';
        IF tim_line_store(15 DOWNTO 5) = "01010111111" OR tim_line_store(15 DOWNTO 3) = "0101011111011" OR tim_line_store(15 DOWNTO 6) = "0101100000" THEN
          std_detected <= "001010";                                 --720P60
        ELSIF tim_line_store(15 DOWNTO 5) = "01010111110" THEN
          std_detected <= "001001";                                 --720P59
        ELSIF tim_line_store(15 DOWNTO 7) = "010010010" THEN
          std_detected <= "001000";                                 --720P50
        ELSE
          std_detected <= "000000";
        END IF;
        	
      ELSIF frm_line_store(11 DOWNTO 7) = "00100" THEN
        vid_std_4k  <= '0';
        IF tim_line_store(15 DOWNTO 5) = "01000001111" THEN
          std_detected <= "000110";                                 --1080I60
        ELSIF tim_line_store(15 DOWNTO 6) = "0100000111" THEN
          std_detected <= "000101";                                 --1080I59
        ELSIF tim_line_store(15 DOWNTO 6) = "0011011011" THEN
          std_detected <= "000100";                                 --1080I50
        ELSE
          std_detected <= "000000";
        END IF;

      ELSIF frm_line_store(11 DOWNTO 7) = "10001" THEN
        vid_std_4k  <= '1';
        IF tim_line_store(15 DOWNTO 5) = "01101001010" OR tim_line_store(15 DOWNTO 4) = "011010010110" THEN
          std_detected <= "100001";                                 --4k 23p
        ELSIF tim_line_store(15 DOWNTO 5) = "01101001011" THEN
          std_detected <= "100010";                                 --4k 24p
        ELSIF tim_line_store(15 DOWNTO 8) = "01101101" THEN
          std_detected <= "100100";                                 --4k 25p
        ELSIF tim_line_store(15 DOWNTO 6) = "1000001110" THEN
          std_detected <= "101000";                                 --4k 29p
        ELSIF tim_line_store(15 DOWNTO 6) = "1000001111" THEN
          std_detected <= "110000";                                 --4k 30p
        ELSE
          std_detected <= "000000";
        END IF;
        	
      ELSE
        vid_std_4k  <= '0';
        std_detected <= "000000";
      END IF;

    END IF;
  END PROCESS;
  
  -----------------------------------------------------------------------------
  -- STORE STANDARD DETECTED
  -----------------------------------------------------------------------------
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF fix_reset_n = '0' THEN
        std_detected_r <= "000000";
        std_detected_rr <= "000000"; 
      ELSIF timeout = '1' THEN
        std_detected_r <= std_detected;
        std_detected_rr <= std_detected_r;
      END IF;

    END IF;
  END PROCESS;
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      vid_std_out <= std_detected_r;
      
    END IF;
  END PROCESS;
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
      IF fix_reset_n = '0' THEN
      	delay <= (OTHERS => '0');
      ELSIF std_detected_r /= std_detected THEN
      	delay <= (OTHERS => '0');
      ELSIF delay /= "11" AND ms_pulse = '1' THEN
      	delay <= delay + 1;
      END IF;
      
    END IF;
  END PROCESS;
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
    	IF delay /= "11" THEN
    		vid_in_locked <= '0';
    	ELSIF std_detected_r = "000000" THEN
        vid_in_locked <= '0';
      ELSE
        vid_in_locked <= '1';
    END IF;
    END IF;
  END PROCESS;
  
  PROCESS(fix_clk)
  BEGIN
    IF RISING_EDGE(fix_clk) THEN
    	IF fix_reset_n = '0' THEN
    		vid_std_changed <= '0';
    	ELSIF timeout_dly = '1' AND std_detected_rr /= std_detected_r THEN
    		vid_std_changed <= '1';
    	ELSE
    		vid_std_changed <= '0';
    	END IF;
    		
    END IF;
  END PROCESS;
 
END rtl;
