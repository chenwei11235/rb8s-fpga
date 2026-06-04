
--*******************************************************************************************************************
-- Description:
-- 
-- >> For SD, the Extended Package is not supported. Therefore it only supports 16/20 bits
-- >> Audio Control Package is not supported. Therefore, for HD, it could only detect the group presence
-- >>       instead of channel presence.
-- >> Not support handling error conditions, like DBN, ECC, Parity and CS errors.
-- >> 
-- >>
-- >> Output Timing
--            _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   _   
-- iVID_CLK:_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_| |_
-- (74M/148M)
--   
--               |<-------------------------------       48K      ------------------------------>|
--             __                                         _______________________________________
-- oAUD_CHAN(3): \_______________________________________/                                       \________
--    
-- intervals:    |-64clk-|-64clk-|-64clk-|---(>>64)clk---|-64clk-|-64clk-|-64clk-|---(>>64)clk---|--
--                ___     ___     ___     ___             ___     ___     ___     ___             ___    
-- oAUD_VALID:___|   |___|   |___|   |___|   |___________|   |___|   |___|   |___|   |___________|   |___
--
-- oAUD_CHAN: ___|-0000b-|-0001b-|  .... |-----0111b-----|-1000b-|-1001b-| ....  |-----1111b-----|-0000b-  
--                                  
-- oAUD_DATA: ___|Emb Ch1|Emb Ch3|  .... |    EmbCh15    |Emb Ch2|Emb Ch4|  .... |    EmbCh16    |Emb Ch1
--
-- oAUD_CUVZ: ___|Emb Ch1|Emb Ch3|  .... |    EmbCh15    |Emb Ch2|Emb Ch4|  .... |    EmbCh16    |Emb Ch1
--
--
--*******************************************************************************************************************
--  Rev.    Date        Author      Description
--  1.1     2016/11/01  KZ          Initial version                      
--*******************************************************************************************************************

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;


entity audio_demux_top is 
port (
    iLRCLK_48K  : in    std_logic;
    -- Video Input
    iVID_CLK    : in    std_logic;
    iVID_CLK_EN : in    std_logic;    
    iVID_DATA   : in    std_logic_vector(9 downto 0);
    iVID_STD    : in    std_logic_vector(7 downto 0);
    iVID_PRES   : in    std_logic;
    -- Audio Outputs
    oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
    oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
    oAUD_DATA   : out   std_logic_vector(23 downto 0);
    oAUD_CUVZ   : out   std_logic_vector(3 downto 0);
    oAUD_PRES   : out   std_logic_vector(15 downto 0)
);
end audio_demux_top;

architecture rtl of audio_demux_top is    
    component audio_detector
    port (
        iVID_CLK    : in    std_logic;
        iVID_CLK_EN : in    std_logic;    
        iVID_DATA   : in    std_logic_vector(9 downto 0);  
        iVID_STD    : in    std_logic_vector(7 downto 0);
        iVID_PRES   : in    std_logic;
        oAUD_VALID  : out   std_logic;                      -- one iVID_CLK high
        oAUD_CHAN   : out   std_logic_vector(3 downto 0);   -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   : out   std_logic_vector(23 downto 0);
        oAUD_CUVZ   : out   std_logic_vector(3 downto 0);
        oAUD_PRES   : out   std_logic_vector(15 downto 0)
    );
    end component;
    
    component audio_phase_align
    port (
        iCLK        : in    std_logic;
        iLRCLK      : in    std_logic;
        -- Audio Inputs
        iAUD_VALID  : in    std_logic;
        iAUD_CHAN   : in    std_logic_vector(3 downto 0);
        iAUD_DATA   : in    std_logic_vector(23 downto 0);
        iAUD_CUVZ   : in    std_logic_vector(3 downto 0);
        iAUD_PRES   : in    std_logic_vector(15 downto 0);
        -- Audio Outputs
        oAUD_VALID  : out   std_logic;
        oAUD_CHAN   : out   std_logic_vector(3 downto 0);
        oAUD_DATA   : out   std_logic_vector(23 downto 0);
        oAUD_CUVZ   : out   std_logic_vector(3 downto 0)
    );
    end component;    
   
    signal aud_valid_extr   : std_logic;
    signal aud_chan_extr    : std_logic_vector(3 downto 0);
    signal aud_data_extr    : std_logic_vector(23 downto 0);
    signal aud_cuvz_extr    : std_logic_vector(3 downto 0);
    signal aud_pres         : std_logic_vector(15 downto 0);
    
    attribute keep          : string;
    attribute keep of aud_valid_extr: signal is "true";
    attribute keep of aud_chan_extr : signal is "true";
    attribute keep of aud_data_extr : signal is "true";
    attribute keep of aud_cuvz_extr : signal is "true";
    
begin   
    
    -- audio data extractor
    aud_data_extractor: audio_detector
    port map(
        iVID_CLK    => iVID_CLK,
        iVID_CLK_EN => iVID_CLK_EN,  
        iVID_DATA   => iVID_DATA,  
        iVID_STD    => iVID_STD,
        iVID_PRES   => iVID_PRES,
        oAUD_VALID  => aud_valid_extr,  -- one iVID_CLK high
        oAUD_CHAN   => aud_chan_extr,   -- oAUD_CHAN(3) is L/R flag
        oAUD_DATA   => aud_data_extr,
        oAUD_CUVZ   => aud_cuvz_extr,
        oAUD_PRES   => aud_pres
    );
    oAUD_PRES   <= aud_pres;
    
    -- audio data phase alignment & buffered output
    aud_output_align: audio_phase_align
    port map(
        iCLK        => iVID_CLK,
        iLRCLK      => iLRCLK_48K,
        -- Audio Inputs
        iAUD_VALID  => aud_valid_extr,
        iAUD_CHAN   => aud_chan_extr,
        iAUD_DATA   => aud_data_extr,
        iAUD_CUVZ   => aud_cuvz_extr,
        iAUD_PRES   => aud_pres,
        -- Audio Outputs
        oAUD_VALID  => oAUD_VALID,
        oAUD_CHAN   => oAUD_CHAN,
        oAUD_DATA   => oAUD_DATA,
        oAUD_CUVZ   => oAUD_CUVZ
    );

end rtl;

