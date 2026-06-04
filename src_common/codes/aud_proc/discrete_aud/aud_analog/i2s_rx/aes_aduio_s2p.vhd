--------------------------------------------------------------------------------
-------------------------------------------------------------------------------- 
-- Copyright (c) 2008 Dayang Technology Development Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--    
-- Vendor  : Dayang 
-- Author  : QiXiaoxuan, Hardware Development, Dayang, Inc.
-- Filename: aes_audio_s2p.vhd
-- Date Last Modified: 2008-4-23 11:35
-- Date Created      : 2008-4-23
--
--------------------------------------------------------------------------------
-- Revision History: 
-- Vision : 1.0     Data :2008-4-23 11:35    Author: Qixiaoxuan            
-- Description : Initial release of aes_audio_s2p.
--
--------------------------------------------------------------------------------
-- Function Note :
-- 
--------------------------------------------------------------------------------
-- Other Note :
-- 
--------------------------------------------------------------------------------

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_arith.ALL;
USE ieee.std_logic_unsigned.all;

Library UNIMACRO;
use UNIMACRO.vcomponents.all;


ENTITY aes_audio_s2p IS
	GENERIC	(
		AUD_BITS_WIDTH				:	integer	RANGE 24 TO 64	:= 24
	);

	PORT	(
	
		reset_n		:	IN		std_logic;
		conv_sig	:	IN		std_logic;--'1': convert from 22dBu to 24dBu; '0': no convert
		
		sclk			:	IN		std_logic;
		sd_in			:	IN		std_logic;
		shift_en		:	IN		std_logic;
		l_load		:	IN		std_logic;
		r_load		:	IN		std_logic;
		
		l_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
		r_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0)
	
	);
END aes_audio_s2p;

ARCHITECTURE rtl of aes_audio_s2p IS

--signals
	SIGNAL	vector_all_0	:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	shift_reg		:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	
	SIGNAL  l_data_int : std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL  r_data_int : std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);	
	
	signal mult_a_int1  : std_logic_vector(23 downto 0);
	signal mult_b_int1  : std_logic_vector(17 downto 0);
	
	signal l_data_mult_out   : std_logic_vector(41 downto 0);
	
	signal mult_a_int2  : std_logic_vector(23 downto 0);
	signal mult_b_int2  : std_logic_vector(17 downto 0);
	
	signal r_data_mult_out   : std_logic_vector(41 downto 0);

--

BEGIN

	vector_all_0 <= (OTHERS=>'0');

-- shift_reg logic
	PROCESS(sclk, reset_n)
	BEGIN
		IF reset_n = '0' THEN
			shift_reg <= vector_all_0;
		ELSIF	sclk'event AND sclk = '1' THEN
			IF shift_en = '1' THEN
				shift_reg <= shift_reg(AUD_BITS_WIDTH-2 DOWNTO 0) & sd_in;
			ELSE
				shift_reg <= shift_reg;
			END IF;
		END IF;
	END PROCESS;
-- shift_reg logic end

-- load logic
	PROCESS(sclk, reset_n)
	BEGIN
		IF reset_n = '0' THEN
			l_data_int <= vector_all_0;
		ELSIF sclk'event AND sclk = '1' THEN
			IF l_load = '1' THEN
				l_data_int <= shift_reg;
			END IF;
		END IF;
	END PROCESS;
	
	PROCESS(sclk, reset_n)
	BEGIN
		IF reset_n = '0' THEN
			r_data_int <= vector_all_0;
		ELSIF sclk'event AND sclk = '1' THEN
			IF r_load = '1' THEN
				r_data_int <= shift_reg;
			END IF;
		END IF;
	END PROCESS;
-- load logic end

   u_mult_l : MULT_MACRO
   generic map (
      DEVICE => "7SERIES",    -- Target Device: "VIRTEX5", "7SERIES", "SPARTAN6" 
      LATENCY => 1,           -- Desired clock cycle latency, 0-4
      WIDTH_A => 24,          -- Multiplier A-input bus width, 1-25 
      WIDTH_B => 18)          -- Multiplier B-input bus width, 1-18
   port map (
      P    => l_data_mult_out,  -- Multiplier ouput bus, width determined by WIDTH_P generic 
      A    => mult_a_int1,      -- Multiplier input A bus, width determined by WIDTH_A generic 
      B    => mult_b_int1,      -- Multiplier input B bus, width determined by WIDTH_B generic 
      CE   => l_load,           -- 1-bit active high input clock enable
      CLK  => sclk,             -- 1-bit positive edge clock input
      RST  => '0'                -- 1-bit input active high reset
   );
   
   mult_a_int1 <= X"65ACA2" WHEN l_data_int(23)='0' AND l_data_int(23 DOWNTO 0)>=X"65ACA0" AND conv_sig = '1' ELSE
                  X"9A535F" WHEN l_data_int(23)='1' AND l_data_int(23 DOWNTO 0)<=X"9A535F" AND conv_sig = '1' ELSE
                  l_data_int;
                  
   mult_b_int1 <= "010100" & "001001" & "001000" WHEN conv_sig = '1' ELSE --0x14248:(12.277/9.752)*(2^16)
						      "010000" & "000000" & "000000"; -- 2^16
						    
	l_data <= l_data_mult_out(39 DOWNTO 16);
						      
   u_mult_r : MULT_MACRO
   generic map (
      DEVICE => "7SERIES",    -- Target Device: "VIRTEX5", "7SERIES", "SPARTAN6" 
      LATENCY => 1,           -- Desired clock cycle latency, 0-4
      WIDTH_A => 24,          -- Multiplier A-input bus width, 1-25 
      WIDTH_B => 18)          -- Multiplier B-input bus width, 1-18
   port map (
      P    => r_data_mult_out,  -- Multiplier ouput bus, width determined by WIDTH_P generic 
      A    => mult_a_int2,      -- Multiplier input A bus, width determined by WIDTH_A generic 
      B    => mult_b_int2,      -- Multiplier input B bus, width determined by WIDTH_B generic 
      CE   => r_load,           -- 1-bit active high input clock enable
      CLK  => sclk,             -- 1-bit positive edge clock input
      RST  => '0'                -- 1-bit input active high reset
   );
   
   mult_a_int2 <= X"65ACA2" WHEN r_data_int(23)='0' AND r_data_int(23 DOWNTO 0)>=X"65ACA0" AND conv_sig = '1' ELSE
                  X"9A535F" WHEN r_data_int(23)='1' AND r_data_int(23 DOWNTO 0)<=X"9A535F" AND conv_sig = '1' ELSE
                  r_data_int;
                  
   mult_b_int2 <= mult_b_int1;
						    
	 r_data <= r_data_mult_out(39 DOWNTO 16);
	
END rtl;