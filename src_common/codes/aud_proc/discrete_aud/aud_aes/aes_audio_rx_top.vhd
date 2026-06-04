--*******************************************************************************************************************
--  Description:
--  oAES_CH_DATA mapping:
--  index: 0    1   2   3   4   5   6   7    
--         L0   R0  L1  R1  L2  R2  L3  R3
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/08  LIGX        First draft
--  1.2     2018/08/24  ligx        Add oAES_PRES port
--*******************************************************************************************************************

LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_arith.ALL;
USE ieee.std_logic_unsigned.all;

LIBRARY unisim;
USE unisim.vcomponents.ALL;

library work;
use work.array_data_pkg.all;

ENTITY aes_audio_rx_top IS
	GENERIC	(
		gAES_RX_EN              : STD_LOGIC_VECTOR(7 downto 0) := "00001111"
	);

	PORT	(
	-- Clock and reset sources
		iCLK_48M			   : in    std_logic;		-- 49.152 MHz clock
		iSYS_RST			   : in	   std_logic;		-- active high
        ihundred_us_toggle     : in    std_logic;    

	-- AES Rx and Tx pins
		iAES_RX_DATA    	   : IN		tD1_x8;         -- aes in data 

	-- interface with audio decoder	
	   oAES_VALID              : out   std_logic;      --48khz
	   oAES_CH_DATA            : out   tD28_x16;	    --cuvz & audio data
	   oAES_PRES               : out   std_logic_vector(7 downto 0)    --audio pair
);
END aes_audio_rx_top;

ARCHITECTURE rtl of aes_audio_rx_top IS
	
	COMPONENT	aes_rx
	PORT	(
		clk			:	IN		std_logic;		-- input clock                         
		rst			:	IN		std_logic;		-- async reset input                   	
        hundred_us_toggle	    : IN std_logic;    
		
		din    		:	IN		std_logic;		-- serial AES data input               	
		mux_mode	:	IN		std_logic;		-- 1 = channel mux, 0 = channel de-mux 	
		locked 		:	OUT		std_logic;		-- interface locked indicator          	
		
		chan1_en	:	OUT		std_logic;		-- output enable for chan 1 (mux mode only)
		audio1 		:	OUT		std_logic_vector(23 DOWNTO 0);	-- chan 1 audio
        valid1 		:	OUT		std_logic;		-- chan 1 valid bit	
        user1  		:	OUT		std_logic;		-- chan 1 user data	
        cs1    		:	OUT		std_logic;		-- chan 1 status   	
        	
        chan2_en	:	OUT		std_logic;	   	-- chan 2 output enable (or both chans)
        audio2 		:	OUT		std_logic_vector(23 DOWNTO 0);	-- chan 2 audio (or both chans)
        valid2 		:	OUT		std_logic;		-- chan 2 valid bit (or both chans)	
        user2  		:	OUT		std_logic;		-- chan 2 user data (or both chans)	
	    cs2    		:	OUT		std_logic;		-- chan 2 status (or both chans)   
	    
	    parity_err	:	OUT		std_logic;		-- 1 = parity error
	    frames   	:	OUT		std_logic_vector(7 DOWNTO 0);	-- audio frame counter	
	    frame0  	:	OUT		std_logic    	-- 1 during frame 0
	);  
	END COMPONENT;
		
    signal rx_audio_data_L  : tD24_x8;    
    signal rx_audio_vbit_L  : tD1_x8;
    signal rx_audio_ubit_L  : tD1_x8;
    signal rx_audio_cbit_L  : tD1_x8;
    
    signal rx_audio_data_R  : tD24_x8;
    signal rx_audio_vbit_R  : tD1_x8;
    signal rx_audio_ubit_R  : tD1_x8;
    signal rx_audio_cbit_R  : tD1_x8;
    
    signal rx_audio_data_L_hold  : tD24_x8;    
    signal rx_audio_vbit_L_hold  : tD1_x8;
    signal rx_audio_ubit_L_hold  : tD1_x8;
    signal rx_audio_cbit_L_hold  : tD1_x8;
    
    signal rx_audio_data_R_hold  : tD24_x8;
    signal rx_audio_vbit_R_hold  : tD1_x8;
    signal rx_audio_ubit_R_hold  : tD1_x8;
    signal rx_audio_cbit_R_hold  : tD1_x8;
    
    signal rx_audio_en          : tD1_x8;
    
    signal rx_locked            : std_logic_vector(7 DOWNTO 0);
    signal aes_rx_48k_reset     : std_logic;
    signal aes_rx_48k_count     : std_logic_vector(9 downto 0);
    signal aes_rx_48k_clk_r     : std_logic;
    signal aes_rx_48k_clk_up    : std_logic;
    
    attribute mark_debug    : string;
