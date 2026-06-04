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

library UNISIM;
use UNISIM.VComponents.all;

ENTITY aes_audio_s2p IS
	GENERIC	(
		AUD_BITS_WIDTH				:	integer	RANGE 24 TO 64	:= 24
	);

	PORT	(
	
		reset_n		:	IN		std_logic;
		
		sclk			:	IN		std_logic;
		sd_in			:	IN		std_logic;
		shift_en		:	IN		std_logic;
		l_load		:	IN		std_logic;
		r_load		:	IN		std_logic;
		conv_sig	:	IN		std_logic;--'1': convert from 22dBu to 24dBu; '0': no convert
		
		l_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
		r_data		:	OUT	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0)
	
	);
END aes_audio_s2p;

ARCHITECTURE rtl of aes_audio_s2p IS

--signals
	SIGNAL	vector_all_0	:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);
--	SIGNAL	shift_reg		:	std_logic_vector(AUD_BITS_WIDTH-1 DOWNTO 0);

	signal	zeros		:	std_logic_vector(30-AUD_BITS_WIDTH-2 DOWNTO 0);

	
	signal  p_sig0	: std_logic_vector(47 downto 0);	
	signal  p_sig2	: std_logic_vector(47 downto 0);	
	signal	p_sig1	:	std_logic_vector(47 downto 0);
	signal	a_int0	:	std_logic_vector(29 DOWNTO 0);
	signal	a_int1	:	std_logic_vector(29 DOWNTO 0);
	signal	a_int2	:	std_logic_vector(29 DOWNTO 0);
	signal	b_int0	:	std_logic_vector(17 DOWNTO 0);
	signal	b_int2	:	std_logic_vector(17 DOWNTO 0);
	signal	c_int1	:	std_logic_vector(47 downto 0);
	
	signal	data_conv	:	std_logic_vector(23 DOWNTO 0);
	
	signal	data_load		:	std_logic;	
	signal	rst			:	std_logic;
	
	signal	shift_en_dly	:	std_logic;
	signal	shift_en_fall	:	std_logic;
	
--

BEGIN

	vector_all_0 <= (OTHERS=>'0');
				 zeros <= (OTHERS=>'0');
	
---- shift_reg logic
--	PROCESS(sclk, reset_n)
--	BEGIN
--		IF reset_n = '0' THEN
--			shift_reg <= vector_all_0;
--		ELSIF	sclk'event AND sclk = '1' THEN
--			IF shift_en = '1' THEN
--				shift_reg <= shift_reg(AUD_BITS_WIDTH-2 DOWNTO 0) & sd_in;
--			ELSE
--				shift_reg <= shift_reg;
--			END IF;
--		END IF;
--	END PROCESS;
---- shift_reg logic end
--
---- load logic
--	PROCESS(sclk, reset_n)
--	BEGIN
--		IF reset_n = '0' THEN
--			l_data <= vector_all_0;
--		ELSIF sclk'event AND sclk = '1' THEN
--			IF l_load = '1' THEN
--				l_data <= shift_reg;
--			END IF;
--		END IF;
--	END PROCESS;
--	
--	PROCESS(sclk, reset_n)
--	BEGIN
--		IF reset_n = '0' THEN
--			r_data <= vector_all_0;
--		ELSIF sclk'event AND sclk = '1' THEN
--			IF r_load = '1' THEN
--				r_data <= shift_reg;
--			END IF;
--		END IF;
--	END PROCESS;
---- load logic end

		rst	 <= (not reset_n);
	a_int0 <= zeros & p_sig0(AUD_BITS_WIDTH DOWNTO 1) & sd_in;
	b_int0 <= "000000"&"000000"&"000010";

	DSP48E_inst0 : DSP48E
			generic map(
				AREG 							=> 0,
				ACASCREG 					=> 0,
				BREG 							=> 0,
				BCASCREG 					=> 0,
				CREG 							=> 0,
				MREG 							=> 1,
				PREG 							=> 0,
				OPMODEREG 				=> 0,
				ALUMODEREG 				=> 0,
				CARRYINREG 				=> 0,	
				MULTCARRYINREG 		=> 0,
				CARRYINSELREG 		=> 0,
				A_INPUT 					=> "DIRECT",
				B_INPUT 					=> "DIRECT",
				USE_MULT 					=> "MULT_S",
				USE_SIMD 					=> "ONE48",		
				PATTERN 					=> X"000000000000",
				MASK 							=> X"3FFFFFFFFFFF",	
				SEL_PATTERN 			=> "PATTERN",
				SEL_MASK  				=> "MASK",
				SEL_ROUNDING_MASK => "SEL_MASK",
				AUTORESET_PATTERN_DETECT_OPTINV => "MATCH",
				AUTORESET_PATTERN_DETECT => FALSE,
				USE_PATTERN_DETECT => "NO_PATDET"				
			)
			port map(
				A 						=> a_int0,
				B 						=> b_int0,
				C 						=> (OTHERS => '0'), 
				OPMODE 				=> "0000101",--op_mode,--
				ALUMODE				=> X"0",
				CARRYIN				=> '0',
				CARRYINSEL 		=> "000",
				
				CEA1					=> '0',
				CEA2					=> '0', 
				CEB1					=> '0',
				CEB2					=> '0', 
				CEC						=> '0',
				CEM						=> shift_en,--'1',   
				CEP						=> '0',  
				
				CEALUMODE			=> '0', 
				CECTRL				=> '0', 
				CEMULTCARRYIN	=> '0', 
				CECARRYIN			=> '0',
				
				RSTA					=> rst,
				RSTB					=> rst,
				RSTC					=> rst,
				RSTM					=> rst,
				RSTP					=> rst,
				RSTCTRL				=> rst,
				RSTALLCARRYIN	=> rst,
				RSTALUMODE		=> rst,
				
				CLK						=> sclk,
				
				ACIN					=> (others => '0'),
				BCIN					=> (others => '0'),
				PCIN					=> (others => '0'),
				CARRYCASCIN		=> '0',
				MULTSIGNIN		=> '0',
				
				ACOUT					=> open,
				BCOUT					=> open,
				PCOUT					=> open,
				
				P							=> p_sig0, 
				
				CARRYOUT			=> open,
				CARRYCASCOUT 	=> open,
				MULTSIGNOUT		=> open,
				
				PATTERNDETECT	=> open,
				PATTERNBDETECT=> open,
				
				OVERFLOW			=> open,
				UNDERFLOW			=> open
			);

	data_load <= l_load OR r_load;

