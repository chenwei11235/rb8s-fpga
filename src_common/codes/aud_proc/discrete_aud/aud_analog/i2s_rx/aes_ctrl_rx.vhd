--------------------------------------------------------------------------------
-------------------------------------------------------------------------------- 
-- Copyright (c) 2008 Dayang Technology Development Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--    
-- Vendor  : Dayang 
-- Author  : QiXiaoxuan, Hardware Development, Dayang, Inc.
-- Filename: aes_ctrl_rx.vhd
-- Date Last Modified: 2008-4-23 11:35
-- Date Created      : 2008-4-23
--
--------------------------------------------------------------------------------
-- Revision History: 
-- Vision : 1.0     Data :2008-4-23 11:35    Author: Qixiaoxuan            
-- Description : Initial release of aes_ctrl_rx.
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


ENTITY aes_ctrl_rx IS
	GENERIC	(
		AUD_BITS_WIDTH			:	integer	RANGE 24 TO 64	:= 24;
		SHIFT_CNT_WIDTH		:	integer	RANGE	5	TO	6	:=	5	
	);

	PORT	(
	
		reset_n		:	IN		std_logic;
		
		sclk			:	IN		std_logic;
		lrck			:	IN		std_logic;
		lrck_start	:	IN		std_logic;
		
		shift_en		:	OUT	std_logic;
		l_load		:	OUT	std_logic;
		r_load		:	OUT	std_logic
	
	);
END aes_ctrl_rx;

ARCHITECTURE rtl of aes_ctrl_rx IS

--signals
	SIGNAL	shift_cnt		:	std_logic_vector(SHIFT_CNT_WIDTH-1 DOWNTO 0);
	SIGNAL	vector_all_0	:	std_logic_vector(SHIFT_CNT_WIDTH-1 DOWNTO 0);
	SIGNAL	shift_en_tmp	:	std_logic;
--

BEGIN

	vector_all_0 <= (OTHERS=> '0');
	
-- shift_en logic
	PROCESS(sclk, reset_n)
	BEGIN
		IF reset_n = '0' THEN
			shift_en_tmp <= '0';
		ELSIF sclk'event AND sclk = '1' THEN
			IF	lrck_start = '1' THEN
				shift_en_tmp <= '1';
			ELSIF	shift_cnt = (AUD_BITS_WIDTH-1) THEN ----shift_cnt = 23
				shift_en_tmp <= '0';
			ELSE
				shift_en_tmp <= shift_en_tmp;
			END IF;
		END IF;
	END PROCESS;
-- shift_en logic end	
	
-- shift_cnt logic	
	PROCESS(sclk, reset_n)
	BEGIN
		IF	reset_n = '0' THEN
			shift_cnt <= vector_all_0;
		ELSIF	sclk'event AND sclk = '1' THEN
			IF shift_en_tmp = '1' THEN
				shift_cnt <= shift_cnt + 1;
			ELSE
				shift_cnt <= vector_all_0;
			END IF;
		END IF;
	END PROCESS;
-- shift_cnt logic end

	l_load <= lrck_start AND lrck;
	r_load <= lrck_start AND (NOT lrck);
	shift_en <= shift_en_tmp;

END rtl;