--    attribute mark_debug of aes_rx_48k_reset         : signal is "true";
--    attribute mark_debug of rx_locked         : signal is "true";
--    attribute mark_debug of rx_audio_en         : signal is "true";
    --attribute mark_debug of rx_audio_data_L_hold         : signal is "true";
    --attribute mark_debug of rx_audio_data_R_hold         : signal is "true";
--    attribute mark_debug of ihundred_us_toggle         : signal is "true";
    
BEGIN  
    
    process(iCLK_48M)
    begin
    if rising_edge(iCLK_48M) then    
        if aes_rx_48k_reset='1' then
          aes_rx_48k_count <= (others=>'0');    
        else
          aes_rx_48k_count <= aes_rx_48k_count + 1;
        end if;

        aes_rx_48k_clk_r <= aes_rx_48k_count(9);        
        if aes_rx_48k_clk_r='0' and aes_rx_48k_count(9)='1' then
            aes_rx_48k_clk_up   <= '1';
        else    
            aes_rx_48k_clk_up   <= '0';
        end if;
    end if;
	end process;
    
    --------------------------------------------------------------------------------
    -- AES audio receivers
    --
    -- 2 channel AES IN _-----------------------------------------------------------  
    g_aes_in : for i in 0 to 7 generate
    aes_in_ch: if (gAES_RX_EN(i) = '1') generate		
  	u_aes_rx1	:	aes_rx
  	PORT MAP	(
  		clk				=> iCLK_48M,
  		rst				=> iSYS_RST,        
  		hundred_us_toggle => ihundred_us_toggle,        
  		din    			=> iAES_RX_DATA(i),
  		mux_mode		=> '0',
  		locked 			=> rx_locked(i),
  		chan1_en		=> OPEN,
  		audio1 			=> rx_audio_data_L(i),
  		valid1 			=> rx_audio_vbit_L(i),
  		user1  			=> rx_audio_ubit_L(i),
  		cs1    			=> rx_audio_cbit_L(i),
  		chan2_en		=> rx_audio_en(i),
        
  		audio2 			=> rx_audio_data_R(i),
  		valid2 			=> rx_audio_vbit_R(i),
  		user2  			=> rx_audio_ubit_R(i),
  		cs2    			=> rx_audio_cbit_R(i),
        
  		parity_err		=> OPEN,
  		frames   		=> OPEN,
  	    frame0  		=> OPEN
  	);
    
    process(iCLK_48M)
    begin
    if (iCLK_48M'event and iCLK_48M = '1') then    
        if rx_audio_en(i) = '1' then
            rx_audio_data_L_hold(i)  <= rx_audio_data_L(i);   
            rx_audio_vbit_L_hold(i)  <= rx_audio_vbit_L(i);
            rx_audio_ubit_L_hold(i)  <= rx_audio_ubit_L(i);
            rx_audio_cbit_L_hold(i)  <= rx_audio_cbit_L(i);

            rx_audio_data_R_hold(i)  <= rx_audio_data_R(i);   
            rx_audio_vbit_R_hold(i)  <= rx_audio_vbit_R(i);
            rx_audio_ubit_R_hold(i)  <= rx_audio_ubit_R(i);
            rx_audio_cbit_R_hold(i)  <= rx_audio_cbit_R(i); 
        end if; 
        
        --OUT channel mapping
        if(aes_rx_48k_clk_up = '1') then
            oAES_CH_DATA(2*i)   <= rx_audio_cbit_L(i) & rx_audio_ubit_L(i) & rx_audio_vbit_L(i) & '0' & rx_audio_data_L_hold(i);             
            oAES_CH_DATA(2*i+1) <= rx_audio_cbit_R(i) & rx_audio_ubit_R(i) & rx_audio_vbit_R(i) & '0' & rx_audio_data_R_hold(i);            
        end if;      
    end if;
	end process; 
	 
    end generate aes_in_ch;
    end generate g_aes_in;
  
    aes_rx_48k_reset <= rx_audio_en(0) when rx_locked(0) = '1' else
                        rx_audio_en(1) when rx_locked(1) = '1' else
                        rx_audio_en(2) when rx_locked(2) = '1' else
                        rx_audio_en(3) when rx_locked(3) = '1' else
                        '0';	 
    
	oAES_VALID  <= not aes_rx_48k_count(9); 
    oAES_PRES   <= rx_locked;
  END rtl;