--	c_int1(47 DOWNTO 24) <= p_sig0(24 DOWNTO 1) WHEN l_load = '1' ELSE
--													p_sig1(47 DOWNTO 24);
--	c_int1(23 DOWNTO 0)  <= p_sig0(24 DOWNTO 1) WHEN r_load = '1' ELSE
--													p_sig1(23 DOWNTO 0);

	PROCESS(sclk)
	BEGIN
		IF sclk'event AND sclk = '1' THEN
			shift_en_dly <= shift_en;
			shift_en_fall <= shift_en_dly AND (NOT shift_en);
		END IF;
	END PROCESS;		

--		shift_en_fall <= shift_en_dly AND (NOT shift_en);
--	a_int2 <= "000000" & p_sig0(24 DOWNTO 1);
	a_int2 <= sxt(p_sig0(24 DOWNTO 1),30);
	b_int2 <= "010100" & "001001" & "001000" WHEN conv_sig = '1' ELSE --0x14248:(12.277/9.752)*(2^16)
						"010000" & "000000" & "000000"; -- 2^16
	DSP48E_inst2 : DSP48E
			generic map(
				AREG 							=> 0,
				ACASCREG 					=> 0,
				BREG 							=> 0,
				BCASCREG 					=> 0,
				CREG 							=> 0,
				MREG 							=> 1,
				PREG 							=> 0,
				OPMODEREG 				=> 0,
				ALUMODEREG 				=> 0,
				CARRYINREG 				=> 0,	
				MULTCARRYINREG 		=> 0,
				CARRYINSELREG 		=> 0,
				A_INPUT 					=> "DIRECT",
				B_INPUT 					=> "DIRECT",
				USE_MULT 					=> "MULT_S",
				USE_SIMD 					=> "ONE48",		
				PATTERN 					=> X"000000000000",
				MASK 							=> X"3FFFFFFFFFFF",	
				SEL_PATTERN 			=> "PATTERN",
				SEL_MASK  				=> "MASK",
				SEL_ROUNDING_MASK => "SEL_MASK",
				AUTORESET_PATTERN_DETECT_OPTINV => "MATCH",
				AUTORESET_PATTERN_DETECT => FALSE,
				USE_PATTERN_DETECT => "NO_PATDET"				
			)
			port map(
				A 						=> a_int2,
				B 						=> b_int2,
				C 						=> (OTHERS => '0'), 
				OPMODE 				=> "0000101",--op_mode,--
				ALUMODE				=> X"0",
				CARRYIN				=> '0',
				CARRYINSEL 		=> "000",
				
				CEA1					=> '0',
				CEA2					=> '0', 
				CEB1					=> '0',
				CEB2					=> '0', 
				CEC						=> '0',
				CEM						=> shift_en_fall,--'1',   
				CEP						=> '0',  
				
				CEALUMODE			=> '0', 
				CECTRL				=> '0', 
				CEMULTCARRYIN	=> '0', 
				CECARRYIN			=> '0',
				
				RSTA					=> rst,
				RSTB					=> rst,
				RSTC					=> rst,
				RSTM					=> rst,
				RSTP					=> rst,
				RSTCTRL				=> rst,
				RSTALLCARRYIN	=> rst,
				RSTALUMODE		=> rst,
				
				CLK						=> sclk,
				
				ACIN					=> (others => '0'),
				BCIN					=> (others => '0'),
				PCIN					=> (others => '0'),
				CARRYCASCIN		=> '0',
				MULTSIGNIN		=> '0',
				
				ACOUT					=> open,
				BCOUT					=> open,
				PCOUT					=> open,
				
				P							=> p_sig2, 
				
				CARRYOUT			=> open,
				CARRYCASCOUT 	=> open,
				MULTSIGNOUT		=> open,
				
				PATTERNDETECT	=> open,
				PATTERNBDETECT=> open,
				
				OVERFLOW			=> open,
				UNDERFLOW			=> open
			);


