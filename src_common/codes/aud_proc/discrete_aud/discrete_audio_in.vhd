--*******************************************************************************************************************
--  Description:
--  Analog and AES convert to parallel data.
--  AES through SRC to synchronized with analog
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/15  LIGX        First draft
--	1.2		2018/08/21 	ligx		replace asrc_8ch with asrc_gold_16ch
--	1.3		2018/08/31	ligx		Add iAUD_RX_CONV_EN andiAUD_TX_CONV_EN ports
--									Corrected lrclk_start and 	hundred_us_toggle logic error		
--*******************************************************************************************************************
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_arith.ALL;
USE ieee.std_logic_unsigned.all;

LIBRARY unisim;
USE unisim.vcomponents.ALL;

library work;
use work.array_data_pkg.all;

entity discrete_audio_in is
    generic(
        gAES_RX_EN          :   std_logic_vector(7 downto 0) := "00001111";
        gANA_RX_EN          :   std_logic_vector(7 downto 0) := "00001111";
        gAES_SRC_EN         :   std_logic := '1'
    );
    Port (
        iSRC_REF_CLK        : in    std_logic;                          -- high frequency src processing clock;
        iCLK_48M            : in    std_logic;                          -- 49.152 MHz clock              
        iSYS_RST            : in    std_logic;                          -- active high
        
        --AES input
        iAES_IN             : in    tD1_x8;                             -- from AES cable
        iAES_SRC_BYPASS     : in    std_logic_vector(7 downto 0);     -- 1:AES SRC bypass;
        
        --Analog input i2s interface
        oANA_IN_I2S_BCLK    : out   std_logic;            --3.072M
        oANA_IN_I2S_LRCLK   : out   std_logic;            --48K
        iANA_IN_I2S_DATA    : in    tD1_x8;
        iAUD_RX_CONV_EN     : in    std_logic;            --'1': convert from 22dBu to 24dBu; '0': no convert
        
        --LRCLK
        oLRCLK              : out   std_logic;
        --AES parallel data out 
        oAES_PRES           : out   std_logic_vector(7 downto 0);   --audio pair       
        oAES_DATA_OUT       : out   tD28_x16;        
        --Analog audio parallel data out       
        oANA_DATA_OUT       : out   tD28_x16
     );
end discrete_audio_in;

architecture Behavioral of discrete_audio_in is
    component asrc_gold_16ch
    Port ( 
        mclk             : in  STD_LOGIC;
        clkin            : in  STD_LOGIC;
        clkout           : in  STD_LOGIC;
        reset            : in  STD_LOGIC;
        manual_ratio_en  : in  STD_LOGIC;
        manual_ratio     : in  STD_LOGIC_VECTOR (25 downto 0);
        input_sample_1a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_1b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_2a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_2b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_3a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_3b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_4a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_4b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_5a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_5b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_6a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_6b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_7a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_7b  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_8a  : in  STD_LOGIC_VECTOR (23 downto 0);
        input_sample_8b  : in  STD_LOGIC_VECTOR (23 downto 0);
        
        output_sample_1a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_1b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_2a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_2b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_3a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_3b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_4a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_4b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_5a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_5b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_6a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_6b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_7a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_7b : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_8a : out  STD_LOGIC_VECTOR (23 downto 0);
        output_sample_8b : out  STD_LOGIC_VECTOR (23 downto 0);
        fifo_level_out   : out  STD_LOGIC_VECTOR (8  downto 0);
        calc_ratio_out   : out  STD_LOGIC_VECTOR (25 downto 0);
        locked           : out  STD_LOGIC;
        fifo_overflow    : out  STD_LOGIC
    );
    end component;
    
    signal reset_n      : std_logic;
    
    signal clk_49m_cnt          : std_logic_vector(23 downto 0);
    signal hundred_us_toggle    : std_logic;
    signal lrclk_d1             : std_logic; 
    signal lrclk_start          : std_logic;        --synchornize with iANA_IN_I2S_BCLK    
    signal i2s_lrclk            : std_logic;
    signal i2s_bclk             : std_logic;
    signal i2s_bclk_bufg        : std_logic;
    signal clk_48k_cnt          : std_logic_vector(9 downto 0);
    
    signal i2s_data_valid       : std_logic;
    signal i2s_data_out_x16     : tD32_x16;
    signal aes_valid            : std_logic;
    signal aes_data_x16         : tD28_x16;
    signal aes_data_out         : tD24_x16;  
    signal aes_cuvz_out         : tD4_x16; 
    signal aes_pres             : std_logic_vector(7 downto 0); 
    
    signal asrc_locked          : std_logic;
    
    signal asrc_in_sample_1a    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_1b    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_2a    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_2b    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_3a    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_3b    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_4a    : std_logic_vector(23 downto 0);
    signal asrc_in_sample_4b    : std_logic_vector(23 downto 0); 
    signal asrc_out_sample_1a   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_1b   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_2a   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_2b   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_3a   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_3b   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_4a   : std_logic_vector(23 downto 0);
    signal asrc_out_sample_4b   : std_logic_vector(23 downto 0);     
 
    attribute mark_debug    : string;
