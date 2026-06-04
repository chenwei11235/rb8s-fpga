--*******************************************************************************************************************
--  Description:

--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2018/08/09  LIGX        First draft
--	1.2		2018/08/31	ligx		Corrected src_out_clk connection
--*******************************************************************************************************************
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.std_logic_arith.ALL;
USE ieee.std_logic_unsigned.all;

LIBRARY unisim;
USE unisim.vcomponents.ALL;

library work;
use work.array_data_pkg.all;

entity discrete_audio_proc is
    generic (        
        gAUD_SRC_EN         : std_logic := '0'
    );
    port ( 
        iSYS_RST            : in    std_logic;          -- active high   
        
        iAUD_LRCLK          : in    std_logic;          --from analog lrclk     
        --AES IN
        iAES_DATA           : in    tD28_x16;        
        --ANALOG AUDIO IN
        iANA_DATA           : in    tD28_x16;
        
        --SRC 
        iVID_CLK            : in    std_logic;
        iSRC_OUT_LRCLK      : in    std_logic;          --synchronized with video clock; 48k    
        iAES_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available  
        iANA_SRC_BYPASS     : in    std_logic_vector(7 downto 0);          --audio pair 1: src bypass; 0:src available     
                        
        --AUDIO TDM data output
        oAES_VALID_OUT      : out   std_logic;
        oAES_CHAN_OUT       : out   std_logic_vector(3 downto 0);
        oAES_DATA_OUT       : out   std_logic_vector(27 downto 0);  --cuvz & audio data        
        oAES_PRES           : out   std_logic_vector(15 downto 0);
        
        --Analog rx audio TDM data output        
        oANA_AUD_VALID      : out   std_logic;
        oANA_AUD_CHAN       : out   std_logic_vector(3 downto 0);
        oANA_AUD_DATA       : out   std_logic_vector(27 downto 0);  --cuvz & audio data
        oANA_AUD_PRES       : out   std_logic_vector(15 downto 0)    
    );
end discrete_audio_proc;

architecture Behavioral of discrete_audio_proc is    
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
    
    signal lrclk_d1             : std_logic; 
    signal lrclk_d2             : std_logic; 
    signal lrclk_up             : std_logic;        --synchornize with iANA_IN_I2S_BCLK    
    
    signal src_in_clk           : std_logic;    
    signal aes_src_in_data      : tD24_x16;
    signal ana_src_in_data      : tD24_x16;        
    signal src_out_clk          : std_logic;
    signal aes_src_out_data     : tD24_x16;
    signal ana_src_out_data     : tD24_x16;
    signal aes_src_locked       : std_logic;
    signal ana_src_locked       : std_logic;
    
    signal aes_par_aud_data     : tD24_x16;
    signal ana_par_aud_data     : tD24_x16;
    
    signal aes_tdm_aud_valid    : std_logic;
    signal aes_tdm_aud_chan     : std_logic_vector(3 downto 0);
    signal aes_tdm_aud_data     : std_logic_vector(23 downto 0);
    signal ana_tdm_aud_valid    : std_logic;
    signal ana_tdm_aud_chan     : std_logic_vector(3 downto 0);
    signal ana_tdm_aud_data     : std_logic_vector(23 downto 0);
    
    signal aes_par_aud_data0    : std_logic_vector(23 downto 0);
    signal aes_par_aud_data1    : std_logic_vector(23 downto 0);
    signal ana_par_aud_data0    : std_logic_vector(23 downto 0);
    signal ana_par_aud_data1    : std_logic_vector(23 downto 0);
    signal logic1               : std_logic := '1';    
    
    attribute mark_debug    : string;
