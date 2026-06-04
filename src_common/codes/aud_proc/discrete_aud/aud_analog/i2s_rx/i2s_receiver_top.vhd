--------------------------------------------------------------------------------
-------------------------------------------------------------------------------- 
-- Copyright (c) 2008 Dayang Technology Development Inc. 
-- All Rights Reserved 
-------------------------------------------------------------------------------- 
--    
-- Vendor  : Dayang 
-- Author  : QiXiaoxuan, Hardware Development, Dayang, Inc.
-- Filename: aes_receiver_top.vhd
-- Date Last Modified: 2008-4-23 11:32
-- Date Created      : 2008-4-23
--
--------------------------------------------------------------------------------
-- Revision History: 
-- Vision : 1.0     Data :2008-4-23 11:32    Author: Qixiaoxuan            
-- Description : Initial release of aes_receiver_top.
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


ENTITY i2s_receiver_top IS
	GENERIC (
		AUD_BITS_WIDTH			:	integer	RANGE 24 TO 64	:= 24;
		INNER_BITS_WIDTH		:	integer	RANGE	32 TO 72	:= 32;
		SHIFT_CNT_WIDTH			:	integer	RANGE	5	TO	6	:=	5
   );
	PORT	(
		
		reset_n		:	IN		std_logic;
		
	-- interface with 8416

		sd_in1		:	IN		std_logic;	--	I2S data from the 1st 8416
		sd_in2		:	IN		std_logic;	--	I2S data from the 2nd 8416
		sd_in3		:	IN		std_logic;	--	I2S data from the 3rd 8416
		sd_in4		:	IN		std_logic;	--	I2S data from the 4th 8416
	
	-- clocks in
		sclk		:	IN		std_logic;	--	3.072MHz 
		lrck		:	IN		std_logic;	--	48KHz
		lrck_start	:	IN		std_logic;	--	lrck toggle identifier
		conv_sig	:	IN		std_logic;--'1': convert from 22dBu to 24dBu; '0': no convert

		
	-- interface with audio decoder
		ch1_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch2_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch3_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch4_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch5_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch6_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch7_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		ch8_data_o				:	OUT	std_logic_vector(INNER_BITS_WIDTH-1 DOWNTO 0);
		chx_data_valid_out	:	OUT	std_logic;
		
		rmck1_valid					:	IN	std_logic;
		rmck2_valid					:	IN	std_logic;
		rmck3_valid					:	IN	std_logic;
		rmck4_valid					:	IN	std_logic			
	
	);
END i2s_receiver_top;

ARCHITECTURE rtl of i2s_receiver_top IS

	COMPONENT	aes_ctrl_rx
		GENERIC (
  		   AUD_BITS_WIDTH		:	integer RANGE 24  TO 64;
  		   SHIFT_CNT_WIDTH	:	integer RANGE	5	TO	6
      );
		PORT	(
			reset_n		:	IN		std_logic;
		
			sclk		:	IN		std_logic;
			lrck		:	IN		std_logic;
			lrck_start	:	IN		std_logic;
		
			shift_en	:	OUT	std_logic;
			l_load		:	OUT	std_logic;
			r_load		:	OUT	std_logic
		);
	END COMPONENT;
	
	
	COMPONENT	aes_audio_s2p
		GENERIC (
    	  AUD_BITS_WIDTH		:	integer RANGE 24 TO 64
      );
		PORT	(
			reset_n		:	IN		std_logic;
		
			sclk		:	IN		std_logic;
			sd_in		:	IN		std_logic;
			shift_en	:	IN		std_logic;
			l_load		:	IN		std_logic;
			r_load		:	IN		std_logic;
			conv_sig	:	IN		std_logic;--'1': convert from 22dBu to 24dBu; '0': no convert
		
			l_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
			r_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0)
		
		);
		
	END COMPONENT;
--signals

	SIGNAL	shift_en			:	std_logic;
	SIGNAL	l_load			    :	std_logic;
	SIGNAL	r_load			    :	std_logic;
	SIGNAL	l_data_1			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	r_data_1			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	l_data_2			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	r_data_2			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	l_data_3			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	r_data_3			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	l_data_4			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	r_data_4			:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
	SIGNAL	add_zero			:	std_logic_vector((INNER_BITS_WIDTH - AUD_BITS_WIDTH - 5) DOWNTO 0);	
--