--    attribute mark_debug of oAES_PRES         : signal is "true";
--    attribute mark_debug of ana_in0         : signal is "true";
--    attribute mark_debug of i2s_lrclk         : signal is "true";
--    attribute mark_debug of i2s_bclk         : signal is "true";
--    attribute mark_debug of i2s_data_valid         : signal is "true";
--    attribute mark_debug of asrc_in_sample_1a         : signal is "true";
--    attribute mark_debug of asrc_out_sample_1a         : signal is "true";
--    attribute mark_debug of asrc_in_sample_1b         : signal is "true";
--    attribute mark_debug of asrc_out_sample_1b         : signal is "true";
 
--    attribute mark_debug of aes_valid         : signal is "true";
    
begin
     
     reset_n <= not iSYS_RST;
     
    --generate 48k and 3.072m clock for I2S LRCLK and BCLK
     process(iCLK_48M)
     begin
         if(iCLK_48M'event and iCLK_48M = '1') then
             clk_48k_cnt <= clk_48k_cnt + '1';
         end if;
     end process;
     i2s_lrclk   <= clk_48k_cnt(9);      --48k
     i2s_bclk    <= clk_48k_cnt(3);      --3.072m    
     
     clk48k_bufg : BUFG
     port map (
        O    => i2s_bclk_bufg,     -- 1-bit output: Buffer
        I    => i2s_bclk     -- 1-bit input: Buffer
     );
     oANA_IN_I2S_BCLK    <= i2s_bclk_bufg;
     oANA_IN_I2S_LRCLK   <= i2s_lrclk;
     
     --generate timer 1us
      process(iCLK_48M)
      begin
          if(iCLK_48M'event and iCLK_48M = '1') then
              if(iSYS_RST = '1') then
                  clk_49m_cnt <= (others=>'0');
                  hundred_us_toggle  <= '0';
              elsif(clk_49m_cnt = x"999") then    --4915/2  50us
                  clk_49m_cnt <= (others=>'0');
                  hundred_us_toggle  <= not hundred_us_toggle;
              else
                  clk_49m_cnt <= clk_49m_cnt + '1';
              end if;
          end if;
      end process;     
     
     aes_aud_gen: if(gAES_RX_EN(0) = '1' or gAES_RX_EN(1) = '1' or gAES_RX_EN(2) = '1' or gAES_RX_EN(3) = '1') generate          
     -----------------------AES RX-----------------------
     -- iCLK_48M must be 49.152 MHz,because "min_hold" in AESDRU module was fixed to 8(49.152/6.144) 
     -- this clock also can be set other frequency,but must be more than 6 times AES bit clock(6.144m) at least
     aes_audio_rx_top_inst : entity work.aes_audio_rx_top
     generic    map(
         gAES_RX_EN              => gAES_RX_EN
     )
     port map(
     -- Clock and reset sources
         iCLK_48M               => iCLK_48M,    
         iSYS_RST               => iSYS_RST,    -- active high
         ihundred_us_toggle     => hundred_us_toggle,      
 
     -- AES Rx and Tx pins
         iAES_RX_DATA           => iAES_IN,         -- aes in data 
 
     -- interface with audio decoder    
        oAES_VALID              => aes_valid,       --
        oAES_CH_DATA            => aes_data_x16,     --parallel 16 channels cuvz & audio data,28 bits
        oAES_PRES               => aes_pres
     );     
     end generate aes_aud_gen;
     
     -----------------------Analog audio RX-----------------------
     ana_ch_gen: if((gANA_RX_EN(0) = '1') or (gANA_RX_EN(1) = '1') or (gANA_RX_EN(2) = '1') or (gANA_RX_EN(3) = '1')) generate    
     process(i2s_bclk_bufg) 
     begin
         if(i2s_bclk_bufg'event and i2s_bclk_bufg = '1') then
             lrclk_d1    <= i2s_lrclk;            
         end if;
     end process;
     lrclk_start <= lrclk_d1 xor i2s_lrclk;
     
     analog_aud_rx_inst  : entity work.i2s_receiver_top
     generic map (
         AUD_BITS_WIDTH      => 24,
         INNER_BITS_WIDTH    => 32,
         SHIFT_CNT_WIDTH     => 5
     )
     port map  (
         reset_n             =>  reset_n,
                             
         sd_in1              =>  iANA_IN_I2S_DATA(0),
         sd_in2              =>  iANA_IN_I2S_DATA(1), 
         sd_in3              =>  iANA_IN_I2S_DATA(2),
         sd_in4              =>  iANA_IN_I2S_DATA(3),
                             
         sclk                =>  i2s_bclk_bufg,
         lrck                =>  i2s_lrclk,
         lrck_start          =>  lrclk_start,
         conv_sig            =>  iAUD_RX_CONV_EN,                  --'1': convert from 22dBu to 24dBu; '0': no convert
         
         ch1_data_o          =>  i2s_data_out_x16(0),    --L0; aud_data(24bits) & "0000" & channels(4bits)
         ch2_data_o          =>  i2s_data_out_x16(1),    --R0;
         ch3_data_o          =>  i2s_data_out_x16(2),    --L1
         ch4_data_o          =>  i2s_data_out_x16(3),    --R1
         ch5_data_o          =>  i2s_data_out_x16(4),    --L2
         ch6_data_o          =>  i2s_data_out_x16(5),    --R2
         ch7_data_o          =>  i2s_data_out_x16(6),    --L3
         ch8_data_o          =>  i2s_data_out_x16(7),    --R3
         chx_data_valid_out  =>  i2s_data_valid,        --at i2s_lrclk rising edge, hold 1 i2s_bclk
                             
         rmck1_valid         =>  '1',
         rmck2_valid         =>  '1',
         rmck3_valid         =>  '1',
         rmck4_valid         =>  '1'
     );  
         
     ana_data_out_map: for i in 0 to 15 generate
        oANA_DATA_OUT(i)  <= "0000" & i2s_data_out_x16(i)(31 downto 8);
     end generate ana_data_out_map;     
     end generate ana_ch_gen;
     
    asrc_in_sample_1a      <= aes_data_x16(0)(23 downto 0);
    asrc_in_sample_1b      <= aes_data_x16(1)(23 downto 0);
    asrc_in_sample_2a      <= aes_data_x16(2)(23 downto 0);
    asrc_in_sample_2b      <= aes_data_x16(3)(23 downto 0);
    asrc_in_sample_3a      <= aes_data_x16(4)(23 downto 0);
    asrc_in_sample_3b      <= aes_data_x16(5)(23 downto 0);
    asrc_in_sample_4a      <= aes_data_x16(6)(23 downto 0);
    asrc_in_sample_4b      <= aes_data_x16(7)(23 downto 0);
    
    aes_cuvz_gen: for i in 0 to 15 generate
        aes_cuvz_out(i)     <= aes_data_x16(i)(27 downto 24);     
    end generate aes_cuvz_gen;      
       
     -------------------------------------------------------------------------------------------
     -- ASRC module for lrclk of AES synchronized with Analog audio lrclk, 
     -- AES and Analog audio are in the same clock domain.
     -------------------------------------------------------------------------------------------
     AES_SRC_GEN: if gAES_SRC_EN = '1' generate
     asrc_gold_16ch_inst : asrc_gold_16ch 
     PORT MAP(
        mclk                 => iSRC_REF_CLK,
        clkin                => aes_valid,  --aes lrclk
        clkout               => i2s_lrclk,  --analog audio i2s lrclk
        reset                => iSYS_RST,
        
        manual_ratio_en      => '0',   --automatic ratio
        manual_ratio         => (others=>'0'),
        
        input_sample_1a      => asrc_in_sample_1a,
        input_sample_1b      => asrc_in_sample_1b,
        input_sample_2a      => asrc_in_sample_2a,
        input_sample_2b      => asrc_in_sample_2b,
        input_sample_3a      => asrc_in_sample_3a,
        input_sample_3b      => asrc_in_sample_3b,
        input_sample_4a      => asrc_in_sample_4a,
        input_sample_4b      => asrc_in_sample_4b,
        input_sample_5a      => (others=>'0'),
        input_sample_5b      => (others=>'0'),
        input_sample_6a      => (others=>'0'),
        input_sample_6b      => (others=>'0'),
        input_sample_7a      => (others=>'0'),
        input_sample_7b      => (others=>'0'),
        input_sample_8a      => (others=>'0'),
        input_sample_8b      => (others=>'0'),
         
        output_sample_1a     => asrc_out_sample_1a,
        output_sample_1b     => asrc_out_sample_1b,
        output_sample_2a     => asrc_out_sample_2a,
        output_sample_2b     => asrc_out_sample_2b,
        output_sample_3a     => asrc_out_sample_3a,
        output_sample_3b     => asrc_out_sample_3b,
        output_sample_4a     => asrc_out_sample_4a,
        output_sample_4b     => asrc_out_sample_4b,
        output_sample_5a     => open,
        output_sample_5b     => open,
        output_sample_6a     => open,
        output_sample_6b     => open,
        output_sample_7a     => open,
        output_sample_7b     => open,
        output_sample_8a     => open,
        output_sample_8b     => open,
         
         fifo_level_out       => open,
         calc_ratio_out       => open,
         locked               => asrc_locked,
         fifo_overflow        => open
     );      
     end generate AES_SRC_GEN;   
    
    --out mux  
    aes_data_out(0)    <= asrc_out_sample_1a when iAES_SRC_BYPASS(0) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_1a;
    aes_data_out(1)    <= asrc_out_sample_1b when iAES_SRC_BYPASS(0) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_1b;
    aes_data_out(2)    <= asrc_out_sample_2a when iAES_SRC_BYPASS(1) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_2a;
    aes_data_out(3)    <= asrc_out_sample_2b when iAES_SRC_BYPASS(1) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_2b;
    aes_data_out(4)    <= asrc_out_sample_3a when iAES_SRC_BYPASS(2) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_3a;
    aes_data_out(5)    <= asrc_out_sample_3b when iAES_SRC_BYPASS(2) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_3b;
    aes_data_out(6)    <= asrc_out_sample_4a when iAES_SRC_BYPASS(3) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_4a;
    aes_data_out(7)    <= asrc_out_sample_4b when iAES_SRC_BYPASS(3) = '0' and gAES_SRC_EN = '1' else asrc_in_sample_4b;    
    
    aes_out_gen: for i in 0 to 15 generate
        oAES_DATA_OUT(i)    <= aes_cuvz_out(i) & aes_data_out(i) when aes_pres(i/2) = '1' else (others=>'0');
    end generate aes_out_gen;  
          
    oAES_PRES   <= aes_pres;
    oLRCLK      <= i2s_lrclk; 
    
end Behavioral;