--    attribute mark_debug of aes_tdm_aud_valid         : signal is "true";
--    attribute mark_debug of aes_tdm_aud_chan         : signal is "true";
--    attribute mark_debug of aes_tdm_aud_data         : signal is "true"; 
--    attribute mark_debug of ana_tdm_aud_valid         : signal is "true";
--    attribute mark_debug of ana_tdm_aud_chan         : signal is "true";
--    attribute mark_debug of ana_tdm_aud_data         : signal is "true";     
  
    
begin   
    
    src_in_clk      <= iAUD_LRCLK;
    src_out_clk     <= iSRC_OUT_LRCLK;
    SRC_DATA_MAP: for i in 0 to 15 generate
        aes_src_in_data(i)  <= iAES_DATA(i)(23 downto 0);
        ana_src_in_data(i)  <= iANA_DATA(i)(23 downto 0);
    end generate SRC_DATA_MAP;
    
    SRC_GEN:if gAUD_SRC_EN = '1' generate
    -------------------------------------------------------------------------------------------
    -- ASRC module for aes / analog
    -------------------------------------------------------------------------------------------
    src_inst : asrc_gold_16ch 
    PORT MAP(
    mclk                 => iVID_CLK,
    clkin                => src_in_clk,
    clkout               => src_out_clk,
    reset                => iSYS_RST,
    
    manual_ratio_en      => '0',   --automatic ratio
    manual_ratio         => (others=>'0'),
    
    input_sample_1a      => aes_src_in_data(0),
    input_sample_1b      => aes_src_in_data(1),
    input_sample_2a      => aes_src_in_data(2),
    input_sample_2b      => aes_src_in_data(3),
    input_sample_3a      => aes_src_in_data(4),
    input_sample_3b      => aes_src_in_data(5),
    input_sample_4a      => aes_src_in_data(6),
    input_sample_4b      => aes_src_in_data(7),
    input_sample_5a      => ana_src_in_data(0),
    input_sample_5b      => ana_src_in_data(1),
    input_sample_6a      => ana_src_in_data(2),
    input_sample_6b      => ana_src_in_data(3),
    input_sample_7a      => ana_src_in_data(4),
    input_sample_7b      => ana_src_in_data(5),
    input_sample_8a      => ana_src_in_data(6),
    input_sample_8b      => ana_src_in_data(7),
           
    output_sample_1a     => aes_src_out_data(0),
    output_sample_1b     => aes_src_out_data(1),
    output_sample_2a     => aes_src_out_data(2),
    output_sample_2b     => aes_src_out_data(3),
    output_sample_3a     => aes_src_out_data(4),
    output_sample_3b     => aes_src_out_data(5),
    output_sample_4a     => aes_src_out_data(6),
    output_sample_4b     => aes_src_out_data(7),
    output_sample_5a     => ana_src_out_data(0),
    output_sample_5b     => ana_src_out_data(1),
    output_sample_6a     => ana_src_out_data(2),
    output_sample_6b     => ana_src_out_data(3),
    output_sample_7a     => ana_src_out_data(4),
    output_sample_7b     => ana_src_out_data(5),
    output_sample_8a     => ana_src_out_data(6),
    output_sample_8b     => ana_src_out_data(7),
    
    fifo_level_out       => open,
    calc_ratio_out       => open,
    locked               => aes_src_locked,
    fifo_overflow        => open
    );    
    end generate SRC_GEN; 
    
    SRC_BYPASS:for i in 0 to 7 generate
        aes_par_aud_data(2*i)    <= aes_src_out_data(2*i)   when iAES_SRC_BYPASS(i) = '0' and gAUD_SRC_EN = '1' else aes_src_in_data(2*i);
        aes_par_aud_data(2*i+1)  <= aes_src_out_data(2*i+1) when iAES_SRC_BYPASS(i) = '0' and gAUD_SRC_EN = '1' else aes_src_in_data(2*i+1);
        ana_par_aud_data(2*i)    <= ana_src_out_data(2*i)   when iANA_SRC_BYPASS(i) = '0' and gAUD_SRC_EN = '1' else ana_src_in_data(2*i);
        ana_par_aud_data(2*i+1)  <= ana_src_out_data(2*i+1) when iANA_SRC_BYPASS(i) = '0' and gAUD_SRC_EN = '1' else ana_src_in_data(2*i+1);
    end generate SRC_BYPASS;
    
    ---------------------Parrel to TDM----------------
    aes_aud_par_to_tdm_inst :entity work.aud_par_to_tdm
    Port map(
        iSYS_CLK        => iVID_CLK,      --video clock,150M
        iSYS_RST        => iSYS_RST,      --active high
        
        iPAR_LRCLK      => src_out_clk,      --synchronized with video clock; 48k    
        iPAR_AUD_DATA   => aes_par_aud_data,
        
        oTDM_AUD_VALID  => aes_tdm_aud_valid,
        oTDM_AUD_CHAN   => aes_tdm_aud_chan,
        oTDM_AUD_DATA   => aes_tdm_aud_data   --cuvz & aud_data        
    );
    oAES_VALID_OUT  <= aes_tdm_aud_valid;
    oAES_CHAN_OUT   <= aes_tdm_aud_chan;
    oAES_DATA_OUT   <= "0000" & aes_tdm_aud_data;
    
    ana_aud_par_to_tdm_inst :entity work.aud_par_to_tdm
    Port map(
        iSYS_CLK        => iVID_CLK,      --video clock,150M
        iSYS_RST        => iSYS_RST,      --active high
        
        iPAR_LRCLK      => src_out_clk,      --synchronized with video clock; 48k    
        iPAR_AUD_DATA   => ana_par_aud_data,
        
        oTDM_AUD_VALID  => ana_tdm_aud_valid,
        oTDM_AUD_CHAN   => ana_tdm_aud_chan,    --
        oTDM_AUD_DATA   => ana_tdm_aud_data   --cuvz & aud_data        
    );
    
    oANA_AUD_VALID  <= ana_tdm_aud_valid;
    oANA_AUD_CHAN   <= ana_tdm_aud_chan;
    oANA_AUD_DATA   <= "0000" & ana_tdm_aud_data;    
    
end Behavioral;