BEGIN

	add_zero	  <= (OTHERS => '0');

	u_aes_ctrl_rx	:	aes_ctrl_rx
	GENERIC MAP	(
		AUD_BITS_WIDTH    => AUD_BITS_WIDTH,
		SHIFT_CNT_WIDTH	  => SHIFT_CNT_WIDTH
				)
	PORT MAP (
		reset_n           => reset_n,
		
		sclk			  => sclk,
		lrck			  => lrck,
		lrck_start	      => lrck_start,
		
		shift_en		  => shift_en,
		l_load		      => l_load,
		r_load		      => r_load
	);

	u_aes_aduio_s2p_1	:	aes_audio_s2p
	GENERIC MAP	(
		AUD_BITS_WIDTH		=> AUD_BITS_WIDTH
				)
	PORT MAP (
		reset_n		=>	reset_n,
		
		sclk		=>	sclk,
		sd_in		=>	sd_in1,
		shift_en	=>	shift_en,
		l_load		=>	l_load,
		r_load		=>	r_load,
		conv_sig	=>	conv_sig,
		
		l_data		=>	l_data_1,
		r_data		=>	r_data_1
	);
	
	u_aes_aduio_s2p_2	:	aes_audio_s2p
	GENERIC MAP	(
		AUD_BITS_WIDTH		=> AUD_BITS_WIDTH
				)
	PORT MAP (
		reset_n		=>	reset_n,
		
		sclk		=>	sclk,
		sd_in		=>	sd_in2,
		shift_en	=>	shift_en,
		l_load		=>	l_load,
		r_load		=>	r_load,
		conv_sig	=>	conv_sig,

		l_data		=>	l_data_2,
		r_data		=>	r_data_2
	);
	
	u_aes_aduio_s2p_3	:	aes_audio_s2p
	GENERIC MAP	(
		AUD_BITS_WIDTH		=> AUD_BITS_WIDTH
				)
	PORT MAP (
		reset_n		=>	reset_n,

		sclk		=>	sclk,
		sd_in		=>	sd_in3,
		shift_en	=>	shift_en,
		l_load		=>	l_load,
		r_load		=>	r_load,
		conv_sig	=>	conv_sig,
		
		l_data		=>	l_data_3,
		r_data		=>	r_data_3
	);

	u_aes_aduio_s2p_4	:	aes_audio_s2p
	GENERIC MAP	(
		AUD_BITS_WIDTH		=> AUD_BITS_WIDTH
				)
	PORT MAP (
		reset_n		=>	reset_n,
		
		sclk		=>	sclk,
		sd_in		=>	sd_in4,
		shift_en	=>	shift_en,
		l_load		=>	l_load,
		r_load		=>	r_load,
		conv_sig	=>	conv_sig,
		
		l_data		=>	l_data_4,
		r_data		=>	r_data_4
	);

	ch1_data_o	<=	l_data_1 & add_zero & "0000"	WHEN	rmck1_valid = '1' ELSE	(OTHERS => '0');
	ch2_data_o	<=	r_data_1 & add_zero & "0001"	WHEN	rmck1_valid = '1' ELSE	(OTHERS => '0');
	ch3_data_o	<=	l_data_2 & add_zero & "0100"	WHEN	rmck2_valid = '1' ELSE	(OTHERS => '0');
	ch4_data_o	<=	r_data_2 & add_zero & "0101"	WHEN	rmck2_valid = '1' ELSE	(OTHERS => '0');
	ch5_data_o	<=	l_data_3 & add_zero & "1000"	WHEN	rmck3_valid = '1' ELSE	(OTHERS => '0');
	ch6_data_o	<=	r_data_3 & add_zero & "1001"	WHEN	rmck3_valid = '1' ELSE	(OTHERS => '0');
	ch7_data_o	<=	l_data_4 & add_zero & "1100"	WHEN	rmck4_valid = '1' ELSE	(OTHERS => '0');
	ch8_data_o	<=	r_data_4 & add_zero & "1101"	WHEN	rmck4_valid = '1' ELSE	(OTHERS => '0');
	
	PROCESS(sclk, reset_n)
	BEGIN
		IF reset_n = '0' THEN
			chx_data_valid_out <= '0';
		ELSIF	sclk'event AND sclk = '1' THEN
			chx_data_valid_out <= r_load;
		END IF;		
	END PROCESS;

END rtl;