--		a_int1 <= p_sig0(24 DOWNTO 1) & "000000";
--		c_int1 <= "000000"&"000000"&"000000"&"000000" & p_sig0(24 DOWNTO 1); 
		
--		data_conv <= p_sig2(39 DOWNTO 16) WHEN conv_sig = '0' ELSE
--								"100000"&"000000"&"000000"&"000000" WHEN (p_sig2(41)='1' AND (CONV_INTEGER(p_sig2(41 DOWNTO 16)) <= 58720256)) ELSE -- <= 26'h3800000
--								"011111"&"111111"&"111111"&"111111" WHEN (p_sig2(41)='1' AND (CONV_INTEGER(p_sig2(41 DOWNTO 16)) >= 8388607)) ELSE  -- >= 26'h07FFFFF
--								p_sig2(39 DOWNTO 16);	
		data_conv <= p_sig2(39 DOWNTO 16);
							 	
		a_int1 <= data_conv & "000000";
		c_int1 <= "000000"&"000000"&"000000"&"000000" & data_conv; 

	DSP48E_inst1 : DSP48E
			generic map(
				AREG 							=> 1,
				ACASCREG 					=> 1,
				BREG 							=> 0,
				BCASCREG 					=> 0,
				CREG 							=> 1,
				MREG 							=> 0,
				PREG 							=> 0,
				OPMODEREG 				=> 0,
				ALUMODEREG 				=> 0,
				CARRYINREG 				=> 0,	
				MULTCARRYINREG 		=> 0,
				CARRYINSELREG 		=> 0,
				A_INPUT 					=> "DIRECT",
				B_INPUT 					=> "DIRECT",
				USE_MULT 					=> "NONE",--"MULT_S",
				USE_SIMD 					=> "ONE48",		
				PATTERN 					=> X"000000000000",
				MASK 							=> X"3FFFFFFFFFFF",	
				SEL_PATTERN 			=> "PATTERN",
				SEL_MASK  				=> "MASK",
				SEL_ROUNDING_MASK => "SEL_MASK",
				AUTORESET_PATTERN_DETECT_OPTINV => "MATCH",
				AUTORESET_PATTERN_DETECT => FALSE,
				USE_PATTERN_DETECT => "NO_PATDET"				
			)
			port map(
				A 						=> a_int1,--(OTHERS => '0'),
				B 						=> (OTHERS => '0'),
				C 						=> c_int1, 
				OPMODE 				=> "0110011",--"0110000",--op_mode,--
				ALUMODE				=> X"0",
				CARRYIN				=> '0',
				CARRYINSEL 		=> "000",
				
				CEA1					=> '0',
				CEA2					=> l_load,--'0', 
				CEB1					=> '0',
				CEB2					=> '0', 
				CEC						=> r_load,--data_load,
				CEM						=> '0',--'1',   
				CEP						=> '0',  
				
				CEALUMODE			=> '0', 
				CECTRL				=> '0', 
				CEMULTCARRYIN	=> '0', 
				CECARRYIN			=> '0',
				
				RSTA					=> rst,
				RSTB					=> rst,
				RSTC					=> rst,
				RSTM					=> rst,
				RSTP					=> rst,
				RSTCTRL				=> rst,
				RSTALLCARRYIN	=> rst,
				RSTALUMODE		=> rst,
				
				CLK						=> sclk,
				
				ACIN					=> (others => '0'),
				BCIN					=> (others => '0'),
				PCIN					=> (others => '0'),
				CARRYCASCIN		=> '0',
				MULTSIGNIN		=> '0',
				
				ACOUT					=> open,
				BCOUT					=> open,
				PCOUT					=> open,
				
				P							=> p_sig1, 
				
				CARRYOUT			=> open,
				CARRYCASCOUT 	=> open,
				MULTSIGNOUT		=> open,
				
				PATTERNDETECT	=> open,
				PATTERNBDETECT=> open,
				
				OVERFLOW			=> open,
				UNDERFLOW			=> open
			);

		l_data <= p_sig1(47 DOWNTO 24);
		r_data <= p_sig1(23 DOWNTO 0);




END rtl;